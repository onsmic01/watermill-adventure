param([string]$Godot = 'godot')
$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot/.."
try {
    $engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
    & ./daylight/start.ps1 -Godot $engine -PrepareOnly
    $dir = New-Item -ItemType Directory -Force qa/local
    $log = Join-Path $dir.FullName 'meadow.log'
    & $engine --headless --path daylight --log-file $log --quit-after 500 -- --review
    $result = Get-Content $log -Raw
    if ($LASTEXITCODE -or $result -match 'ERROR:|SCRIPT ERROR' -or $result -notmatch 'RIDGE_TEST walk up and run down OK' -or $result -notmatch 'MEADOW_TEST .*trail recovered=true') {
        throw "Daylight review failed, see $log"
    }
} finally {
    Pop-Location
}
