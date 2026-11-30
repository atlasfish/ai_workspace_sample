---
name: push-to-server
description: 将本地 repos/ 目录下的子仓库代码改动通过 rsync 镜像同步到远端编译服务器对应源码路径。支持读取 repos/index.md 映射表、检查本地 Git 提交整洁度、删除远端重命名或已删除的残留文件，并保留远端 .git 目录。
---

# 推送本地子仓库到编译服务器（Push to Server）

当本地 `repos/` 下的子仓库完成代码修改并提交 Git 记录后，使用本技能将本地工作树镜像同步到远端编译服务器的 Android 源码树对应位置。

## 核心机制

脚本 `tools/scripts/push-to-server.ps1` 复用 `tools/config/emulator.config.json`（及 `emulator.defaults.json`）中的服务器连接配置与 `dependence/cwrsync` 运行时：

1. **映射解析**：默认读取 `repos/index.md` 中的 Markdown 表格（列顺序：`角色 | 本地路径 | 远端仓库 | 分支/target | 说明`）。
   - `本地路径` 支持相对于工作区根目录（如 `repos/packages/apps/Car`）或相对于 `repos/` 目录的子路径。
   - `远端仓库` 支持相对于服务器源码根目录 `buildDirectory` 的相对路径（如 `packages/apps/Car`）或服务器绝对路径。
2. **Git 提交整洁度检查**：默认要求本地子仓库无未提交修改（遵循 `AGENTS.md` 中“先按功能单位提交 Git 记录再推送”的规范）。若处于快速调试阶段需推送未提交改动，可显式附加 `-AllowDirty`。
3. **镜像级同步（防残留）**：rsync 按内容校验并同步新增、修改、重命名和删除，保留远端 `.git` 元数据。`--no-perms` 保留远端已有文件及目录的权限，`--chmod=Fugo-x` 清除新建常规文件的执行位。新建文件的权限受接收端默认 ACL 或 umask 约束；需要执行位的新文件在服务器上单独设置权限。
4. **审计留痕**：每次推送自动在 `artifacts/runs/<timestamp>-push-to-server/` 下生成 `push.log` 与 `result.json`（含本地 `HEAD` commit SHA 与文件变更统计）。

## 常用命令

从工作区根目录执行：

| 场景 | 命令 |
| --- | --- |
| 预览所有已注册子仓库的同步差异（Dry Run） | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/push-to-server.ps1 -DryRun` |
| 推送 `repos/index.md` 中的所有已注册子仓库 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/push-to-server.ps1` |
| 按名称/路径/角色推送单个子仓库 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/push-to-server.ps1 -Repo <仓库名或路径>` |
| 显式指定本地与远端路径推送 | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/scripts/push-to-server.ps1 -LocalPath repos/foo -RemotePath packages/services/Car` |
| 临时推送含未提交改动的本地工作区 | 在命令后追加 `-AllowDirty` |

## 标准工作流衔接

1. **确认映射**：确保目标仓库已在 `repos/index.md` 的表格中登记。
2. **本地提交**：在 `repos/<target>` 下检查 `git status` 并按 `feat:` / `fix:` 等规范完成本地 commit。
3. **预览与推送**：先带 `-DryRun` 核对将要覆盖或删除的远端文件（尤其是首次推送或涉及文件删除时），确认无误后正式执行 `push-to-server.ps1`。
4. **触发编译验证**：
   - 局部模块改动：通过 `/remote-server-ssh` 在远端单编对应模块（`m <module>`）；
   - 系统级或镜像级改动：通过 `/arc-emulator-workflow` 触发全量编译、镜像增量同步与模拟器验证。
