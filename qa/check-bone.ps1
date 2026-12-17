param([string]$Godot='./tools/Godot_v4.8-stable_win64_console.exe',[switch]$Capture,[switch]$Export)
$ErrorActionPreference='Stop'
Push-Location "$PSScriptRoot/.."
try {
    New-Item -ItemType Directory -Force qa/local,build/BoneLab-R18 | Out-Null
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
        Invoke-LabCheck 'frames' @('--disable-vsync','--script','../qa/bone_frames.gd','--quit-after','7000') 'FRAME_TEST true'
        Invoke-LabCheck 'playback' @('--max-fps','24','--script','../qa/bone_playback.gd','--quit-after','1000') 'PLAYBACK_TEST true'
        node qa/bone_preview.cjs
        if($LASTEXITCODE){ throw 'Preview' }
        node qa/bone_gallery.cjs
        if($LASTEXITCODE){ throw 'Gallery' }
        node qa/bone_paths.cjs
        if($LASTEXITCODE){ throw 'Motion diagram' }
    }
    if($Export){
        $package='build/BoneLab-R18'
        if(Test-Path "$package/BoneLab.exe"){
            $old=(Get-FileHash "$package/BoneLab.exe").Hash.Substring(0,12)
            $archive="build/BoneLab-R18-$old"
            if(!(Test-Path $archive)){ Copy-Item -Recurse $package $archive }
        }
        Invoke-LabCheck 'export' @('--headless','--export-release','Windows')
        Copy-Item lab/addons/openbone/LICENSE "$package/OpenBone-LICENSE.txt"
        foreach($case in 'smoke','test'){
            $log=Join-Path $pwd "qa/local/bone-package-$case.log"
            $process=Start-Process -FilePath "$package/BoneLab.exe" -WindowStyle Hidden -Wait -PassThru -ArgumentList "--headless --log-file `"$log`" --quit-after 6 -- --$case"
            $report=Get-Content $log -Raw
            Write-Output $report
            $expected=if($case -eq 'test'){'LAB_TEST true'}else{'SMOKE_TEST true'}
            if($process.ExitCode -or $report -match 'ERROR:|FAIL ' -or $report -notmatch $expected){throw 'Windows package'}
        }
        if($Capture){
            $started=Get-Date
            $dir=New-Item -ItemType Directory -Force build/qa/local
            $log=Join-Path $pwd 'qa/local/bone-package-screen.log'
            $process=Start-Process -FilePath "$package/BoneLab.exe" -WindowStyle Hidden -Wait -PassThru -ArgumentList "--log-file `"$log`" --disable-vsync --quit-after 500 -- --capture"
            $report=Get-Content $log -Raw
            if($process.ExitCode -or $report -match 'ERROR:|FAIL ' -or $report -notmatch 'SNAP_COMPARE'){throw 'Windows capture'}
            foreach($id in 'eight','poses','transparent','motion'){
                $file=Get-Item (Join-Path $dir "$id.png")
                if($file.LastWriteTime -lt $started -or (Get-FileHash $file).Hash -ne (Get-FileHash "qa/local/$id.png").Hash){
                    throw "Missing or different package capture $id"
                }
            }
            Write-Output 'PACKAGE_PIXELS true eight poses transparent motion'
        }
    }
} finally {
    Pop-Location
}
