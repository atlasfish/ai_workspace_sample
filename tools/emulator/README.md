# ARC 模拟器数据

- `emulator-image/` 保存供日常启动、演示和测试复用的镜像。
- `<avd.name>.avd/` 独立保存模拟器用户数据。镜像更新保留用户数据。
- 同步与启动日志保存在 `artifacts/emulator/`。`.tmp/` 存放可清理的一次性产物。

Git 仅跟踪此目录的 README。通过 [共用脚本](../scripts/README.md) 同步镜像和启动模拟器；团队维护 `tools/config/emulator.defaults.json`，个人使用 `tools/config/emulator.config.json`。
