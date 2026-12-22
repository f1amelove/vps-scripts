#!/bin/sh
# eooce sing-box: add MetaCubeX overseas AI rules to an existing AI route.
set -eu
umask 077
die() { echo "$*" >&2; exit 1; }
[ "$(id -u)" = 0 ] || die '请使用 root 执行'
cd /etc/sing-box || exit 1
f=conf/route.json
[ -x ./sing-box ] && [ -f "$f" ] && [ ! -L "$f" ] || die '未找到标准 eooce 配置或配置为符号链接'
if [ -d /run/systemd/system ] && command -v systemctl >/dev/null; then
  echo '检测到 systemd'
  active() { systemctl is-active --quiet sing-box; }
  restart() { systemctl restart sing-box; }
elif command -v rc-service >/dev/null && [ -x /etc/init.d/sing-box ]; then
  echo '检测到 OpenRC'
  active() { rc-service sing-box status >/dev/null; }
  restart() { rc-service sing-box restart; }
else
  die '未检测到可用的 systemd 或 OpenRC'
fi
active || die 'sing-box 未运行，请先检查服务'
if ! command -v jq >/dev/null || ! command -v curl >/dev/null; then
  if command -v apk >/dev/null; then apk add --no-cache jq curl
  elif command -v apt-get >/dev/null; then apt-get update && apt-get install -y jq curl
  elif command -v dnf >/dev/null; then dnf install -y jq curl
  elif command -v yum >/dev/null; then yum install -y jq curl
  else die '请先安装 jq 和 curl'; fi
fi
url='https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/sing/geo/geosite/category-ai-!cn.srs'
t=$(mktemp -d "$PWD/.ai.XXXXXX")
trap 'rm -rf "$t"' EXIT
cp -a conf "$t/conf"
jq -e --arg url "$url" '
  def groups: (.rule_set // []) | if type=="array" then . else [.] end;
  def ai: any(groups[]; .=="openai" or .=="claude" or .=="gemini");
  [.route.rules[] | select(ai) | .outbound] | unique
' "$f" > "$t/outs"
out=$(jq -er 'if length==1 and (.[0]|type)=="string" and .[0]!="" and .[0]!="direct"
  then .[0] else error("请先让已启用的 OpenAI、Claude、Gemini 使用同一个代理出口") end' "$t/outs")
echo "沿用出站 $out"
jq -e --arg url "$url" --arg out "$out" '
  def groups: (.rule_set // []) | if type=="array" then . else [.] end;
  def ai: any(groups[]; .=="openai" or .=="claude" or .=="gemini");
  [.route.rule_set[] | select(.tag=="ai-global")] as $defs |
  if ($defs|length)>1 or (($defs|length)==1 and $defs[0].url!=$url)
  then error("ai-global 名称冲突")
  elif any(.route.rules[]; (groups|index("ai-global"))!=null and .outbound!=$out)
  then error("ai-global 已绑定其他出口")
  else
    (if $defs==[] then .route.rule_set += [{tag:"ai-global",type:"remote",
      format:"binary",url:$url,download_detour:"direct",update_interval:"1d"}] else . end) |
    if any(.route.rules[]; (groups|index("ai-global"))!=null) then .
    else (first(.route.rules[] | select(ai))) |= (.rule_set = (groups + ["ai-global"])) end
  end' "$f" > "$t/new"
if jq -e --slurpfile new "$t/new" '.==$new[0]' "$f" >/dev/null; then
  echo 'AI 合集已配置，无需重启'; exit 0
fi
curl -fsSL --max-time 40 "$url" -o "$t/ai.srs"
[ "$(head -c 3 "$t/ai.srs")" = SRS ] || die '下载内容不是 SRS 规则'
cat "$t/new" > "$t/conf/route.json"
./sing-box check -C "$t/conf"
bak=$(mktemp "$PWD/route.json.bak.XXXXXX")
cp -p "$f" "$bak"
echo "备份 $bak"
mv "$t/conf/route.json" "$f"
if restart && sleep 4 && active; then
  echo "AI 合集已添加，出站 $out，每天更新"
else
  echo '启动失败，恢复原配置' >&2
  cp -p "$bak" "$t/original" && mv "$t/original" "$f" || die "请手动恢复 $bak"
  restart && sleep 2 && active || die '原配置已恢复，服务仍异常，请检查日志'
  die '已回滚并恢复运行'
fi
