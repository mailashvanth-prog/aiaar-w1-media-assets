<#
  inspect.ps1 - look at a clip before using it on a site.
  Usage: powershell -ExecutionPolicy Bypass -File scripts/media/inspect.ps1 -Path media-src/clip.mp4 [-OutDir qa/media]
  Writes <name>-sheet.jpg (12 frames), -first.png, -last.png, -corner-br.png, -corner-bl.png
  and prints probe data + a loop-seam SSIM (1.0 = identical first/last frame).
#>
param(
  [Parameter(Mandatory = $true)][string]$Path,
  [string]$OutDir = "qa/media"
)
$ErrorActionPreference = 'Continue'

foreach ($tool in 'ffmpeg', 'ffprobe') {
  if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
    Write-Error "$tool not found. Install it with:  winget install ffmpeg   (then open a new terminal)"
    exit 1
  }
}
if (-not (Test-Path -LiteralPath $Path)) { Write-Error "File not found: $Path"; exit 1 }

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$name = [IO.Path]::GetFileNameWithoutExtension($Path)
$base = Join-Path $OutDir $name

Write-Host "== $Path"
& ffprobe -v error -show_entries "stream=codec_type,codec_name,width,height,r_frame_rate,nb_frames:format=duration,size" -of default=nw=1 $Path

$durText = (& ffprobe -v error -show_entries format=duration -of csv=p=0 $Path) | Select-Object -First 1
$dur = [double]::Parse($durText, [Globalization.CultureInfo]::InvariantCulture)
$rate = (12.0 / $dur).ToString('0.####', [Globalization.CultureInfo]::InvariantCulture)

& ffmpeg -v error -y -i $Path -vf "fps=$rate,scale=480:-2,tile=4x3" -frames:v 1 "$base-sheet.jpg"
& ffmpeg -v error -y -i $Path -frames:v 1 "$base-first.png"
& ffmpeg -v error -y -sseof -0.1 -i $Path -frames:v 1 -update 1 "$base-last.png"
& ffmpeg -v error -y -ss 1 -i $Path -vf "crop=iw/4:ih/6:iw*3/4:ih*5/6,scale=iw*2:-2" -frames:v 1 "$base-corner-br.png"
& ffmpeg -v error -y -ss 1 -i $Path -vf "crop=iw/4:ih/6:0:ih*5/6,scale=iw*2:-2" -frames:v 1 "$base-corner-bl.png"

$ssimLine = (& ffmpeg -hide_banner -i "$base-first.png" -i "$base-last.png" -lavfi ssim -f null - 2>&1) |
  ForEach-Object { "$_" } | Where-Object { $_ -match 'All:' } | Select-Object -First 1
if ($ssimLine -match 'All:([0-9.]+)') {
  $ssim = [double]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture)
  $verdict = if ($ssim -ge 0.90) { 'likely loops cleanly' } elseif ($ssim -ge 0.75) { 'loop needs a crossfade' } else { 'ONE-WAY clip: do not loop (use intro or sequence)' }
  Write-Host ("Loop seam SSIM: {0:N3}  ->  {1}" -f $ssim, $verdict)
}

$hasAudio = (& ffprobe -v error -select_streams a -show_entries stream=codec_type -of csv=p=0 $Path)
if ($hasAudio) { Write-Host "Audio track present: strip it (-an) for on-page use." }

Write-Host ""
Write-Host "Wrote: $base-sheet.jpg, -first.png, -last.png, -corner-br.png, -corner-bl.png"
Write-Host "NEXT: open and LOOK at these images. Check for warping, objects changing shape or count, flicker, garbled text,"
Write-Host "and any VISIBLE watermark in the corners. Record findings in MEDIA.md before choosing a pattern."
