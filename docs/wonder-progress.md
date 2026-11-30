# Wonder progress

## W0: built vs missing (checked against the code on 3 Oct 2026)

**Tests:** `pytest -q` passes **71** tests (the plan says 69; 71 is the real count).

### Built (keep)
- Tokens and the module split: `state`, `motion`, `boot`, `hero`, `core3d`, `settings`, `app`.
- Lenis drives `#scroll` on `gsap.ticker`.
- The WebGL Core (`core3d.js`) with a mood table and a token pulse.
- Kinetic SplitText hero, magnetic buttons, cursor follower.
- `flowmedia.js` with `sequence`, `playOnce` and `ambient`.
- Boot (crown DrawSVG, ScrambleText, circular wipe, about 2.2 s, once per session).
- Pinned story sections: Meet, Understands, Answers, End.
- The slides demo and the real Run button.

### Missing or wrong (from `qa/shots/before-wonder/`)

**W2: layout and glass**
- There is no Story/Work mode split.
- The sidebar is solid yellow and the right rail is always on, so the story is squeezed.
- There are no glass tokens or recipe. Only a single `--glass` token exists, and there are 6 glass/backdrop rules.

**W3: boot and hero**
- Boot has no A1/A2 clips.
- There is no clip-to-Core hand-off.
- The hero still shows the three stat pills.

**W4: Meet to 03**
- Meet clips the words "MEE_ / AAF" at 1440 and at 390.
- There is no pedestal.
- 03 Answers is blank at progress 0 at 1440 (`1440-05-sec-answer-a.png`).

**W5: 04 to End**
- 04 and 05 use separate Three.js scenes. That is 3 WebGL contexts at 1440, against a target of 1.
- The 05 globe renders almost black in headless.
- 06 has an empty preview panel.
- At 1440, the 07 chain connectors are tiny (`1440-09-sec-automation-a.png`).
- End is nearly empty at the start and end of its pin at 1440. Only the middle shows "YOUR AI.".

**W6: chat polish and gates**
- `Ctrl K` is shown as a hint, but there is no command palette behind it.
- There is no QA.md, and no trace evidence yet.

## W1: media (done)
- See PERF.md for the sizes. The encoded assets are in `static/media/`, and `media-src/` is git-ignored.

**Plan correction:** for A2, use 0–7 s at 2.5× speed, not "the first 2.5 s". The smoke only fills the frame centre after about 5 s.

**Watch for in W5:**
- `sequence({fit:"cover"})` will crop the right edge of the frame on portrait screens, and the Veo mark sits there.
- On narrow viewports, use `fit:"contain"` (letterboxed on black) or a cover anchored to the right. Never crop the mark.

## Tooling
- `scripts/qa/shoot.mjs <label> [--boot] [--calm]` takes 1440 and 390 screenshots of every section, with start, middle and end stops for pinned sections.
  - CDNs are routed to `qa/vendor/`.
  - Weather and news come from **QA fixtures** (labelled as such on screen).
- `scripts/qa/sheet.py` builds a contact sheet from the screenshots.
- `scripts/qa/media-check.mjs` decodes all media and measures draw time.
- `scripts/media/encode.sh` is the Linux/macOS twin of `encode.ps1`.
