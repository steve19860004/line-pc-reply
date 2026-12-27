# LINE AI 回覆 電腦版 — Google 帳號登入、設定同步（跟手機版共用同一個雲端設定檔）
# 只用 drive.appdata 權限：只能讀寫本工具自己的設定檔，看不到你雲端硬碟的其他檔案。
# 由 gui.ps1 和 line_ai_pc.ps1 以 . 載入；使用前要先設定 $Here。

# 用戶端 ID：正式版由 GitHub Actions 從 Secrets 產生 gdrive_client.ps1（桌面型用戶端，Google 說明此值不視為機密）
$GClientId = ''; $GClientSecret = ''
$gc = Join-Path $Here 'gdrive_client.ps1'; if (Test-Path $gc) { . $gc }
function GAvailable { [bool]$GClientId }
$GScope = 'https://www.googleapis.com/auth/drive.appdata https://www.googleapis.com/auth/userinfo.email'
$GFileName = 'LINE-AI-settings.json'
$GPath = Join-Path $Here 'gdrive.json'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

function GLoad {
  if (Test-Path $GPath) { try { return (Get-Content -Raw -Encoding UTF8 $GPath | ConvertFrom-Json) } catch {} }
  return [pscustomobject]@{ email = ''; refresh = ''; seen_remote = 0; hash = ''; last_sync = ''; auto = $true }
}
function GSave($g) { ($g | ConvertTo-Json -Depth 4) | Set-Content -Path $GPath -Encoding UTF8 }
function GSet($g, $k, $v) { if ($g.PSObject.Properties.Name -contains $k) { $g.$k = $v } else { $g | Add-Member -NotePropertyName $k -NotePropertyValue $v } }
function GSignedIn { [bool]((GLoad).refresh) }
# 長期授權用 Windows 帳號加密保存（換一台電腦或換使用者就解不開）
function GProtect([string]$s) { ConvertTo-SecureString $s -AsPlainText -Force | ConvertFrom-SecureString }
function GUnprotect([string]$s) {
  $ss = ConvertTo-SecureString $s
  [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($ss))
}
function GB64([byte[]]$b) { [Convert]::ToBase64String($b).TrimEnd('=').Replace('+', '-').Replace('/', '_') }
function GRand([int]$n) { $b = New-Object byte[] $n; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); GB64 $b }
function GEnc([string]$s) { [Uri]::EscapeDataString($s) }

# 通用 HTTP（固定用 UTF-8，避免中文亂碼）
function GHttp([string]$method, [string]$url, [string]$token, [string]$ctype, [byte[]]$body) {
  $req = [Net.HttpWebRequest]::Create($url)
  $req.Method = $method; $req.Timeout = 30000
  if ($token) { $req.Headers.Add('Authorization', "Bearer $token") }
  if ($body) { $req.ContentType = $ctype; $req.ContentLength = $body.Length; $s = $req.GetRequestStream(); $s.Write($body, 0, $body.Length); $s.Close() }
  try { $res = $req.GetResponse() } catch [Net.WebException] {
    $code = 0; if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
    throw "GOOGLE_HTTP_$code"
  }
  $rd = New-Object IO.StreamReader($res.GetResponseStream(), [Text.Encoding]::UTF8)
  $t = $rd.ReadToEnd(); $rd.Close(); $res.Close(); return $t
}
function GPostForm([string]$url, $form) {
  $q = ($form.GetEnumerator() | ForEach-Object { "$(GEnc $_.Key)=$(GEnc $_.Value)" }) -join '&'
  (GHttp 'POST' $url $null 'application/x-www-form-urlencoded' ([Text.Encoding]::UTF8.GetBytes($q))) | ConvertFrom-Json
}

