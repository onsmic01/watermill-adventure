param(
    [string]$Godot = './tools/Godot_v4.8-stable_win64_console.exe',
    [switch]$Capture, [switch]$Sequence, [switch]$Export
)
$ErrorActionPreference = 'Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    $engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
    $logDir = (New-Item -Type Directory -Force qa/local/town).FullName
    function Invoke-TownEngine([string]$App, [string]$Arguments, [string]$Label, [string]$Marker) {
        $log = Join-Path $logDir "$Label.log"
        $proc = Start-Process -FilePath $App -ArgumentList "--log-file `"$log`" $Arguments" -WindowStyle Hidden -Wait -PassThru
        $report = Get-Content -LiteralPath $log -Raw
        if ($proc.ExitCode -or !$report -or $report -match 'ERROR:|FAIL |TEST false' -or $report -notmatch $Marker) {
            Get-Content -LiteralPath $log -Tail 15
            throw "$Label failed. See $log"
        }
        Write-Output "$Label OK"
        Select-String -Path $log -Pattern 'JIANGNAN_TEST|LIUJIN_READY' | ForEach-Object { $_.Line }
    }

    Invoke-TownEngine $engine '--headless --path game --import' 'town-import' 'Godot Engine'
    $options = '--headless --path game --script ../qa/jiangnan_check.gd'
    if ($Capture -or $Sequence) { $options = '--disable-vsync --path game --script ../qa/jiangnan_check.gd -- --capture' }
    if ($Sequence) { $options += ' --sequence' }
    Invoke-TownEngine $engine "$options" 'town-check' 'JIANGNAN_TEST true'
    if (!$Export) { return }

    # Isolated export with a strict asset list. Do not change the main preset or bundle any characters.
    $base = 'build/Liujin-03'
    if ((Test-Path $base) -or (Test-Path "$base.zip")) { $base += '-' + (Get-Date -Format 'yyyyMMdd-HHmmss') }
    $out = (New-Item -Type Directory -Path $base).FullName
    $stage = (New-Item -Type Directory -Path ('tools/liujin-' + [guid]::NewGuid().ToString('N'))).FullName
    foreach ($sub in 'assets/environment','assets/audio','logic') {
        New-Item -Type Directory -Path "$stage/$sub" -Force | Out-Null
    }
    Copy-Item game/assets/environment/jiangnan_wide.png* "$stage/assets/environment"
    Copy-Item game/assets/audio/brook.res,game/assets/audio/rain.res "$stage/assets/audio"
    Copy-Item game/logic/jiangnan* "$stage/logic"
    Copy-Item game/jiangnan.tscn $stage
    $project = (Get-Content game/project.godot -Raw).Replace('res://village.tscn','res://jiangnan.tscn').Replace('水车村 · 风里的订单','水车村 · 烟雨柳津').Replace('0.8.5','0.3.0')
    $preset = (Get-Content game/export_presets.cfg -Raw).Replace('Watermill-0.8.5/Watermill.exe','Liujin-03/Liujin.exe').Replace('Watermill','Liujin').Replace('0.8.5.0','0.3.0.0').Replace('config/*.json,bezier-easing-LICENSE.txt,jiangnan-LICENSE.txt','')
    Set-Content "$stage/project.godot" $project -Encoding utf8NoBOM
    Set-Content "$stage/export_presets.cfg" $preset -Encoding utf8NoBOM
    $exe = Join-Path $out 'Liujin.exe'
    Invoke-TownEngine $engine "--headless --path `"$stage`" --import" 'local-import' 'Godot Engine'
    Invoke-TownEngine $engine "--headless --path `"$stage`" --export-release Windows `"$exe`"" 'local-export' 'Godot Engine'
    Invoke-TownEngine $exe '--quit-after 90' 'town-exe' 'LIUJIN_READY'
    Copy-Item game/jiangnan-LICENSE.txt $out
    Compress-Archive -LiteralPath $exe,"$out/jiangnan-LICENSE.txt" -DestinationPath "$out.zip"
    Expand-Archive -LiteralPath "$out.zip" -DestinationPath "$stage/unpacked"
    if ((Get-FileHash $exe).Hash -ne (Get-FileHash "$stage/unpacked/Liujin.exe").Hash) { throw 'ZIP verification failed' }
    Write-Output "Verified $exe and $out.zip"
} finally {
    Pop-Location
}
