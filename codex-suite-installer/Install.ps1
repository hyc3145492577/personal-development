#requires -Version 5.1
Set-StrictMode -Version 2.0
$ErrorActionPreference='Stop'
$script:Root=Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $script:Root 'Core.ps1')
$script:LogDir=Join-Path $env:LOCALAPPDATA 'CodexSuiteInstaller\logs'
New-Item -ItemType Directory -Path $script:LogDir -Force|Out-Null
$script:LogFile=Join-Path $script:LogDir ('install-'+(Get-Date -Format 'yyyyMMdd-HHmmss')+'.log')
$script:Busy=$false
$script:ExitCode=0
$script:ApiConfigured=$false

Add-Type -AssemblyName System.Windows.Forms,System.Drawing
[Windows.Forms.Application]::EnableVisualStyles()
$form=New-Object Windows.Forms.Form
$form.Text='Codex Suite Installer'
$form.Size=New-Object Drawing.Size(850,780)
$form.MinimumSize=New-Object Drawing.Size(850,780)
$form.StartPosition='CenterScreen'
$form.Font=New-Object Drawing.Font('Segoe UI',9)
$title=New-Object Windows.Forms.Label
$title.Location=New-Object Drawing.Point(22,16);$title.Size=New-Object Drawing.Size(780,34);$title.Font=New-Object Drawing.Font('Segoe UI',17,[Drawing.FontStyle]::Bold);$title.Text='Codex Suite Installer';$form.Controls.Add($title)
$subtitle=New-Object Windows.Forms.Label
$subtitle.Location=New-Object Drawing.Point(25,56);$subtitle.Size=New-Object Drawing.Size(780,38);$subtitle.Text='Downloads are fetched from official sources and verified locally. Your API key is never uploaded to this project.';$form.Controls.Add($subtitle)
$componentGroup=New-Object Windows.Forms.GroupBox
$componentGroup.Location=New-Object Drawing.Point(22,98);$componentGroup.Size=New-Object Drawing.Size(375,224);$componentGroup.Text='Components';$form.Controls.Add($componentGroup)
$components=New-Object Windows.Forms.CheckedListBox
$components.Location=New-Object Drawing.Point(12,23);$components.Size=New-Object Drawing.Size(350,178);$components.CheckOnClick=$true
[void]$components.Items.Add('ChatGPT / Codex Desktop (official MSIX)',$true)
[void]$components.Items.Add('Codex CLI 0.172.0 + Node.js 24.22.3',$true)
[void]$components.Items.Add('cc-switch 4.0.41',$true)
[void]$components.Items.Add('AI Toolkit 2.2.6',$true)
[void]$components.Items.Add('Clash Verge 2.5.10 (no subscription)',$true)
$componentGroup.Controls.Add($components)