# ---------- 登入：開瀏覽器 → 登入完導回本機 127.0.0.1 ----------
function GLogin {
  if (-not (GAvailable)) { return '這個版本沒有帶 Google 登入設定，請到 GitHub Releases 下載正式版' }
  $l = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 0); $l.Start()
  try {
    $redirect = "http://127.0.0.1:$($l.LocalEndpoint.Port)"
    $verifier = GRand 48
    $challenge = GB64 ([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($verifier)))
    $state = GRand 16
    $url = "https://accounts.google.com/o/oauth2/v2/auth?client_id=$(GEnc $GClientId)&redirect_uri=$(GEnc $redirect)&response_type=code&scope=$(GEnc $GScope)&code_challenge=$challenge&code_challenge_method=S256&state=$state&access_type=offline&prompt=consent"
    Start-Process $url
    $code = $null; $err = $null; $deadline = (Get-Date).AddMinutes(5)
    while (-not $code -and -not $err) {
      $left = ($deadline - (Get-Date)).TotalMilliseconds
      if ($left -le 0) { return '等太久沒有完成登入，請再試一次' }
      $t = $l.AcceptTcpClientAsync()
      if (-not $t.Wait([int]$left)) { return '等太久沒有完成登入，請再試一次' }
      $cl = $t.Result; $st = $cl.GetStream()
      $rd = New-Object IO.StreamReader($st, [Text.Encoding]::ASCII)
      $line = $rd.ReadLine(); $path = ($line -split ' ')[1]
      $qs = @{}; if ($path -match '\?(.*)$') { foreach ($p in ($Matches[1] -split '&')) { $kv = $p -split '=', 2; if ($kv.Count -eq 2) { $qs[$kv[0]] = [Uri]::UnescapeDataString($kv[1]) } } }
      $msg = ''
      if ($qs['state'] -eq $state) {
        $code = $qs['code']; if (-not $code) { $err = if ($qs['error']) { $qs['error'] } else { '沒有拿到授權' } }
        $msg = if ($code) { '✅ 登入完成，請回到「LINE AI 回覆 電腦版」。這個分頁可以關掉了。' } else { "❌ 登入沒有完成（$err），請回到程式再試一次。" }
      }
      $html = [Text.Encoding]::UTF8.GetBytes("<html><head><meta charset='utf-8'></head><body style='font-family:Microsoft JhengHei,sans-serif;font-size:20px;padding:32px'>$msg</body></html>")
      $hdr = [Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: $($html.Length)`r`nConnection: close`r`n`r`n")
      $st.Write($hdr, 0, $hdr.Length); $st.Write($html, 0, $html.Length); $st.Flush(); $cl.Close()
    }
  } finally { $l.Stop() }
  if (-not $code) { if ($err -eq 'access_denied') { return '你取消了登入' } else { return "登入失敗：$err" } }
  try {
    $tok = GPostForm 'https://oauth2.googleapis.com/token' @{ code = $code; client_id = $GClientId; client_secret = $GClientSecret; redirect_uri = $redirect; grant_type = 'authorization_code'; code_verifier = $verifier }
  } catch { return "登入失敗：$($_.Exception.Message)" }
  if ("$($tok.scope)" -notmatch 'drive\.appdata') { return '登入時沒有勾選「Google 雲端硬碟中的設定資料」那一格，請再登入一次並勾選' }
  if (-not $tok.refresh_token) { return 'Google 沒有給長期授權，請再登入一次' }
  $mail = ''; try { $mail = (GHttp 'GET' 'https://www.googleapis.com/oauth2/v2/userinfo' $tok.access_token $null $null | ConvertFrom-Json).email } catch {}
  $g = GLoad
  GSet $g 'refresh' (GProtect $tok.refresh_token); GSet $g 'email' $mail
  GSet $g 'access' $tok.access_token; GSet $g 'exp' ((Get-Date).AddSeconds([int]$tok.expires_in - 60).ToString('o'))
  GSet $g 'seen_remote' 0; GSet $g 'hash' ''
  GSave $g
  return $null
}

function GLogout {
  $g = GLoad
  if ($g.refresh) { try { GPostForm 'https://oauth2.googleapis.com/revoke' @{ token = (GUnprotect $g.refresh) } | Out-Null } catch {} }
  if (Test-Path $GPath) { Remove-Item $GPath -Force }
}

