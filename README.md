# VPS 自用脚本合集

## 1. eooce Sing-box AI 分流增强

为 eooce 的 Sing-box 脚本添加 MetaCubeX 海外 AI 分流规则合集。

### 一键运行

```bash
curl -fsSL https://raw.githubusercontent.com/f1amelove/vps-scripts/main/eooce-ai.sh | sh
```

### 功能介绍

- 自动识别 Linux 系统及服务管理方式
- 支持 Debian、Ubuntu、CentOS、Alpine 等系统
- 自动安装所需依赖
- 自动识别已有 AI 分流出口
- 自动添加海外 AI 分流规则合集
- 每日自动更新规则
- 保留原有分流配置
- 自动备份，启动失败自动回滚
- 支持重复执行

### 使用前提

已安装 eooce Sing-box，并配置至少一个 OpenAI、Claude 或 Gemini 分流，且已配置的 AI 服务使用相同代理出口。

### 查看当前分流规则

```bash
jq '.route.rules' /etc/sing-box/conf/route.json
```

### 相关项目

- [eooce/Sing-box](https://github.com/eooce/Sing-box)
- [MetaCubeX/meta-rules-dat](https://github.com/MetaCubeX/meta-rules-dat)
- [AI 分流域名列表](https://raw.githubusercontent.com/MetaCubeX/meta-rules-dat/meta/geo/geosite/category-ai-!cn.list)
