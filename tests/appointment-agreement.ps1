# Run: powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests/appointment-agreement.ps1
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../LINE-AI-PC/agree.ps1')

$today = (Get-Date).ToString('yyyy-MM-dd')
function Msg([string]$text, [bool]$me) { @{ text = $text; me = $me; d = $today } }
function AssertEq([string]$name, $actual, $expected) {
  if ($actual -ne $expected) { throw "$name expected [$expected], got [$actual]" }
  Write-Host "PASS $name"
}
$proposal = '週六下午3點可以到府嗎？'
$cases = @(
  @{ name = 'same hour'; reply = '可以，週六下午3點'; expected = 'confirmed' },
  @{ name = 'same hour Chinese numeral'; reply = '可以，週六下午三點'; expected = 'confirmed' },
  @{ name = 'changed hour'; reply = '可以，週六下午4點'; expected = 'proposed' },
  @{ name = 'changed date'; reply = '可以，週日下午3點'; expected = 'proposed' },
  @{ name = 'changed period'; reply = '可以，週六上午3點'; expected = 'proposed' },
  @{ name = 'bare yes'; reply = '可以'; expected = 'confirmed' },
  @{ name = 'uncertain'; reply = '我再看看'; expected = 'proposed' },
  @{ name = 'changed price'; proposal = '清洗1000元可以嗎？'; reply = '可以，1200元'; expected = 'proposed' },
  @{ name = 'same minutes'; proposal = '週六下午3點半可以到府嗎？'; reply = '可以，週六下午3點30分'; expected = 'confirmed' },
  @{ name = 'changed minutes'; proposal = '週六下午3點半可以到府嗎？'; reply = '可以，週六下午3點20分'; expected = 'proposed' }
)
foreach ($case in $cases) {
  $p = $proposal
  if ($case.ContainsKey('proposal')) { $p = $case.proposal }
  $all = @((Msg $p $true), (Msg $case.reply $false))
  AssertEq $case.name (AgStatus $all 0) $case.expected
}
$changed = @((Msg $proposal $true), (Msg '可以，週六下午4點' $false))
if (-not (AgCheck '週六下午3點到府，已經約好。' $changed '')) { throw 'old-slot auto-send gate did not block' }
Write-Host 'PASS old-slot auto-send gate'
$agreed = @((Msg $proposal $true), (Msg '可以' $false))
AssertEq 'agreed slot allowed' (AgCheck '週六下午3點到府，已經約好。' $agreed '') $null
$cancelled = @((Msg $proposal $true), (Msg '可以' $false), (Msg '取消這次預約' $true))
AssertEq 'later cancellation' (AgStatus $cancelled 0) 'cancelled'
if (-not (AgCheck '週六下午3點到府，已經約好。' $cancelled '')) { throw 'cancelled-slot auto-send gate did not block' }
Write-Host 'PASS cancelled-slot auto-send gate'
Write-Host 'All appointment agreement regression tests passed.'
