## Context

团队工具在 Windows x64 上运行。`dependence/cwrsync` 保存 Windows rsync、OpenSSH 及发行包运行库。服务器通过 SSH 提供 Linux rsync 与 Android 编译输出。

## Decisions

更新入口直接运行配置指定的 `bin/rsync.exe`。本地文件与 SSH 参数中的 Windows 路径按 cwRsync 的 `/cygdrive/<drive>/...` 约定转换；UNC 路径使用正斜杠形式。`--checksum --inplace --no-whole-file --protect-args` 提供内容比较和差异块写入，原生输出展示进度与统计。

SSH 由同一发行包内的 `ssh.exe` 执行。密码认证使用 `dependence/ssh-askpass` 的 Windows 可执行程序，从进程环境输出密码至 SSH 私有管道；该组件随包提供源码与 .NET Framework 构建入口。同步入口恢复其设置的环境变量。密钥和 known_hosts 使用配置定义的 Windows 路径。

外置配置通过 `runtime.directory` 定位依赖。内部工具包包含脚本、配置示例、运行库、许可证及来源记录。本机配置独立维护。现有启动入口、AVD 数据目录和镜像映射保持同一配置接口。
