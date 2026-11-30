# ARC 模拟器工具

## 入口

- 双击 `start-emulator.cmd` 启动模拟器。窗口模式默认开启声音。
- 双击 `update-emulator.cmd` 从服务器更新镜像，查看同步进度和传输统计。
- 双击 `build-emulator.cmd` 触发服务器后台编译。
- 运行 `push-to-server.ps1`（或 `push-to-server.cmd`）将 `repos/` 下的本地子仓库改动通过 rsync 镜像推送到编译服务器。
- 四个入口共享 `tools/config/emulator.config.json`。

目录布局：

```text
tools/
  scripts/                 编译、同步、启动脚本
  config/                  环境配置与分发示例
  emulator/
    emulator-image/        长期复用的启动和演示镜像
    <avd.name>.avd/        模拟器用户数据
artifacts/emulator/        按运行时间保存的日志和同步结果
dependence/cwrsync/         Windows rsync、SSH、DLL 与许可证
dependence/ssh-askpass/     Windows SSH 认证助手及源码
dependence/packages/        官方发行归档
```

## 用户配置

将 `tools/config/emulator.config.example.json` 复制为 `tools/config/emulator.config.json`，填写四个基础字段，使用密码认证时可选填 `password`：

```json
{
  "host": "10.70.9.131",
  "user": "你的服务器账号",
  "auth": "password",
  "password": "你的服务器密码",
  "buildDirectory": "/DATA/Joynext/你的服务器账号/源码仓库目录"
}
```

| 字段 | 含义 |
| --- | --- |
| `host` | 编译服务器主机名或 IP |
| `user` | 服务器账号 |
| `auth` | `sshkey` 或 `password` |
| `buildDirectory` | 服务器 Android 源码根目录，包含 `build/envsetup.sh` |
| `password` | 可选；仅用于 `auth: "password"` |

编译入口在 `buildDirectory` 执行 lunch 和 m；同步读取该目录下 `out/target/product/<产品名>` 的镜像；任务状态位于该目录下的 `.arc-emulator-build`。

`auth: "sshkey"` 使用包内 Windows OpenSSH，自动读取 `%USERPROFILE%/.ssh/config`、默认命名的密钥，并发现 `.ssh` 下与 `.pub` 文件同名配对的私钥。其他位置的密钥通过系统 SSH 配置的 `IdentityFile` 提供。工具以公钥认证执行服务器预检，成功后执行编译控制或 rsync；匹配失败时报告错误。

`auth: "password"` 使用包内 SSH 和认证助手，优先读取用户配置中的非空 `password`，再读取 `ARC_EMULATOR_SSH_PASSWORD` 环境变量，最后在控制台安全提示输入。省略 `password` 或填空字符串时使用后续来源；`sshkey` 模式忽略该字段。

## 团队默认配置

`tools/config/emulator.defaults.json` 统一保存 SSH 端口、lunch 目标、编译并行度、镜像文件映射、SDK/工具路径和 AVD 参数。团队维护此文件，使用者维护四字段用户配置。

默认 SSH 端口为 22，lunch 目标为 `jaap_car_emulator_x86_64-userdebug`，并行度为 16，AVD 使用 4 核、3072 MiB 内存和 `5120×1600` 主显示；镜像位于 `tools/emulator`，SDK 位于 `%LOCALAPPDATA%/Android/Sdk`，日志位于 `artifacts/emulator`。Windows 相对路径以用户配置文件所在目录为基准，支持 `%LOCALAPPDATA%` 和 `%USERPROFILE%`。首次连接将主机密钥写入用户 known_hosts。

## 运行环境与分发

运行环境为 Windows 10/11 x64、Windows PowerShell 5.1 或 PowerShell 7，以及 Android SDK Emulator/Platform Tools。`dependence/cwrsync` 提供 Windows rsync、OpenSSH 和运行库；密钥模式与密码模式共用包内 OpenSSH；`dependence/ssh-askpass` 提供基于 .NET Framework 的认证助手与源码。依赖来源和许可证保存在对应目录。

