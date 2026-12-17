param([string]$Godot = 'godot', [switch]$PrepareOnly)
$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot/.."
try {
    $engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
    & $engine --headless --path daylight --import
    if ($LASTEXITCODE) { throw 'Daylight import failed' }
    if (!$PrepareOnly) { & $engine --path daylight }
} finally {
    Pop-Location
}
