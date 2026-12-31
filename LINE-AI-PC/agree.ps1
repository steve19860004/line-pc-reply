# 分清楚「提議」和「已確認」：時間、價格要對方明確答應才算數（手機版 Agreement.kt 用同一套規則）
$AgDay    = '(?:下下|這|本|下)?個?(?:週|周|星期|禮拜)[一二三四五六日天末]|大後天|後天|明天|今天|今晚|明早|明晚|\d{1,2}[/月]\d{1,2}[日號]?|\d{1,2}[日號]'
$AgClock  = '(?:(?:早上|上午|中午|下午|晚上|傍晚)\s*一|十[一二]|[二兩三四五六七八九十]|\d{1,2})\s*點(?:半|\d{1,2}分?)?|\d{1,2}[:：]\d{2}'
$AgPrice  = '\d[\d,]*\s*(?:元|塊|萬|千)|NT\s*\$?\s*\d[\d,]*|\$\s*\d[\d,]*|[一二兩三四五六七八九]\s*(?:千|百|萬)'
$AgPeriod = '早上|上午|中午|下午|晚上|傍晚'
$AgHint   = '約|可以|方便|過去|過來|到府|安排|有空|見|到|來|施工|安裝|清洗|保養|維修|時間|嗎|好不好|[?？]'
$AgYes    = '^[\s,，.。!！~～]*(?:嗯+|恩+|對)?[\s,，]*(?:好(?![像奇熱冷久貴煩多慢吵])|可以|[oO][kK]|沒問題|行(?=$|[\s,，。!！喔啊的])|確定|確認|就這樣|就約|就(?=[這週周星禮明後今下])|約好)'
$AgNot    = '[?？]|嗎|呢|不|沒辦法|沒空|改|再看|再問|再想|再說|考慮|等等|等一下|晚點|但|可是|如果|取消|多少'
$AgCancel = '取消|改(?:天|期|時間|約|成|到)|延期|延後|不用來|先不用'

function AgTokens([string]$t) {
  $s = New-Object 'System.Collections.Generic.HashSet[string]'
  foreach ($m in [regex]::Matches($t, $AgDay)) { [void]$s.Add('D' + ((($m.Value -replace '周|星期|禮拜', '週') -replace '^(這|本)?個?週', '週') -replace '個', '' -replace '週天', '週日' -replace '月', '/' -replace '[號]$', '日' -replace '(/\d+)日$', '$1')) }
  foreach ($m in [regex]::Matches($t, $AgClock)) {
    $v = ($m.Value -replace $AgPeriod, '') -replace '\s|分', '' -replace '：', ':'
    $v = $v -replace '十一', '11' -replace '十二', '12' -replace '十', '10'
    foreach ($p in '一1','二2','兩2','三3','四4','五5','六6','七7','八8','九9') { $v = $v.Replace($p.Substring(0, 1), $p.Substring(1)) }
    [void]$s.Add('C' + ($v -replace '點半', ':30' -replace '點(?=\d)', ':' -replace '點$', ':00'))
  }
  foreach ($m in [regex]::Matches($t, $AgPrice)) { [void]$s.Add('P' + ($m.Value -replace '[^\d一二兩三四五六七八九千百萬]', '')) }
  if ($s.Count) { foreach ($m in [regex]::Matches($t, $AgPeriod)) { [void]$s.Add('T' + ($m.Value -replace '早上', '上午' -replace '傍晚', '晚上')) } }
  return ,$s
}
function AgProposal([string]$t) { return (($t -match "$AgDay|$AgClock" -and $t -match $AgHint) -or $t -match $AgPrice) }
function AgIsYes([string]$t) { return ($t.Length -le 40 -and $t -match $AgYes -and $t -notmatch $AgNot) }
# 第 i 則的狀態：''＝不是約定、proposed＝只是提議、confirmed＝對方明確答應、cancelled＝後來取消或改期
function AgStatus($all, [int]$i) {
  $m = $all[$i]; $t = [string]$m.text
  if (-not (AgProposal $t)) { return '' }
  $j = $i + 1
  while ($j -lt $all.Count -and [bool]$all[$j].me -eq [bool]$m.me) {       # 同一個人接著又問別的 → 對方的「好」不知道在答哪一句
    if ((AgProposal ([string]$all[$j].text)) -or ([string]$all[$j].text) -match '[?？]|嗎') { return 'proposed' }
    $j++
  }
  $yes = -1
  $mine = AgTokens $t
  for ($k = $j; $k -lt $all.Count -and [bool]$all[$k].me -ne [bool]$m.me; $k++) {
    $r = [string]$all[$k].text
    if ($r -match $AgCancel -or $r -match '不行|不方便|沒辦法|沒空|不用了') { return 'proposed' }
    if (AgIsYes $r) {
      foreach ($x in (AgTokens $r)) { if ($x -match '^[DCTP]' -and -not $mine.Contains($x) -and @($mine | Where-Object { $_[0] -eq $x[0] }).Count) { return 'proposed' } }   # 答應的是別的時間
      if ($yes -lt 0) { $yes = $k }
    }
  }
  if ($yes -lt 0) { return 'proposed' }
  for ($k = $yes + 1; $k -lt $all.Count; $k++) { if ([string]$all[$k].text -match $AgCancel) { return 'cancelled' } }
  return 'confirmed'
}
function AgTag($all, [int]$i) {
  switch (AgStatus $all $i) { 'proposed' { '〔提議中，還沒確認〕' } 'confirmed' { '〔已確認〕' } 'cancelled' { '〔後來取消或改期〕' } default { '' } }
}
$AgRule = "`n`n（時間和價格的規則，一定要遵守：對話裡標〔提議中，還沒確認〕的，只是有人問過，不可以說成已經約好或說定；只有標〔已確認〕的才能說約好了；標〔後來取消或改期〕的不算數。也不要自己答應新的時間或價格，請說會請本人確認。〔〕標記是給你看的，不要寫進回覆）"
# 要送出的回覆有沒有提到沒確認過的時間或價格；有就回傳原因（改成擬稿）
function AgCheck([string]$reply, $all, [string]$persona) {
  $need = AgTokens $reply
  if ($need.Count -eq 0) { return $null }
  if (@($need | Where-Object { $_ -notmatch '^(D今天|T)' }).Count -eq 0 -and $reply -notmatch $AgHint) { return $null }   # 「今天真熱」這種
  if ($need.IsSubsetOf((AgTokens $persona))) { return $null }           # 人設裡本來就寫好的營業時間
  $a = @($all); $now = (Get-Date).Date
  for ($i = $a.Count - 1; $i -ge [Math]::Max(0, $a.Count - 80); $i--) {
    $d = [datetime]::MinValue
    if (-not [datetime]::TryParseExact([string]$a[$i].d, 'yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture, 'None', [ref]$d)) { continue }
    $tok = AgTokens ([string]$a[$i].text)
    $limit = if (@($tok | Where-Object { $_ -match '^D(今|明|後|大後)' }).Count) { 0 } else { 7 }      # 「明天」只有當天說的才算；其他七天內
    if (($now - $d).TotalDays -gt $limit) { continue }
    if ($need.IsSubsetOf($tok) -and (AgStatus $a $i) -eq 'confirmed') { return $null }
  }
  $w = @([regex]::Matches($reply, "$AgDay|$AgClock|$AgPrice") | ForEach-Object { $_.Value.Trim() } | Select-Object -Unique) -join '、'
  return "提到還沒確認的時間或價格「$w」"
}
