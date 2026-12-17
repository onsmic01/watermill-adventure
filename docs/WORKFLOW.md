# 开发与回退流程

## 开工

1. 读取根目录 AGENTS.md、README.md、[第一阶段规划](PHASE1.md)、[任务拆分](PHASE1_TASKS.md)、[游戏目标与进度](GAME.md) 和 [接力日志](HISTORY.md) 末尾。核对用户最新要求与实际代码。先运行 `git status -sb`，不要清理未提交工作。
2. 每个独立任务都从最新远端主线分支开始。示例中的名字换成具体任务名。工作区有未提交改动时可使用另一个 worktree 隔离。

```sh
git fetch origin --tags
git switch -c feat/equipment-overview origin/main
```

使用 feat/、fix/、docs/ 或 chore/ 前缀。不要直接在 main 开发、推送或改写远端历史。

### 新克隆的本地检查

当前开发机已设置仓库级钩子。新克隆不会自动继承 Git 配置。检查 `git config --get core.hooksPath` 以及已有的 pre-push 钩子，确认无冲突、已审阅脚本且有 PowerShell 7 后，在此仓库运行 `git config --local core.hooksPath .githooks`。已有团队钩子时将检查并入原钩子，避免覆盖。钩子拒绝直接推送 main，并对任务分支的待推送提交运行日志检查。GitHub 网页、连接器和其他未安装钩子的客户端无法依赖这层保护。合并前仍须验证游戏回归。

## 每次修改后

同一次任务的实现、修复、文档和回退都要留痕。每次完成一次修改就按以下结构在 docs/HISTORY.md 末尾追加一条，用实际信息替换示例。未通过的测试与未完成工作照实填写。后续修复另加一条。不要将唯一记录留在聊天、本地版本记录.md 或 PR 评论中。

```md
## YYYY-MM-DD · 版本或未发布 · 本次任务

- 分支与基线：分支名、起点提交或标签，可附 PR
- 本次变更：用户目标、实际改动、关键文件、使用方法及存档影响
- 验证：实际运行的测试、结果、实机验收与未验证项
- 未完成与风险：缺口、已知问题、临时参数和待确认决定
- 下一步：可执行的任务及验收条件
```

实现、需求或优先级变化时，同步更新 GAME.md 对应行。操作或安装变化同步更新 README。入口、模块或开发流程变化更新 AGENTS.md。本次提交号由 Git 历史提供，避免在提交内引用尚未生成的自身哈希。并行分支合并时保留双方的日志条目。

## 测试与合并

在仓库根目录使用 PowerShell 7。Godot 参数改为本机 4.8 标准版控制台程序路径。检查日志使用暂存区，测试前确认工作区内容与拟提交内容一致。

```powershell
git add -p
git add docs/HISTORY.md
# 新文件逐个 git add，核对没有遗漏
git diff --cached --stat
git diff --cached --check
pwsh -File qa/check-handoff.ps1
pwsh -File qa/check.ps1 -WithGut -Godot ./tools/Godot_v4.8-stable_win64_console.exe
```

- 记录检查比较任务分支与 origin/main 的共同祖先。它检查有无追加与字段完整性，不能证明内容真实。远端分支引用必须已获取。准备合并前重新获取主线，若已变化先在任务分支整合并复测。
- 完整回归须退出成功、日志没有错误和 FAIL，且 WATERMILL_TEST true。另检查与本次改动相关的测试实际运行。动作、交互或场景变化需要带画面的验证。新存档字段验证旧档、新档和往返读档。不要使用玩家真实存档做测试。
- 将代码与记录一起提交并推送任务分支，开面向 main 的 PR。没有 GitHub 权限时交付分支或补丁，说明尚未合并。PR 填写测试结果、限制、回退点和必要截图。任何失败或缺失的必需检查都应阻止合并。后续改动要重新测试。
- 合并者核对 PR 最新提交、日志和测试证据，通过后再合并。建议保留合并提交。当前私有仓库不具备服务端强制保护，不能假设 GitHub 会自动拦截直接推送或未测试的合并。

## 发布和回退

- 不为每次文档修订增加游戏版本。正式发布时同步 game/project.godot、game/export_presets.cfg、README 与进度表。实测通过后，在已合并的确切提交上创建带说明的版本标签，例如 `git tag -a v0.9.0 <已验证提交> -m "版本说明"`，然后 `git push origin v0.9.0`。示例不是当前版本。不得移动旧标签。
- 试玩包、源码快照、测试记录按版本分目录保留。标签保存受 Git 跟踪的源码，不包含引擎、玩家存档和 EXE。旧存档可能与旧版程序不兼容，切换前备份存档，使用隔离测试目录。
- **只查看旧版**　执行 `git fetch origin --tags` 和 `git worktree add --detach ../watermill-v080 v0.8.0`，在新目录导入工程。当前分支和未提交改动保持原状。
- **正式撤销**　从最新 origin/main 建 fix/revert-任务 分支。确认目标提交和父提交。用 `git revert --no-commit <普通提交>`，合并提交在确认第一父是主线后用 `git revert --no-commit -m 1 <合并提交>`。恢复被撤销操作删去的历史日志，追加回退原因、存档影响与测试结果，更新进度表。按正常 PR 流程复测合并。不要强推或重置共享主线。

## 给另一位 AI 的开场指令

> 请接手 onsmic01/watermill-adventure。先读 AGENTS.md、README.md、docs/PHASE1.md、docs/PHASE1_TASKS.md、docs/GAME.md、docs/HISTORY.md 末尾和 docs/WORKFLOW.md，核对当前分支与代码。区分已实现、待开发与待确认事项。未经负责人确认不取消核心玩法或改变游戏定位。每个任务从最新 origin/main 单独开分支，每次修改后追加接力日志，更新受影响的进度和说明。测试通过再提 PR，合并前检查最新提交。不覆盖旧版本。用中文说明测试证据、未验证项和下一步。
