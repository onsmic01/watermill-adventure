param([string]$Base = 'origin/main', [string]$Revision = '')
$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot/../.."
try {
    function Read-GitText {
        param([string[]]$Arguments)
        $lines = & git @Arguments
        if ($LASTEXITCODE) { throw "Git failed: $Arguments" }
        return ($lines -join "`n")
    }
    $head = if ($Revision) { $Revision } else { 'HEAD' }
    $ancestor = Read-GitText @('merge-base', $Base, $head)
    $path = '01-新画风/docs/HISTORY.md'
    $previous = ''
    if (Read-GitText @('ls-tree','--name-only',$ancestor,'--',$path)) {
        $previous = Read-GitText @('show', "${ancestor}:$path")
    }
    elseif (Read-GitText @('ls-tree','--name-only',$ancestor,'--','docs/HISTORY.md')) {
        $oldHistory = Read-GitText @('show', "${ancestor}:docs/HISTORY.md")
        $archive = Read-GitText @('show', "${Revision}:02-像素版归档/docs/HISTORY.md")
        if ($oldHistory -cne $archive) { throw 'Archive the previous history unchanged.' }
    }
    # An empty revision means the staged snapshot, including new files.
    $current = Read-GitText @('show', "${Revision}:$path")
    if (!$current.StartsWith($previous, [StringComparison]::Ordinal)) {
        throw 'Keep all existing history. Append corrections instead of editing past entries.'
    }
    $extra = $current.Substring($previous.Length)
    $items = [regex]::Split($extra,'(?m)^## (?=\d{4}-\d{2}-\d{2} · )')
    if ($items.Count -lt 2) { throw 'Append a dated entry in 01-新画风/docs/HISTORY.md. See 01-新画风/docs/WORKFLOW.md.' }
    foreach ($item in $items[1..($items.Count-1)]) {
        if ($item -notmatch '^\d{4}-\d{2}-\d{2} · .+ · .+') { throw 'Missing version or task title.' }
        foreach ($label in '分支与基线','本次变更','验证','未完成与风险','下一步') {
            if ($item -notmatch "(?m)^- ${label}：[ \t]*\S") { throw "Missing handoff field: $label" }
        }
    }
    Write-Output "Handoff check passed. New entries: $($items.Count-1)"
} finally {
    Pop-Location
}
