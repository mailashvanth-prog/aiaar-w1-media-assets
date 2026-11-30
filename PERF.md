# PERF.md: measured numbers only

Every number here comes from a file in `qa/`. If a number isn't backed by a file, it doesn't belong here.

## W1: encoded Flow media (`static/media/`, 3 Oct 2026)

**How they were made:**
- Encoded with `scripts/media/encode.sh`, the bash twin of `scripts/media/encode.ps1`.
- No audio track in any output. The Veo mark is visible bottom-right on every output: nothing was cropped, blurred or masked.
- Raw clips stay in `media-src/`, which is ignored by git.

### Videos (budget 2.5 MB each)

| File | Size | Length | Notes |
|---|---|---|---|
| ignition.mp4 / .webm | 1.24 / 1.23 MB | 8.0 s | intro; poster = first frame, still = last frame (the golden Core) |
| smoke.mp4 / .webm | 1.59 / 1.69 MB | 7.0 s | first 7 s of A2. The smoke only reaches frame centre at about 5–6 s, so a 2.5 s cut never covers the screen. Play at `playbackRate` 2.5 (≈2.8 s wipe). |
| pedestal.mp4 / .webm | 0.75 / 0.93 MB | 7.5 s | 0.5 s tail→head crossfade baked in. Seam SSIM between the last and first frame: **0.94** (raw clip: 0.87). |

### Scroll sequences (budget 5 MB desktop, 3 MB mobile)

| Folder | Frames | Size |
|---|---|---|
| constellation/ | 96 @ 12 fps, 1280×720 | 2.77 MB |
| constellation-m/ | 96 @ 12 fps, 720×406 | 1.46 MB |
| earth/ | 80 @ 10 fps, 1280×720, WebP q38 | 4.78 MB |
| earth-m/ | 80 @ 10 fps, 720×406, q55 | 2.78 MB |
| deck/ | 96 @ 12 fps, 1280×720 | 0.92 MB |
| deck-m/ | 96 @ 12 fps, 720×406 | 0.43 MB |
| chain/ | 96 @ 12 fps, 1280×720 | 1.05 MB |
| chain-m/ | 96 @ 12 fps, 720×406 | 0.50 MB |

**Earth sequence:** at 12 fps q70 it came to 8.44 MB because the city lights are dense detail.
- Following the plan, fps was lowered to 10 first: 6.22 MB at q60.
- Quality was then lowered to q38, which brought it to 4.78 MB.
- A side-by-side crop of the q38 output against the source frame showed only slight softening.
- Light denoising (`DENOISE=1`) did not help with this clip.

**Total `static/media/`:** 22.45 MB, but a page never loads all of it. Each section loads only its own sequence, desktop *or* mobile.

### Load and draw check: `qa/perf/w1-media-check.json`

- **Decoding:** every frame of all 8 sequences decoded in headless Chromium through Flask on localhost (`scripts/qa/media-check.mjs`).
- **Load time:** loading a full sequence took 175–546 ms on localhost. This is not a network number.
- **Draw time:** `sequence().draw()` CPU time measured ≤ 0.1 ms p95 at 1440×900. This is only the CPU-side call: canvas painting is deferred to the GPU, so the real cost needs a trace. Traces under 4× CPU throttle are scheduled for W6.
- **Videos:** the 3 videos loaded as WebM. This Chromium build has no H.264, so the MP4 files were checked with ffprobe instead.

## Baseline before wonder: `qa/shots/before-wonder/report.json`

| | 1440×900 | 390×844 |
|---|---|---|
| WebGL contexts created | 3 (Core, orbit, globe) | 0 (low-power path) |
| `#scroll` height | 14,129 px | 8,564 px |
| Page errors | 0 | 0 |
| Horizontal overflow | no | no |