$apiGroup=New-Object Windows.Forms.GroupBox
$apiGroup.Location=New-Object Drawing.Point(410,98);$apiGroup.Size=New-Object Drawing.Size(402,365);$apiGroup.Text='Custom Codex API (keys are not written to logs)';$form.Controls.Add($apiGroup)
$apiCheck=New-Object Windows.Forms.CheckBox
$apiCheck.Location=New-Object Drawing.Point(12,22);$apiCheck.Size=New-Object Drawing.Size(370,24);$apiCheck.Text='Configure Codex to use my API';$apiCheck.Checked=$true;$apiGroup.Controls.Add($apiCheck)
$preserveCheck=New-Object Windows.Forms.CheckBox
$preserveCheck.Location=New-Object Drawing.Point(28,49);$preserveCheck.Size=New-Object Drawing.Size(360,23);$preserveCheck.Text='Preserve existing Codex configuration (default)';$preserveCheck.Checked=$true;$apiGroup.Controls.Add($preserveCheck)
$labels=@('Provider','Base URL (HTTPS)','Model ID','API Key','Reasoning effort')
for($i=0;$i-lt$labels.Count;$i++){$label=New-Object Windows.Forms.Label;$label.Location=New-Object Drawing.Point(12,(82+$i*40));$label.Size=New-Object Drawing.Size(115,23);$label.Text=$labels[$i];$apiGroup.Controls.Add($label)}
$provider=New-Object Windows.Forms.ComboBox
$provider.Location=New-Object Drawing.Point(128,78);$provider.Size=New-Object Drawing.Size(258,28);$provider.DropDownStyle='DropDownList';[void]$provider.Items.Add('Volcengine Ark Coding Plan');[void]$provider.Items.Add('Other OpenAI Responses-compatible API');$provider.SelectedIndex=0;$apiGroup.Controls.Add($provider)
$baseUrl=New-Object Windows.Forms.TextBox
$baseUrl.Location=New-Object Drawing.Point(128,118);$baseUrl.Size=New-Object Drawing.Size(258,26);$baseUrl.Text='https://ark.cn-beijing.volces.com/api/coding/v3';$apiGroup.Controls.Add($baseUrl)
$model=New-Object Windows.Forms.TextBox
$model.Location=New-Object Drawing.Point(128,158);$model.Size=New-Object Drawing.Size(258,26);$model.Text='ark-code-latest';$apiGroup.Controls.Add($model)
$apiKey=New-Object Windows.Forms.TextBox
$apiKey.Location=New-Object Drawing.Point(128,198);$apiKey.Size=New-Object Drawing.Size(258,26);$apiKey.UseSystemPasswordChar=$true;$apiGroup.Controls.Add($apiKey)
$effort=New-Object Windows.Forms.ComboBox
$effort.Location=New-Object Drawing.Point(128,238);$effort.Size=New-Object Drawing.Size(125,27);$effort.DropDownStyle='DropDownList';[void]$effort.Items.AddRange(@('low','medium','high','xhigh'));$effort.SelectedItem='high';$apiGroup.Controls.Add($effort)
$importButton=New-Object Windows.Forms.Button
$importButton.Location=New-Object Drawing.Point(128,277);$importButton.Size=New-Object Drawing.Size(258,32);$importButton.Text='Read local DSH Ark credential (optional)';$apiGroup.Controls.Add($importButton)
$credentialStatus=New-Object Windows.Forms.Label
$credentialStatus.Location=New-Object Drawing.Point(15,318);$credentialStatus.Size=New-Object Drawing.Size(370,40);$credentialStatus.ForeColor=[Drawing.Color]::DimGray;$credentialStatus.Text='Keys are masked, never bundled, and read from DSH only when you click the button.';$apiGroup.Controls.Add($credentialStatus)
$provider.add_SelectedIndexChanged({if($provider.SelectedIndex-eq0){$baseUrl.Text='https://ark.cn-beijing.volces.com/api/coding/v3';$model.Text='ark-code-latest'}else{$baseUrl.Text='';$model.Text=''}})
$importButton.add_Click({$found=Find-ArkCredential;if($found){$apiKey.Text=$found;$credentialStatus.Text='Local Ark credential loaded into the masked field; it will not be logged.'}else{[void][Windows.Forms.MessageBox]::Show('ARK_API_KEY was not found in the local DSH credential store. Enter it manually.','Credential not found','OK','Information')};$found=$null})

