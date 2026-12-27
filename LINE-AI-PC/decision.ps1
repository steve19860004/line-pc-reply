# LINE AI 回覆 電腦版 — 決策模型分流（Gemini Decision 2）、客人資料比對
# 由 line_ai_pc.ps1 以 . 載入。規則跟手機版一樣。

$DecDefaultCats = @"
急件｜急件｜Urgent: needs help today, e.g. water leaking now, equipment dead or smoking, safety risk, customer begging for same-day service.
報修｜回覆｜Repair or service request without same-day urgency, including messages that say it is not urgent.
清洗保養｜回覆｜Request for cleaning, washing or regular maintenance of equipment or premises, e.g. wanting an air conditioner washed, with nothing broken. If the message asks how much it costs, it is a price question instead.
詢價｜回覆｜Asking price, cost, estimate, warranty or what the price includes.
預約｜回覆｜Scheduling, rescheduling, confirming an appointment, or asking whether the technician has arrived.
閒聊｜略過｜Greeting, thanks, acknowledgement like OK/received, small talk, compliments, sticker-like text.
廣告｜略過｜Advertisement, spam, scam, phishing link, loan/investment/job pitch, fake prize or parcel notice.
"@
# v1.6.0 以前的預設六類：存過的人自動換成新的預設（自己改過的不動）
function DecIsOldDefault([string]$t) {
  $names = @($t -split '[\r\n]+' | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() })
  $cur = @($DecDefaultCats -split '[\r\n]+' | Where-Object { $_.Trim() -and $_ -notlike '清洗保養*' } | ForEach-Object { $_.Trim() })
  return (($names -join "`n") -eq ($cur -join "`n"))
}
$DecStatPath = Join-Path $Here 'decision_stats.json'

function DecCats($c) {
  $t = if ($c.decision_cats -and -not (DecIsOldDefault $c.decision_cats)) { [string]$c.decision_cats } else { $DecDefaultCats }
  $l = @()
  foreach ($line in ($t -split '[\r\n]+')) {
    $p = @($line -split '[｜|]' | ForEach-Object { $_.Trim() })
    if ($p.Count -lt 1 -or -not $p[0]) { continue }
    $role = switch ($p[1]) { '急件' { 'urgent' } '略過' { 'skip' } default { 'reply' } }
    $desc = if ($p.Count -ge 3 -and $p[2]) { $p[2] } else { $p[0] }
    if (-not ($l | Where-Object { $_.name -eq $p[0] })) { $l += [pscustomobject]@{ name = $p[0]; role = $role; desc = $desc } }
  }
  if ($l.Count -lt 2) { return (DecCats ([pscustomobject]@{ decision_cats = $DecDefaultCats })) }
  return $l
}

# 為什麼現在不能用（$null＝可以用）
function DecWhy($c) {
  if (-not $c.decision_enabled) { return '已關閉' }
  if (-not $c.api_key) { return '要填 Gemini API Key（② AI 設定）' }
  if ($c.provider -ne 'gemini' -and -not $c.decision_with_local) { return '目前用本地模型（訊息不出電腦），分流停用；要用請勾「用本地模型時也用分流」' }
  if (-not $c.decision_tier) { return '還沒選免費層／付費層' }
  return $null
}

function DecStats { try { return (Get-Content -Raw -Encoding UTF8 $DecStatPath -ErrorAction Stop | ConvertFrom-Json) } catch { return [pscustomobject]@{} } }
function DecCount($ms) {
  $s = DecStats; $m = (Get-Date).ToString('yyyyMM')
  function Inc($k, $v) { if ($s.PSObject.Properties.Name -contains $k) { $s.$k = [long]$s.$k + $v } else { $s | Add-Member -NotePropertyName $k -NotePropertyValue ([long]$v) } }
  Inc "n_$m" 1
  if ($null -ne $ms) { Inc 'ms_n' 1; Inc 'ms_sum' $ms } else { Inc "fail_$m" 1 }
  try { ($s | ConvertTo-Json) | Set-Content -Path $DecStatPath -Encoding UTF8 } catch {}
}

