<#
  encode.ps1 - encode a clip (or an image sequence) for the web.
  Patterns:
    ambient  -> <Out>/<Name>.mp4 + .webm (no audio, loop-ready) + -poster.jpg (first) + -still.jpg (middle)
    intro    -> <Out>/<Name>.mp4 + .webm (no audio)            + -poster.jpg (first) + -still.jpg (LAST)
    sequence -> <Out>/<Name>/f_001.webp ... + manifest.json {count,width,height,fps}
    film     -> <Out>/<Name>-film.mp4 + .webm (audio kept)     + -poster.jpg
  Examples:
    powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/F-terrain-16x9.mp4 -Pattern intro -Name terrain
    powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/F-tower-16x9.mp4 -Pattern sequence -Name tower -Fps 12 -Quality 70
    powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path "renders/core_%04d.png" -InputFps 24 -Pattern sequence -Name core
  Never upscales: width is capped at the source width.
#>
param(
  [Parameter(Mandatory = $true)][string]$Path,
  [Parameter(Mandatory = $true)][ValidateSet('ambient', 'intro', 'sequence', 'film')][string]$Pattern,
  [Parameter(Mandatory = $true)][string]$Name,
  [int]$Width = 1280,
  [int]$Fps = 12,
  [int]$Quality = 70,
  [int]$InputFps = 0,          # set for image-sequence inputs (e.g. renders/frame_%04d.png)
  [string]$Out = "public/media",
  [double]$BudgetMB = 0         # 0 = default per pattern
)
$ErrorActionPreference = 'Continue'
$inv = [Globalization.CultureInfo]::InvariantCulture

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) {
  Write-Error "ffmpeg not found. Install it with:  winget install ffmpeg   (then open a new terminal)"; exit 1
}
New-Item -ItemType Directory -Force -Path $Out | Out-Null

$inArgs = @()
if ($InputFps -gt 0) { $inArgs += @('-framerate', "$InputFps") }
$inArgs += @('-i', $Path)

$scale = "scale='min($Width,iw)':-2"
$base = Join-Path $Out $Name

function Get-SizeMB([string[]]$files) {
  $sum = 0
  foreach ($f in $files) { if (Test-Path -LiteralPath $f) { $sum += (Get-Item -LiteralPath $f).Length } }
  return [math]::Round($sum / 1MB, 2)
}
function Check-Budget([double]$mb, [double]$budget, [string]$label) {
  if ($mb -gt $budget) { Write-Warning ("{0}: {1} MB is OVER the {2} MB budget. Lower width, fps or quality." -f $label, $mb, $budget) }
  else { Write-Host ("{0}: {1} MB (budget {2} MB) OK" -f $label, $mb, $budget) }
}

switch ($Pattern) {
  { $_ -in 'ambient', 'intro' } {
    & ffmpeg -v error -y @inArgs -an -vf $scale -c:v libx264 -crf 26 -preset slow -pix_fmt yuv420p -movflags +faststart "$base.mp4"
    & ffmpeg -v error -y @inArgs -an -vf $scale -c:v libvpx-vp9 -b:v 0 -crf 36 -row-mt 1 "$base.webm"
    & ffmpeg -v error -y @inArgs -vf $scale -frames:v 1 -q:v 3 "$base-poster.jpg"
    if ($Pattern -eq 'intro') {
      & ffmpeg -v error -y -sseof -0.1 @inArgs -vf $scale -frames:v 1 -update 1 -q:v 3 "$base-still.jpg"
    } else {
      & ffmpeg -v error -y -ss 2 @inArgs -vf $scale -frames:v 1 -q:v 3 "$base-still.jpg"
    }
    $budget = if ($BudgetMB -gt 0) { $BudgetMB } else { 2.5 }
    Check-Budget (Get-SizeMB @("$base.mp4")) $budget "$Name.mp4"
    Check-Budget (Get-SizeMB @("$base.webm")) $budget "$Name.webm"
    Write-Host "Posters: $base-poster.jpg (first frame), $base-still.jpg ($(if ($Pattern -eq 'intro') {'last'} else {'mid'}) frame)"
  }
  'sequence' {
    $dir = $base
    if (Test-Path -LiteralPath $dir) { Get-ChildItem -LiteralPath $dir -Filter 'f_*.webp' | Remove-Item -Force }
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    & ffmpeg -v error -y @inArgs -vf "fps=$Fps,$scale" -c:v libwebp -quality $Quality -compression_level 6 (Join-Path $dir 'f_%03d.webp')
    $files = Get-ChildItem -LiteralPath $dir -Filter 'f_*.webp' | Sort-Object Name
    if ($files.Count -eq 0) { Write-Error "No frames written. Does this ffmpeg build include libwebp?"; exit 1 }
    $dims = (& ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 $files[0].FullName) -split ','
    $manifest = [ordered]@{
      count  = $files.Count
      width  = [int]$dims[0]
      height = [int]$dims[1]
      fps    = $Fps
      pattern = 'f_%03d.webp (1-based)'
      source = (Split-Path -Leaf $Path)
    }
    $manifest | ConvertTo-Json | Set-Content -Encoding UTF8 (Join-Path $dir 'manifest.json')
    $budget = if ($BudgetMB -gt 0) { $BudgetMB } elseif ($Width -le 800) { 3 } else { 5 }
    Check-Budget (Get-SizeMB ($files | ForEach-Object { $_.FullName })) $budget "$Name sequence ($($files.Count) frames, $($dims[0])x$($dims[1]))"
    Write-Host "Manifest: $(Join-Path $dir 'manifest.json')"
  }
  'film' {
    & ffmpeg -v error -y @inArgs -vf $scale -c:v libx264 -crf 23 -preset slow -pix_fmt yuv420p -c:a aac -b:a 128k -movflags +faststart "$base-film.mp4"
    & ffmpeg -v error -y @inArgs -vf $scale -c:v libvpx-vp9 -b:v 0 -crf 33 -row-mt 1 -c:a libopus -b:a 96k "$base-film.webm"
    & ffmpeg -v error -y @inArgs -vf $scale -frames:v 1 -q:v 3 "$base-poster.jpg"
    Write-Host ("Film: {0} MB mp4, {1} MB webm (load only when the modal opens; add a .vtt captions track)" -f (Get-SizeMB @("$base-film.mp4")), (Get-SizeMB @("$base-film.webm")))
  }
}

Write-Host ""
Write-Host "Record these sizes in PERF.md. Visible watermark? The gate in SKILL.md applies before deploy."
