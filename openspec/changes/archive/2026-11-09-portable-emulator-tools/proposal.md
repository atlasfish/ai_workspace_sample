## Why

模拟器工具通过统一入口读取外置配置，支持在不同 Windows 工作区分发。大镜像更新使用 rsync 块级差分，减少网络传输量。

## What Changes

- `tools/scripts` 提供启动、增量更新和双击入口。
- JSON 配置定义服务器、编译目录、文件映射、SDK、AVD 和日志目录。
- 更新通过 WSL rsync 和 SSH 读取编译输出，显示传输进度和统计。
- 更新关闭配置指定的模拟器，保留 AVD 用户数据，并对只读镜像使用 Windows 透明压缩。
- 凭据文件在配置中引用，密码通过 SSH askpass 的进程环境提供。

## Capabilities

### New Capabilities
- `emulator-tools`: 可分发的模拟器启动与增量更新工具。

### Modified Capabilities

## Impact

涉及 `tools/scripts`、`tools/emulator` 的运行入口和工具说明。依赖 Windows PowerShell、Android SDK，以及包含 rsync 和 OpenSSH 客户端的 WSL 发行版。
