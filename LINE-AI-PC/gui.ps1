# LINE AI 回覆 電腦版 — 設定與控制視窗（版面比照手機版）
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms

$Here = $PSScriptRoot
$Main = Join-Path $Here 'line_ai_pc.ps1'
$CfgPath = Join-Path $Here '設定.json'
$LogPath = Join-Path $Here '紀錄.txt'
$PidPath = Join-Path $Here 'monitor.pid'
$StatePath = Join-Path $Here 'state.json'
$Version = '1.8.0'
. (Join-Path $Here 'gdrive.ps1')   # Google 帳號登入與同步
function Log($s) { }   # decision.ps1 會用到；視窗這邊不寫紀錄
. (Join-Path $Here 'decision.ps1')  # 分流預設清單、客人資料
. (Join-Path $Here 'agree.ps1')
. (Join-Path $Here 'history.ps1')   # 每位聯絡人的對話記錄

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
          <TextBlock x:Name="txtIndustry" Style="{StaticResource Sub}"/>
          <DockPanel Margin="0,0,0,6"><Button x:Name="btnIndustry" DockPanel.Dock="Right" Content="🏷️ 套用" Margin="8,2,0,2"/><ComboBox x:Name="cbIndustry" Margin="0,2,0,2"/></DockPanel>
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
          <CheckBox x:Name="cbWelcome" Content="👋 新朋友第一次傳訊息，先回歡迎語"/>
          <TextBox x:Name="tbWelcome" TextWrapping="Wrap"/>
          <CheckBox x:Name="cbAway" Content="🚗 外出／忙碌模式（所有人一律回下面這句，不用 AI）"/>
          <TextBox x:Name="tbAway" TextWrapping="Wrap"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="🧭 決策模型分流（Gemini Decision 2）"/>
          <TextBlock Style="{StaticResource Sub}" Text="訊息先快速分類：急件馬上響鈴提醒、優先處理；閒聊、廣告不送 AI。分類失敗或超過 2 秒，自動改用原本流程。要填 Gemini API Key（② AI 設定）。"/>
          <CheckBox x:Name="cbDec" Content="開啟決策模型分流"/>
          <TextBlock x:Name="txtDec" TextWrapping="Wrap"/>
          <TextBlock Style="{StaticResource Sub}" Foreground="#E8A33D" Text="⚠️ Gemini API 免費層送出的內容，依 Google 條款可能被用來改善 Google 產品；付費層（有綁帳單）不會。請選一個才會啟用："/>
          <WrapPanel><RadioButton x:Name="rbTierPaid" GroupName="tier" Content="我的 Key 是付費層"/><RadioButton x:Name="rbTierFree" GroupName="tier" Content="用免費層（了解風險）"/></WrapPanel>
          <CheckBox x:Name="cbDecLocal" Content="用本地模型回覆時也用分流（訊息會送到 Google 分類）"/>
          <WrapPanel>
            <TextBlock Text="急件門檻 %" VerticalAlignment="Center" Margin="0,0,6,0"/><TextBox x:Name="tbDecUrg" Width="60"/>
            <TextBlock Text="　略過門檻 %" VerticalAlignment="Center" Margin="0,0,6,0"/><TextBox x:Name="tbDecSkip" Width="60"/>
          </WrapPanel>
          <TextBlock Style="{StaticResource Sub}" Text="分類清單（每行：名稱｜急件／回覆／略過｜說明）"/>
          <TextBox x:Name="tbDecCats" AcceptsReturn="True" TextWrapping="Wrap" MinHeight="90"/>
          <WrapPanel><Button x:Name="btnDecReset" Content="還原預設七類"/><Button x:Name="btnDecTest" Content="🧪 跑 35 則驗收測試"/></WrapPanel>
          <TextBlock x:Name="txtDecStats" Style="{StaticResource Sub}"/>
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
          <CheckBox x:Name="cbGuard" Content="🛡️ AI 回覆安全檢查（金額、匯款、連結、沒確認的時間 → 改擬稿）"/>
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
          <TextBlock Style="{StaticResource CardTitle}" Text="📚 每位聯絡人的對話記錄"/>
          <CheckBox x:Name="cbHist" Content="擬稿時參考以前的對話（會自動累積）"/>
          <TextBlock x:Name="txtHist" Style="{StaticResource Sub}"/>
          <WrapPanel><Button x:Name="btnHistRead" Content="📚 讀取所有聯絡人的對話"/><Button x:Name="btnHistImport" Content="匯入 LINE 聊天記錄（.txt）"/><Button x:Name="btnHistClear" Content="清除全部"/></WrapPanel>
          <TextBlock Style="{StaticResource Sub}" Text="記錄只存在這台電腦，不會同步。擬稿時只挑相關的幾段給 AI；用 Gemini 時這幾段會送到 Google，用本地模型就不會離開電腦。群組、不回名單和有未讀的對話不會讀取。想要更早的紀錄：在 LINE 電腦版打開對話 → 右上角 ⋮ → 儲存聊天，再匯入。"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="⑧ 最近事件"/>
          <TextBox x:Name="tbLog" IsReadOnly="True" TextWrapping="Wrap" Height="220" VerticalScrollBarVisibility="Auto" FontFamily="Consolas, Microsoft JhengHei UI" FontSize="12"/>
          <Button x:Name="btnOpenLog" Content="打開完整紀錄" HorizontalAlignment="Left"/>
        </StackPanel></Border>

        <Border Style="{StaticResource Card}"><StackPanel>
          <TextBlock Style="{StaticResource CardTitle}" Text="⑨ Google 帳號同步・設定備份"/>
          <TextBlock x:Name="txtGoogle" Text="Google 帳號：未登入"/>
          <TextBlock x:Name="txtGoogleSub" Style="{StaticResource Sub}" Text="用 Google 帳號登入後，電腦版和手機版會自動同步同一份設定。不需要裝 Google 雲端硬碟；只會存取本工具自己的設定檔，看不到你雲端硬碟裡的其他檔案。Gemini Key 不會上傳。"/>
          <WrapPanel><Button x:Name="btnGLogin" Style="{StaticResource Primary}" Content="🔑 用 Google 帳號登入"/><Button x:Name="btnGPush" Content="⬆️ 上傳到雲端"/><Button x:Name="btnGPull" Content="⬇️ 從雲端下載"/><Button x:Name="btnGLogout" Content="登出"/></WrapPanel>
          <CheckBox x:Name="cbGAuto" Content="自動同步（開啟時下載、儲存設定時上傳、監看中每 5 分鐘檢查一次）"/>
          <CheckBox x:Name="cbCust" Content="擬稿時參考手機同步過來的客人資料（冷氣師傅助手等）"/>
          <TextBlock x:Name="txtCust" Style="{StaticResource Sub}"/>
          <TextBlock Style="{StaticResource Sub}" Text="和手機版分工（要登入同一個 Google 帳號）：電腦先回，電腦沒回成才由手機補位，避免同一則回兩次。「全自動送出／擬稿」每台裝置各自設定，不會同步。"/>
          <TextBlock Style="{StaticResource Sub}" Text="────── 手動備份（用 Google 雲端硬碟電腦版資料夾或檔案）──────"/>
          <TextBlock x:Name="txtDrive" Style="{StaticResource Sub}"/>
          <WrapPanel><Button x:Name="btnCloudSave" Style="{StaticResource Primary}" Content="☁️ 備份到 Google 雲端"/><Button x:Name="btnCloudLoad" Content="☁️ 從 Google 雲端還原"/></WrapPanel>
          <CheckBox x:Name="cbAutoCloud" Content="每次儲存設定時，自動備份到 Google 雲端"/>
          <WrapPanel><Button x:Name="btnExport" Content="匯出成檔案"/><Button x:Name="btnImport" Content="從檔案匯入"/><Button x:Name="btnGetDrive" Content="安裝 Google 雲端硬碟電腦版"/></WrapPanel>
          <TextBlock Style="{StaticResource Sub}" Text="手機版「LINE AI 回覆」⑨ 也能存到 Google 雲端、從同一個檔案匯入，人設、關鍵字回覆、轉真人、不回名單等設定一次兩邊通用。備份檔不含 Gemini Key。"/>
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

