# OpenSpec CLI 项目级运行时依赖

本目录提供工作区随包分发的 `@fission-ai/openspec` CLI 运行时及全部 `node_modules` 依赖，无需在目标机器额外执行 `npm install -g @fission-ai/openspec` 即可运行 OpenSpec 命令与技能刷新。

| 组件 | 版本 / 要求 |
| --- | --- |
| `@fission-ai/openspec` | 1.11.0 |
| Node.js 运行要求 | `>= 20.19.0` |
| 许可证 | MIT（见同目录 `LICENSE`） |

官方主页：<https://github.com/Fission-AI/OpenSpec>

原始 npm 发行包归档保存在 `../packages/fission-ai-openspec-1.11.0.tgz`，SHA-256 校验值：

```text
84820b173b57204bd7582a47ddae65e85fd492724172acc8e434e97ea1c05c3f
```

`SOURCE.json` 记录了包来源、版本、依赖清单与归档校验值。

## 调用方式

在工作区根目录可通过以下任一方式直接调用项目级 OpenSpec CLI：

```powershell
# PowerShell 入口
.\dependence\openspec\openspec.ps1 --version
.\dependence\openspec\openspec.ps1 list
.\dependence\openspec\openspec.ps1 validate --all
.\dependence\openspec\openspec.ps1 update

# CMD 入口
.\dependence\openspec\openspec.cmd status
```

## 项目级技能维护

项目级 OpenSpec 技能位于 `.agents/skills/openspec-*`（目标工具标识为 `agents`，记录于 `.agents/skills/.openspec-target`）：

- `openspec-propose`
- `openspec-explore`
- `openspec-apply-change`
- `openspec-update-change`
- `openspec-sync-specs`
- `openspec-archive-change`

当需要重新生成或更新项目级技能时，在工作区根目录执行：

```powershell
.\dependence\openspec\openspec.ps1 init --tools agents --no-animation
# 或直接更新已配置的技能
.\dependence\openspec\openspec.ps1 update
```
