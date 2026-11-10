# emulator-tools Specification

## Purpose
模拟器工具在 Windows 工作区中提供配置驱动的远端编译、rsync 块级同步与本地启动入口，管理镜像路径、AVD 注册、SSH 认证和运行日志，支持脚本及配置示例的独立分发。

## Requirements

### Requirement: Portable configuration
用户配置 MUST 包含 host、user、auth、buildDirectory 四个基础顶层字段；password 认证支持可选的 password 字段。auth 为 sshkey 或 password，buildDirectory 表示远端 Android 源码根目录。团队参数由 tools/config/emulator.defaults.json 管理，镜像输出目录由源码根目录和 lunch 目标推导，任务状态位于源码目录下的 .arc-emulator-build。三个工具入口读取同一有效配置。

#### Scenario: Distribute a workspace
- **WHEN** 操作者填写四个用户字段
- **THEN** 编译、同步与启动工具使用对应连接信息、推导目录和团队默认参数

#### Scenario: Override selected settings
- **WHEN** 团队维护者调整 tools/config/emulator.defaults.json 中的工具、SDK、AVD 或编译参数
- **THEN** 三个入口使用该团队参数，用户配置保留连接及源码目录字段，并按需填写密码

### Requirement: Block delta synchronization
更新工具 MUST 使用 rsync 校验文件内容并传输差异块，包括大小和修改时间相同的内容变更。同步目标为镜像目录，AVD 用户数据独立保留。

#### Scenario: Change part of an image
- **WHEN** 服务器镜像发生局部内容变更
- **THEN** 更新工具将变化同步到本地，显示进度及 rsync 的 literal/matched 数据统计

#### Scenario: Repeat an unchanged update
- **WHEN** 服务器与本地镜像内容一致
- **THEN** rsync 跳过文件数据传输

### Requirement: Launch and update lifecycle
启动入口 MUST 位于 tools/scripts。更新工具关闭配置指定的运行中 AVD，完成同步后写入镜像元数据和 AVD 路径，并保存运行日志。

#### Scenario: Update an existing AVD
- **WHEN** 操作者更新已配置的模拟器
- **THEN** 镜像文件完成同步，AVD 的用户数据保持独立，启动入口读取同一配置

### Requirement: External authentication
工具 MUST 支持 sshkey 与 password 认证。sshkey 使用包内 Windows OpenSSH 读取系统用户 SSH 配置、默认密钥与 .ssh 中的公私钥配对文件，通过服务器认证预检判断密钥是否匹配。password 按非空用户 password 字段、ARC_EMULATOR_SSH_PASSWORD 环境变量、安全交互输入的顺序获取密码。用户 password 为可选字段，sshkey 模式忽略该字段。日志与命令行参数保持凭据保密，任务结束后认证助手环境恢复原值。

#### Scenario: Match a system SSH key
- **WHEN** 用户选择 sshkey 并存在服务器认可的系统 SSH 密钥
- **THEN** 工具预检认证成功，并使用相同 SSH 配置执行远端命令与 rsync

#### Scenario: Reject an unmatched key
- **WHEN** 用户选择 sshkey 且系统密钥无法通过服务器认证
- **THEN** 工具报告认证失败，在传输文件或停止模拟器前结束操作

#### Scenario: Password authentication
- **WHEN** 用户选择 password
- **THEN** 工具优先读取用户 password 字段，未填写或为空时读取 ARC_EMULATOR_SSH_PASSWORD，仍为空时安全提示输入，并在结束后恢复认证环境

### Requirement: Windows synchronization runtime
更新工具 MUST 在 Windows 进程中运行 rsync 和 SSH。`dependence` 保存所需运行库、许可证及依赖来源信息，内部工具包携带这些依赖。

#### Scenario: Run the internal tool package
- **WHEN** 团队成员解压工具包并配置服务器与 SDK
- **THEN** 更新入口使用包内 Windows 运行时完成带进度显示的块级同步

### Requirement: Remote build entry
`tools/scripts/build-emulator` MUST 提供后台启动编译、查询状态和读取日志的接口。编译使用配置中的服务器工作树、lunch 目标与并行度，状态包含执行阶段及完成退出码。

#### Scenario: Start and inspect a remote build
- **WHEN** 操作者请求启动远端编译
- **THEN** 后台任务在 SSH 连接结束后继续执行，状态入口报告运行状态，并在完成时提供退出码

### Requirement: Shared workspace skill
工作区 MUST 在 `.agents/skills/arc-emulator-workflow` 提供 skill，指导 AI 使用 tools/scripts 的共用入口执行编译、同步与启动，参数从 tools/config 获取。

#### Scenario: Complete the build and emulator workflow
- **WHEN** 用户要求 AI 完成编译、同步并启动模拟器
- **THEN** AI 通过共享脚本启动编译并查询完成结果，在成功后调用同步入口和启动入口