function GToken {
  $g = GLoad
  if (-not $g.refresh) { throw '還沒登入 Google' }
  if ($g.access -and $g.exp -and ([datetime]$g.exp) -gt (Get-Date)) { return $g.access }
  try {
    $tok = GPostForm 'https://oauth2.googleapis.com/token' @{ client_id = $GClientId; client_secret = $GClientSecret; refresh_token = (GUnprotect $g.refresh); grant_type = 'refresh_token' }
  } catch {
    if ("$($_.Exception.Message)" -match 'GOOGLE_HTTP_(400|401)') { GSet $g 'refresh' ''; GSave $g; throw 'Google 授權已失效，請重新登入' }
    throw '連不上 Google，請檢查網路'
  }
  GSet $g 'access' $tok.access_token; GSet $g 'exp' ((Get-Date).AddSeconds([int]$tok.expires_in - 60).ToString('o')); GSave $g
  return $tok.access_token
}

function GFind($tk) {
  $q = GEnc "name='$GFileName' and trashed=false"
  $r = GHttp 'GET' "https://www.googleapis.com/drive/v3/files?spaces=appDataFolder&q=$q&fields=files(id,modifiedTime)&orderBy=modifiedTime%20desc" $tk $null $null | ConvertFrom-Json
  $f = @($r.files) | Select-Object -First 1
  if (-not $f) { return $null }
  return [pscustomobject]@{ id = $f.id; modified = ([datetime]$f.modifiedTime).ToUniversalTime().Ticks }
}
function GDownloadRaw($tk, $id) { (GHttp 'GET' "https://www.googleapis.com/drive/v3/files/$id`?alt=media" $tk $null $null).TrimStart([char]0xFEFF) }

