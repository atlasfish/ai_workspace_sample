## MODIFIED Requirements

### Requirement: Portable configuration
用户配置 MUST 包含 host、user、auth、buildDirectory 四个基础顶层字段；password 认证支持可选的 password 字段。auth 为 sshkey 或 password，buildDirectory 表示远端 Android 源码根目录。团队参数由 tools/config/emulator.defaults.json 管理，镜像输出目录由源码根目录和 lunch 目标推导，任务状态位于源码目录下的 .arc-emulator-build。三个工具入口读取同一有效配置。

#### Scenario: Distribute a workspace
- **WHEN** 操作者填写四个用户字段
- **THEN** 编译、同步与启动工具使用对应连接信息、推导目录和团队默认参数

#### Scenario: Override selected settings
- **WHEN** 团队维护者调整 tools/config/emulator.defaults.json 中的工具、SDK、AVD 或编译参数
- **THEN** 三个入口使用该团队参数，用户配置保留连接及源码目录字段，并按需填写密码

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

