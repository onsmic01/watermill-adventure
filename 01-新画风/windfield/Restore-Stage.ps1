param([string]$Stage,[string]$Destination)
$ErrorActionPreference='Stop'
$index=Import-Csv (Join-Path $PSScriptRoot 'stages/index.csv')
if(!$Stage){$index.stage | Sort-Object -Unique;return}
$rows=@($index | Where-Object stage -eq $Stage)
if(!$rows.Count -or !$Destination){throw 'Specify a listed stage and a new destination.'}
$dest=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
if(Test-Path -LiteralPath $dest){throw 'Destination already exists.'}
foreach($row in $rows){
 foreach($path in $row.path,$row.source){
  if($path -match '(^[\\/]|:|(^|[\\/])\.\.([\\/]|$))'){throw "Invalid relative path $path"}
 }
 $source=Join-Path $PSScriptRoot $row.source
 if((Get-FileHash -LiteralPath $source).Hash -ne $row.sha256){throw "Hash mismatch $source"}
 $file=Join-Path $dest $row.path
 [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
 [IO.File]::Copy($source,$file,$false)
}
Write-Output "Restored $Stage ($($rows.Count) files)."
