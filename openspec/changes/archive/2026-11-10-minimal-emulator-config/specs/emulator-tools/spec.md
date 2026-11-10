## MODIFIED Requirements

### Requirement: Portable configuration
工具 MUST 从 tools/config/emulator.defaults.json 读取团队默认配置，从外置用户 JSON 覆盖填写的字段。最小用户配置包含 server.user。账号推导默认源码和编译状态目录，源码目录与 lunch 目标推导产品输出目录；显式目录配置优先。相对路径以用户配置所在目录为基准。配置示例展示最小字段，三个入口使用相同的有效配置。

#### Scenario: Distribute a workspace
- **WHEN** 团队成员在 tools/config/emulator.config.json 填写 server.user
- **THEN** 工具采用团队默认服务器、SDK、镜像映射与 AVD 参数，并按账号解析远端目录

#### Scenario: Override selected settings
- **WHEN** 用户只填写自定义源码目录、部分 AVD 参数或认证字段
- **THEN** 填写的字段覆盖默认值，其余字段保留默认值，输出目录随源码目录和目标推导
