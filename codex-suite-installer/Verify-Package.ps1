#requires -Version 5.1
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $MyInvocation.MyCommand.Path
$manifestPath=Join-Path $root 'manifest.json'
if(-not(Test-Path -LiteralPath $manifestPath)){throw 'manifest.json is missing. Rebuild or re-extract the complete setup ZIP.'}
$manifest=Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8|ConvertFrom-Json
foreach($file in $manifest.files){
  $relative=$file.path.Replace('/','\')
  if([IO.Path]::IsPathRooted($relative)-or$relative-match'(^|\\)\.\.(\\|$)'){throw "Unsafe manifest path: $($file.path)"}
  $path=Join-Path $root $relative
  if(-not(Test-Path -LiteralPath $path -PathType Leaf)){throw "Missing file: $($file.path)"}
  $item=Get-Item -LiteralPath $path
  if($item.Length-ne[long]$file.size){throw "Size mismatch: $($file.path)"}
  $hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
  if($hash-ne$file.sha256){throw "SHA-256 mismatch: $($file.path)"}
  Write-Output "OK: $($file.path)"
}
Write-Output "PACKAGE_VERIFICATION_OK ($($manifest.files.Count) files)"
