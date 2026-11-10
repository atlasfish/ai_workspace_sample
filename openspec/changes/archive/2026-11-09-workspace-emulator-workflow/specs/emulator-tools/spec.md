## MODIFIED Requirements

### Requirement: Portable configuration
工具 MUST 从 `tools/config` 中的外置 JSON 读取服务器、编译参数、文件映射、Windows 依赖目录、SDK、AVD 与目录配置。相对路径以配置文件所在目录为基准，配置示例包含完整字段。

#### Scenario: Distribute a workspace
- **WHEN** 操作者将 tools 和 dependence 目录复制到另一 Windows 工作区并调整 tools/config 中的配置
- **THEN** 编译、同步与启动入口读取同一配置，并根据配置解析路径

## ADDED Requirements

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
