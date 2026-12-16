param([string]$Godot = 'godot', [switch]$WithGut)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    $engine = (Get-Command $Godot -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
    if ($WithGut) { & "$PSScriptRoot/check-progress.ps1" -Godot $engine }
    $outDir = New-Item -ItemType Directory -Force -Path 'qa/local'
    $log = Join-Path $outDir.FullName 'test.log'
    & $engine --headless --path game --import
    if ($LASTEXITCODE) { throw 'Godot import failed' }
    $weaponLog = Join-Path $outDir.FullName 'weapon-test.log'
    & $engine --headless --path game --log-file $weaponLog --quit-after 500 --script ../qa/weapon_check.gd
    $weaponCode = $LASTEXITCODE
    $weaponReport = Get-Content -LiteralPath $weaponLog -Raw
    if ($weaponCode -or $weaponReport -match 'ERROR:|FAIL |TEST false' -or $weaponReport -notmatch 'WEAPON_TEST true') {
        throw "Weapon test failed, see $weaponLog"
    }
    & $engine --headless --path game --log-file $log --quit-after 1800 -- --check-village --check-actions --check-spring --check-battle --check-relics --check-save --check-views --check-land
    $code = $LASTEXITCODE
    $report = Get-Content -LiteralPath $log -Raw
    if ($code -or $report -match 'ERROR:|FAIL |TEST false' -or $report -notmatch 'WATERMILL_TEST true') {
        throw "Test failed, see $log"
    }
    $roadLog = Join-Path $outDir.FullName 'liujin-road.log'
    & $engine --headless --path game --log-file $roadLog --quit-after 1500 --script ../qa/liujin_trip_check.gd
    $roadCode = $LASTEXITCODE
    $report = Get-Content -LiteralPath $roadLog -Raw
    if ($roadCode -or $report -match 'ERROR:|FAIL |TEST false' -or $report -notmatch 'LIUJIN_ROAD_TEST true') {
        throw "Liujin road test failed, see $roadLog"
    }
    Write-Output "Passed: $log"
} finally {
    Pop-Location
}
