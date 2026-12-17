param([Parameter(Mandatory=$true)][string]$Folder,[string]$OutputName='动作预览.gif',[int]$Delay=5)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationCore
$dir=(Resolve-Path -LiteralPath $Folder).Path
$encoder=[Windows.Media.Imaging.GifBitmapEncoder]::new()
$reader=[IO.BinaryReader]::new([IO.File]::OpenRead((Join-Path $dir 'motion.bin')))
try {
 while ($reader.BaseStream.Position -lt $reader.BaseStream.Length){
  $size=$reader.ReadUInt32()
  if ($size -gt 3000000 -or $size -eq 0){throw "Invalid frame length"}
  $png=$reader.ReadBytes($size)
  $ms=[IO.MemoryStream]::new($png)
  $f=[Windows.Media.Imaging.BitmapFrame]::Create($ms,[Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,[Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
  $ms.Dispose()
  $metadata=[Windows.Media.Imaging.BitmapMetadata]::new('gif')
  $metadata.SetQuery('/grctlext/Delay',[UInt16]$Delay)
  $metadata.SetQuery('/grctlext/Disposal',[Byte]1)
  $frame=[Windows.Media.Imaging.BitmapFrame]::Create($f,$null,$metadata,$null)
  $encoder.Frames.Add($frame)
 }
}finally{$reader.Dispose()}
$dest=[IO.MemoryStream]::new()
$encoder.Save($dest)
$raw=$dest.ToArray()
$dest.Dispose()
$offset=13
if($raw[10] -band 128){$offset += 3 * (2 -shl ($raw[10] -band 7))}
# WIC can ignore frame delays when converting RGBA to an indexed palette.
# Visit headers only, skipping each color table and the compressed sub-blocks.
$cursor=$offset
$timed=0
while($cursor -lt $raw.Length -and $raw[$cursor] -ne 0x3b){
 if($raw[$cursor] -eq 0x21){
  if($raw[$cursor+1] -eq 0xf9){
   $raw[$cursor+4]=[byte]($Delay -band 255)
   $raw[$cursor+5]=[byte]($Delay -shr 8)
   $timed++
  }
  $cursor+=2
 }elseif($raw[$cursor] -eq 0x2c){
  $packed=$raw[$cursor+9]
  $cursor+=10
  if($packed -band 128){$cursor+=3*(2 -shl ($packed -band 7))}
  $cursor++
 }else{throw "Invalid GIF block $cursor"}
 while($raw[$cursor]){$cursor+=1+$raw[$cursor]}
 $cursor++
}
if($timed -ne $encoder.Frames.Count){throw "Invalid animation timing"}
$loop=[byte[]](0x21,0xff,0x0b)+[Text.Encoding]::ASCII.GetBytes("NETSCAPE2.0")+[byte[]](3,1,0,0,0)
$output=Join-Path $dir $OutputName
$gif=[IO.File]::Open($output,[IO.FileMode]::CreateNew)
try {
 $gif.Write($raw,0,$offset)
 $gif.Write($loop,0,$loop.Length)
 $gif.Write($raw,$offset,$raw.Length-$offset)
}finally{$gif.Dispose()}
$fs=[IO.File]::OpenRead($output)
try {
 $decoder=[Windows.Media.Imaging.GifBitmapDecoder]::new($fs,[Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,[Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
 $frames=$decoder.Frames
 if($frames.Count -ne $encoder.Frames.Count){throw "Frame count mismatch"}
 $timing=$frames[0].Metadata.GetQuery("/grctlext/Delay")
 if($timing -ne $Delay){throw "Timing mismatch"}
 "Frames $($frames.Count), $($frames[0].PixelWidth)x$($frames[0].PixelHeight), delay $timing, $($fs.Length) bytes"
}finally{$fs.Dispose()}