$progress=New-Object Windows.Forms.ProgressBar
$progress.Location=New-Object Drawing.Point(22,480);$progress.Size=New-Object Drawing.Size(790,25);$form.Controls.Add($progress)
$status=New-Object Windows.Forms.Label
$status.Location=New-Object Drawing.Point(25,511);$status.Size=New-Object Drawing.Size(785,28);$status.Text='Ready. Internet access is required only for selected official downloads.';$form.Controls.Add($status)
$logBox=New-Object Windows.Forms.TextBox
$logBox.Location=New-Object Drawing.Point(22,544);$logBox.Size=New-Object Drawing.Size(790,115);$logBox.Multiline=$true;$logBox.ScrollBars='Vertical';$logBox.ReadOnly=$true;$logBox.Font=New-Object Drawing.Font('Consolas',8);$form.Controls.Add($logBox)
function Write-Ui([string]$Text){$line='[{0}] {1}'-f(Get-Date -Format 'HH:mm:ss'),$Text;$logBox.AppendText($line+[Environment]::NewLine);[IO.File]::AppendAllText($script:LogFile,$line+[Environment]::NewLine,[Text.Encoding]::UTF8);$status.Text=$Text;[Windows.Forms.Application]::DoEvents()}
$checkButton=New-Object Windows.Forms.Button
$checkButton.Location=New-Object Drawing.Point(22,674);$checkButton.Size=New-Object Drawing.Size(190,40);$checkButton.Text='Check installed components';$form.Controls.Add($checkButton)
$installButton=New-Object Windows.Forms.Button
$installButton.Location=New-Object Drawing.Point(225,674);$installButton.Size=New-Object Drawing.Size(245,40);$installButton.Text='Start installation';$installButton.BackColor=[Drawing.Color]::FromArgb(0,112,192);$installButton.ForeColor=[Drawing.Color]::White;$form.Controls.Add($installButton)
$openLogButton=New-Object Windows.Forms.Button
$openLogButton.Location=New-Object Drawing.Point(486,674);$openLogButton.Size=New-Object Drawing.Size(150,40);$openLogButton.Text='Open log folder';$form.Controls.Add($openLogButton)
$exitButton=New-Object Windows.Forms.Button
$exitButton.Location=New-Object Drawing.Point(650,674);$exitButton.Size=New-Object Drawing.Size(162,40);$exitButton.Text='Close';$form.Controls.Add($exitButton)
$exitButton.add_Click({$form.Close()})
$openLogButton.add_Click({Start-Process 'explorer.exe' $script:LogDir})
function Set-UiBusy([bool]$Busy){$script:Busy=$Busy;$installButton.Enabled=-not$Busy;$checkButton.Enabled=-not$Busy;$components.Enabled=-not$Busy;$apiGroup.Enabled=-not$Busy;$exitButton.Enabled=-not$Busy;$progress.Style=$(if($Busy){'Marquee'}else{'Continuous'})}
$form.add_FormClosing({param($sender,$eventArgs);if($script:Busy){$eventArgs.Cancel=$true;[void][Windows.Forms.MessageBox]::Show('Wait for the current operation to finish before closing.','Installation in progress','OK','Information')}})
$checkButton.add_Click({
  $desktop=Get-AppxPackage -Name 'OpenAI.Codex' -ErrorAction SilentlyContinue
  Write-Ui "ChatGPT/Codex Desktop: $(if($desktop){$desktop.Version}else{'not installed'})"
  foreach($name in @('CC Switch','AiToolkit','Clash Verge')){$item=Get-InstalledProduct $name;Write-Ui "${name}: $(if($item){$item.DisplayVersion}else{'not installed'})"}
  $cmd=Join-Path $env:LOCALAPPDATA 'Programs\CodexSuite\bin\codex.cmd';if(Test-Path -LiteralPath $cmd){Write-Ui "Portable CLI: $(& $cmd --version)"}else{Write-Ui 'Portable CLI: not installed'}
  $existing=Get-CurrentCodexProvider (Join-Path $env:USERPROFILE '.codex');if($existing){Write-Ui "Current Codex model: $($existing.model) (configuration will be preserved by default)"}
})
$installButton.add_Click({
  if($script:Busy){return}
  if($components.CheckedIndices.Count-eq0-and-not$apiCheck.Checked){[void][Windows.Forms.MessageBox]::Show('Select at least one component or API configuration.','Nothing selected','OK','Information');return}
  $codexHome=Join-Path $env:USERPROFILE '.codex';$existing=Get-CurrentCodexProvider $codexHome;$willConfigure=$apiCheck.Checked-and(-not($existing-and$preserveCheck.Checked))
  if($willConfigure-and[string]::IsNullOrWhiteSpace($apiKey.Text)){[void][Windows.Forms.MessageBox]::Show('A new API configuration requires an API key. You can preserve an existing configuration instead.','API key required','OK','Warning');return}
  if($components.CheckedIndices.Count-gt0-and[Windows.Forms.MessageBox]::Show('Selected components will be downloaded from their official sources and verified before installation. Continue?','Official downloads required','OKCancel','Information')-ne'OK'){return}
  Set-UiBusy $true
  try{
    $selected=@($components.CheckedIndices)
    if($selected|Where-Object{$_-in@(2,3,4)}){Install-WebView2 {param($t)Write-Ui $t}}
    $desktopChanged=$false
    foreach($index in $selected){
      switch($index){
        0 {$desktopChanged=Install-ChatGptDesktop {param($t)Write-Ui $t}}
        1 {Install-NodeAndCodexCli -Destination (Join-Path $env:LOCALAPPDATA 'Programs\CodexSuite') -ProjectRoot $script:Root -Log {param($t)Write-Ui $t}}
        2 {Install-MsiFromOfficialRelease -Name 'CC Switch' -Url 'https://github.com/farion1231/cc-switch/releases/download/v4.0.41/CC-Switch-v4.0.41-Windows.msi' -FileName 'CC-Switch-v4.0.41-Windows.msi' -Sha256 '7d4d7729f69de6469f1a40ae5c4a9fddc93930017feda12b2d5a27dc03997eef' -Log {param($t)Write-Ui $t}}
        3 {Install-MsiFromOfficialRelease -Name 'AiToolkit' -Url 'https://github.com/whyfail/AI-Toolkit/releases/download/v2.2.6/AI_Toolkit-2.2.6-Windows-x64.msi' -FileName 'AI_Toolkit-2.2.6-Windows-x64.msi' -Sha256 '58cbcbb8c5f0a71d846f0f8807b5f201742ebc5804da018552413b83456d9738' -Log {param($t)Write-Ui $t} -RequireAdmin}
        4 {Install-Clash {param($t)Write-Ui $t}}
      }
      Write-Ui "Completed: $($components.Items[$index])"
    }
    if($willConfigure){
      $backupRoot=Join-Path $env:LOCALAPPDATA 'CodexSuiteInstaller\backups'
      $backup=Set-CodexConfiguration -CodexHome $codexHome -BaseUrl $baseUrl.Text.Trim() -Model $model.Text.Trim() -ApiKey $apiKey.Text -ReasoningEffort $effort.SelectedItem -CatalogTemplate (Join-Path $script:Root 'config\model-catalog.template.json') -BackupRoot $backupRoot
      if($backup){Write-Ui "Previous configuration and catalogs backed up to: $backup"}
      $safeUri=[Uri]$baseUrl.Text;Write-Ui "Custom API configured for host $($safeUri.Host), model $($model.Text). The key and full URL were not logged.";$script:ApiConfigured=$true
    }elseif($existing){Write-Ui 'Existing Codex configuration preserved.'}
    if($desktopChanged-or$script:ApiConfigured){Open-CodexDesktop {param($t)Write-Ui $t};Write-Ui 'ChatGPT / Codex Desktop has been launched.'}
    $apiKey.Clear();Write-Ui 'All selected tasks completed. No setup binaries were rehosted by this project.'
    [void][Windows.Forms.MessageBox]::Show('Installation completed. Online model inference requires a valid API account and network access.','Installation complete','OK','Information')
  }catch{
    $script:ExitCode=1;$apiKey.Clear();Write-Ui ('Failed: '+$_.Exception.Message)
    [void][Windows.Forms.MessageBox]::Show($_.Exception.Message+"`r`nCompleted steps are not rolled back automatically. Review the log before retrying.",'Installation stopped','OK','Error')
  }finally{Set-UiBusy $false}
})
$form.add_Shown({Write-Ui 'Ready. Existing components and configuration are preserved whenever possible.'})
[void]$form.ShowDialog()
exit $script:ExitCode
