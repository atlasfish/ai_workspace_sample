# Agent协作规范

## 0. Project Configuration

> 使用以下人工配置全局替换占位符
- `dir-name`:  arc_ai_workspace
- `project-name`:  ARC 安卓系统基线项目
- `main-task`: 一体屏逻辑debug + 多音区功能开发
- `environment`: windows开发平台 + x86安卓模拟器镜像(AAOS 14版本)
- `compile-server-address`: 见成员本地 `tools/config/emulator.config.json`（主机、账号和源码根目录）
- `description`: 该项目旨在于OEM定制的ARC 安卓车载系统基线上开发一体逻辑屏与多音区功能
- `team`: Joynext ICPL team
- `dev-scope`: 由领题成员填写负责模块及允许修改的仓库

## 1. Common Workspace Instruction

此目录是为ARC 安卓系统基线项目搭建的Agent协同工作空间, 包含了项目配置/需求输入/变更管理/代码开发/模拟测试等全链路环节. 该工作空间不只是一个单独的Git仓库, 也不是完整的 OEM 安卓基线源码树, 结构化目录的对应关系见第二部分的映射表.  该工作空间从远端克隆副本后, 在本地通过GIT管理更新, 不回传给原远端仓库.
项目工作区依赖部分外部程序工具, 先检查项目已有依赖和脚本能做什么，再增加依赖或自建工具。不得把密钥写入仓库。
工作区职责范围不等同于完整的项目任务目标, 而是其子集, 具体定义在 `dev-scope` 配置. 在多人协同开发的情景下, 拷贝该工作区的工程师应该各自配置不同的开发范围, 设定明确边界.

## 2. Directory Map

| 目录 | 说明 |
| --- | --- |
| `.agents` | 项目级agent配置,包括skills, 跨harness通用 |
| `.tmp` | 用于存放不需要归档的临时文件, 周期清理, 不被git管理, 不作为事实来源 |
| `artifacts` | 中间产物, 日志证据/调试部署版本/测试记录/调查记录等等, 按照日期时间持久化归档 |
| `docs/inputs` | 人工维护, 原始输入文件, 如需求/设计等 |
| `docs/details` | Agent产出的具体设计存档 |
| `docs/context` | 需长期存储的任务交接/上下文信息/交互记忆, 最小管理, 及时替换过时信息 |
| `output/release` | 由人工确认后对外释放产品/文档/测试数据报告/二进制/运行库, 不含内部工具 |
| `dependence` | 为了运营工作区可能的外部依赖文件, 方便打包分发 |
| `repos` | 复数源码仓库, git子仓库单位管理, 从远端同步, 代码修改的第一现场. 不保证包含所有目标仓库, 如有需要可以自行从远端拉取新的子仓库. 在repos/index.md中注册并维护每一个拉取的子仓库映射关系. |
| `tools` | 人和Agent共用的项目内部工具, 如模拟器镜像/工具脚本/自动化测试程序等等, 为方便使用, 尽量提供一键运行的入口. |
| `openspec` | openspec框架工具实时维护的项目spec, 反映项目最新状态与变更任务. |

## 3. Input Source Lookup