# 分類一則訊息；不能用或失敗回 $null（原因寫進紀錄）
function Classify($c, [string]$text, [switch]$Force) {
  if (-not $Force -and (DecWhy $c)) { return $null }
  $cats = @(DecCats $c)
  $crit = [ordered]@{}; for ($i = 0; $i -lt $cats.Count; $i++) { $crit["c$i"] = "$($cats[$i].name): $($cats[$i].desc)" }
  $instr = 'Classify this customer message sent over LINE to a small business in Taiwan' + $(if ($c.industry) { " (industry: $($c.industry))" } else { '' }) + '. Messages may be in Traditional Chinese or Taiwanese Mandarin slang. Pick the category that best fits.'
  $body = [ordered]@{ model = 'gemini-decision-2'; input = @(@{ type = 'text'; text = $text.Substring(0, [Math]::Min(2000, $text.Length)) }); questions = @{ category = [ordered]@{ type = 'choice'; instructions = $instr; criteria = $crit } } } | ConvertTo-Json -Depth 8
  $sw = [Diagnostics.Stopwatch]::StartNew()
  try {
    $req = [Net.HttpWebRequest]::Create('https://generativelanguage.googleapis.com/v1beta/decisions')
    $req.Method = 'POST'; $req.Timeout = 2000; $req.ReadWriteTimeout = 2000; $req.ContentType = 'application/json'
    $req.Headers.Add('x-goog-api-key', [string]$c.api_key)
    $b = [Text.Encoding]::UTF8.GetBytes($body); $st = $req.GetRequestStream(); $st.Write($b, 0, $b.Length); $st.Close()
    $res = $req.GetResponse(); $rd = New-Object IO.StreamReader($res.GetResponseStream(), [Text.Encoding]::UTF8); $txt = $rd.ReadToEnd(); $res.Close()
    $pr = ($txt | ConvertFrom-Json).answers.category.probabilities
    $probs = @(); for ($i = 0; $i -lt $cats.Count; $i++) { $v = 0.0; try { $v = [double]$pr."c$i" } catch {}; $probs += [pscustomobject]@{ cat = $cats[$i]; p = $v } }
    $best = $probs | Sort-Object p -Descending | Select-Object -First 1
    $ms = $sw.ElapsedMilliseconds; DecCount $ms
    $urg = ($probs | Where-Object { $_.cat.role -eq 'urgent' } | Measure-Object p -Sum).Sum
    return [pscustomobject]@{ top = $best.cat; topP = $best.p; urgentP = [double]$urg; probs = $probs; ms = $ms
      label = "$($best.cat.name) $([int]($best.p * 100))%"; detail = (($probs | Sort-Object p -Descending | ForEach-Object { "$($_.cat.name)$([int]($_.p * 100))%" }) -join '、') }
  } catch [Net.WebException] {
    DecCount $null
    $code = 0; if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
    $why = switch ($code) { 0 { if ("$($_.Exception.Status)" -match 'Timeout') { '逾時（>2 秒）' } else { '連不上' } } 429 { '額度用完或太頻繁（429）' } 400 { '請求被拒（400）' } 401 { 'Key 無效（401）' } 403 { 'Key 沒有權限（403）' } 404 { '找不到 Decisions API（404）' } default { "HTTP $code" } }
    Log "決策分流失敗：$why，改用原本流程"; return $null
  } catch { DecCount $null; Log "決策分流失敗：$($_.Exception.Message)，改用原本流程"; return $null }
}

