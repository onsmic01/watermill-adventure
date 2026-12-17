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
            if ($item -eq 'addons/openbone') {
                # Windows locks loaded plugins. Leave an identical DLL in place.
                $base = (Resolve-Path $source).Path
                foreach ($file in Get-ChildItem -LiteralPath $base -Recurse -File) {
                    $target = Join-Path $dest ([IO.Path]::GetRelativePath($base, $file.FullName))
                    if ((Test-Path -LiteralPath $target) -and
                        (Get-FileHash -LiteralPath $target).Hash -eq (Get-FileHash -LiteralPath $file.FullName).Hash) {
                        continue
                    }
                    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
                    Copy-Item -LiteralPath $file.FullName -Destination $target -Force
                }
            } else {
                Copy-Item "$source/*" $dest -Recurse -Force
            }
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