# 上傳：讀雲端舊檔，把電腦版欄位蓋上去（手機版專用的欄位保留）
function GUpload($shared) {
  $tk = GToken; $r = GFind $tk
  $m = [ordered]@{}
  if ($r) { try { $old = GDownloadRaw $tk $r.id | ConvertFrom-Json; foreach ($p in $old.PSObject.Properties) { $m[$p.Name] = $p.Value } } catch {} }
  foreach ($k in $shared.Keys) { $m[$k] = $shared[$k] }
  $m.Remove('apiKey'); $m.Remove('autoSend'); $m['updatedBy'] = 'pc'; $m['updatedAt'] = [long]([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds())
  $body = [Text.Encoding]::UTF8.GetBytes(($m | ConvertTo-Json -Depth 8))
  if ($r) {
    $res = GHttp 'PATCH' "https://www.googleapis.com/upload/drive/v3/files/$($r.id)?uploadType=media&fields=modifiedTime" $tk 'application/json; charset=utf-8' $body
  } else {
    $b = 'lineai' + (GRand 8)
    $meta = '{"name":"' + $GFileName + '","parents":["appDataFolder"]}'
    $pre = [Text.Encoding]::UTF8.GetBytes("--$b`r`nContent-Type: application/json; charset=UTF-8`r`n`r`n$meta`r`n--$b`r`nContent-Type: application/json`r`n`r`n")
    $post = [Text.Encoding]::UTF8.GetBytes("`r`n--$b--`r`n")
    $all = New-Object byte[] ($pre.Length + $body.Length + $post.Length)
    [Array]::Copy($pre, 0, $all, 0, $pre.Length); [Array]::Copy($body, 0, $all, $pre.Length, $body.Length); [Array]::Copy($post, 0, $all, $pre.Length + $body.Length, $post.Length)
    $res = GHttp 'POST' 'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart&fields=modifiedTime' $tk "multipart/related; boundary=$b" $all
  }
  return ([datetime](($res | ConvertFrom-Json).modifiedTime)).ToUniversalTime().Ticks
}

# ---------- 電腦版設定 ↔ 手機版共用格式 ----------
function ToShared($c) {
  $kw = @(); if ($c.quick_replies) { foreach ($p in $c.quick_replies.PSObject.Properties) { $kw += "$($p.Name)=$($p.Value)" } }
  [ordered]@{
    v = 1; source = 'line-pc-reply'; industry = [string]$c.industry
    persona = [string]$c.persona
    onlyWhitelist = (@($c.only_reply).Count -gt 0); whitelist = @($c.only_reply)
    blacklist = @($c.never_reply)
    kwEnabled = ($kw.Count -gt 0); kwRules = ($kw -join "`n")
    handoffEnabled = (@($c.handoff_keywords).Count -gt 0); handoffKeywords = (@($c.handoff_keywords) -join ',')
    handoffAck = [bool]$c.handoff_ack; handoffAckText = [string]$c.handoff_ack; handoffMinutes = [int]$c.quiet_minutes
    replyGuard = [bool]$c.reply_guard
    welcomeEnabled = [bool]$c.welcome_enabled; welcomeText = [string]$c.welcome_text
    awayEnabled = [bool]$c.away_enabled; awayText = [string]$c.away_text
    decisionEnabled = [bool]$c.decision_enabled; decisionTier = [string]$c.decision_tier
    decisionUrgentTh = [int]$c.decision_urgent_th; decisionSkipTh = [int]$c.decision_skip_th; decisionCats = [string]$c.decision_cats
    pc = [ordered]@{ job_checklist = @($c.job_checklist); wait_seconds = $c.wait_seconds; max_per_contact_10min = $c.max_per_contact_10min }   # 本地模型、AI 來源是每台電腦自己的，不同步
  }
}
function FromShared($o, $c) {
  function SetP($k, $v) { if ($c.PSObject.Properties.Name -contains $k) { $c.$k = $v } else { $c | Add-Member -NotePropertyName $k -NotePropertyValue $v } }
  $names = $o.PSObject.Properties.Name
  if ($names -contains 'quick_replies' -or $names -contains 'ollama_model') {   # 電腦版原生格式
    foreach ($p in $o.PSObject.Properties) { if ($p.Name -ne 'api_key') { SetP $p.Name $p.Value } }; return
  }
  if ($names -contains 'persona' -and $o.persona) { SetP 'persona' $o.persona }
  if ($names -contains 'industry') { SetP 'industry' ([string]$o.industry) }
  # 「全自動／擬稿」是每台裝置自己的，不同步（以前手機關掉自動送出，電腦也會跟著變擬稿）
  function CleanList($v) { return ,[object[]]@(@($v) | ForEach-Object { "$_".Trim() } | Where-Object { $_ -and $_ -ne 'null' }) }
  if ($names -contains 'whitelist') { SetP 'only_reply' $(if ($o.onlyWhitelist) { CleanList $o.whitelist } else { @() }) }
  if ($names -contains 'blacklist') { SetP 'never_reply' (CleanList $o.blacklist) }
  if ($names -contains 'kwRules') {
    $qr = [ordered]@{}
    foreach ($line in ([string]$o.kwRules -split '[\r\n]+')) { $i = $line.IndexOf('='); if ($i -gt 0) { $v = $line.Substring($i + 1).Trim(); foreach ($k in ($line.Substring(0, $i) -split '[,，]')) { if ($k.Trim() -and $v) { $qr[$k.Trim()] = $v } } } }
    SetP 'quick_replies' ([pscustomobject]$qr)
  }
  if ($names -contains 'handoffKeywords') { SetP 'handoff_keywords' @(([string]$o.handoffKeywords -split '[,，\s]+') | Where-Object { $_ }) }
  if ($names -contains 'handoffAckText') { SetP 'handoff_ack' $(if ($o.handoffAck -eq $false) { '' } else { [string]$o.handoffAckText }) }
  if ($names -contains 'handoffMinutes') { SetP 'quiet_minutes' ([int]$o.handoffMinutes) }
  if ($names -contains 'replyGuard') { SetP 'reply_guard' ([bool]$o.replyGuard) }
  if ($names -contains 'welcomeEnabled') { SetP 'welcome_enabled' ([bool]$o.welcomeEnabled) }
  if ($names -contains 'welcomeText' -and $o.welcomeText) { SetP 'welcome_text' ([string]$o.welcomeText) }
  if ($names -contains 'awayEnabled') { SetP 'away_enabled' ([bool]$o.awayEnabled) }
  if ($names -contains 'awayText' -and $o.awayText) { SetP 'away_text' ([string]$o.awayText) }
  if ($names -contains 'decisionEnabled') { SetP 'decision_enabled' ([bool]$o.decisionEnabled) }
  if ($names -contains 'decisionTier') { SetP 'decision_tier' ([string]$o.decisionTier) }
  if ($names -contains 'decisionUrgentTh') { SetP 'decision_urgent_th' ([int]$o.decisionUrgentTh) }
  if ($names -contains 'decisionSkipTh') { SetP 'decision_skip_th' ([int]$o.decisionSkipTh) }
  if ($names -contains 'decisionCats' -and $o.decisionCats) { SetP 'decision_cats' ([string]$o.decisionCats) }
  if ($names -contains 'pc' -and $o.pc) { foreach ($p in $o.pc.PSObject.Properties) { if ($p.Name -notin @('provider', 'ollama_model', 'ollama_url', 'api_key')) { SetP $p.Name $p.Value } } }
}
function GHash($c) {
  $s = (ToShared $c) | ConvertTo-Json -Depth 6 -Compress
  ([BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($s)))) -replace '-', ''
}