# 35 則驗收測試（不會回覆任何人）
$DecTests = @(
  @('冷氣一直滴水，地板都濕了，今天能來嗎','急件'), @('壓縮機好像燒了，有焦味','急件'), @('小孩發燒，冷氣完全不冷，拜託今天處理','急件'), @('室外機冒煙，我先關電源了','急件'), @('水從出風口用噴的，快來救命','急件'),
  @('冷氣不太冷，找時間來看看','報修'), @('遙控器沒反應，換電池也沒用','報修'), @('運轉有怪聲，嗡嗡嗡的','報修'), @('不急，下週再來修也可以','報修'), @('之前洗過，現在又有霉味','報修'),
  @('洗一台分離式多少錢','詢價'), @('三房兩廳裝冷氣大概多少','詢價'), @('移機費用怎麼算','詢價'), @('你們清洗有保固嗎，價格含什麼','詢價'), @('變頻跟定頻差多少錢','詢價'),
  @('明天下午三點可以嗎','預約'), @('我改約週六早上','預約'), @('師傅到了嗎，我在樓下等','預約'), @('剛剛那個時間我不行，換晚上','預約'), @('確認一下明天十點，地址是板橋','預約'),
  @('謝謝師傅，辛苦了','閒聊'), @('好喔收到','閒聊'), @('早安','閒聊'), @('哈哈你講話很幽默','閒聊'), @('讚','閒聊'),
  @('限時優惠！貸款免保人加 LINE','廣告'), @('您中獎了，點連結領取','廣告'), @('投資股票保證獲利，老師帶單','廣告'), @('兼職在家月入十萬','廣告'), @('您的包裹異常，請點此確認','廣告'),
  @('我想要洗冷氣','清洗保養'), @('冷氣兩年沒洗了，想約保養','清洗保養'), @('家裡三台分離式要清洗','清洗保養'), @('可以幫忙清洗吊隱式冷氣嗎','清洗保養'), @('想做年度保養','清洗保養')
)
function DecRunTests($c) {
  $uTh = [int]$c.decision_urgent_th / 100.0; $sTh = [int]$c.decision_skip_th / 100.0
  $ok = 0; $fails = 0; $msSum = 0; $msN = 0; $uHit = 0; $fa = 0; $ads = 0; $no9 = $true; $wrong = @()
  for ($i = 0; $i -lt $DecTests.Count; $i++) {
    $t = $DecTests[$i][0]; $exp = $DecTests[$i][1]
    $r = Classify $c $t -Force
    if (-not $r) { $fails++; $wrong += "$($i+1). $t → 呼叫失敗"; continue }
    $msSum += $r.ms; $msN++
    $alarm = $r.urgentP -ge $uTh
    $skip = (-not $alarm) -and $r.topP -ge 0.5 -and $r.top.role -eq 'skip' -and $r.topP -ge $sTh
    if ($r.top.name -eq $exp) { $ok++ } else { $wrong += "$($i+1). $t`r`n   預期 $exp，得到 $($r.detail)" }
    if ($exp -eq '急件' -and $alarm) { $uHit++ }
    if ($exp -ne '急件' -and $alarm) { $fa++; if ($i -eq 8) { $no9 = $false } }
    if ($exp -eq '廣告' -and $skip) { $ads++ }
  }
  $avg = if ($msN) { [int]($msSum / $msN) } else { 0 }
  $rep = "分類正確：$ok / $($DecTests.Count)`r`n急件召回（會響鈴）：$uHit / 5`r`n誤報（不是急件卻響鈴）：$fa 則`r`n第 9 則「不急，下週再來修也可以」：$(if ($no9) {'沒響鈴 ✓'} else {'誤響鈴 ✗'})`r`n廣告略過：$ads / 5`r`n平均延遲：$avg 毫秒（$msN 次成功、$fails 次失敗）`r`n門檻：急件 $($c.decision_urgent_th)%、略過 $($c.decision_skip_th)%`r`n"
  $rep += if ($uHit -eq 5 -and $no9 -and $ads -eq 5) { "`r`n✅ 通過驗收標準`r`n" } else { "`r`n⚠️ 未全部通過，可調整門檻後再測`r`n" }
  if ($wrong.Count) { $rep += "`r`n分錯的：`r`n" + ($wrong -join "`r`n") }
  return $rep
}

# ---------- 客人資料（手機同步過來的冷氣師傅助手等摘要）----------
$CustPath = Join-Path $Here 'customers.json'
$script:CustCache = $null; $script:CustAt = [datetime]::MinValue
function NormName([string]$s) { (($s.ToCharArray() | Where-Object { [char]::IsLetterOrDigit($_) }) -join '').ToLower() }
function CustomerContext([string]$name) {
  if (-not (Test-Path $CustPath)) { return '' }
  $mt = (Get-Item $CustPath).LastWriteTime
  if (-not $script:CustCache -or $mt -ne $script:CustAt) {
    try { $script:CustCache = (Get-Content -Raw -Encoding UTF8 $CustPath | ConvertFrom-Json).customers; $script:CustAt = $mt } catch { return '' }
  }
  $want = NormName $name; if ($want.Length -lt 1) { return '' }
  $best = $null; $bestScore = 0
  foreach ($p in $script:CustCache.PSObject.Properties) {
    $n = NormName $p.Name; if ($n.Length -lt 2) { continue }
    $score = 0
    if ($n -eq $want) { $score = 1000 } elseif (($want.Contains($n) -or $n.Contains($want)) -and [Math]::Min($n.Length, $want.Length) -ge 2) { $score = 100 + [Math]::Min($n.Length, $want.Length) }
    if ($score -gt $bestScore) { $bestScore = $score; $best = [string]$p.Value }
  }
  if ($best) { return $best } else { return '' }
}
