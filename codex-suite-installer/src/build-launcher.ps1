#requires -Version 5.1
$root=Split-Path -Parent $PSScriptRoot
$csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if(-not(Test-Path -LiteralPath $csc)){throw 'The Windows .NET Framework 4.x compiler was not found.'}
$out=Join-Path $root 'CodexSuiteInstaller.exe'
& $csc /nologo /target:winexe /platform:x64 /optimize+ /reference:System.Windows.Forms.dll /out:"$out" (Join-Path $PSScriptRoot 'Launcher.cs')
if($LASTEXITCODE-ne0){exit $LASTEXITCODE}
Write-Output $out
