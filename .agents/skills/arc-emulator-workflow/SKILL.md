---
name: arc-emulator-workflow
description: 在 ARC 工作区触发远端 Android 模拟器编译、查询编译进度、增量同步服务器镜像或启动本地模拟器时使用。通过 tools/scripts 共用入口和 tools/config 外置配置执行。
---

# ARC 模拟器工作流

从工作区根目录运行共享 PowerShell 入口。人使用的 `.cmd` 包装器调用相同的 `.ps1`，AI 直接调用 `.ps1` 获得退出码并避免交互暂停。

先读 [工具说明](../../../tools/scripts/README.md)。用户配置 `tools/config/emulator.config.json` 包含 `host`、`user`、`auth`、`buildDirectory` 四项；`buildDirectory` 是包含 `build/envsetup.sh` 的远端 Android 源码根目录。团队参数位于 [emulator.defaults.json](../../../tools/config/emulator.defaults.json)。共享加载器推导产品输出和任务状态目录；读取有效配置复用 `emulator-common.ps1` 的 `Read-EmulatorConfig`。配置缺失时复制 [示例](../../../tools/config/emulator.config.example.json) 并填写四项。

`auth=sshkey` 使用包内 Windows OpenSSH 的用户配置、默认密钥、`.ssh` 内公私钥配对文件，服务器认证预检确认匹配；失败时根据实际错误报告，密钥安装另按用户请求处理。`auth=password` 优先使用可选的非空 `password` 字段，其次使用 `ARC_EMULATOR_SSH_PASSWORD`，最后安全交互输入。读取配置时保持密码值保密，报告和日志省略该字段。

| 用户意图 | 工作区根目录下的命令 |
| --- | --- |
| 触发远端编译 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/build-emulator.ps1 -Action Start` |
| 查询编译状态 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/build-emulator.ps1 -Action Status` |
| 查看编译日志尾部 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/build-emulator.ps1 -Action Log` |
| 同步本地镜像 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/update-emulator.ps1` |
| 比较镜像差异 | 同步命令增加 `-DryRun` |
| 启动本地模拟器 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/start-emulator.ps1` |
| 无窗口启动测试 | 启动命令增加 `-Headless` |

三个入口均支持 `-ConfigPath <JSON路径>`；默认配置位于 `tools/config/emulator.config.json`。环境配置统一由该目录维护，脚本复用 `dependence` 内的 Windows rsync、SSH 和认证助手。

## 执行与完成条件

按用户要求选择阶段。完整的“编译、同步、启动”请求按下列顺序执行：

1. 查询编译状态。`state=running` 时复用任务；需要编译且没有运行中任务时调用 Start。
2. Start 返回 `state=started` 后，后台任务持续执行。通过 Status 跟进，按需读取 Log；用户偏好长编译每 10 分钟检查一次。查询命令成功退出表示查询完成；`state=succeeded` 且 `exit_code=0` 表示远端编译成功。
3. 编译成功后调用 update，检查脚本退出码和日志。同步显示逐文件进度及差异传输统计，更新指定 AVD 的镜像，保留其用户数据。
4. 按请求调用 start。返回的 AVD、ADB serial、PID 和日志路径用于后续检查。启动进程建立后，需要实际启动测试的请求继续用 Android SDK 的 ADB 检查 `sys.boot_completed=1`、`init.svc.bootanim=stopped` 和 `system_server`，保存本轮结果。单凭 PID 判断进程创建成功。

编译入口对配置指定的既有服务器源码树执行 `source build/envsetup.sh`、`lunch` 和 `m -jN`。仓库同步与 manifest 分支切换根据用户请求另行处理。服务器源码中的修改随该次编译生效。

`state=failed` 时读取 exit_code 和编译日志；`state=interrupted` 时检查实际任务及日志，再决定是否重试。产品源码问题、LFS 缺失和配置问题按实际错误诊断；资源替换、扩展 LFS 排除范围和改变产品模块选择需遵循用户授权范围。同步失败时按工具提示重试，成功后启动。

运行记录位于配置指定的 `local.logDirectory`，远端编译状态和日志位于 `build.stateDirectory`。报告实际执行阶段、退出结果与证据路径。
