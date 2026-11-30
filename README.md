# ARC 安卓系统开发工作区模板

本仓库提供团队共用的开发流程、OpenSpec 工作区和 Windows 模拟器工具。Android 源码在编译服务器和 `repos/` 下的独立仓库维护。

## 开始一个任务

1. 阅读 [AGENTS.md](AGENTS.md)，确认负责模块和目标基线；在 [输入索引](docs/inputs/README.md) 登记需求、架构及接口来源。
2. 在 [仓库映射](repos/index.md) 登记本任务的子仓库和远端源码路径。映射表填写当前任务实际使用的仓库。
3. 将 [配置示例](tools/config/emulator.config.example.json) 复制为 `tools/config/emulator.config.json`，填写 `host`、`user`、`auth`、`buildDirectory`。个人配置、密码和生成镜像保存在本机。
4. 通过 [共用脚本](tools/scripts/README.md) 查询或触发远端编译、同步镜像并启动。只想试跑已存在的镜像时，先确认服务器产物版本，再更新并启动；无需触发编译。

团队的模拟器和编译默认参数统一在 [emulator.defaults.json](tools/config/emulator.defaults.json) 维护。源码、联调输入和验收证据按各任务的仓库及目录归档。