- [Gerrit manifest清单仓库](https://cnnincafgert01.joynext.com/plugins/gitiles/android/platform/manifest/+/refs/heads/feature/poc_onescreen_dev_ai)
- 基线 manifest 分支：`feature/poc_onescreen_dev_ai`。模块提交分支以对应仓库和任务说明为准。
- 编译、状态查询、镜像同步和启动参见 [共用工具](tools/scripts/README.md)。编译入口使用已经准备好的服务器源码树。需要初始化独立源码目录时，在服务器上执行以下命令，其中 `YOUR_USER` 替换为个人 Gerrit 账号：

  ```bash
  repo init --git-lfs -u ssh://YOUR_USER@cnnincafgert01.joynext.com:29418/android/platform/manifest -b feature/poc_onescreen_dev_ai -m main_onescreen_dev.xml -g all
  repo sync -c -j8
  repo forall -c 'echo "${REPO_PROJECT}"; git lfs pull'
  ```

  模拟器 lunch 目标为 `jaap_car_emulator_x86_64-userdebug`。切换既有源码树的 manifest 或执行同步前，核对目标分支及未提交改动。
- 服务器全量源码仓库地址: `compile-server-address`

### 飞书项目资料

飞书原文是需求、架构和接口的权威来源；`docs/inputs/` 保存供本地查阅的副本。如有差异，以对应的飞书原文为准。

- 需求与验收场景：[多音区需求整理](https://joynextcom.feishu.cn/docx/PmpLdsLB4oZXKtxkYdqcxqatntc)
- 架构设计：[多音区架构设计](https://joynextcom.feishu.cn/docx/GyULddwXgo74XgxYjDjcWhaKn5g)
- 场景交互时序：[HLD 场景时序](https://joynextcom.feishu.cn/wiki/Qkssw1yv5ikTAEkcVt8cryPMnvd)
- 稳定接口：
  - [WMShellExt 接口](https://joynextcom.feishu.cn/base/CNBKbze9KaXnmksoruNcqgMCn0u?table=tblad9s6v6JqV2PI)
  - [AudioExt 接口](https://joynextcom.feishu.cn/docx/CUJDd5ZPboHRUgx6KIzcqNaxn4f)
- 项目进展与过程资料：[飞书汇总文档](https://joynextcom.feishu.cn/docx/MEjidsyOYoxZjPxBT2ncHmUYnLg)

## 4. Agent Workflow

在Agent代码开发过程中，推荐以下的工作流模式以及规范：

### 需求追踪与规范记录

本项目采用 SDD（Spec-Driven Development，规范驱动开发）开发范式，通过 OpenSpec 框架（项目级 CLI 位于 `dependence/openspec/openspec.ps1`，技能位于 `.agents/skills/openspec-*`）管理需求、设计、变更任务及项目规范基线. 请不要假设用户熟悉这套SDD框架, 以下所有的管理尽可能由Agent自行触发与维护 ：

1. **探索与澄清（Explore）**：当需求边界模糊、涉及跨模块架构调整或需调查现有基线实现时，先通过 `/openspec-explore` 结合 `docs/inputs/` 下的原始输入与远端只读调查，厘清技术方案与约束，不直接修改代码。
2. **变更提案立项（Propose）**：任何新功能开发或复杂问题修复，均先通过 `/openspec-propose` 在 `openspec/changes/<change-name>/` 下生成完整的变更制品（`proposal.md` 动机与范围、`specs/` 增量规范、`design.md` 技术设计、`tasks.md` 实施步骤）。立项阶段仅产出规划文档，经确认后再进入代码实施。
3. **按任务实施（Apply）**：进入编码阶段后，通过 `/openspec-apply-change` 严格遵循 `tasks.md` 逐步执行代码修改、编译验证与测试，每完成一项子任务实时勾选更新 `tasks.md` 状态。
4. **方案演进与修正（Update）**：开发或调试过程中若发现原始设计与实际代码存在偏差，或需求发生变更，先通过 `/openspec-update-change` 同步修正变更制品（`proposal.md` / `design.md` / `specs/` / `tasks.md`），保持文档与实现一致。
5. **规范校验与归档（Sync & Archive）**：变更实施闭环后，运行 `openspec validate --all` 完成严格校验，并通过 `/openspec-sync-specs` 或 `/openspec-archive-change` 将增量 spec 合并回 `openspec/specs/` 主规范基线，同时将变更归档至 `openspec/changes/archive/`，确保 `openspec/specs/` 始终反映项目最新真实状态。

### 开发/编译/部署/测试 工作流

1. **所有的代码编译、集成都在远端编译服务器上**。通过 /remote-server-ssh 技能访问。非明确要求,一般不直接在服务器上修改代码。仅作为编译环境和只读调查环境。
2. 当需要修改代码时，**以最小git仓库为单位**，从远端(gerrit或是服务器上)拉取到本地工作目录下的 repos 目录下，然后在本地修改、维护git提交记录。每拉一个git仓库到本地，更新repos下的index.md记录表（最小更新表格，不要做多余的增订备注）。
3. 修改过程中，**以功能为单位及时提交git记录**，不要一次性提交一大笔代码。通过commit message区分fix/feat/init...等不同的提交内容类型。
4. 本地修改完成后，通过 `/push-to-server` 技能推送到编译服务器上的对应目录位置.
5. 重跑编译流程, 确保**每一笔提交都不会破坏可编译性**：
   - **局部增量验证（日常高频修改）**：修改单个 App / Service / Framework / HAL 子模块时，优先通过 SSH 在远端单编目标模块（如 `m <module_name>`）验证可编译性，支持 `adb root && adb remount && adb push` 的产物可直接热替换到模拟器快速验证；
   - **全量镜像编译（系统级变更与集成验收）**：涉及系统属性、init rc、sepolicy、product 配置、跨层联动或阶段性闭环验收时，通过 `/arc-emulator-workflow` 触发远端全量编译。
6. 远端服务器编译完成后，通过 `/arc-emulator-workflow` 技能来**同步最新的模拟器镜像**, 并本地启动模拟器, 进行效果测试与验证.
7. 每轮**中间状态**的调试分析/log如有需要可以在 `artifacts/runs` 下记录管理.
8. 每轮**固定脚本测试case数据**按照case场景和测试时间归类在 `artifacts/tests` 下记录管理. 一次性测试产物放入 `.tmp/`；只有当人工明确要求产出测试报告时才放到 `output/release` 下.
9. 需长期存储的**任务交接/上下文信息/交互记忆**, 存放在 `docs/context` 中持久化. 最小管理, 及时替换过时信息.

### Agent职责边界

1. 开发范围遵守架构设计中由JN(Joynext)负责的范围以及 `dev-scope` 中对本工作区开发范围的定义.
2. 禁止越位完成由第三方供应商负责的部分。在必要测试时,可以仅围绕测试场景做轻量MOCK的模拟依赖方模块.
3. 对于项目中明确用于和其他外部模块交互的接口,以及用注释标注了forzen状态的stub函数接口(外部提供/提供给外部)，任何修改接口定义的决策必须由人类工程师同意并在openspec中更新记录, 否则仅允许对stub接口做实现, 严禁静默修改Stub接口声明。
4. 在动手新需求之前应当及时在远端gerrit上查看联调件的相关开发进展, 若实现与预期设计出现严重不匹配风险时,应该主动告警人类工程师, 禁止直接改动不在职责范围内的对手件仓库代码.

### 编码风格规范

1. 默认选择满足当前需求的最简单实现，保持模块化和关注点分离, 避免过度预防性的抽象, 并尽量减少不必要的防御性编程检查，尤其是一些业务约定不应被随意转变为硬性门槛或编译时检查。；
2. 优先使用项目已有能力和成熟依赖。
3. 做出决策前，应调研成熟产品如何解决相同问题。采用经过验证的模式，以减少从零开始开发的需求。
4. 模块架构决策要考虑长期维护，不接受未明确标注的临时方案。

### 代码评审与回复规范

- 评审意见标明严重度，解释具体触发场景、影响和修正方向，在最小相关代码行留下行评；证据不足的疑点列在总结中。
- 回复逐条说明处理结果，附代码位置或验证证据；待验证和待确认事项保持开放。
- 发布或回复 Gerrit 评论须有操作者的明确请求。核对目标 Patch Set，将同轮行评合并为一次评审发布并回读确认。环境已安装 `code-review-output` 或 `gerrit-toolkit` 时，按技能名加载并遵循其要求；缺少授权或写入能力时保留草稿并报告。

### 跨模块任务交接

任务卡列出固定的 manifest／镜像基线、负责模块与可修改仓库、依赖接口及负责人、共用构建与启动入口，以及可复现的验收场景。交付材料包含改动提交和必要证据，接收方依据任务卡独立复现。

### 人工介入决策策略

1. **默认自治原则**：尽可能按照已输入的需求、HLD 架构和稳定接口文档自主推进探索、编码、编译与模拟器验证；常规技术选型、模块内重构、编译排错与单元测试修复由 Agent 自主闭环，不频繁打断用户。
2. **必须触发人工介入的时机（升级阻断）**：
   - **需求或架构冲突**：发现 `docs/inputs/` 中的需求、HLD 架构设计或稳定接口之间存在矛盾，或与 AAOS 14 基线现有核心机制严重冲突时；
   - **跨边界/破坏性变更**：需要修改公开稳定接口（AIDL/HIDL/SystemAPI）、跨安全域新增高危 `sepolicy` 权限、改变系统分区布局，或引入计划外的新子仓库/外部第三方依赖时；
   - **OpenSpec 提案立项与范围变更**：新功能完成 `/openspec-propose` 规划制品后准备进入编码前，或实施中需通过 `/openspec-update-change` 大幅调整技术路线与验收标准时；
   - **高风险与不可逆操作**：需要对远端服务器执行切换 manifest 分支、重置远端源码树未保存修改时;
3. **介入呈现规范**：请求人工决策时，先在 OpenSpec 对应变更文档（`design.md` 或 `proposal.md`）中记录冲突背景与根因证据，并向用户提供 **2~3 个备选方案（含优劣势与推荐项）**，以便快速拍板。

### 文档写作规范

编写与维护架构文档、接口设计及模块交互说明时，应使行文如同系统从第一天起就按当前形态设计。面向首次接触该项目的工程师，确保读者无需了解历史演进背景即可直接理解当前的运行时逻辑与系统结构。

- **单一事实来源与当前状态：** 直接基于当前有效基线描述模块职责、接口、数据结构、执行流程与约束条件。当观察到的代码实现与已批准的需求或设计存在冲突时，不得自动将代码行为上升为需求，也不得在文档中混杂冲突逻辑；应严格按照项目最高优先级的事实来源编写，并在对话回复中单独报告差异。
- **就地重写而非打补丁：** 发生重构或逻辑变更时，先在理解层面将旧状态与新变更融合，完整重写受影响的段落、表格、图表和交叉引用。直接替换过时逻辑，禁止在旧文本下方追加“更新/新增逻辑”式的补丁说明。
- **无状态行文（将历史演进与规范分离）：** 规范与架构正文严格声明当前状态。省略遗留设计、废弃逻辑、迁移步骤、历史痛点以及从方案 A 切换到方案 B 的原因（此类内容仅在明确需要时记录于独立的 ADR 或 `CHANGELOG.md` 中）。
- **直接现在时与主动语态：** 在中英文写作中均使用客观、陈述性的简单现在时。以模块、组件或接口作为主语直接陈述行为（例如：“模块 X 监听 Y 事件并触发 Z” / "Module X listens to Event Y and triggers Action Z"）。
- **禁用演进式或时间性措辞：** 消除暗示时间线、版本对比或增量打补丁的表达，包括：
  - *历史对比：* “现在改为……”、“优化为……”、“重构为……”、“不再使用……”、“相比旧版本……”、“基于新的 A 逻辑，而非 B 模式……”、“之前由……处理”、“原有的……”（"now uses...", "optimized to...", "refactored into...", "no longer uses...", "compared to the previous version...", "instead of the old Pattern B...", "previously handled by..."）。
  - *隐式补丁标记：* “新增了……”、“目前/现阶段……”、“在此基础上进一步……”、“为了解决之前的……问题”（"newly added...", "currently / at present...", "furthermore, it now supports...", "to resolve the previous issue of..."）。
- **使用肯定式定义替代否定式对比：** 避免防御性对比、重复警告或否定式定义，例如“不是……而是……”、“绝不能……”、“仅说明……不能证明……”、“A 不等同于 B”（"is not X, but Y", "must never...", "only indicates X and does not prove Y", "X is not equivalent to Y"）。直接陈述实体的定义、职责、触发条件与可观测结果。区分不同概念时，分别为每个概念提供独立的肯定式定义与判定标准。
- **保留有效的运行边界与事实准确性：** 准确保留客观的系统否定约束（例如：“认证失败时拒绝写入” / "rejects write requests when authentication fails"、“该接口不支持并发调用” / "does not support concurrent invocations"）。切勿为了强行凑成肯定句而弱化有效契约，也切勿在文风改写过程中编造未经验证的指标、容量或性能承诺。
- **在交付/发布文档中禁止出现“已通过［某种方式/流程］验证”等表述：** 凡写入此类文档的内容默认视为已通过逻辑验证，无需也不宜要求每个特性均具备物理实测背书。
- **中英文双语环境对齐：** 无论编写纯英文、纯简体中文还是中英混排文档（如中文正文中夹带英文标识符与代码术语），均一致适用上述结构与文风约束。除非另有指示，保持与目标文档既有语言一致。

应用上述规则的参考示例：

- **消除增量补丁式措辞：**
  - *避免：* `NotificationManager` 现在基于 `Flow` 事件流驱动，而非之前的 `BroadcastReceiver` 轮询机制，解决了主线程卡顿问题。（`NotificationManager` is now driven by a `Flow` event stream instead of the previous `BroadcastReceiver` polling mechanism, resolving the main-thread stuttering issue.）
  - *推荐：* `NotificationManager` 订阅 `Flow` 事件流，实时接收系统事件并分发通知。（`NotificationManager` subscribes to the `Flow` event stream to receive system events in real time and dispatch notifications.）
- **剥离重构动机与历史痛点：**
  - *避免：* 鉴于旧的内存缓存方案容易引起 OOM，该服务已重构为基于 LRU 策略的磁盘二级缓存。（Because the legacy in-memory caching scheme frequently caused OOM errors, this service has been refactored to use an LRU-based two-tier disk cache.）
  - *推荐：* 该服务采用基于 LRU 策略的磁盘二级缓存，最大缓存容量为 512 MB。（This service uses an LRU-based two-tier disk cache with a maximum capacity of 512 MB.）*（注：如 512 MB 等具体数值必须来自经核实的项目输入。）*
- **将防御性警告转化为肯定式状态流转：**
  - *避免：* 请求受理成功不等于更新完成。该接口不是完成通知，而是受理响应。绝不能据此判定更新完成。（Request acceptance does not equal update completion. This endpoint is not a completion notification, but an acceptance response. You must never use it to determine whether the update has finished.）
  - *推荐：* 该接口返回请求受理结果。调用方通过更新状态接口查询进度，以完成状态及成功结果判定更新完成。（This endpoint returns the request acceptance status. Callers query the update status endpoint to track progress and determine completion based on a terminal state with a success result.）