# ---------- Google 雲端硬碟（電腦版）與手機共用格式 ----------
function DriveDir {
  $cands = @()
  foreach ($d in (Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) { $cands += (Join-Path $d.Root '我的雲端硬碟'); $cands += (Join-Path $d.Root 'My Drive') }
  $cands += (Join-Path $env:USERPROFILE 'Google Drive\我的雲端硬碟'); $cands += (Join-Path $env:USERPROFILE 'Google Drive\My Drive'); $cands += (Join-Path $env:USERPROFILE 'Google Drive')
  foreach ($c in $cands) { if ($c -and (Test-Path $c)) { return $c } }
  return $null
}
function CloudFile { $d = DriveDir; if (-not $d) { return $null }; $f = Join-Path $d 'LINE AI 回覆'; if (-not (Test-Path $f)) { New-Item -ItemType Directory -Path $f | Out-Null }; return (Join-Path $f 'LINE-AI-設定.json') }
function WriteShared($path) { ((ToShared $script:Cfg) | ConvertTo-Json -Depth 6) | Set-Content -Path $path -Encoding UTF8 }
function ReadShared($path) {
  $o = (Get-Content -Raw -Encoding UTF8 $path).TrimStart([char]0xFEFF) | ConvertFrom-Json
  FromShared $o $script:Cfg
  ($script:Cfg | ConvertTo-Json -Depth 6) | Set-Content -Path $CfgPath -Encoding UTF8
}

# ---------- 行業範本（和手機版同一套）----------
$Industries = @(
  @{ id='general'; name='通用（個人、小店）'; ask=@('需求內容','方便聯絡或處理的時間'); ack='好的，已經通知本人，請稍等一下，會親自回覆您🙏' }
  @{ id='onsite';  name='到府服務（冷氣、水電、清潔、搬家、修繕）'; ask=@('地址或地區','要處理的項目與狀況（可請對方傳照片）','設備品牌或數量','方便到府的時間'); ack='好的，已經通知師傅本人，請稍等一下，會親自回覆您🙏' }
  @{ id='beauty';  name='美業（美髮、美甲、美睫、按摩）'; ask=@('想做的項目','想預約的日期與時段','有沒有指定設計師','是不是第一次來'); ack='好的，已經通知老師本人，請稍等一下，會親自回覆您💕' }
  @{ id='food';    name='餐飲（訂位、外帶、外燴）'; ask=@('人數','日期與時間','內用或外帶','特殊需求（素食、過敏、包廂）'); ack='好的，已經通知店家，請稍等一下，會親自回覆您🙏' }
  @{ id='class';   name='補習、家教、課程'; ask=@('學生年級或程度','想上的科目或課程','可以上課的時段','線上或實體'); ack='好的，已經通知老師本人，請稍等一下，會親自回覆您🙏' }
  @{ id='trade';   name='買賣、網拍、二手'; ask=@('想買的商品與數量','規格或顏色','取貨或寄送方式','地區'); ack='好的，已經通知賣家本人，請稍等一下，會親自回覆您🙏' }
  @{ id='sales';   name='業務（保險、房仲、汽車、貸款）'; ask=@('想了解的商品或物件','預算或需求重點','方便聯絡的時間'); ack='好的，已經通知本人，請稍等一下，會親自回覆您🙏' }
)
function IndustryPersona($i) { "你是我的 LINE AI 小幫手（行業：$($i.name)）。先自然表明是 AI 小幫手、本人看到會親自回覆。用繁體中文、親切口氣，簡短一到兩句。不知道的事不要亂編；不要報確切價格、不要承諾時間或折扣，那些留給本人。看不懂或與這個行業無關的訊息就回 SKIP。" }
foreach ($i in $Industries) { [void]$ui.cbIndustry.Items.Add($i.name) }
function ShowIndustry {
  $cur = $Industries | Where-Object { $_.id -eq $script:Cfg.industry } | Select-Object -First 1
  $ui.txtIndustry.Text = if ($cur) { "行業範本：$($cur.name)" } else { '還沒選行業範本：第一次使用建議先選一個，會自動帶入人設、要收集的資料和轉真人回覆。' }
  if ($cur) { $ui.cbIndustry.SelectedIndex = [array]::IndexOf(@($Industries | ForEach-Object { $_.id }), $cur.id) }
}
$ui.btnIndustry.Add_Click({
  $k = $ui.cbIndustry.SelectedIndex; if ($k -lt 0) { Toast '請先在左邊選一個行業。'; return }
  $i = $Industries[$k]
  $r = [System.Windows.MessageBox]::Show($win, "套用「$($i.name)」？`n`n會換掉：AI 人設、接案要收集的資料、轉真人時先回的那句話。`n`n關鍵字自動回、名單、Key 等其他設定不會動。", 'LINE AI 回覆', 'OKCancel', 'Question')
  if ($r -ne 'OK') { return }
  $ui.tbPersona.Text = IndustryPersona $i
  $ui.tbChecklist.Text = ($i.ask -join "`r`n")
  $ui.cbAck.IsChecked = $true; $ui.tbAck.Text = $i.ack
  SaveUi
  if ($script:Cfg.PSObject.Properties.Name -contains 'industry') { $script:Cfg.industry = $i.id } else { $script:Cfg | Add-Member -NotePropertyName industry -NotePropertyValue $i.id }
  ($script:Cfg | ConvertTo-Json -Depth 6) | Set-Content -Path $CfgPath -Encoding UTF8
  ShowIndustry; Toast "已套用：$($i.name)"
})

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
  $ui.cbAutoCloud.IsChecked = [bool]$c.auto_cloud_backup
  $ui.cbWelcome.IsChecked = [bool]$c.welcome_enabled; $ui.tbWelcome.Text = J $c.welcome_text
  $ui.cbAway.IsChecked = [bool]$c.away_enabled; $ui.tbAway.Text = J $c.away_text
  $ui.cbDec.IsChecked = [bool]$c.decision_enabled
  $ui.rbTierPaid.IsChecked = ($c.decision_tier -eq 'paid'); $ui.rbTierFree.IsChecked = ($c.decision_tier -eq 'free')
  $ui.cbDecLocal.IsChecked = [bool]$c.decision_with_local
  $ui.tbDecUrg.Text = J $c.decision_urgent_th; $ui.tbDecSkip.Text = J $c.decision_skip_th
  $ui.tbDecCats.Text = if ($c.decision_cats -and -not (DecIsOldDefault $c.decision_cats)) { [string]$c.decision_cats } else { $DecDefaultCats.Trim() }
  $ui.cbCust.IsChecked = ($c.use_customer_ctx -ne $false)
  $ui.cbHist.IsChecked = ($c.use_history -ne $false); ShowHist
  ShowDec
  ShowIndustry
  $d = DriveDir
  $ui.txtDrive.Text = if ($d) { "✅ 找到 Google 雲端硬碟：$d\LINE AI 回覆\LINE-AI-設定.json" } else { '⚠️ 這台電腦沒有安裝 Google 雲端硬碟電腦版，雲端備份要先安裝（下方按鈕），或用「匯出成檔案」手動上傳。' }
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
  SetP 'auto_cloud_backup' ([bool]$ui.cbAutoCloud.IsChecked)
  SetP 'welcome_enabled' ([bool]$ui.cbWelcome.IsChecked); SetP 'welcome_text' $ui.tbWelcome.Text.Trim()
  SetP 'away_enabled' ([bool]$ui.cbAway.IsChecked); SetP 'away_text' $ui.tbAway.Text.Trim()
  SetP 'decision_enabled' ([bool]$ui.cbDec.IsChecked)
  SetP 'decision_tier' $(if ($ui.rbTierPaid.IsChecked) { 'paid' } elseif ($ui.rbTierFree.IsChecked) { 'free' } else { '' })
  SetP 'decision_with_local' ([bool]$ui.cbDecLocal.IsChecked)
  SetP 'decision_urgent_th' $(if ([int]::TryParse($ui.tbDecUrg.Text, [ref]$n)) { [Math]::Min(99, [Math]::Max(30, $n)) } else { 80 })
  SetP 'decision_skip_th' $(if ([int]::TryParse($ui.tbDecSkip.Text, [ref]$n)) { [Math]::Min(99, [Math]::Max(30, $n)) } else { 85 })
  SetP 'decision_cats' $(if ($ui.tbDecCats.Text.Trim() -eq $DecDefaultCats.Trim()) { '' } else { $ui.tbDecCats.Text.Trim() })
  SetP 'use_customer_ctx' ([bool]$ui.cbCust.IsChecked)
  SetP 'use_history' ([bool]$ui.cbHist.IsChecked)
  ($c | ConvertTo-Json -Depth 6) | Set-Content -Path $CfgPath -Encoding UTF8
  if ($c.auto_cloud_backup) { $f = CloudFile; if ($f) { try { WriteShared $f } catch {} } }
  if ((GSignedIn) -and (GLoad).auto -ne $false) { try { if (GPushIfChanged $c) { $script:GMsg = '已把設定上傳到 Google 雲端' } } catch { $script:GMsg = '上傳失敗：' + (GErrText $_.Exception.Message) }; ShowGoogle }
}

