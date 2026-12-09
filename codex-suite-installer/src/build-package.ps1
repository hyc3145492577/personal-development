#requires -Version 5.1
param([string]$OutputPath='')
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
if(-not$OutputPath){$OutputPath=Join-Path $root 'release\Codex-Suite-Installer-Setup.zip'}
if(-not(Test-Path -LiteralPath (Join-Path $root 'CodexSuiteInstaller.exe'))){& (Join-Path $PSScriptRoot 'build-launcher.ps1');if($LASTEXITCODE-ne0){throw 'Launcher build failed.'}}
$failed=$false
Get-ChildItem $root -Recurse -Filter '*.ps1'|Where-Object{$_.FullName-notmatch'\\tests\\fixtures\\'}|ForEach-Object{$tokens=$null;$errors=$null;[Management.Automation.Language.Parser]::ParseFile($_.FullName,[ref]$tokens,[ref]$errors)|Out-Null;if($errors.Count){$failed=$true;$errors|ForEach-Object{Write-Error "$($_.Extent.File): $($_.Message)"}}}
if($failed){throw 'PowerShell syntax validation failed.'}
$files=@()
$rootFiles=@('Install.ps1','Core.ps1','Verify-Package.ps1','CodexSuiteInstaller.exe','START_INSTALL.cmd','VERIFY_PACKAGE.cmd','README.md','LICENSE')
foreach($name in $rootFiles){$path=Join-Path $root $name;if(-not(Test-Path -LiteralPath $path)){throw "Required file missing: $name"};$files+=Get-Item -LiteralPath $path}
foreach($directory in @('src','config','docs','tests')){Get-ChildItem (Join-Path $root $directory) -Recurse -File|Where-Object{$_.FullName-notmatch'\\tests\\fixtures\\'-and$_.Extension-ne'.zip'}|ForEach-Object{$files+=$_}}
$manifestFiles=@();foreach($file in $files){$relative=$file.FullName.Substring($root.Length+1).Replace('\','/');$manifestFiles+=[ordered]@{path=$relative;size=$file.Length;sha256=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash.ToLowerInvariant()}}
$manifest=[ordered]@{format=1;product='Codex Suite Installer';release='1.0.0';offline=$false;files=$manifestFiles}
$manifestPath=Join-Path $root 'manifest.json';[IO.File]::WriteAllText($manifestPath,($manifest|ConvertTo-Json -Depth 5),(New-Object Text.UTF8Encoding($false)))
$files+=Get-Item -LiteralPath $manifestPath
$releaseDir=Split-Path -Parent $OutputPath;New-Item -ItemType Directory -Path $releaseDir -Force|Out-Null
if(Test-Path -LiteralPath $OutputPath){Remove-Item -LiteralPath $OutputPath -Force}
Add-Type -AssemblyName System.IO.Compression;Add-Type -AssemblyName System.IO.Compression.FileSystem
$stream=[IO.File]::Open($OutputPath,[IO.FileMode]::CreateNew);$archive=[IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Create,$false)
try{foreach($file in $files){$name='Codex-Suite-Installer/'+$file.FullName.Substring($root.Length+1).Replace('\','/');[IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive,$file.FullName,$name,[IO.Compression.CompressionLevel]::Optimal)|Out-Null}}finally{$archive.Dispose();$stream.Dispose()}
$hash=(Get-FileHash -LiteralPath $OutputPath -Algorithm SHA256).Hash.ToLowerInvariant()
$hashPath=[IO.Path]::ChangeExtension($OutputPath,'SHA256.txt');[IO.File]::WriteAllText($hashPath,"$hash  $([IO.Path]::GetFileName($OutputPath))`r`n",[Text.Encoding]::ASCII)
Write-Output "Built $OutputPath with $($files.Count) files."
Write-Output "SHA256=$hash"