# ---------- 同步 ----------
# 雲端比上次看到的新 → 套進設定檔。回傳中文訊息；沒有更新回 $null。
function GPullIfNewer([string]$cfgPath) {
  $g = GLoad; if (-not $g.refresh) { return $null }
  $tk = GToken; $r = GFind $tk
  if (-not $r -or $r.modified -le [long]$g.seen_remote) { return $null }
  $o = GDownloadRaw $tk $r.id | ConvertFrom-Json
  $c = Get-Content -Raw -Encoding UTF8 $cfgPath | ConvertFrom-Json
  FromShared $o $c
  ($c | ConvertTo-Json -Depth 6) | Set-Content -Path $cfgPath -Encoding UTF8
  $g = GLoad; GSet $g 'seen_remote' $r.modified; GSet $g 'hash' (GHash $c); GSet $g 'last_sync' (Get-Date).ToString('M/d HH:mm'); GSave $g
  if ($o.updatedBy -eq 'phone') { return '已套用手機版在雲端更新的設定' } else { return '已從 Google 雲端同步設定' }
}
# 設定有改 → 上傳。回傳 $true 表示有上傳。
function GPushIfChanged($c) {
  $g = GLoad; if (-not $g.refresh) { return $false }
  $h = GHash $c
  if ($h -eq $g.hash) { return $false }
  $m = GUpload (ToShared $c)
  $g = GLoad; GSet $g 'seen_remote' $m; GSet $g 'hash' $h; GSet $g 'last_sync' (Get-Date).ToString('M/d HH:mm'); GSave $g
  return $true
}
function GPushNow($c) { $g = GLoad; GSet $g 'hash' ''; GSave $g; [void](GPushIfChanged $c) }
# 強制下載（不管新舊）；雲端沒有檔案回 $false
function GPullNow([string]$cfgPath) {
  $g = GLoad; GSet $g 'seen_remote' 0; GSave $g
  $tk = GToken; if (-not (GFind $tk)) { return $false }
  [void](GPullIfNewer $cfgPath); return $true
}
function GErrText($e) {
  $m = "$e"
  if ($m -match 'GOOGLE_HTTP_401') { return 'Google 授權過期，請重新登入' }
  if ($m -match 'GOOGLE_HTTP_403') { return 'Google 拒絕存取（403），請重新登入或稍後再試' }
  if ($m -match 'GOOGLE_HTTP_(\d+)') { return "Google 雲端錯誤 $($Matches[1])" }
  return $m
}