# ---------- 決策分流狀態 ----------
function ShowDec {
  $why = DecWhy $script:Cfg
  $ui.txtDec.Text = if ($why) { "狀態：暫停 — $why" } else { '狀態：運作中 ✓' }
  $ui.txtDec.Foreground = $Brush.ConvertFromString($(if ($why) { '#E06C6C' } else { '#7FD48A' }))
  $st = DecStats; $m = (Get-Date).ToString('yyyyMM')
  $n = [long]$st."n_$m"; $f = [long]$st."fail_$m"; $avg = if ([long]$st.ms_n) { [int]([long]$st.ms_sum / [long]$st.ms_n) } else { 0 }
  $ui.txtDecStats.Text = "本月分流呼叫：約 $n 次（失敗 $f 次）・平均 $avg 毫秒。分類結果寫在 ⑧ 最近事件。"
  $cp = Join-Path $Here 'customers.json'
  $ui.txtCust.Text = if (Test-Path $cp) { try { $k = @((Get-Content -Raw -Encoding UTF8 $cp | ConvertFrom-Json).customers.PSObject.Properties).Count; "已從手機同步 $k 位客人的資料（$((Get-Item $cp).LastWriteTime.ToString('M/d HH:mm'))）" } catch { '' } } else { '還沒有客人資料：手機版要登入同一個 Google 帳號，並在 ⑨ 打開「把客人資料同步給電腦版」。' }
}
$script:HistProc = $null
function ShowHist { $h = HistStats; $ui.txtHist.Text = if ($h.people) { "已記住 $($h.people) 位聯絡人、共 $($h.msgs) 則訊息" } else { '還沒有記錄：按「讀取所有聯絡人的對話」，或讓它在監看時慢慢累積。' } }
function CheckHist {
  if (-not $script:HistProc) { return }
  $f = Join-Path $Here 'history_status.txt'
  $t = if (Test-Path $f) { try { ([IO.File]::ReadAllText($f)).Trim() } catch { '' } } else { '' }
  if ($script:HistProc.HasExited) { $script:HistProc = $null; $ui.btnHistRead.Content = '📚 讀取所有聯絡人的對話'; ShowHist; if ($t) { $ui.txtHist.Text += "`n" + $t } }
  elseif ($t) { $ui.txtHist.Text = $t }
}
$script:DecProc = $null
function CheckDecTest {
  if (-not $script:DecProc -or -not $script:DecProc.HasExited) { return }
  $script:DecProc = $null; $ui.btnDecTest.Content = '🧪 跑 35 則驗收測試'
  $f = Join-Path $Here 'decision_test.txt'
  $rep = if (Test-Path $f) { (Get-Content -Raw -Encoding UTF8 $f).Trim() } else { '測試沒有完成，請看 ⑧ 最近事件' }
  [System.Windows.MessageBox]::Show($win, $rep, '決策分流驗收結果', 'OK', 'Information') | Out-Null
  ShowDec
}

