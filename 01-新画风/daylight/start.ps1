param([string]$Godot = 'godot', [switch]$PrepareOnly)
$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot/.."
try {
    $engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
    & ./qa/setup-bone.ps1
    Set-Location "$PSScriptRoot/.."
    # Only refresh the generated runtime dependencies. Never edit the lab or main game.
    foreach ($item in 'art','addons/openbone','catalog.json','south.json','traveler.obone','CharacterPaperDoll.gd','CharacterPaperDoll.gd.uid') {
        $source = Join-Path 'lab' $item
        $dest = Join-Path 'daylight' $item
        if (Test-Path $source -PathType Container) {
            New-Item -ItemType Directory -Force $dest | Out-Null
            Copy-Item "$source/*" $dest -Recurse -Force
        } else {
            Copy-Item $source $dest -Force
        }
    }
    & $engine --headless --path daylight --import
    if ($LASTEXITCODE) { throw 'Daylight import failed' }
    if (!$PrepareOnly) { & $engine --path daylight }
} finally {
    Pop-Location
}
