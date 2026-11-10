## Why

团队在 Windows 上直接运行模拟器更新工具。rsync 与运行库随工作区内部工具包提供，依赖目录为 `dependence`。

## What Changes

- 更新入口运行 Windows rsync 与 SSH 组件。
- 外置配置定义依赖目录与 Windows 路径。
- `dependence` 保存二进制、运行库、许可证、来源与校验信息。
- 内部分发包包含工具、配置示例及依赖，保留密码和密钥认证。

## Capabilities

### New Capabilities

### Modified Capabilities
- `emulator-tools`: Windows 运行时与依赖分发。

## Impact

涉及模拟器同步入口、外置配置、依赖目录和内部工具包。块级差分、同步进度、AVD 用户数据及启动入口保持原有接口。
