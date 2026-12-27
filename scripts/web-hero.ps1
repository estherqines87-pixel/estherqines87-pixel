param(
  [Parameter(Mandatory = $true)][string]$User,
  [Parameter(Mandatory = $true)][string]$OutFile
)
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

# --- data ---
$html = (Invoke-WebRequest -UseBasicParsing "https://github.com/users/$User/contributions").Content
$pattern = 'data-date="([\d-]+)"[^>]*id="contribution-day-component-(\d+)-(\d+)"[^>]*data-level="(\d)"'
$days = foreach ($m in [regex]::Matches($html, $pattern)) {
  [pscustomobject]@{
    Date = [datetime]$m.Groups[1].Value; Row = [int]$m.Groups[2].Value
    Col = [int]$m.Groups[3].Value; Level = [int]$m.Groups[4].Value
  }
}
$total = [regex]::Match($html, '([\d,]+)\s+contributions?\s+in the last year').Groups[1].Value
if (@($days).Count -lt 300 -or -not $total) { throw 'Could not read the contribution calendar.' }

# --- layout ---
$W = 880; $H = 350; $gx = 50; $gy = 208; $pitch = 15
$cycle = 10.0; $swings = 5; $swingShare = 0.16
$rope = 165; $angle = 37.3
$sb = New-Object Text.StringBuilder
function Add-Line([string]$s) { [void]$sb.Append($s + "`n") }

