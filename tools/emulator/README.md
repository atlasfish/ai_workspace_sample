# ARC 模拟器数据

`emulator-image` 保存模拟器启动镜像，`ARC_Feature_20261107.avd` 保存用户数据。`boot-result.json`、截图和诊断日志保存启动测试结果。

启动与更新入口位于 `../scripts`：

- `../scripts/start-emulator.cmd`
- `../scripts/update-emulator.cmd`
- `../config/emulator.config.json`

配置、依赖和分发方式见 `../scripts/README.md`。AVD 索引通过用户目录下的 `.android/avd` 注册。
