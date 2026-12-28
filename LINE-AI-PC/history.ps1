# 每位聯絡人的對話記錄：只存在這台電腦（「對話記錄」資料夾），擬稿時挑出相關的幾段給 AI 參考。
# 檔案格式：第一行是名稱，之後每行「日期<Tab>me 或 them<Tab>內容」。
$HistDir = Join-Path $Here '對話記錄'
$HistMax = 1500          # 每人最多保留幾則

function HistFile([string]$title) {
  $md5 = [Security.Cryptography.MD5]::Create()
  $h = -join ($md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($title)) | ForEach-Object { $_.ToString('x2') })
  return (Join-Path $HistDir "$h.txt")
}
function HistLoad([string]$title) {
  $f = HistFile $title; $out = New-Object System.Collections.ArrayList
  if (Test-Path -LiteralPath $f) {
    foreach ($l in ([IO.File]::ReadAllLines($f, [Text.Encoding]::UTF8) | Select-Object -Skip 1)) {
      $p = $l.Split([char[]]"`t", 3); if ($p.Count -eq 3) { [void]$out.Add([pscustomobject]@{ d = $p[0]; me = ($p[1] -eq 'me'); text = $p[2] }) }
    }
  }
  return ,$out
}
function HistSave([string]$title, $items) {
  if (-not (Test-Path -LiteralPath $HistDir)) { [void](New-Item -ItemType Directory -Path $HistDir) }
  $lines = New-Object System.Collections.Generic.List[string]
  $lines.Add($title)
  $skip = [Math]::Max(0, $items.Count - $HistMax)
  for ($i = $skip; $i -lt $items.Count; $i++) { $m = $items[$i]; $lines.Add("$($m.d)`t$(if ($m.me) {'me'} else {'them'})`t$(([string]$m.text) -replace '[\t\r\n]+', ' ')") }
  [IO.File]::WriteAllLines((HistFile $title), $lines, (New-Object Text.UTF8Encoding($false)))
}
function HistNorm($m) { return "$([bool]$m.me)|" + (([string]$m.text) -replace '\s+', ' ').Trim() }
# 把比較舊的一段和比較新的一段接起來，重疊的部分只留一份；接不上就直接接在後面。
function HistMerge($old, $new) {
  $o = @($old); $n = @($new)
  if ($o.Count -eq 0) { return ,$n }
  if ($n.Count -eq 0) { return ,$o }
  $ok = @($o | ForEach-Object { HistNorm $_ }); $nk = @($n | ForEach-Object { HistNorm $_ })
  # 新的這一段整段都已經在舊紀錄裡 → 不動
  for ($s = $ok.Count - $nk.Count; $s -ge [Math]::Max(0, $ok.Count - $nk.Count - 60); $s--) {
    $same = $true; for ($i = 0; $i -lt $nk.Count; $i++) { if ($ok[$s + $i] -cne $nk[$i]) { $same = $false; break } }
    if ($same -and ($nk.Count -ge 3 -or $s -eq $ok.Count - $nk.Count)) { return ,$o }
  }
  for ($p = $nk.Count - 1; $p -ge 0; $p--) {
    $len = [Math]::Min($p + 1, $ok.Count); $same = $true
    for ($i = 0; $i -lt $len; $i++) { if ($ok[$ok.Count - 1 - $i] -cne $nk[$p - $i]) { $same = $false; break } }
    if (-not $same) { continue }
    $head = if ($p + 1 -gt $ok.Count) { @($n[0..($p - $ok.Count)]) + $o } else { $o }
    $tail = if ($p + 1 -lt $n.Count) { @($n[($p + 1)..($n.Count - 1)]) } else { @() }
    return ,@(@($head) + @($tail))
  }
  return ,@($o + $n)
}
# 監看時每次打開對話，順手把看到的訊息記下來
function HistRemember([string]$title, $msgs) {
  if ($Cfg.use_history -eq $false -or @($msgs).Count -eq 0) { return }
  try {
    $old = HistLoad $title
    $d = if ($old.Count) { (Get-Date).ToString('yyyy-MM-dd') } else { '' }   # 第一次看到的可能是很久以前的，不亂標日期
    $new = @($msgs | ForEach-Object { [pscustomobject]@{ d = $d; me = [bool]$_.me; text = [string]$_.text } })
    $all = HistMerge $old $new
    if (@($all).Count -ne $old.Count) { HistSave $title @($all) }
  } catch { Log "「$title」對話記錄存不進去：$($_.Exception.Message)" }
}
function HistGrams([string]$t) {
  $s = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($m in [regex]::Matches($t.ToLower(), '[\u4e00-\u9fff]+|[a-z0-9]{2,}')) {
    $w = $m.Value
    if ($w[0] -lt [char]0x4e00) { [void]$s.Add($w) } else { for ($i = 0; $i + 1 -lt $w.Length; $i++) { [void]$s.Add($w.Substring($i, 2)) } }
  }
  return ,$s
}
# 挑出要給 AI 看的舊對話：緊接在前面的幾則＋和這次問題有關的更早片段
function HistContext([string]$title, $visible, [int]$budget) {
  if ($Cfg.use_history -eq $false) { return '' }
  $all = @(HistLoad $title)
  if ($all.Count -gt 0 -and $all[0] -is [System.Collections.ArrayList]) { $all = @($all[0]) }
  $n = $all.Count - @($visible).Count          # 畫面上這幾則已經另外給 AI 了
  if ($n -le 0) { return '' }
  $q = HistGrams ((@($visible | Where-Object { -not $_.me } | Select-Object -Last 3) | ForEach-Object { $_.text }) -join ' ')
  $grams = @{}; $df = @{}
  for ($i = 0; $i -lt $n; $i++) { $g = HistGrams $all[$i].text; $grams[$i] = $g; foreach ($x in $g) { if ($q.Contains($x)) { $df[$x] = 1 + [int]$df[$x] } } }
  $score = @()
  for ($i = 0; $i -lt $n; $i++) {
    $v = 0.0; foreach ($x in $grams[$i]) { if ($q.Contains($x)) { $v += [Math]::Log(1 + $n / [double]$df[$x]) } }
    if ($v -gt 0) { $score += [pscustomobject]@{ i = $i; v = $v } }
  }
  $pick = New-Object 'System.Collections.Generic.SortedSet[int]'; $used = 0
  $take = { param($i) if ($i -lt 0 -or $i -ge $n -or $pick.Contains($i)) { return }
    $len = [Math]::Min(120, ([string]$all[$i].text).Length) + 14
    if ($script:HistUsed + $len -le $script:HistCap) { [void]$pick.Add($i); $script:HistUsed += $len } }
  $script:HistUsed = 0; $script:HistCap = [int]($budget * 0.6)
  foreach ($s in ($score | Sort-Object v -Descending | Select-Object -First 8)) { foreach ($k in ($s.i - 1), $s.i, ($s.i + 1), ($s.i + 2)) { & $take $k } }
  $script:HistCap = $budget
  for ($i = $n - 1; $i -ge [Math]::Max(0, $n - 15); $i--) { & $take $i }
  $out = New-Object System.Collections.Generic.List[string]; $prev = -1
  foreach ($i in $pick) {
    if ($prev -ge 0 -and $i -eq $prev + 1 -and (HistNorm $all[$i]) -ceq (HistNorm $all[$prev])) { $prev = $i; continue }   # 連續重複的只留一句
    if ($prev -ge 0 -and $i -ne $prev + 1) { $out.Add('…') }
    $t = [string]$all[$i].text; if ($t.Length -gt 120) { $t = $t.Substring(0, 120) + '…' }
    $out.Add("$(if ($all[$i].d) { "[$($all[$i].d)] " })$(if ($all[$i].me) {'我'} else {$title})：$t$(AgTag $all $i)"); $prev = $i
  }
  $script:HistPicked = $pick.Count
  return ($out -join "`n")
}
# LINE 匯出的聊天記錄（電腦版用空格分隔、手機版用 Tab 分隔）
function HistParseExport([string]$raw, [string]$fileName) {
  $lines = $raw.TrimStart([char]0xFEFF) -split '\r?\n'
  $name = ''
  foreach ($l in ($lines | Select-Object -First 4)) { if ($l -match '^(?:\[LINE\])?\s*(?:與)?(.+?)(?:的)?聊天記錄') { $name = $Matches[1].Trim(); break } }
  if (-not $name) { $name = ([IO.Path]::GetFileNameWithoutExtension($fileName) -replace '^\[LINE\]\s*', '' -replace '^與', '' -replace '的?聊天記錄?$', '').Trim() }
  $rows = New-Object System.Collections.ArrayList; $d = ''
  foreach ($l in $lines) {
    if ($l -match '^(\d{4})[./](\d{1,2})[./](\d{1,2})(\s*[（(]?\s*(星期|週|周)?.{0,3}[)）]?)?\s*$') { $d = '{0}-{1:00}-{2:00}' -f $Matches[1], [int]$Matches[2], [int]$Matches[3]; continue }
    if ($l -match '^(?:上午|下午|凌晨|早上|中午|晚上)?\s*\d{1,2}:\d{2}[\t ](.+)$') { [void]$rows.Add([pscustomobject]@{ d = $d; rest = $Matches[1]; who = $null; text = $null }) }
    elseif ($rows.Count -and $l.Trim() -and $l -notmatch '聊天記錄|^儲存日期') { $rows[$rows.Count - 1].rest += ' ' + $l.Trim() }
  }
  # 我自己的名字：不是對方開頭的行裡，最常見的第一段
  $others = @{}
  foreach ($r in $rows) { if ($r.rest -notmatch "`t" -and -not $r.rest.StartsWith("$name ")) { $k = $r.rest.Split(' ')[0]; $others[$k] = 1 + [int]$others[$k] } }
  $mine = ($others.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 1).Key
  $out = @()
  foreach ($r in $rows) {
    if ($r.rest -match "^([^`t]*)`t(.*)$") { $who = $Matches[1].Trim(); $t = $Matches[2] }
    elseif ($r.rest.StartsWith("$name ")) { $who = $name; $t = $r.rest.Substring($name.Length + 1) }
    elseif ($mine -and $r.rest.StartsWith("$mine ")) { $who = $mine; $t = $r.rest.Substring($mine.Length + 1) }
    else { continue }
    $t = $t.Trim(); if (-not $who -or -not $t -or $t -match '^\[?(貼圖|照片|圖片|影片|語音訊息|檔案)\]?$') { continue }
    $out += [pscustomobject]@{ d = $r.d; me = ($who -ne $name); text = $t }
  }
  return [pscustomobject]@{ name = $name; items = $out }
}
function HistImport([string]$path) {
  $r = HistParseExport ([IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)) $path
  if (-not $r.name -or @($r.items).Count -eq 0) { return $null }
  $old = HistLoad $r.name
  HistSave $r.name @(HistMerge $r.items $old | ForEach-Object { $_ })     # 匯出檔是比較完整的舊紀錄，現有的接在後面
  return [pscustomobject]@{ name = $r.name; count = @($r.items).Count }
}
function HistStats {
  $f = @(Get-ChildItem -LiteralPath $HistDir -Filter *.txt -ErrorAction SilentlyContinue)
  $n = 0; foreach ($x in $f) { $n += [Math]::Max(0, [IO.File]::ReadAllLines($x.FullName).Count - 1) }
  return [pscustomobject]@{ people = $f.Count; msgs = $n }
}