内部工具包包含 `tools/scripts`、`tools/config` 中的默认配置与最小示例、工作区 skill 以及 `dependence`。团队成员解压后填写四个字段即可使用；镜像通过更新入口获取。个人 `emulator.config.json` 由 `.gitignore` 排除，分发包保留默认值与示例。

只读镜像默认使用 NTFS LZX 透明压缩。团队默认配置中的 `local.compressReadOnlyImages: false` 适用于其他文件系统。

## 更新行为

更新读取编译输出目录，直接映射 `system-qemu.img`、`vendor-qemu.img` 和 `ramdisk-qemu.img` 等文件。运行前完成服务器编译。通过 `-RemoteProductDirectory` 指定独立构建产物所在的服务器绝对路径（包含镜像文件的产品输出目录），并在同步结果中记录该路径。

rsync 使用内容校验与块级差分。文件大小和修改时间相同的内容变更也参与比较。控制台显示文件序号、文件重建百分比、速度和统计：`Literal data` 为差异文件内容，`Matched data` 为复用的本地内容，`Total bytes sent/received` 包含校验和协议数据。

更新关闭配置指定的运行中 AVD。镜像写入 `emulator-image`；AVD 用户数据保存在独立的 `.avd` 目录。同步成功后写入镜像元数据、注册 AVD，并按配置压缩只读镜像。rsync 在单个文件同步完成后替换目标文件，`.rsync-partial/` 保存未完成的差分传输数据。同步时预留最大单个更新文件的临时写入空间；断线后以同一来源重跑，整批同步退出成功后再启动模拟器。

## 命令行

```powershell
.\build-emulator.ps1 -Action Start
.\build-emulator.ps1 -Action Status
.\build-emulator.ps1 -Action Log
.\start-emulator.ps1
.\start-emulator.ps1 -NoAudio
.\start-emulator.ps1 -Headless
.\update-emulator.ps1
.\update-emulator.ps1 -DryRun
.\update-emulator.ps1 -ConfigPath ..\config\team-member.json
.\update-emulator.ps1 -RemoteProductDirectory /path/to/out/target/product/jaap_car_emulator_x86_64
```

`-DryRun` 比较文件并显示计划，不停止运行中的模拟器或写入镜像。每次运行的日志和同步结果保存在 `local.logDirectory` 下的时间戳目录中。

## 源码推送权限

`push-to-server.ps1` 按内容同步工作树，保留服务器上已有文件和目录的权限，包括内容发生变化的文件。新建常规文件的读写权限由发送端权限与接收端默认 ACL 或 umask 共同决定，执行位关闭。新增可执行脚本或需要调整已有执行位时，在服务器上单独设置权限。

## 远端编译

`build-emulator.ps1 -Action Start` 使用共享 SSH 连接上传远端执行器，在 `build.sourceDirectory` 中加载 `build/envsetup.sh`，执行 `lunch build.target` 和 `m -jN`。服务器后台进程在连接断开后继续执行，运行中重复调用 Start 返回任务状态。源码目录承载操作者准备好的分支及修改。

`-Action Status` 返回 `state=idle/running/succeeded/failed/interrupted`、完成后的 `exit_code` 以及日志路径。`-Action Log` 显示最近 60 行编译日志。Start 表示任务受理，Status 的 `state=succeeded` 与 `exit_code=0` 表示编译成功；随后运行更新入口获取镜像。控制端命令退出码表示 SSH 操作结果，实际编译退出码由 Status 报告。

远端 `build.stateDirectory` 保存 `remote-build.sh`、`build.pid`、`build.exit` 和 `build.log`，每次编译使用同一组状态文件。`remote-build.sh` 在服务器 Linux 上运行；本机入口使用 Windows PowerShell 和 Windows rsync/SSH。

## 人与 AI 共用入口

`.agents/skills/arc-emulator-workflow/SKILL.md` 与 `.agents/skills/push-to-server/SKILL.md` 指导 AI 读取配置并调用这些脚本。配置、认证、传输和启动逻辑由工具目录统一维护。