# ---------- 其他檔案：電腦版在線狀態、客人資料 ----------
$GAliveFile = 'LINE-AI-pc-alive.json'
$GCustFile = 'LINE-AI-customers.json'
function GFindName($tk, $name) {
  $q = GEnc "name='$name' and trashed=false"
  $r = GHttp 'GET' "https://www.googleapis.com/drive/v3/files?spaces=appDataFolder&q=$q&fields=files(id,modifiedTime)&orderBy=modifiedTime%20desc" $tk $null $null | ConvertFrom-Json
  $f = @($r.files) | Select-Object -First 1
  if (-not $f) { return $null }
  return [pscustomobject]@{ id = $f.id; modified = ([datetime]$f.modifiedTime).ToUniversalTime().Ticks }
}
function GPutFile($name, [string]$content) {
  $tk = GToken; $r = GFindName $tk $name
  $body = [Text.Encoding]::UTF8.GetBytes($content)
  if ($r) { [void](GHttp 'PATCH' "https://www.googleapis.com/upload/drive/v3/files/$($r.id)?uploadType=media" $tk 'application/json; charset=utf-8' $body); return }
  $b = 'lineai' + (GRand 8)
  $meta = '{"name":"' + $name + '","parents":["appDataFolder"]}'
  $pre = [Text.Encoding]::UTF8.GetBytes("--$b`r`nContent-Type: application/json; charset=UTF-8`r`n`r`n$meta`r`n--$b`r`nContent-Type: application/json`r`n`r`n")
  $post = [Text.Encoding]::UTF8.GetBytes("`r`n--$b--`r`n")
  $all = New-Object byte[] ($pre.Length + $body.Length + $post.Length)
  [Array]::Copy($pre, 0, $all, 0, $pre.Length); [Array]::Copy($body, 0, $all, $pre.Length, $body.Length); [Array]::Copy($post, 0, $all, $pre.Length + $body.Length, $post.Length)
  [void](GHttp 'POST' 'https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart' $tk "multipart/related; boundary=$b" $all)
}
# 告訴手機：電腦版正在監看（alive）、是不是全自動（auto）。手機看到就只擬稿，避免重複回。
# 同一個檔案也記「最近處理過哪些對話」（只存雜湊值，沒有姓名和內容）：done 已處理、handoff 要本人回、draft 擬稿、busy 本人正在用 LINE、fail 沒回成
$ClaimPath = Join-Path $Here 'claims.json'
function GKey([string]$s) {
  $n = (-join @($s.ToCharArray() | Where-Object { [char]::IsLetterOrDigit($_) })).ToLowerInvariant()
  if (-not $n) { $n = $s.Trim() }
  (([BitConverter]::ToString([Security.Cryptography.MD5]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($n)))) -replace '-', '').ToLowerInvariant()
}
function GNow { [long]([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()) }
function GClaims {
  $m = [ordered]@{}; $cut = (GNow) - 1800000
  try { $o = Get-Content -Raw -Encoding UTF8 $ClaimPath -ErrorAction Stop | ConvertFrom-Json
    foreach ($p in $o.PSObject.Properties) { if ([long]$p.Value.at -gt $cut) { $m[$p.Name] = $p.Value } } } catch {}
  return $m
}
function GAddClaim([string]$title, [string]$text, [long]$at, [string]$r) {
  $m = GClaims; $m[(GKey $title)] = [ordered]@{ at = $at; m = (GKey $text); r = $r }
  ($m | ConvertTo-Json -Depth 4) | Set-Content -Path $ClaimPath -Encoding UTF8
}
function GHeartbeat([bool]$alive, [bool]$auto) {
  if (-not (GSignedIn)) { return }
  $o = [ordered]@{ alive = $alive; auto = $auto; at = [long]([DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()); host = $env:COMPUTERNAME; items = (GClaims) }
  GPutFile $GAliveFile ($o | ConvertTo-Json -Compress -Depth 5)
}
# 下載手機同步過來的客人資料（有更新才下載），存成本機 customers.json
function GPullCustomers([string]$localPath) {
  if (-not (GSignedIn)) { return $false }
  $tk = GToken; $r = GFindName $tk $GCustFile
  if (-not $r) { return $false }
  $g = GLoad
  if ((Test-Path $localPath) -and $r.modified -le [long]$g.cust_seen) { return $false }
  $raw = (GHttp 'GET' "https://www.googleapis.com/drive/v3/files/$($r.id)?alt=media" $tk $null $null).TrimStart([char]0xFEFF)
  [IO.File]::WriteAllText($localPath, $raw, (New-Object Text.UTF8Encoding($false)))
  $g = GLoad; GSet $g 'cust_seen' $r.modified; GSave $g
  return $true
}
