#requires -Version 5.1
Set-StrictMode -Version 2.0
$ErrorActionPreference='Stop'
$script:SuiteName='Codex Suite Installer'

function Write-InstallLog([string]$Text,[scriptblock]$Log){if($Log){&$Log $Text}}
function Test-IsAdministrator{$identity=[Security.Principal.WindowsIdentity]::GetCurrent();return (New-Object Security.Principal.WindowsPrincipal($identity)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)}
function Get-SuiteCache{$path=Join-Path $env:LOCALAPPDATA 'CodexSuiteInstaller\cache';New-Item -ItemType Directory -Path $path -Force|Out-Null;return $path}
function Get-OfficialFile{
  param([string]$Url,[string]$FileName,[string]$Sha256='',[scriptblock]$Log)
  if($FileName -notmatch '^[A-Za-z0-9._-]+$'){throw 'Invalid download file name.'}
  $cache=Get-SuiteCache
  $path=Join-Path $cache $FileName
  Write-InstallLog "Downloading from the official source: $Url" $Log
  & curl.exe -L --fail --retry 3 --retry-delay 2 --connect-timeout 20 --proto '=https' $Url -o $path
  if($LASTEXITCODE-ne0){throw "Official download failed with curl exit $LASTEXITCODE."}
  $file=Get-Item -LiteralPath $path
  if($file.Length-lt1){throw 'The downloaded file is empty.'}
  $hash=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant()
  if($Sha256 -and $hash-ne$Sha256.ToLowerInvariant()){Remove-Item -LiteralPath $path -Force;throw 'The downloaded SHA-256 does not match the pinned official release hash.'}
  Write-InstallLog "Downloaded $FileName ($($file.Length) bytes); SHA-256 $hash" $Log
  return $path
}
function Find-ArkCredential{
  $path=Join-Path $env:USERPROFILE '.dsh\.credentials.yaml'
  if(-not(Test-Path -LiteralPath $path)){return $null}
  $raw=[IO.File]::ReadAllText($path)
  $match=[regex]::Match($raw,'(?m)^\s*ARK_API_KEY\s*:\s*["'']?([A-Za-z0-9_\-]+)')
  if($match.Success){return $match.Groups[1].Value}
  return $null
}
function Get-CurrentCodexProvider([string]$CodexHome){
  $config=Join-Path $CodexHome 'config.toml'
  if(-not(Test-Path -LiteralPath $config)){return $null}
  $raw=[IO.File]::ReadAllText($config)
  $result=[ordered]@{model_provider='';model='';model_reasoning_effort='';base_url='';has_key=$false}
  foreach($key in @('model_provider','model','model_reasoning_effort')){$m=[regex]::Match($raw,('(?m)^'+[regex]::Escape($key)+'\s*=\s*["'']([^"'']+)'));if($m.Success){$result[$key]=$m.Groups[1].Value}}
  $base=[regex]::Match($raw,'(?m)^base_url\s*=\s*["'']([^"'']+)');if($base.Success){$result.base_url=$base.Groups[1].Value}
  $result.has_key=[regex]::IsMatch($raw,'(?m)^experimental_bearer_token\s*=\s*["''][^"'']+')
  return [PSCustomObject]$result
}
function Backup-CodexConfiguration{
  param([string]$CodexHome,[string]$BackupRoot)
  $source=Join-Path $CodexHome 'config.toml'
  if(-not(Test-Path -LiteralPath $source)){return $null}
  $backupDir=Join-Path $BackupRoot (Get-Date -Format 'yyyyMMdd-HHmmss')
  New-Item -ItemType Directory -Path $backupDir -Force|Out-Null
  Copy-Item -LiteralPath $source -Destination (Join-Path $backupDir 'config.toml') -Force
  foreach($name in @('cc-switch-model-catalog.json','offline-model-catalog.json','suite-model-catalog.json')){$file=Join-Path $CodexHome $name;if(Test-Path -LiteralPath $file){Copy-Item -LiteralPath $file -Destination (Join-Path $backupDir $name) -Force}}
  return $backupDir
}
function Set-CodexConfiguration{
  param([string]$CodexHome,[string]$BaseUrl,[string]$Model,[string]$ApiKey,[string]$ReasoningEffort='high',[string]$CatalogTemplate,[string]$BackupRoot)
  if($CodexHome-notmatch'^[A-Za-z]:\\'){throw 'Codex home must be an absolute local path.'}
  if([string]::IsNullOrWhiteSpace($ApiKey)-or$ApiKey.IndexOfAny([char[]]@([char]13,[char]10,[char]34,[char]39))-ge0){throw 'API key is empty or contains unsupported characters.'}
  if($Model-notmatch'^[A-Za-z0-9._:/-]+$'){throw 'Model ID contains unsupported characters.'}
  if($ReasoningEffort-notin@('minimal','low','medium','high','xhigh')){throw 'Invalid reasoning effort.'}
  if($BaseUrl-notmatch'^https://'){throw 'The API base URL must use HTTPS.'}
  $uri=[Uri]$BaseUrl
  if($uri.UserInfo-or$uri.Query-or$uri.Fragment){throw 'Base URL must not contain credentials, a query string, or a fragment.'}
  if($uri.Host-in@('127.0.0.1','localhost')){throw 'Use a remote HTTPS API endpoint, not a local test endpoint.'}
  New-Item -ItemType Directory -Path $CodexHome -Force|Out-Null
  $backup=Backup-CodexConfiguration -CodexHome $CodexHome -BackupRoot $BackupRoot
  $catalogName='suite-model-catalog.json'
  $catalogPath=(Join-Path $CodexHome $catalogName).Replace('\','/')
  if($catalogPath.Contains("'")){throw 'The Codex home path contains an unsupported apostrophe.'}
  $config=@"
# Written by Codex Suite Installer. Existing configuration is backed up before replacement.
model_provider = "suite_custom"
model = "$Model"
model_reasoning_effort = "$ReasoningEffort"
model_catalog_json = '$catalogPath'

[model_providers.suite_custom]
name = "suite_custom"
base_url = "$($BaseUrl.TrimEnd('/'))"
wire_api = "responses"
requires_openai_auth = false
experimental_bearer_token = "$ApiKey"
"@
  $utf8=New-Object Text.UTF8Encoding($false)
  [IO.File]::WriteAllText((Join-Path $CodexHome 'config.toml'),$config+[Environment]::NewLine,$utf8)
  if($CatalogTemplate-and(Test-Path -LiteralPath $CatalogTemplate)){$catalog=[IO.File]::ReadAllText($CatalogTemplate).Replace('__MODEL__',$Model);[IO.File]::WriteAllText((Join-Path $CodexHome $catalogName),$catalog,$utf8)}
  return $backup
}
function Add-SuitePath([string]$Bin,[scriptblock]$Log,[bool]$UpdatePath=$true){
  if(-not$UpdatePath){return}
  $key=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment',$true)
  if(-not$key){throw 'Cannot open the user environment registry key.'}
  try{
    $path=$key.GetValue('Path','',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
    try{$kind=$key.GetValueKind('Path')}catch{$kind=[Microsoft.Win32.RegistryValueKind]::ExpandString}
    $parts=@($path-split';'|Where-Object{$_-and$_.Trim()})
    $present=$false;foreach($part in $parts){if($part.Trim().TrimEnd('\')-ieq$Bin.TrimEnd('\')){$present=$true;break}}
    if(-not$present){
      $backupRoot=Join-Path $env:LOCALAPPDATA 'CodexSuiteInstaller\backups';New-Item -ItemType Directory -Path $backupRoot -Force|Out-Null
      @{Path=$path;Kind=$kind.ToString()}|ConvertTo-Json|Set-Content -LiteralPath (Join-Path $backupRoot ('user-path-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.json')) -Encoding UTF8
      $key.SetValue('Path',(($parts+$Bin)-join';'),$kind)
      Write-InstallLog 'User PATH updated; the original value and registry type were preserved.' $Log
    }
    if(-not(($env:Path-split';')|Where-Object{$_.TrimEnd('\')-ieq$Bin.TrimEnd('\')})){$env:Path=$Bin+';'+$env:Path}
  }finally{$key.Dispose()}
}
function Install-NodeAndCodexCli{
  param([string]$Destination,[string]$ProjectRoot,[scriptblock]$Log,[bool]$UpdatePath=$true,[bool]$SkipDownload=$false)
  $existingCmd=Join-Path $Destination 'bin\codex.cmd'
  if(Test-Path -LiteralPath $existingCmd){$existingVersion=& $existingCmd --version 2>$null;if($LASTEXITCODE-eq0-and"$existingVersion"-match'0\.172\.0'){Add-SuitePath (Join-Path $Destination 'bin') $Log $UpdatePath;Write-InstallLog "Codex CLI $existingVersion is already installed; keeping it." $Log;return}}
  $stage=Join-Path $env:TEMP ('CodexSuite-'+[Guid]::NewGuid().ToString('N'));New-Item -ItemType Directory -Path $stage -Force|Out-Null
  try{
    $nodeZip=Join-Path $stage 'node.zip'
    if($SkipDownload){
      $fixture=Join-Path $ProjectRoot 'tests\fixtures\node-v24.22.3-win-x64.zip'
      if(-not(Test-Path -LiteralPath $fixture)){throw 'Offline test fixture is missing.'}
      Copy-Item -LiteralPath $fixture -Destination $nodeZip
    }else{
      $nodeZip=Get-OfficialFile -Url 'https://nodejs.org/dist/v24.22.3/node-v24.22.3-win-x64.zip' -FileName 'node-v24.22.3-win-x64.zip' -Sha256 'e612af99f626ab415ea225af6bce5c971feb448cb5cae250bb1c3fa50c5f7d9f' -Log $Log
    }
    Expand-Archive -LiteralPath $nodeZip -DestinationPath "$stage\node" -Force
    $nodeExe=Get-ChildItem "$stage\node" -Recurse -Filter 'node.exe' -File|Select-Object -First 1
    if(-not$nodeExe){throw 'The official Node.js archive did not contain node.exe.'}
    $runtime=Join-Path $Destination 'runtime';New-Item -ItemType Directory -Path $runtime -Force|Out-Null
    Copy-Item (Join-Path $nodeExe.Directory.FullName '*') $runtime -Recurse -Force
    if($SkipDownload){
      $fixture=Join-Path $ProjectRoot 'tests\fixtures\cli'
      if(-not(Test-Path -LiteralPath $fixture)){throw 'Offline CLI fixture is missing.'}
      Copy-Item -LiteralPath $fixture -Destination (Join-Path $Destination 'cli') -Recurse -Force
    }else{
      Write-InstallLog 'Installing Codex CLI 0.172.0 and its Windows native dependency from npm.' $Log
      $npm=Join-Path $runtime 'npm.cmd';$env:Path="$runtime;$env:Path";$env:npm_config_cache="$stage\npm-cache"
      & $npm install --global --prefix (Join-Path $Destination 'cli') --include=optional --ignore-scripts --no-audit --no-fund '@openai/codex@0.172.0'
      if($LASTEXITCODE-ne0){throw "npm returned exit code $LASTEXITCODE."}
    }
    $bin=Join-Path $Destination 'bin';New-Item -ItemType Directory -Path $bin -Force|Out-Null
    $cmd="@echo off`r`n`"%~dp0..\runtime\node.exe`" `"%~dp0..\cli\node_modules\@openai\codex\bin\codex.js`" %*`r`n"
    [IO.File]::WriteAllText((Join-Path $bin 'codex.cmd'),$cmd,[Text.Encoding]::ASCII)
    $version=& (Join-Path $bin 'codex.cmd') --version 2>&1
    if($LASTEXITCODE-ne0-or"$version"-notmatch'0\.172\.0'){throw 'Codex CLI validation failed.'}
    Add-SuitePath $bin $Log $UpdatePath
    Write-InstallLog "Codex CLI verified: $version" $Log
  }finally{
    $resolved=[IO.Path]::GetFullPath($stage);$temp=[IO.Path]::GetFullPath($env:TEMP).TrimEnd('\')+'\'
    if($resolved.StartsWith($temp,[StringComparison]::OrdinalIgnoreCase)-and(Split-Path $resolved -Leaf).StartsWith('CodexSuite-')){Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction SilentlyContinue}
  }
}
function Install-ChatGptDesktop([scriptblock]$Log,[string]$PackageOverride=''){
  $installed=Get-AppxPackage -Name 'OpenAI.Codex' -ErrorAction SilentlyContinue
  if($installed){Write-InstallLog "ChatGPT/Codex Desktop $($installed.Version) is already installed; keeping it." $Log;return $false}
  if([Environment]::OSVersion.Version.Build-lt19041){throw 'ChatGPT/Codex Desktop requires Windows 10 2004 (build 19041) or later.'}
  $package=$PackageOverride
  if(-not$package){$package=Get-OfficialFile -Url 'https://persistent.oaistatic.com/codex-app-prod/ChatGPT-x64.msix' -FileName 'ChatGPT-x64.msix' -Log $Log}
  $signature=Get-AuthenticodeSignature -LiteralPath $package
  if($signature.Status-ne'Valid'){throw "ChatGPT MSIX Authenticode status is $($signature.Status)."}
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $archive=[IO.Compression.ZipFile]::OpenRead($package)
  try{$entry=$archive.GetEntry('AppxManifest.xml');$reader=New-Object IO.StreamReader($entry.Open());$xml=[xml]$reader.ReadToEnd();$reader.Dispose()}finally{$archive.Dispose()}
  if($xml.Package.Identity.Name-ne'OpenAI.Codex'-or$xml.Package.Identity.ProcessorArchitecture-ne'x64'){throw 'Unexpected ChatGPT MSIX identity or architecture.'}
  Add-AppxPackage -Path $package -ErrorAction Stop
  Write-InstallLog "Installed OpenAI.Codex $($xml.Package.Identity.Version) from OpenAI's official source." $Log
  return $true
}
function Get-InstalledProduct([string]$Name){
  $roots=@('HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')
  return Get-ItemProperty $roots -ErrorAction SilentlyContinue|Where-Object{$_.PSObject.Properties['DisplayName']-and$_.DisplayName-eq$Name}|Select-Object -First 1
}
function Install-MsiFromOfficialRelease{
  param([string]$Name,[string]$Url,[string]$FileName,[string]$Sha256,[scriptblock]$Log,[switch]$RequireAdmin)
  $existing=Get-InstalledProduct $Name;if($existing){Write-InstallLog "$Name is already installed; keeping the existing installation." $Log;return}
  $msi=Get-OfficialFile -Url $Url -FileName $FileName -Sha256 $Sha256 -Log $Log
  $logDir=Join-Path $env:LOCALAPPDATA 'CodexSuiteInstaller\logs';New-Item -ItemType Directory -Path $logDir -Force|Out-Null
  $msiLog=Join-Path $logDir ($Name.Replace(' ','-')+'.log')
  $mode=$(if($RequireAdmin-and-not(Test-IsAdministrator)){'/passive'}else{'/qn'})
  $args=@('/i',('"{0}"'-f$msi),$mode,'/norestart','/L*V',('"{0}"'-f$msiLog))
  $start=@{FilePath='msiexec.exe';ArgumentList=$args;Wait=$true;PassThru=$true}
  if($RequireAdmin-and-not(Test-IsAdministrator)){$start.Verb='runas'}
  $p=Start-Process @start
  if($p.ExitCode-notin@(0,1641,3010)){throw "$Name installer returned $($p.ExitCode). See $msiLog"}
  if($p.ExitCode-in@(1641,3010)){Write-InstallLog "$Name completed and requests a restart." $Log}
}
function Install-WebView2([scriptblock]$Log,[switch]$CheckOnly){
  $id='{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}';$paths=@("HKLM:\SOFTWARE\WOW6432Node\Microsoft\EdgeUpdate\Clients\$id","HKLM:\SOFTWARE\Microsoft\EdgeUpdate\Clients\$id","HKCU:\Software\Microsoft\EdgeUpdate\Clients\$id")
  foreach($path in $paths){$v=Get-ItemProperty $path -ErrorAction SilentlyContinue;if($v-and$v.PSObject.Properties['pv']-and$v.pv-and$v.pv-ne'0.0.0.0'){Write-InstallLog "WebView2 Runtime $($v.pv) is already installed." $Log;return}}
  if($CheckOnly){throw 'WebView2 is missing; install it before running the system-changing integration test.'}
  $exe=Get-OfficialFile -Url 'https://go.microsoft.com/fwlink/?linkid=2124701' -FileName 'MicrosoftEdgeWebView2RuntimeInstallerX64.exe' -Log $Log
  $sig=Get-AuthenticodeSignature -LiteralPath $exe
  if($sig.Status-ne'Valid'-or-not$sig.SignerCertificate-or$sig.SignerCertificate.Subject-ne'CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US'){throw 'WebView2 Microsoft Authenticode validation failed.'}
  $start=@{FilePath=$exe;ArgumentList=@('/silent','/install');Wait=$true;PassThru=$true};if(-not(Test-IsAdministrator)){$start.Verb='runas'}
  $p=Start-Process @start
  if($p.ExitCode-ne0){throw "WebView2 installer returned $($p.ExitCode)."}
}
function Install-Clash([scriptblock]$Log,[switch]$CheckOnly){
  $existing=Get-InstalledProduct 'Clash Verge';if($existing){Write-InstallLog "Clash Verge $($existing.DisplayVersion) is already installed; keeping it." $Log;return}
  if($CheckOnly){throw 'Clash is missing; install it before running the system-changing integration test.'}
  $exe=Get-OfficialFile -Url 'https://github.com/clash-verge-rev/clash-verge-rev/releases/download/v2.5.10/Clash.Verge_2.5.10_x64_fixed_webview2-setup.exe' -FileName 'Clash.Verge_2.5.10_x64_fixed_webview2-setup.exe' -Sha256 '63332fbcba7d29bd5c4cb70e944e60a8053979581db7d95911982a9c28db9fa4' -Log $Log
  $p=Start-Process $exe -ArgumentList '/S' -Wait -PassThru
  if($p.ExitCode-ne0){throw "Clash installer returned $($p.ExitCode)."}
}
function Open-CodexDesktop([scriptblock]$Log){
  $p=Get-Process -Name 'ChatGPT' -ErrorAction SilentlyContinue|Where-Object MainWindowHandle -ne 0|Select-Object -First 1
  if($p){try{$p.CloseMainWindow()|Out-Null;$p.WaitForExit(5000)}catch{}}
  if($p-and-not$p.HasExited){Write-InstallLog 'ChatGPT is still open. Close it manually before relying on changed provider settings.' $Log}
  Start-Process 'explorer.exe' -ArgumentList 'shell:AppsFolder\OpenAI.Codex_2p2nqsd0c76g0!App'
}
