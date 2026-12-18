# LINE AI 回覆 電腦版 — 設定與控制視窗（版面比照手機版）
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

$Here = $PSScriptRoot
$Main = Join-Path $Here 'line_ai_pc.ps1'
$CfgPath = Join-Path $Here '設定.json'
$LogPath = Join-Path $Here '紀錄.txt'
$PidPath = Join-Path $Here 'monitor.pid'
$StatePath = Join-Path $Here 'state.json'
$Version = '1.1.0'

function RunMain([string]$extra, [switch]$Wait) {
  $a = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Main`" $extra"
  if ($Wait) { Start-Process powershell -ArgumentList $a -WindowStyle Hidden -Wait } else { Start-Process powershell -ArgumentList $a -WindowStyle Hidden -PassThru }
}
RunMain '-InitConfig' -Wait     # 建立設定檔，或幫舊設定檔補上新欄位
$Cfg = Get-Content -Raw -Encoding UTF8 $CfgPath | ConvertFrom-Json

[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="LINE AI 回覆 電腦版" Width="460" Height="860" Background="#1B1F26"
        FontFamily="Microsoft JhengHei UI" FontSize="14" WindowStartupLocation="CenterScreen">
  <Window.Resources>
    <Style TargetType="TextBlock"><Setter Property="Foreground" Value="#E6E9EE"/><Setter Property="TextWrapping" Value="Wrap"/></Style>
    <Style x:Key="Sub" TargetType="TextBlock"><Setter Property="Foreground" Value="#8899AA"/><Setter Property="FontSize" Value="12.5"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="Margin" Value="0,2,0,6"/></Style>
    <Style x:Key="CardTitle" TargetType="TextBlock"><Setter Property="Foreground" Value="#FFFFFF"/><Setter Property="FontSize" Value="16"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Margin" Value="0,0,0,8"/></Style>
    <Style x:Key="Card" TargetType="Border"><Setter Property="Background" Value="#262C35"/><Setter Property="CornerRadius" Value="12"/><Setter Property="Padding" Value="14"/><Setter Property="Margin" Value="12,6,12,6"/></Style>
    <Style TargetType="TextBox"><Setter Property="Background" Value="#1B1F26"/><Setter Property="Foreground" Value="#E6E9EE"/><Setter Property="BorderBrush" Value="#3A4350"/><Setter Property="Padding" Value="6,4"/><Setter Property="Margin" Value="0,2,0,6"/><Setter Property="CaretBrush" Value="#E6E9EE"/></Style>
    <Style TargetType="PasswordBox"><Setter Property="Background" Value="#1B1F26"/><Setter Property="Foreground" Value="#E6E9EE"/><Setter Property="BorderBrush" Value="#3A4350"/><Setter Property="Padding" Value="6,4"/><Setter Property="Margin" Value="0,2,0,6"/></Style>
    <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#E6E9EE"/><Setter Property="Margin" Value="0,4,0,4"/></Style>
    <Style TargetType="RadioButton"><Setter Property="Foreground" Value="#E6E9EE"/><Setter Property="Margin" Value="0,3,16,3"/></Style>
    <Style TargetType="Button"><Setter Property="Background" Value="#323A46"/><Setter Property="Foreground" Value="#E6E9EE"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="12,7"/><Setter Property="Margin" Value="0,4,8,4"/><Setter Property="Cursor" Value="Hand"/></Style>
    <Style x:Key="Primary" TargetType="Button" BasedOn="{StaticResource {x:Type Button}}"><Setter Property="Background" Value="#3A7BD5"/><Setter Property="Foreground" Value="White"/></Style>
  </Window.Resources>
  <DockPanel>
    <Border DockPanel.Dock="Top" Background="#1B1F26" Padding="16,12,16,6">
      <DockPanel>
        <Button x:Name="btnSave" DockPanel.Dock="Right" Style="{StaticResource Primary}" Content="💾 儲存設定" Margin="0"/>
        <StackPanel>
          <TextBlock Text="LINE AI 回覆" FontSize="22" FontWeight="Bold" Foreground="White"/>
          <TextBlock x:Name="txtVer" Style="{StaticResource Sub}" Text="電腦版"/>
        </StackPanel>
      </DockPanel>
    </Border>
    <ScrollViewer VerticalScrollBarVisibility="Auto">
      <StackPanel Margin="0,0,0,16">

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="① LINE 電腦版連線"/>
          <TextBlock x:Name="txtLine" Text="檢查中…"/>
          <TextBlock Style="{StaticResource Sub}" Text="需要先打開並登入 LINE 電腦版。主視窗可以放在其他視窗後面；收到右下角小圖示也沒關係，程式會在背景打開。"/>
          <WrapPanel><Button x:Name="btnOpenLine" Content="打開 LINE"/><Button x:Name="btnSelfTest" Content="自我測試（只在 Keep 筆記擬稿）"/></WrapPanel>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="② AI 設定"/>
          <WrapPanel><RadioButton x:Name="rbOllama" GroupName="ai" Content="本地模型（免費、不用 Key）"/><RadioButton x:Name="rbGemini" GroupName="ai" Content="Gemini（雲端）"/></WrapPanel>
          <TextBlock Style="{StaticResource Sub}" Text="本地模型名稱（Ollama）"/>
          <TextBox x:Name="tbOllamaModel"/>
          <TextBlock Style="{StaticResource Sub}" Text="Gemini API Key（用 Gemini 時才需要，只存在這台電腦）"/>
          <PasswordBox x:Name="pbKey"/>
          <TextBlock Style="{StaticResource Sub}" Text="Gemini 模型"/>
          <TextBox x:Name="tbGeminiModel"/>
          <WrapPanel><Button x:Name="btnTestAI" Content="測試 AI"/><Button x:Name="btnPull" Content="下載本地模型"/></WrapPanel>
          <TextBlock x:Name="txtTest" Style="{StaticResource Sub}"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="③ 回覆模式與範圍"/>
          <WrapPanel><RadioButton x:Name="rbDraft" GroupName="mode" Content="擬稿（放進輸入框，你按 Enter 送）"/><RadioButton x:Name="rbAuto" GroupName="mode" Content="全自動送出"/></WrapPanel>
          <TextBlock Style="{StaticResource Sub}" Text="AI 人設與口氣"/>
          <TextBox x:Name="tbPersona" AcceptsReturn="True" TextWrapping="Wrap" MinHeight="70"/>
          <TextBlock Style="{StaticResource Sub}" Text="接案要收集的資料（一行一項，缺的 AI 會請客人補）"/>
          <TextBox x:Name="tbChecklist" AcceptsReturn="True" TextWrapping="Wrap" MinHeight="60"/>
          <TextBlock Style="{StaticResource Sub}" Text="只回這些人（逗號分隔，空白＝全部一對一聊天都回）"/>
          <TextBox x:Name="tbOnly"/>
          <TextBlock Style="{StaticResource Sub}" Text="永遠不回（逗號分隔，例如銀行、商店官方帳號）"/>
          <TextBox x:Name="tbNever" TextWrapping="Wrap"/>
          <TextBlock Style="{StaticResource Sub}" Text="群組、社群一律不回。"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="④ 關鍵字自動回（免 AI）"/>
          <TextBlock Style="{StaticResource Sub}" Text="一行一條，格式：關鍵字 = 回覆。例：地址 = 我們在內湖，服務雙北"/>
          <TextBox x:Name="tbQuick" AcceptsReturn="True" TextWrapping="Wrap" MinHeight="80"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="⑤ 進階（轉真人／安全煞車）"/>
          <TextBlock Style="{StaticResource Sub}" Text="🙋 交給我處理的關鍵字（客人說了就不讓 AI 回，改通知你）"/>
          <TextBox x:Name="tbHandoff" TextWrapping="Wrap"/>
          <CheckBox x:Name="cbAck" Content="轉真人時先回客人一句"/>
          <TextBox x:Name="tbAck"/>
          <TextBlock Style="{StaticResource Sub}" Text="安靜期：轉真人後 AI 對這個人安靜幾分鐘（0＝不安靜）"/>
          <TextBox x:Name="tbQuiet" Width="80" HorizontalAlignment="Left"/>
          <TextBlock x:Name="txtMuted" Style="{StaticResource Sub}"/>
          <Button x:Name="btnUnmute" Content="全部恢復 AI" HorizontalAlignment="Left"/>
          <CheckBox x:Name="cbGuard" Content="🛡️ AI 回覆安全檢查（提到金額、匯款、連結、保證打折 → 改擬稿）"/>
          <CheckBox x:Name="cbFront" Content="我正在用 LINE 時不插手"/>
          <TextBlock Style="{StaticResource Sub}" Text="同一人 10 分鐘內最多自動回幾次（防機器人互回）"/>
          <TextBox x:Name="tbMax" Width="80" HorizontalAlignment="Left"/>
          <TextBlock Style="{StaticResource Sub}" Text="客人停止打字幾秒後才回（把連續幾句合起來看）"/>
          <TextBox x:Name="tbWait" Width="80" HorizontalAlignment="Left"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="⑥ 總開關"/>
          <TextBlock x:Name="txtRun" Text="已停止"/>
          <Button x:Name="btnRun" Style="{StaticResource Primary}" Content="▶ 開始監看" FontSize="16" Padding="16,10" HorizontalAlignment="Left"/>
          <TextBlock Style="{StaticResource Sub}" Text="關掉這個視窗不會停止監看；要停請按「停止」。"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="⑧ 最近事件"/>
          <TextBox x:Name="tbLog" IsReadOnly="True" TextWrapping="Wrap" Height="220" VerticalScrollBarVisibility="Auto" FontFamily="Consolas, Microsoft JhengHei UI" FontSize="12"/>
          <Button x:Name="btnOpenLog" Content="打開完整紀錄" HorizontalAlignment="Left"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="⑨ 設定備份（匯出／匯入）"/>
          <WrapPanel><Button x:Name="btnExport" Content="匯出設定"/><Button x:Name="btnImport" Content="匯入設定"/></WrapPanel>
          <TextBlock Style="{StaticResource Sub}" Text="匯出的檔案不含 Gemini Key。"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="☕ 支持開發・回報問題"/>
          <TextBlock Style="{StaticResource Sub}" Text="本工具永久免費、不鎖功能。大部分改進來自網友回報；覺得好用的話，歡迎請開發者喝杯咖啡，讓工具繼續更新。"/>
          <WrapPanel><Button x:Name="btnSupport" Content="☕ 支持開發（贊助）"/><Button x:Name="btnBug" Content="🐞 回報 bug"/><Button x:Name="btnIdea" Content="💡 提功能建議"/></WrapPanel>
        </StackPanel></Border>

      </StackPanel>
    </ScrollViewer>
  </DockPanel>
</Window>
'@
$win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
$ui = @{}
$xaml.SelectNodes('//*[@*[local-name()="Name"]]') | ForEach-Object { $n = $_.Attributes | Where-Object { $_.LocalName -eq 'Name' } | Select-Object -First 1; $ui[$n.Value] = $win.FindName($n.Value) }
$ui.txtVer.Text = "電腦版 v$Version"
$Brush = New-Object System.Windows.Media.BrushConverter

function Toast($msg) { [System.Windows.MessageBox]::Show($win, $msg, 'LINE AI 回覆', 'OK', 'Information') | Out-Null }
function J($v) { if ($null -eq $v) { '' } else { [string]$v } }
function ListToText($a, $sep) { (@($a) | Where-Object { $_ -ne $null -and "$_" -ne '' }) -join $sep }
function TextToList($t) { @(($t -split '[,，、\r\n]+') | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }

# ---------- 設定 → 畫面 ----------
function LoadUi {
  $script:Cfg = Get-Content -Raw -Encoding UTF8 $CfgPath | ConvertFrom-Json
  $c = $script:Cfg
  $ui.rbOllama.IsChecked = ($c.provider -ne 'gemini'); $ui.rbGemini.IsChecked = ($c.provider -eq 'gemini')
  $ui.tbOllamaModel.Text = J $c.ollama_model; $ui.pbKey.Password = J $c.api_key; $ui.tbGeminiModel.Text = J $c.model
  $ui.rbDraft.IsChecked = ($c.mode -ne 'auto'); $ui.rbAuto.IsChecked = ($c.mode -eq 'auto')
  $ui.tbPersona.Text = J $c.persona
  $ui.tbChecklist.Text = ListToText $c.job_checklist "`r`n"
  $ui.tbOnly.Text = ListToText $c.only_reply ', '
  $ui.tbNever.Text = ListToText $c.never_reply ', '
  $q = @(); if ($c.quick_replies) { foreach ($p in $c.quick_replies.PSObject.Properties) { $q += "$($p.Name) = $($p.Value)" } }
  $ui.tbQuick.Text = $q -join "`r`n"
  $ui.tbHandoff.Text = ListToText $c.handoff_keywords ', '
  $ui.cbAck.IsChecked = [bool]$c.handoff_ack; $ui.tbAck.Text = J $c.handoff_ack
  $ui.tbQuiet.Text = J $c.quiet_minutes
  $ui.cbGuard.IsChecked = [bool]$c.reply_guard; $ui.cbFront.IsChecked = [bool]$c.skip_when_line_in_front
  $ui.tbMax.Text = J $c.max_per_contact_10min; $ui.tbWait.Text = J $c.wait_seconds
}
# ---------- 畫面 → 設定 ----------
function SaveUi {
  $c = $script:Cfg
  function SetP($k, $v) { if ($c.PSObject.Properties.Name -contains $k) { $c.$k = $v } else { $c | Add-Member -NotePropertyName $k -NotePropertyValue $v } }
  SetP 'provider' $(if ($ui.rbGemini.IsChecked) { 'gemini' } else { 'ollama' })
  SetP 'ollama_model' $ui.tbOllamaModel.Text.Trim()
  SetP 'api_key' $ui.pbKey.Password.Trim()
  SetP 'model' $ui.tbGeminiModel.Text.Trim()
  SetP 'mode' $(if ($ui.rbAuto.IsChecked) { 'auto' } else { 'draft' })
  SetP 'persona' $ui.tbPersona.Text.Trim()
  SetP 'job_checklist' @(($ui.tbChecklist.Text -split '[\r\n]+') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
  SetP 'only_reply' (TextToList $ui.tbOnly.Text)
  SetP 'never_reply' (TextToList $ui.tbNever.Text)
  $qr = [ordered]@{}
  foreach ($line in ($ui.tbQuick.Text -split '[\r\n]+')) { $i = $line.IndexOf('='); if ($i -gt 0) { $k = $line.Substring(0, $i).Trim(); $v = $line.Substring($i + 1).Trim(); if ($k -and $v) { $qr[$k] = $v } } }
  SetP 'quick_replies' ([pscustomobject]$qr)
  SetP 'handoff_keywords' (TextToList $ui.tbHandoff.Text)
  SetP 'handoff_ack' $(if ($ui.cbAck.IsChecked) { $ui.tbAck.Text.Trim() } else { '' })
  $n = 0; SetP 'quiet_minutes' $(if ([int]::TryParse($ui.tbQuiet.Text, [ref]$n)) { [Math]::Max(0, $n) } else { 30 })
  SetP 'reply_guard' ([bool]$ui.cbGuard.IsChecked)
  SetP 'skip_when_line_in_front' ([bool]$ui.cbFront.IsChecked)
  SetP 'max_per_contact_10min' $(if ([int]::TryParse($ui.tbMax.Text, [ref]$n)) { [Math]::Max(1, $n) } else { 4 })
  SetP 'wait_seconds' $(if ([int]::TryParse($ui.tbWait.Text, [ref]$n)) { [Math]::Max(0, $n) } else { 10 })
  ($c | ConvertTo-Json -Depth 6) | Set-Content -Path $CfgPath -Encoding UTF8
}

# ---------- 狀態 ----------
function MonitorProc {
  if (-not (Test-Path $PidPath)) { return $null }
  $id = 0; [void][int]::TryParse((Get-Content $PidPath -ErrorAction SilentlyContinue | Select-Object -First 1), [ref]$id)
  if ($id -le 0) { return $null }
  $p = Get-Process -Id $id -ErrorAction SilentlyContinue
  if ($p -and $p.ProcessName -match 'powershell') { return $p } else { return $null }
}
function Refresh {
  $line = Get-Process LINE -ErrorAction SilentlyContinue | Select-Object -First 1
  $ui.txtLine.Text = if ($line) { "✅ 有偵測到 LINE 電腦版（版本 $($line.MainModule.FileVersionInfo.FileVersion)）" } else { "❌ 沒有偵測到 LINE 電腦版，請先打開並登入" }
  $m = MonitorProc
  if ($m) { $ui.txtRun.Text = "🟢 監看中（模式：$(if ($script:Cfg.mode -eq 'auto') {'全自動送出'} else {'擬稿'})）"; $ui.btnRun.Content = '■ 停止監看'; $ui.btnRun.Background = $Brush.ConvertFromString('#C0504D') }
  else { $ui.txtRun.Text = '⚪ 已停止'; $ui.btnRun.Content = '▶ 開始監看'; $ui.btnRun.Background = $Brush.ConvertFromString('#3A7BD5') }
  try {
    $st = Get-Content -Raw -Encoding UTF8 $StatePath -ErrorAction Stop | ConvertFrom-Json
    $now = Get-Date; $list = @()
    foreach ($p in $st.muted.PSObject.Properties) { $u = [datetime]$p.Value; if ($u -gt $now) { $list += "$($p.Name)（剩 $([int]($u - $now).TotalMinutes + 1) 分）" } }
    $ui.txtMuted.Text = if ($list.Count) { '真人接手中（AI 安靜）：' + ($list -join '、') } else { '目前沒有安靜中的對話' }
  } catch { $ui.txtMuted.Text = '目前沒有安靜中的對話' }
  if (Test-Path $LogPath) {
    $tail = Get-Content -Encoding UTF8 $LogPath -Tail 60 | Where-Object { $_ -notmatch '｜未讀' }
    $txt = ($tail -join "`r`n")
    if ($ui.tbLog.Text -ne $txt) { $ui.tbLog.Text = $txt; $ui.tbLog.ScrollToEnd() }
  }
}

# ---------- 按鈕 ----------
$ui.btnSave.Add_Click({ SaveUi; Toast '設定已儲存。監看中的話，下一輪就會套用。' })
$ui.btnOpenLine.Add_Click({
  $l = Join-Path $env:LOCALAPPDATA 'LINE\bin\LineLauncher.exe'
  if (Test-Path $l) { Start-Process $l } else { Toast '找不到 LINE 電腦版，請先到 LINE 官網下載安裝。' }
})
$ui.btnSelfTest.Add_Click({ SaveUi; $ui.txtTest.Text = '自我測試中…（結果看 ⑧ 最近事件）'; RunMain '-SelfTest' | Out-Null })
$script:TestProc = $null; $script:TestStart = $null
$ui.btnTestAI.Add_Click({
  if ($script:TestProc -and -not $script:TestProc.HasExited) { return }
  SaveUi; $ui.txtTest.Text = 'AI 思考中…（第一次要載入模型，可能要等 1～2 分鐘）'
  Remove-Item (Join-Path $Here 'testai.txt') -ErrorAction SilentlyContinue
  $script:TestStart = Get-Date
  $script:TestProc = RunMain '-TestAI'
})
function CheckTest {
  if (-not $script:TestProc) { return }
  $out = Join-Path $Here 'testai.txt'
  if ($script:TestProc.HasExited) {
    $ui.txtTest.Text = if (Test-Path $out) { 'AI 回覆：' + (Get-Content -Raw -Encoding UTF8 $out).Trim() } else { '測試失敗，請看 ⑧ 最近事件' }
    $script:TestProc = $null
  } else { $ui.txtTest.Text = "AI 思考中…（已等 $([int]((Get-Date) - $script:TestStart).TotalSeconds) 秒）" }
}
$ui.btnPull.Add_Click({
  SaveUi
  $m = $ui.tbOllamaModel.Text.Trim(); if (-not $m) { $m = 'qwen2.5:7b' }
  Start-Process cmd -ArgumentList "/c echo 正在下載本地模型 $m ... & ollama pull $m & echo. & echo 下載完成，可以關閉這個視窗 & pause"
})
$ui.btnUnmute.Add_Click({
  try { $st = Get-Content -Raw -Encoding UTF8 $StatePath | ConvertFrom-Json; $st.muted = [pscustomobject]@{}; ($st | ConvertTo-Json -Depth 4) | Set-Content $StatePath -Encoding UTF8 } catch {}
  Refresh; Toast '已全部恢復 AI 自動回覆。'
})
$ui.btnRun.Add_Click({
  $m = MonitorProc
  if ($m) { Stop-Process -Id $m.Id -Force -ErrorAction SilentlyContinue; Remove-Item $PidPath -ErrorAction SilentlyContinue }
  else { SaveUi; RunMain '' | Out-Null; Start-Sleep -Milliseconds 800 }
  Refresh
})
$ui.btnOpenLog.Add_Click({ if (Test-Path $LogPath) { Start-Process notepad $LogPath } })
$ui.btnExport.Add_Click({
  SaveUi
  $d = New-Object System.Windows.Forms.SaveFileDialog; $d.Filter = '設定檔 (*.json)|*.json'; $d.FileName = 'LINE-AI-PC-設定備份.json'
  if ($d.ShowDialog() -eq 'OK') { $c = Get-Content -Raw -Encoding UTF8 $CfgPath | ConvertFrom-Json; $c.api_key = ''; ($c | ConvertTo-Json -Depth 6) | Set-Content $d.FileName -Encoding UTF8; Toast '已匯出（不含 Gemini Key）。' }
})
$ui.btnImport.Add_Click({
  $d = New-Object System.Windows.Forms.OpenFileDialog; $d.Filter = '設定檔 (*.json)|*.json'
  if ($d.ShowDialog() -eq 'OK') {
    try { $n = Get-Content -Raw -Encoding UTF8 $d.FileName | ConvertFrom-Json; $n.api_key = $script:Cfg.api_key; ($n | ConvertTo-Json -Depth 6) | Set-Content $CfgPath -Encoding UTF8; LoadUi; Toast '已匯入設定。' }
    catch { Toast '這個檔案不是正確的設定檔。' }
  }
})
$ui.btnSupport.Add_Click({ Start-Process 'https://steve19860004.github.io/timeline-macrodroid-guide/support.html?app=linepc' })
$ui.btnBug.Add_Click({ Start-Process 'https://github.com/steve19860004/line-pc-reply/issues/new' })
$ui.btnIdea.Add_Click({ Start-Process 'https://github.com/steve19860004/line-pc-reply/issues/new' })

LoadUi
Refresh
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.Add_Tick({ Refresh; CheckTest })
$timer.Start()
[void]$win.ShowDialog()
