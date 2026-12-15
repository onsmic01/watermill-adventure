param([Parameter(Mandatory=$true)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version)
$ErrorActionPreference='Stop'
Push-Location (Split-Path -Parent $PSScriptRoot)
try {
 $log=Get-Content -Raw "qa/v$Version/test.log"
 if($log -notmatch "WATERMILL_TEST true" -or $log -notmatch "MOTION_TEST true" -or $log -match "ERROR:|FAIL ") {throw 'Unverified build'}
 if((Get-Content game/project.godot -Raw) -notlike "*config/version=`"$Version`"*"){throw 'Source version mismatch'}
 $zipName="build/Watermill-v$Version-win64.zip"
 $dir="build/Watermill-$Version"
 $source="history/game-$Version.zip"
 $manifest="history/build-$Version.json"
 foreach($target in $zipName,$source,$manifest){
  if(Test-Path -LiteralPath $target){throw "Existing version is protected $target"}
 }
 foreach($hashList in (Get-ChildItem history -File -Filter "*.json")){
  foreach($entry in (Get-Content -Raw -LiteralPath $hashList.FullName | ConvertFrom-Json)){
   if((Get-FileHash -LiteralPath $entry.Path).Hash -ne $entry.Hash){throw "Changed older build $($entry.Path)"}
  }
 }
 $src=Get-ChildItem game -Force | Where-Object { $_.Name -ne ".godot" } | Select-Object -ExpandProperty FullName
 Compress-Archive -LiteralPath $src -DestinationPath $source
 Compress-Archive -LiteralPath $dir -DestinationPath $zipName
 $zip=[IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $zipName).Path)
 try{
  $items=@('Watermill.exe','Godot-LICENSE.txt','试玩说明.txt')
  if(Test-Path -LiteralPath "$dir/config/stats.json"){$items+='config/stats.json'}
  foreach($file in $items){
   $item=$zip.GetEntry("Watermill-$Version/$file")
   $stream=$item.Open()
   try{if([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($stream)) -ne (Get-FileHash -LiteralPath "$dir/$file").Hash){throw "hash"}}finally{$stream.Dispose()}
   "Verified $Version $file"
  }
 }finally{$zip.Dispose()}
 Get-ChildItem -File -LiteralPath $dir,$zipName,$source | Get-FileHash | Select-Object Path,Hash | ConvertTo-Json | Set-Content $manifest
 Get-Item -LiteralPath $zipName,$source | Select-Object Name,Length
} finally { Pop-Location }
