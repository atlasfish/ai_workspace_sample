## Why

工作区通过共享脚本管理远端编译、本地镜像同步和启动。配置集中在 `tools/config`，工作区 skill 为 AI 提供相同入口的选择与结果判定规则。

## What Changes

- `tools/config` 保存实际配置和配置示例。
- 共用 SSH 组件为增量更新与远端编译提供认证和传输。
- `build-emulator` 提供后台编译启动、状态查询与日志查看。
- `.agents/skills/arc-emulator-workflow` 指导 AI 调用共享工具。
- 内部工具包携带脚本、配置示例、skill 与 Windows 依赖。

## Capabilities

### New Capabilities

### Modified Capabilities
- `emulator-tools`: 集中配置与人机共用的编译工作流。

## Impact

涉及工具入口、配置目录、工作区 skill、使用说明和内部分发包。
