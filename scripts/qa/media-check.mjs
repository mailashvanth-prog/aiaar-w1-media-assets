// Loads every encoded asset through Flask and times sequence draws. node scripts/qa/media-check.mjs
import { createRequire } from "node:module"; import { execSync } from "node:child_process"; import fs from "node:fs";
const require = createRequire(import.meta.url);
let pw; try { pw = require("playwright"); } catch { pw = require(execSync("npm root -g").toString().trim() + "/playwright"); }
const BASE = `http://127.0.0.1:${process.env.PORT || 5000}`;
const b = await pw.chromium.launch(); const p = await b.newPage({ viewport: { width: 1440, height: 900 } });
await p.goto(BASE + "/static/index.html".replace("/static/index.html", "/"), { waitUntil: "domcontentloaded" });
const out = await p.evaluate(async () => {
  const { sequence } = await import("/static/js/flowmedia.js");
  const res = {};
  for (const n of ["constellation", "earth", "deck", "chain", "constellation-m", "earth-m", "deck-m", "chain-m"]) {
    const m = await (await fetch(`/static/media/${n}/manifest.json`)).json();
    const t0 = performance.now();
    const imgs = await Promise.all(Array.from({ length: m.count }, (_, i) => new Promise(r => { const im = new Image(); im.onload = () => r(im.naturalWidth); im.onerror = () => r(0); im.src = `/static/media/${n}/f_${String(i + 1).padStart(3, "0")}.webp`; })));
    const loadMs = performance.now() - t0;
    const cv = document.createElement("canvas"); cv.width = 1440; cv.height = 900; document.body.appendChild(cv);
    const seq = sequence(cv, { count: m.count, url: i => `/static/media/${n}/f_${String(i + 1).padStart(3, "0")}.webp`, eager: m.count });
    await new Promise(r => setTimeout(r, 400));
    const times = [];
    for (let k = 0; k < 120; k++) { const t = performance.now(); seq.draw(k % m.count); times.push(performance.now() - t); }
    times.sort((a, b) => a - b); seq.destroy(); cv.remove();
    res[n] = { frames: m.count, decoded: imgs.filter(Boolean).length, size: `${m.width}x${m.height}`, loadAllMs: Math.round(loadMs), drawMedianMs: +times[60].toFixed(2), drawP95Ms: +times[114].toFixed(2) };
  }
  for (const v of ["ignition", "smoke", "pedestal"]) {
    res[v] = await new Promise(r => { const el = document.createElement("video"); el.muted = true; el.preload = "auto"; el.onloadedmetadata = () => r({ duration: +el.duration.toFixed(2), w: el.videoWidth, h: el.videoHeight }); el.onerror = () => r({ error: true }); el.src = `/static/media/${v}.webm`; });
    res[v].note = "webm tested; this Chromium build has no H.264, mp4 checked with ffprobe";
  }
  return res;
});
await b.close();
fs.mkdirSync("qa/perf", { recursive: true }); fs.writeFileSync("qa/perf/w1-media-check.json", JSON.stringify(out, null, 2));
console.log(JSON.stringify(out, null, 1));
