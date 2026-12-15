param([string]$Godot='./tools/Godot_v4.8-stable_win64_console.exe',[switch]$Capture,[switch]$Export)
$ErrorActionPreference='Stop'
Push-Location "$PSScriptRoot/.."
try {
    New-Item -ItemType Directory -Force qa/local,build/BoneLab | Out-Null
    $g=(Get-Command $Godot -CommandType Application).Source
    function Invoke-LabCheck([string]$name,[string[]]$options,[string]$expected='') {
        $log="qa/local/bone-$name.log"
        & $g --path lab @options *> $log
        $result=Get-Content $log -Raw
        if($LASTEXITCODE -or !$result -or $result -match 'ERROR:|FAIL |TEST false' -or $result -notmatch $expected){
            Get-Content $log -Tail 12
            throw "Failed $name"
        }
        Get-Content $log -Tail 3
    }
    Invoke-LabCheck 'import' @('--headless','--import')
    foreach($id in 'smoke','traveler'){
        node tools/ob/node_modules/openbone/bin.js validate "lab/$id.obone"
        if($LASTEXITCODE){ throw "CLI $id" }
    }
    node qa/check-bone.cjs
    if($LASTEXITCODE){ throw 'Region check' }
    Invoke-LabCheck 'smoke' @('--headless','--quit-after','5','--','--smoke') 'SMOKE_TEST true'
    Invoke-LabCheck 'poses' @('--headless','--quit-after','5','--','--test') 'LAB_TEST true'
    if($Capture){
        Invoke-LabCheck 'screen' @('--quit-after','480','--','--capture') 'SNAP_COMPARE'
        node qa/bone_preview.cjs
        if($LASTEXITCODE){ throw 'Preview' }
    }
    if($Export){
        Invoke-LabCheck 'export' @('--headless','--export-release','Windows')
        Copy-Item lab/addons/openbone/LICENSE build/BoneLab/OpenBone-LICENSE.txt
        foreach($case in 'smoke','test'){
            $log=Join-Path $pwd "qa/local/bone-package-$case.log"
            $process=Start-Process -FilePath build/BoneLab/BoneLab.exe -WindowStyle Hidden -Wait -PassThru -ArgumentList "--headless --log-file `"$log`" --quit-after 6 -- --$case"
            $report=Get-Content $log -Raw
            Write-Output $report
            if($process.ExitCode -or $report -match 'ERROR:|FAIL ' -or $report -notmatch '(SMOKE|LAB)_TEST true'){throw 'Windows package'}
        }
    }
} finally {
    Pop-Location
}
