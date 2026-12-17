param([string]$Godot = 'godot')
$ErrorActionPreference = 'Stop'
$engine = (Get-Command $Godot -CommandType Application | Select-Object -First 1).Source
$cache = New-Item -ItemType Directory -Force "$PSScriptRoot/local"
$zip = Join-Path $cache.FullName 'gut.zip'
if (!(Test-Path -LiteralPath $zip)) {
    Invoke-WebRequest 'https://codeload.github.com/bitwes/Gut/zip/refs/tags/v9.6.1' -OutFile $zip -TimeoutSec 90
}
if ((Get-FileHash $zip).Hash -ne '3901C72603B7573D7772CAD2462F50A0F50BA8748E38F8727599344CE3AADFEF') {
    throw "GUT 9.6.1 SHA256 mismatch. Check $zip"
}
$project = Join-Path $cache.FullName 'progress'
New-Item -Type Directory -Force "$project/logic","$project/config" | Out-Null
tar -xf $zip -C $project --strip-components 1 Gut-9.6.1/addons/gut
if ($LASTEXITCODE) { throw 'Cannot extract GUT' }
Set-Content "$project/project.godot" "config_version=5`n[application]`nconfig/name=`"WatermillProgressQA`""
foreach ($file in 'talents','rules','relics','liujin_path','jiangnan_grid','jiangnan_block','ground','hinterland','hamlets') {
    Copy-Item "$PSScriptRoot/../game/logic/$file.gd" "$project/logic"
}
$town = New-Item -ItemType Directory -Force "$project/assets/environment/liujin"
Copy-Item "$PSScriptRoot/../game/assets/environment/liujin/*" $town.FullName
Copy-Item "$PSScriptRoot/../game/config/stats.json" "$project/config"
Copy-Item "$PSScriptRoot/test_progress.gd" $project
function Invoke-GodotCheck([string]$name, [string[]]$options) {
    $log = Join-Path $cache.FullName "$name.log"
    $process = Start-Process -FilePath $engine -ArgumentList (@("--headless","--path",("`"$project`"")) + $options) -RedirectStandardOutput $log -RedirectStandardError "$log.err" -WindowStyle Hidden -PassThru
    if (!$process.WaitForExit(90000)) { $process.Kill($true); throw "Timeout $name" }
    $process.WaitForExit()
    Get-Content "$log.err" | Add-Content $log
    $report = Get-Content $log -Raw
    if ($process.ExitCode -or !$report -or $report -match 'ERROR:|Parse Error:') {
        Get-Content $log -Tail 35 | Out-Host
        throw "Failed $name, see $log"
    }
    return $report
}
$null = Invoke-GodotCheck 'gut-import' @('--import')
$result = Invoke-GodotCheck 'gut-tests' @('-s','res://addons/gut/gut_cmdln.gd','-gtest=res://test_progress.gd','-gexit','-gdisable_colors')
Write-Output $result
$expected = @(Select-String -Path "$PSScriptRoot/test_progress.gd" -Pattern '^func test_').Count
if (!$expected -or $result -notmatch "(?m)^$expected/$expected passed\." -or $result -notmatch 'All tests passed!') {
    throw "Expected $expected passing tests. Check qa/local/gut-tests.log"
}