# ---------- Google 帳號同步 ----------
$script:GMsg = ''; $script:GLoginProc = $null
function ShowGoogle {
  $g = GLoad; $in = [bool]$g.refresh
  $ui.txtGoogle.Text = if ($in) { "✅ 已登入 Google：$($g.email)" + $(if ($g.last_sync) { "　（上次同步 $($g.last_sync)）" } else { '' }) } elseif ($script:GLoginProc) { '⏳ 等待你在瀏覽器完成 Google 登入…' } else { 'Google 帳號：未登入' }
  if ($script:GMsg) { $ui.txtGoogle.Text += "`n" + $script:GMsg }
  $ui.btnGLogin.Visibility = if ($in) { 'Collapsed' } else { 'Visible' }
  foreach ($b in @($ui.btnGPush, $ui.btnGPull, $ui.btnGLogout, $ui.cbGAuto)) { $b.Visibility = if ($in) { 'Visible' } else { 'Collapsed' } }
  $ui.cbGAuto.IsChecked = ($g.auto -ne $false)
}
function GDo([scriptblock]$work) {
  $win.Cursor = 'Wait'
  try { $r = @(& $work); $script:GMsg = if ($r.Count) { [string]$r[-1] } else { '' } } catch { $script:GMsg = '失敗：' + (GErrText $_.Exception.Message) } finally { $win.Cursor = $null }
  ShowGoogle
}
function CheckLogin {
  if (-not $script:GLoginProc -or -not $script:GLoginProc.HasExited) { return }
  $script:GLoginProc = $null
  $f = Join-Path $Here 'gdrive_login.txt'
  $r = if (Test-Path $f) { (Get-Content -Raw -Encoding UTF8 $f).Trim() } else { '登入沒有完成' }
  Remove-Item $f -ErrorAction SilentlyContinue
  if ($r -ne 'OK') { $script:GMsg = $r; ShowGoogle; return }
  GDo { if (GPullNow $CfgPath) { LoadUi; '登入成功，已套用雲端上的設定' } else { SaveUi; GPushNow $script:Cfg; '登入成功，已把電腦版設定上傳到雲端' } }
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
  if ($m) { Stop-Process -Id $m.Id -Force -ErrorAction SilentlyContinue; Remove-Item $PidPath -ErrorAction SilentlyContinue; RunMain '-Stopped' | Out-Null }
  else { SaveUi; RunMain '' | Out-Null; Start-Sleep -Milliseconds 800 }
  Refresh
})
$ui.btnOpenLog.Add_Click({ if (Test-Path $LogPath) { Start-Process notepad $LogPath } })
$ui.btnExport.Add_Click({
  SaveUi
  $d = New-Object System.Windows.Forms.SaveFileDialog; $d.Filter = '設定檔 (*.json)|*.json'; $d.FileName = 'LINE-AI-設定.json'
  if ($d.ShowDialog() -eq 'OK') { WriteShared $d.FileName; Toast '已匯出（不含 Gemini Key）。手機版 ⑨「從檔案匯入」也能讀這個檔案。' }
})
$ui.btnHistRead.Add_Click({
  if ($script:HistProc) { try { $script:HistProc.Kill() } catch {}; return }
  SaveUi; Remove-Item (Join-Path $Here 'history_status.txt') -ErrorAction SilentlyContinue
  $script:HistProc = RunMain '-ReadHistory'; $ui.btnHistRead.Content = '■ 停止讀取'; $ui.txtHist.Text = '準備讀取…（這段時間請先不要操作 LINE）'
})
$ui.btnHistImport.Add_Click({
  $d = New-Object System.Windows.Forms.OpenFileDialog; $d.Filter = 'LINE 聊天記錄 (*.txt)|*.txt'; $d.Multiselect = $true
  if ($d.ShowDialog() -ne 'OK') { return }
  $ok = @(); $bad = @()
  foreach ($f in $d.FileNames) { $r = try { HistImport $f } catch { $null }; if ($r) { $ok += "「$($r.name)」$($r.count) 則" } else { $bad += [IO.Path]::GetFileName($f) } }
  ShowHist; Toast ("已匯入：$(if ($ok) { $ok -join '、' } else { '無' })" + $(if ($bad) { "`n看不懂的檔案：$($bad -join '、')" } else { '' }))
})
$ui.btnHistClear.Add_Click({
  if ([System.Windows.MessageBox]::Show($win, '要刪除這台電腦上記住的全部對話嗎？（LINE 裡的對話不受影響）', '清除對話記錄', 'YesNo', 'Question') -eq 'Yes') { Remove-Item -LiteralPath $HistDir -Recurse -Force -ErrorAction SilentlyContinue; ShowHist }
})
$ui.btnImport.Add_Click({
  $d = New-Object System.Windows.Forms.OpenFileDialog; $d.Filter = '設定檔 (*.json)|*.json|所有檔案|*.*'
  $g = DriveDir; if ($g) { $d.InitialDirectory = $g }
  if ($d.ShowDialog() -eq 'OK') { try { ReadShared $d.FileName; LoadUi; Toast '已匯入設定（Gemini Key 保留原本的）。' } catch { Toast '這個檔案不是正確的設定檔。' } }
})
$ui.btnCloudSave.Add_Click({
  SaveUi; $f = CloudFile
  if (-not $f) { Toast '找不到 Google 雲端硬碟資料夾。請先安裝「Google 雲端硬碟電腦版」並登入，或用「匯出成檔案」。'; return }
  WriteShared $f; Toast "已備份到 Google 雲端：`n$f`n`n手機版 ⑨ 按「從檔案匯入」，選 Google 雲端硬碟裡的「LINE AI 回覆 / LINE-AI-設定.json」就能同步。"
})
$ui.btnCloudLoad.Add_Click({
  $f = CloudFile
  if (-not $f -or -not (Test-Path $f)) { Toast '雲端上還沒有備份。可以先在手機版 ⑨ 按「存成檔案」，存到 Google 雲端硬碟的「LINE AI 回覆」資料夾，檔名 LINE-AI-設定.json。'; return }
  try { ReadShared $f; LoadUi; Toast '已從 Google 雲端還原設定。' } catch { Toast '雲端上的檔案讀取失敗。' }
})
$ui.btnGetDrive.Add_Click({ Start-Process 'https://www.google.com/intl/zh-TW/drive/download/' })
$ui.btnSupport.Add_Click({ Start-Process 'https://steve19860004.github.io/timeline-macrodroid-guide/support.html?app=linepc' })
$ui.btnBug.Add_Click({ Start-Process 'https://github.com/steve19860004/line-pc-reply/issues/new' })
$ui.btnIdea.Add_Click({ Start-Process 'https://github.com/steve19860004/line-pc-reply/issues/new' })

