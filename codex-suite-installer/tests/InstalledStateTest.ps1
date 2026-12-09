#requires -Version 5.1
# Read-only integration checks. Missing prerequisites stop the test instead of installing anything.
Set-StrictMode -Version 2.0
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'Core.ps1')
if(-not(Get-AppxPackage -Name 'OpenAI.Codex' -ErrorAction SilentlyContinue)){throw 'ChatGPT/Codex is missing; this read-only test will not install it.'}
Install-ChatGptDesktop {param($t)Write-Output $t}|Out-Null
foreach($item in @(@('CC Switch','https://example.invalid/'),@('AiToolkit','https://example.invalid/'))){
  if(-not(Get-InstalledProduct $item[0])){throw "$($item[0]) is missing; this read-only test will not download it."}
  Install-MsiFromOfficialRelease -Name $item[0] -Url $item[1] -FileName 'not-used.msi' -Sha256 'not-used' -Log {param($t)Write-Output $t}
}
Install-WebView2 -CheckOnly {param($t)Write-Output $t}
Install-Clash -CheckOnly {param($t)Write-Output $t}
Write-Output 'INSTALLED_STATE_TEST_OK'
