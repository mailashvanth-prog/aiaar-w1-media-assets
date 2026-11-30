# AIAAR_WONDER_PROMPT.md: the ultimate visual upgrade (Flow edition)

This file sits on top of `AIAAR_VISUAL_PLAN_PROMPT.md` and `docs/visual-audit.md`. **Where they conflict, this file wins.**

## Owner decisions (3 Oct 2026). These override the old plan.

1. **Google Flow clips are allowed.**
   - 7 clips are in `media-src/` (A1–A7, described below).
   - The old rule "no AI-generated images" is lifted **for these clips only**. All other textures stay procedural (`textures.js`).
2. **The avatar stays exactly as it is.**
   - Use `static/avatar.webp` unchanged: never regenerate, redraw, restyle or replace it.
   - Animate it only with code: layers, glow, parallax, masks.
3. **These rules still hold:**
   - text-only chat: no voice, no Hugging Face, no new API keys
   - the main app has no build step (plain ES modules)
   - all 69 tests stay green
   - never read `.env`
   - stop after every phase
4. **The "Veo" mark stays visible.** Every clip has a small "Veo" mark bottom-right. AIAAR is a private local app, so leave it visible. Never crop, blur or mask it.

**Already built (don't redo):**
- Phase 0: tokens and module split
- Lenis on `gsap.ticker`
- the WebGL Core (`static/js/core3d.js`), with moods
- the kinetic SplitText hero
- **New:** `static/js/flowmedia.js` gives you `sequence()`, `playOnce()` and `ambient()`, all with calm and reduced-motion fallbacks. Use it for every clip.

---

## 0. The big idea: ONE GOLDEN CORE, ONE JOURNEY

On Saras Dynamics, one red signal travels the whole page. On AIAAR, the travelling thing is **the golden Core**.

- The **A1 Ignition** clip gives birth to it: a spark becomes a **faceted golden glass sphere with molten gold inside**, ringed with light.
- The WebGL Core (`core3d.js`) is also a faceted sphere, so the hand-off from the clip to live 3D is invisible.
- From the hero onwards, the Core is the **only thing that glows**, and it travels the story until it **docks into the chat send button** at the End.

**Video gives cinema; code gives life.**
- The clips are the cinematic surfaces.
- The Core, all text, chips, cards, numbers and buttons are live code on top of them.
- Never bake text into video, and never try to make a video line up pixel-perfectly with DOM elements.

---

## 1. The clips (in `media-src/`)

All are 1280×720, 24 fps, 8 s, H.264 with an audio track (strip it), and carry a visible Veo mark.

| File | What it actually shows (checked frame by frame) | Pattern | Where |
|---|---|---|---|
| `A1-ignition.mp4` | A spark ignites, becomes a faceted golden glass sphere, molten gold fills it, a ring of light wraps it. One-way. | **playOnce** | Boot |
| `A2-smoke-wipe.mp4` | Golden smoke billows in from the edges and fills the frame, getting brighter. **Not loopable** (seam SSIM 0.37). | **playOnce** as a transition | Boot → App reveal, and Story ⇄ Work mode switch (encoded 0–7 s, played at `playbackRate` 2.5 ≈ 2.8 s; the smoke only reaches frame centre at ~5–6 s, so a 2.5 s cut never covers) |
| `A3-hud-pedestal.mp4` | A tilted golden HUD ring disc with tick marks rotating slowly, seen from about 30° above. Loops almost cleanly (SSIM 0.87). | **ambient** loop with a 0.5 s crossfade | Meet: a **hologram pedestal** under the floating avatar |
| `A4-glass-constellation.mp4` | A sphere of frosted glass tiles with golden beams; the camera dives inside to a ring tunnel. | **sequence** (scrubbed) | 04 Orchestrator |
| `A5-night-earth.mp4` | Earth at night centred on India, golden city lights, golden arcs flowing out. | **sequence** (scrubbed) | 05 Real-time |
| `A6-glass-deck.mp4` | A frosted card fans into a stack, then lays out into a **2×2** grid with golden edge light. | **sequence** (scrubbed) | 06 Idea → Deck |
| `A7-light-chain.mp4` | A glass track with glass marbles; golden light flows along it (shallow depth of field). | **sequence** (scrubbed) | 07 Chains |

### Encoding (copy the `flow-media-integration` skill scripts into `scripts/media/` first)

Get the scripts from `%USERPROFILE%\.claude\skills\flow-media-integration\scripts\` or `%USERPROFILE%\.gemini\config\skills\flow-media-integration\scripts\`, then run:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/media/inspect.ps1 -Path media-src/A1-ignition.mp4   # repeat for each, LOOK at qa/media/*
powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/A1-ignition.mp4 -Pattern intro -Name ignition -Out static/media
powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/A2-smoke-wipe.mp4 -Pattern intro -Name smoke -Out static/media
powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/A3-hud-pedestal.mp4 -Pattern ambient -Name pedestal -Out static/media
powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/A4-glass-constellation.mp4 -Pattern sequence -Name constellation -Fps 12 -Out static/media
powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/A5-night-earth.mp4 -Pattern sequence -Name earth -Fps 12 -Out static/media
powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/A6-glass-deck.mp4 -Pattern sequence -Name deck -Fps 12 -Out static/media
powershell -ExecutionPolicy Bypass -File scripts/media/encode.ps1 -Path media-src/A7-light-chain.mp4 -Pattern sequence -Name chain -Fps 12 -Out static/media
```

- Flask serves `static/`, so frames are reached at `/static/media/<name>/f_001.webp` and onward.
- Each sequence must be **5 MB or less**. Lower `-Fps` to 10 before lowering quality.
- Add `media-src/` to `.gitignore`.

---

## 2. Layout: give the story the whole stage

The story is squeezed today between a solid-yellow sidebar and an always-on right rail.

### Story mode (home scroll)
- Full-bleed.
- The sidebar becomes a slim **glass dock**: icons only, 64px, expands on hover.
- The right rail is hidden. Live data moves into the story:
  - weather becomes the 05 Earth city cards
  - headlines become a glass ticker in 05
  - system status becomes one quiet line in the hero

### Work mode (chat)
- The sidebar comes back as **dark glass**; the right rail is optional and collapsible.
- Switching modes plays a **smoke wipe**: A2 (0–7 s) at 2.5× speed, as a full-screen overlay at `mix-blend-mode: screen`, then a 600 ms clip-path reveal.

### Yellow budget
Yellow goes only on:
- the Core
- the active nav item
- the primary button
- live dots
- one word per headline

Never on large surfaces. The clips already carry the gold.

---

## 3. Glassmorphism

Glass only looks premium with something alive behind it. The clips and the Core provide that everywhere.

**Tokens:**
- `--glass-bg: rgba(14,14,14,.55)`, `--glass-bg-strong: rgba(14,14,14,.72)`
- `--glass-blur: 22px`, `--glass-sat: 140%`
- `--glass-border: 1px solid rgba(255,255,255,.08)`
- `--glass-hi: inset 0 1px 0 rgba(255,255,255,.10)`
- a cursor sheen: a radial gradient at `--mx` / `--my`, at most 6% white

**Recipe:**
```css
backdrop-filter: blur(var(--glass-blur)) saturate(var(--glass-sat));
background: var(--glass-bg);
border: var(--glass-border);
box-shadow: var(--glass-hi), var(--depth-2);
```

**Rules:**
- At most **6 blurred surfaces** on screen at once.
- Fallback: with `@supports not (backdrop-filter)`, or on low-power devices, use `--glass-bg-strong` with no blur.
- Glass panels use a 20px radius. Text sitting on top of a moving clip always uses `--glass-bg-strong`.

---

## 4. Kinetic type

Use each move where it means something, not everywhere.

| Move | How | Where |
|---|---|---|
| Mask rise | SplitText lines, `mask:'lines'`, `autoSplit`, after `document.fonts.ready` | Section titles, once |
| Scramble resolve | ScrambleText | Boot name, the 04 chosen tool name |
| Weight wave | Variable weight follows the cursor (quickTo, ±200, falloff over 6 chars) | End word "ASK." only |
| Velocity skew | quickTo `skewY`, clamped to ±5° | Big headings while scrolling fast |
| Split-around | Words part around the avatar, scrubbed | Meet. Fix the "MEE_ AAF" clipping: `clamp(64px, 11vw, 200px)`, measured so words never touch the edges or the avatar |
| Typewriter → stream | The question types in, then the answer streams word by word | 03 demo |

---

## 5. Section by section (one signature moment each)

| # | Section | Media | Signature moment | Must fix |
|---|---|---|---|---|
| — | **Boot** (≤ 8.5 s, once per session, skippable) | A1 playOnce, then A2 | Ignition plays; at 6.5 s the crown emblem draws (DrawSVG) over the ring and the name scrambles in. ENTER fades in at full contrast. On ENTER, A2 smoke-wipe and clip-path reveal the app. | The ENTER button is invisible at first today. Never block for more than 2.2 s without showing **SKIP**. |
| 01 | **Hero** | WebGL Core | **Hand-off:** the Core first renders at the exact screen position and size of A1's last frame, then crossfades in (0.4 s). Tune `core3d.js` colours to match: amber facets, molten interior, fresnel rim. Kinetic headline; glass input dock; one status line. | Remove the three stat pills. |
| — | **Quick actions** | — | Glass bento with cursor sheen and tilt ≤ 8°; "Make a deck" becomes glass with a yellow edge. | Drop the weather and headline tiles (they duplicate 05). |
| — | **Meet** | A3 ambient | **Your exact avatar floats above the golden HUD pedestal like a hologram:** a slow bob (±6px), a soft yellow under-glow, a faint scan-line mask. "MEET" and "AIAAR" split around it on scroll. | The clipping. The avatar file is unchanged. |
| 02 | **Understands** | WebGL Core | Edges draw out from the Core hub (DrawSVG scrubbed); each glass chip ignites as its edge lands. | Keep it; it's the cleanest section. |
| 03 | **Answers** | Mini Core | Pinned live demo with the **real chat components**: the question types in, chips shimmer (Wikipedia → News), the answer streams in. | It's blank at the start today. Content must be visible at progress 0. |
| 04 | **Orchestrator** | A4 sequence, pin `+=220%` | Scrolling **dives through the glass constellation**. At the end (ring tunnel) the **21 tool chips** (HTML glass) settle around the ring. Clicking a category makes the matching chip glow and its name scramble-resolve. | Chip positions: a simple overlap pass, 64px from the edges, and bottom padding equal to the dock height. **Retire the Three.js orbit scene** once the sequence works. |
| 05 | **Real-time** | A5 sequence, pin `+=160%` | Scrolling rotates the night Earth and the golden arcs grow. Glass city cards (Chennai HOME, Tokyo, London, New York, Dubai, Sydney) count up **live** temperatures once, plus a glass headline ticker. | Arcs in the clip are decorative: copy must not claim they're live data. **Retire the Three.js globe.** |
| 06 | **Idea → Deck** | A6 sequence, pin `+=150%` | The idea card (HTML glass) fades into the clip's card; scrolling fans it to a stack, then a 2×2 grid. The real **Run** button calls `slides.py` and shows a Download card. | The empty preview panel today. |
| 07 | **Chains** | A7 sequence, horizontal pin | Scrolling drives the light along the glass track. The 3 chain cards (HTML glass) slide in as the light passes each marble. | The tiny connectors. |
| — | **End** | WebGL Core | The "ASK." weight wave, then the Core shrinks and **docks into the send button**; the input auto-focuses. A tool marquee runs underneath. | It's empty at the start today. |
| — | **Chat** | Mini Core | Glass bubbles at 0.72 opacity with a spring entry; the mini Core in the header follows moods; a glowing caret; shimmering tool chips. | Readability first. |

**One WebGL context in total:** the Core (hero / 02 / 03 / End / chat header). The orbit and globe WebGL scenes are replaced by sequences, which frees the GPU.

**Global SaaS motion patterns:**
- magnetic primary buttons (0.35)
- a cursor dot with labels (`ASK`, `DRAG`, `OPEN`) on fine pointers
- cursor sheen on glass
- a `Ctrl K` glass command palette

**Never add:** gradient blobs, fake metrics, glow on anything that isn't live, or text inside videos.

---

## 6. Quality gates (measure, never claim)

- **Speed:** LCP under 2.5 s, CLS under 0.05, INP under 200 ms. Load the first 12 frames of a sequence only when its section is within one screen.
- **Smoothness:** 55 FPS or more at 4× CPU throttle while scrubbing 04 and 05. Sequence draw under 2 ms per frame. Traces go in `qa/perf/`.
- **Fallbacks (calm, reduced motion, no WebGL):** no pins and no scrubbing. Clips show their still frame, the avatar is static on the pedestal still, everything is readable, and chat fully works.
- **Before / after screenshots:** a playwright suite at 1440 and 390, all modes, saved in `qa/shots/wonder/`.
- QA.md and PERF.md contain only numbers backed by a file in `qa/`.

---

## 7. Phases (stop after each one: screenshots at 1440 and 390, `pytest -q`, measured numbers; then wait for `next`)

| Phase | Work |
|---|---|
| **W0** | Commit `before wonder`. Read this file, the plan and the audit. List what's built versus missing. |
| **W1** | **Media:** inspect and encode all 7 clips (§1); add `media-src/` to .gitignore; record sizes in PERF.md. |
| **W2** | **Layout and glass:** Story / Work modes, glass dock, hidden rail, glass tokens, yellow budget, smoke-wipe mode switch. |
| **W3** | **Boot and hero:** A1 → crown → ENTER → A2 reveal; the pixel-matched clip-to-Core hand-off; kinetic hero. |
| **W4** | **Meet → 03:** avatar hologram on the A3 pedestal; clipping fix; edges from the Core; the live 03 demo. |
| **W5** | **04 → End:** the A4, A5, A6 and A7 sequences with glass overlays; retire the orbit and globe WebGL; the Core docks into send. |
| **W6** | **Chat polish, the command palette, the QA and performance gates.** Rewrite QA.md and PERF.md with evidence paths only. |

**Skills to load:**
- **flow-media-integration (required for W1 and W5)**
- gsap-core, gsap-timeline, gsap-scrolltrigger, gsap-plugins, gsap-utils, gsap-performance
- three-best-practices, shader-glsl
- premium-web-motion, frontend-design, design-taste-frontend
- accessibility, core-web-vitals, webapp-testing, playwright-cli
- scroll-engine, interaction-engine, typography-engine, performance-engine, qa-engine

**Done means:** a golden spark becomes the Core, the Core travels through glass and gold, your avatar floats on its pedestal, and the Core finally lands in the send button. Nothing is clipped, empty or overlapping at 1440 or 390, and every number is measured.
