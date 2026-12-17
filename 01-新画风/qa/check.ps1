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
    if ($LASTEXITCODE -or $result -match 'ERROR:|SCRIPT ERROR' -or $result -notmatch 'RIVER_TEST .* OK' -or $result -notmatch 'RIDGE_TEST walk up and run down OK' -or $result -notmatch 'MEADOW_TEST .*trail recovered=true') {
        throw "Daylight review failed, see $log"
    }
    # Exercise key bindings and save/load in a disposable Windows profile.
    $oldData = $env:APPDATA
    $oldQA = $env:VALLEY_QA_DATA
    try {
        $env:APPDATA = (New-Item -ItemType Directory -Force "$dir/keys").FullName
        $env:VALLEY_QA_DATA = $env:APPDATA
        $keyLog = Join-Path $dir.FullName 'keys.log'
        $keyScript = (Resolve-Path qa/valley-keys.gd).Path
        & $engine --headless --path daylight --log-file $keyLog --script $keyScript --quit-after 120
        if ($LASTEXITCODE -or (Get-Content $keyLog -Raw) -notmatch 'VALLEY_KEYS_OK') {
            throw "Valley key checks failed, see $keyLog"
        }
    } finally {
        $env:APPDATA = $oldData
        $env:VALLEY_QA_DATA = $oldQA
    }
} finally {
    Pop-Location
}
