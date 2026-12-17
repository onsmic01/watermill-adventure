$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
New-Item -ItemType Directory -Force tools/ob,build/BoneLab | Out-Null
$zip = 'tools/ob/plugin.zip'
if (!(Test-Path $zip)) {
    curl.exe -fLsS --retry 3 https://github.com/UXCentury/open-bone/releases/download/v0.4.20/openbone-godot-0.4.20.zip -o $zip
}
if ((Get-FileHash $zip).Hash -ne 'cfed3b0e421f85288cc1d942cf568db68b4f8a2de2970677b1379092a6de545f') {
    throw 'OpenBone SHA256 mismatch'
}
tar -xf $zip -C lab addons/openbone/LICENSE addons/openbone/openbone.gdextension addons/openbone/icons addons/openbone/README.md 'addons/openbone/bin/*.dll'
if ($LASTEXITCODE) { throw 'OpenBone extraction failed' }
