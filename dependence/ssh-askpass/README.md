# Windows SSH askpass

`ssh-askpass.exe` 实现 OpenSSH 的 askpass 接口，将 `ARC_EMULATOR_SSH_PASSWORD` 进程环境变量以 UTF-8 写入 SSH 读取的标准输出管道。程序随内部工具包分发，由同步入口设置 `SSH_ASKPASS` 调用。

本目录包含源码 `Program.cs`、Windows .NET Framework 构建入口 `build.ps1` 和可执行文件。程序使用 Windows 自带的 .NET Framework 4.x。开发者通过 `build.ps1` 生成二进制，使用者直接运行包内组件。
