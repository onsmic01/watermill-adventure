# 开发与回退

从仓库根目录确认 git status 和 git remote -v，获取最新 origin/main，按任务建立 feat、fix、docs 或 chore 分支。不要覆盖本地工作。审阅 .githooks 后在无冲突时运行 git config --local core.hooksPath .githooks。

在 01-新画风 下更新 docs/HISTORY.md，沿用现有条目格式，保留旧记录。同步 docs/GAME.md 和操作说明。以下命令在该目录执行，使用 PowerShell 7。

```powershell
pwsh -File qa/check.ps1 -Godot ./tools/Godot_v4.8-stable_win64_console.exe
# 暂存本次改动后
pwsh -File qa/check-handoff.ps1
# 提交后
pwsh -File qa/check-handoff.ps1 -Revision HEAD
```

视觉变更另做图形实测。涉及仓库结构时也在归档目录运行该版本 qa/check.ps1。核对提交后通过 PR 合并。回退使用独立分支和 git revert，追加日志并复测。保留发布标签、历史包和用户存档。
