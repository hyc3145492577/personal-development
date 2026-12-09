#requires -Version 5.1
Set-StrictMode -Version 2.0
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
. (Join-Path $root 'Core.ps1')
$testRoot=Join-Path $env:TEMP ('CodexSuiteSelfTest-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $testRoot -Force|Out-Null
$actualConfig=Join-Path $env:USERPROFILE '.codex\config.toml'
$before=$(if(Test-Path -LiteralPath $actualConfig){(Get-FileHash -LiteralPath $actualConfig).Hash}else{'absent'})
$key=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
$pathBefore=$key.GetValue('Path','',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames);$key.Dispose()
try{
  $codexHome=Join-Path $testRoot 'codex-home';$backups=Join-Path $testRoot 'backups';$template=Join-Path $root 'config\model-catalog.template.json'
  $null=Set-CodexConfiguration -CodexHome $codexHome -BaseUrl 'https://ark.cn-beijing.volces.com/api/coding/v3' -Model 'ark-code-latest' -ApiKey 'fake-test-key-one' -CatalogTemplate $template -BackupRoot $backups
  $generated=[IO.File]::ReadAllText((Join-Path $codexHome 'config.toml'))
  if($generated-notmatch"model_catalog_json = '[A-Za-z]:/"){throw 'Catalog path is not absolute.'}
  foreach($name in @('cc-switch-model-catalog.json','offline-model-catalog.json','suite-model-catalog.json')){Copy-Item -LiteralPath $template -Destination (Join-Path $codexHome $name)}
  $backup=Set-CodexConfiguration -CodexHome $codexHome -BaseUrl 'https://example.com/v1' -Model 'fake-model' -ApiKey 'fake-test-key-two' -CatalogTemplate $template -BackupRoot $backups
  if(-not$backup-or-not(Test-Path -LiteralPath (Join-Path $backup 'config.toml'))){throw 'Config backup missing.'}
  foreach($name in @('cc-switch-model-catalog.json','offline-model-catalog.json','suite-model-catalog.json')){if(-not(Test-Path -LiteralPath (Join-Path $backup $name))){throw "Catalog backup missing: $name"}}
  Write-Output 'PASS: isolated API generation and exact backup validation.'
  foreach($bad in @('https://user:secret@example.com/v1','https://example.com/v1?api_key=secret','http://example.com/v1')){$rejected=$false;try{$null=Set-CodexConfiguration -CodexHome $codexHome -BaseUrl $bad -Model 'fake-model' -ApiKey 'fake-key' -BackupRoot $backups}catch{$rejected=$true};if(-not$rejected){throw "Unsafe URL accepted: $bad"}}
  Write-Output 'PASS: credential-bearing and insecure URLs rejected.'
  $portable=Join-Path $testRoot 'portable'
  Install-NodeAndCodexCli -Destination $portable -ProjectRoot $root -Log {param($t)Write-Output $t} -UpdatePath $false -SkipDownload $true
  $version=& (Join-Path $portable 'bin\codex.cmd') --version
  if("$version"-notmatch'0\.172\.0'){throw 'Codex CLI fixture execution failed.'}
  Write-Output "PASS: offline Node extraction and CLI execution ($version)."
  $after=$(if(Test-Path -LiteralPath $actualConfig){(Get-FileHash -LiteralPath $actualConfig).Hash}else{'absent'})
  if($before-ne$after){throw 'Real Codex configuration changed during self-test.'}
  $key=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment');$pathAfter=$key.GetValue('Path','',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames);$key.Dispose()
  if($pathBefore-ne$pathAfter){throw 'User PATH changed during isolated self-test.'}
  Write-Output 'PASS: real Codex configuration and user PATH unchanged.'
  Write-Output 'SELF_TEST_OK'
}finally{
  $resolved=[IO.Path]::GetFullPath($testRoot);$temp=[IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')+'\'
  if($resolved.StartsWith($temp,[StringComparison]::OrdinalIgnoreCase)-and(Split-Path $resolved -Leaf).StartsWith('CodexSuiteSelfTest-')){Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction SilentlyContinue}
}
