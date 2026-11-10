## Context

工作区在 Windows 上运行 Android SDK Emulator。服务器提供 Android 产品输出目录，Windows 的 WSL 发行版提供 rsync 和 OpenSSH。镜像和 AVD 分别位于 `tools/emulator/emulator-image` 和命名 AVD 目录。

## Goals

- `tools/scripts` 提供启动和更新入口。
- 配置定义服务器、路径、文件名映射和模拟器参数。
- 镜像更新复用本地内容，并展示传输进度。
- AVD 用户数据保存在镜像更新目标之外。

## Decisions

`emulator-common.ps1` 解析路径、维护 AVD 索引并关闭目标实例。启动与更新脚本读取同一 JSON 配置。相对路径以配置目录为基准，Android SDK 路径支持 Windows 环境变量。

rsync 使用 `--checksum --inplace --no-whole-file --protect-args`。内容校验覆盖等长、等修改时间的变更。差分内容写入现有镜像；文件中断后通过再次运行同步完成。成功同步后的只读镜像按配置使用 Windows LZX 透明压缩。

服务器文件逐项映射到本地文件名，覆盖 qemu 镜像命名和 `system/build.prop`。SSH 使用连接复用减少逐文件连接开销。原生 rsync 显示文件重建进度、速度、差异内容和匹配内容统计。

密码认证使用 OpenSSH askpass。Windows 进程读取凭据文件或安全输入，通过 WSLENV 将密码提供给 SSH 子进程；脚本完成后恢复 Windows 进程环境。密钥认证由 WSL OpenSSH 的私钥或 agent 提供。配置示例与本机配置独立，发布包包含示例。

## Runtime flow

更新入口读取配置并创建日志目录，检查 WSL 工具，关闭目标 AVD，逐项同步镜像，生成镜像元数据与 AVD 配置，压缩只读镜像并记录结果。启动入口维护 AVD 路径并启动配置指定的实例。日志位于 `artifacts/emulator` 的时间戳目录。