$ui.btnDecReset.Add_Click({ $ui.tbDecCats.Text = $DecDefaultCats.Trim() })
$ui.btnDecTest.Add_Click({
  if ($script:DecProc) { return }
  SaveUi; ShowDec
  $why = DecWhy $script:Cfg
  if (-not $script:Cfg.api_key) { Toast '要先在 ② AI 設定填 Gemini API Key。'; return }
  Remove-Item (Join-Path $Here 'decision_test.txt') -ErrorAction SilentlyContinue
  $ui.btnDecTest.Content = '測試中…（約 30 秒）'
  $script:DecProc = RunMain '-DecisionTest'
})
$ui.btnGLogin.Add_Click({
  if ($script:GLoginProc) { return }
  Remove-Item (Join-Path $Here 'gdrive_login.txt') -ErrorAction SilentlyContinue
  $script:GMsg = '會打開瀏覽器：選 Google 帳號 → 勾選「雲端硬碟中的設定資料」那一格 → 按「繼續」。'
  $script:GLoginProc = RunMain '-GoogleLogin'; ShowGoogle
})
$ui.btnGPush.Add_Click({ SaveUi; GDo { GPushNow $script:Cfg; '已上傳到 Google 雲端' } })
$ui.btnGPull.Add_Click({ GDo { if (GPullNow $CfgPath) { LoadUi; '已從 Google 雲端套用設定' } else { '雲端上還沒有設定，先按「上傳到雲端」' } } })
$ui.btnGLogout.Add_Click({ GLogout; $script:GMsg = '已登出'; ShowGoogle })
$ui.cbGAuto.Add_Click({ $g = GLoad; GSet $g 'auto' ([bool]$ui.cbGAuto.IsChecked); GSave $g })

LoadUi
if ((GSignedIn) -and (GLoad).auto -ne $false) { try { $m = GPullIfNewer $CfgPath; if ($m) { $script:GMsg = $m; LoadUi } } catch { $script:GMsg = '同步失敗：' + (GErrText $_.Exception.Message) } }
ShowGoogle
Refresh
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(2)
$timer.Add_Tick({ Refresh; CheckTest; CheckLogin; CheckDecTest; CheckHist })
$timer.Start()
[void]$win.ShowDialog()
