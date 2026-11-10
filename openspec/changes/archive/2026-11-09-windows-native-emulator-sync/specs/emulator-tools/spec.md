## MODIFIED Requirements

### Requirement: Portable configuration
工具 MUST 从外置 JSON 读取服务器、文件映射、Windows 依赖目录、SDK、AVD 与目录配置。相对路径以配置文件所在目录为基准，配置示例包含完整字段。

#### Scenario: Distribute a workspace
- **WHEN** 操作者将 tools 和 dependence 目录复制到另一 Windows 工作区并调整配置
- **THEN** 启动和更新入口根据配置解析路径，并使用用户目录注册对应 AVD

## ADDED Requirements

### Requirement: Windows synchronization runtime
更新工具 MUST 在 Windows 进程中运行 rsync 和 SSH。`dependence` 保存所需运行库、许可证及依赖来源信息，内部工具包携带这些依赖。

#### Scenario: Run the internal tool package
- **WHEN** 团队成员解压工具包并配置服务器与 SDK
- **THEN** 更新入口使用包内 Windows 运行时完成带进度显示的块级同步
