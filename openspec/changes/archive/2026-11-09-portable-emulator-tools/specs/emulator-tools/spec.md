## ADDED Requirements

### Requirement: Portable configuration
工具 MUST 从外置 JSON 读取服务器、文件映射、WSL、SDK、AVD 与目录配置。相对路径以配置文件所在目录为基准，配置示例包含完整字段。

#### Scenario: Distribute a workspace
- **WHEN** 操作者将 tools 目录复制到另一工作区并调整配置
- **THEN** 启动和更新入口根据配置解析路径，并使用用户目录注册对应 AVD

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
工具 MUST 支持 SSH 密钥与密码认证。密码来源为外置凭据文件、进程环境或安全交互输入，日志与命令行参数不包含密码。

#### Scenario: Password authentication
- **WHEN** 配置使用密码认证
- **THEN** SSH askpass 通过进程环境获得密码，更新结束后 Windows 进程环境恢复原值