Add-Line @"
<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 $W $H" width="$W" height="$H" role="img" aria-label="$total contributions in the last year">
<defs>
<linearGradient id="sky" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#070b1f"/><stop offset=".6" stop-color="#1b1f4b"/><stop offset="1" stop-color="#3a1840"/></linearGradient>
<clipPath id="frame"><rect width="$W" height="$H" rx="14"/></clipPath>
<g id="web" fill="none" stroke="#fff" stroke-opacity=".4"><path d="M0 0H92M0 0L84 34M0 0L62 62M0 0L34 84M0 0V92"/><path d="M26 0Q22 5 24 10Q18 13 18 18Q13 18 10 24Q5 22 0 26M52 0Q44 10 48 19Q36 26 36 36Q26 36 19 48Q10 44 0 52M78 0Q66 15 71 29Q54 39 54 54Q39 54 29 71Q15 66 0 78"/></g>
<g id="hero" transform="scale(1.25)" stroke-linecap="round" stroke-linejoin="round" fill="none">
<path d="M5 48L-4 57L-15 60" stroke="#33364a" stroke-width="7"/><path d="M-12 60L-18 61" stroke="#d3202f" stroke-width="8"/>
<path d="M9 48L20 55L14 66" stroke="#4a4e63" stroke-width="7"/><path d="M15 64L15 69" stroke="#d3202f" stroke-width="8"/>
<path d="M10 33L22 40L30 34" stroke="#4a4e63" stroke-width="6"/><circle cx="31" cy="33" r="3.8" fill="#ff3347"/>
<path d="M6 32L8 47" stroke="#4a4e63" stroke-width="14"/><path d="M8 36L12 40L9 44L5 40Z" fill="#ff3347"/>
<path d="M4 32L-4 17L0 3" stroke="#4a4e63" stroke-width="6"/><circle r="4" fill="#ff3347"/>
<path d="M-7 5Q5 4 14 7Q24 12 23 22Q20 32 9 32Q-2 31 -1 20Q-1 12 -7 5Z" fill="#3d4052" stroke="#8a8fa8" stroke-width="1.2"/>
<path d="M6 13Q17 10 21 17Q22 25 15 28Q6 28 5 21Z" fill="#0b0c14"/><path d="M8 19H21" stroke="#ff3347" stroke-width="5"/><path d="M16 18H19" stroke="#fff" stroke-width="2"/>
</g>
</defs>
<style>
text{font:11px 'Segoe UI',Helvetica,Arial,sans-serif;fill:#aeb6dc}
.a{stroke:#fff;stroke-width:2.5;stroke-opacity:0;animation:hit ${cycle}s linear infinite}
@keyframes hit{0%{stroke-opacity:1}8%,100%{stroke-opacity:0}}
@media (prefers-reduced-motion:reduce){.a{animation:none}}
</style>
<g clip-path="url(#frame)">
<rect width="$W" height="$H" fill="url(#sky)"/>
<circle cx="690" cy="58" r="30" fill="#fdf3d0"/><circle cx="680" cy="51" r="6" fill="#e9dcae"/><circle cx="699" cy="68" r="4" fill="#e9dcae"/>
"@

# --- stars and skyline ---
$rng = New-Object Random 7
for ($i = 0; $i -lt 45; $i++) {
  Add-Line ('<circle cx="{0}" cy="{1}" r="{2}" fill="#fff" opacity=".6"/>' -f $rng.Next(0, $W), $rng.Next(4, 110), (0.5 + $rng.Next(0, 7) / 10))
}
$x = -6
while ($x -lt $W) {
  $bw = $rng.Next(38, 72); $top = $rng.Next(88, 152)
  Add-Line "<rect x=`"$x`" y=`"$top`" width=`"$bw`" height=`"$($H - $top)`" fill=`"#0c1130`"/>"
  for ($wy = $top + 9; $wy -lt 176; $wy += 12) {
    for ($wx = $x + 7; $wx -lt $x + $bw - 7; $wx += 10) {
      if ($rng.Next(0, 10) -lt 3) { Add-Line "<rect x=`"$wx`" y=`"$wy`" width=`"4`" height=`"5`" fill=`"#ffd87a`" opacity=`".75`"/>" }
    }
  }
  $x += $bw + $rng.Next(0, 5)
}
Add-Line "<rect y=`"182`" width=`"$W`" height=`"$($H - 182)`" fill=`"#0a0e24`" fill-opacity=`".93`"/>"
Add-Line "<use xlink:href=`"#web`"/><use xlink:href=`"#web`" transform=`"translate($W 0) scale(-1 1)`"/>"

# --- calendar ---
$colors = '#1c2342', '#5c1626', '#96192b', '#d3202f', '#ff5a5f'
foreach ($d in $days) {
  $cx = $gx + $d.Col * $pitch; $cy = $gy + $d.Row * $pitch
  $extra = ''
  if ($d.Level -gt 0) {
    $delay = [math]::Round(($cx + 60) / 1000 * $cycle * $swings * $swingShare, 2)
    $extra = " class=`"a`" style=`"animation-delay:${delay}s`""
  }
  Add-Line "<rect x=`"$cx`" y=`"$cy`" width=`"12`" height=`"12`" rx=`"2.5`" fill=`"$($colors[$d.Level])`"$extra/>"
}
$lastCol = -9
foreach ($d in ($days | Where-Object { $_.Date.Day -le 7 -and $_.Row -eq 0 } | Sort-Object Date)) {
  if ($d.Col - $lastCol -ge 3 -and $d.Col -lt 52) {
    Add-Line "<text x=`"$($gx + $d.Col * $pitch)`" y=`"200`">$($d.Date.ToString('MMM'))</text>"
    $lastCol = $d.Col
  }
}
foreach ($r in @(@(1, 'Mon'), @(3, 'Wed'), @(5, 'Fri'))) {
  Add-Line "<text x=`"18`" y=`"$($gy + $r[0] * $pitch + 10)`">$($r[1])</text>"
}
Add-Line "<text x=`"$gx`" y=`"335`" style=`"font-size:13px;font-weight:600;fill:#fff`">$total contributions in the last year</text>"
Add-Line "<text x=`"720`" y=`"335`">Less</text><text x=`"834`" y=`"335`">More</text>"
for ($i = 0; $i -lt 5; $i++) { Add-Line "<rect x=`"$(755 + $i * 15)`" y=`"325`" width=`"12`" height=`"12`" rx=`"2.5`" fill=`"$($colors[$i])`"/>" }

# --- the hero ---
$ease = '.35 .1 .65 .9'; $still = '0 0 1 1'
for ($i = 0; $i -lt $swings; $i++) {
  $t0 = [math]::Round($i * $swingShare, 4); $t1 = [math]::Round(($i + 1) * $swingShare, 4)
  $q1 = [math]::Round($t0 + $swingShare * 0.25, 4); $q3 = [math]::Round($t0 + $swingShare * 0.75, 4)
  $ax = 40 + $i * 200
  if ($i -eq 0) { $show = "values=`"1;0`" keyTimes=`"0;$t1`"" } else { $show = "values=`"0;1;0`" keyTimes=`"0;$t0;$t1`"" }
  Add-Line @"
<g transform="translate($ax 0)" opacity="0"><animate attributeName="opacity" $show calcMode="discrete" dur="${cycle}s" repeatCount="indefinite"/>
<g><animateTransform attributeName="transform" type="rotate" values="$angle;$angle;-$angle;-$angle" keyTimes="0;$t0;$t1;1" calcMode="spline" keySplines="$still;$ease;$still" dur="${cycle}s" repeatCount="indefinite"/>
<path d="M0 0V$rope" stroke="#ffd5d9" stroke-width="1.8"/>
<g transform="translate(0 $rope)"><g><animateTransform attributeName="transform" type="rotate" values="-$angle;-$angle;-8;8;$angle;$angle" keyTimes="0;$t0;$q1;$q3;$t1;1" dur="${cycle}s" repeatCount="indefinite"/><use xlink:href="#hero"/></g></g>
</g></g>
"@
}
Add-Line '</g></svg>'

$full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile)
[IO.File]::WriteAllText($full, $sb.ToString().Replace("`r`n", "`n"), (New-Object Text.UTF8Encoding $false))
Write-Output "Wrote $full ($total contributions, $(@($days).Count) days)"
