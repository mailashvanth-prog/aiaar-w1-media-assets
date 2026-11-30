// AIAAR screenshot harness. Usage:
//   node scripts/qa/shoot.mjs <label> [--boot] [--calm]
// Expects Flask running on http://127.0.0.1:5000 (PORT env to override).
// CDN scripts are served from qa/vendor/ (copied from a local node_modules) so this works offline.
// /api/weather and /api/news are answered with QA FIXTURES (marked as such) so cards render without network.
import { createRequire } from "node:module";
import { execSync } from "node:child_process";
const require = createRequire(import.meta.url);
let pw; try { pw = require("playwright"); } catch { pw = require(execSync("npm root -g").toString().trim() + "/playwright"); }
const { chromium } = pw;
import fs from "node:fs";
import path from "node:path";

const ROOT = path.resolve(path.dirname(new URL(import.meta.url).pathname), "../..");
const VENDOR = process.env.AIAAR_VENDOR || path.join(ROOT, "qa/vendor");
const BASE = `http://127.0.0.1:${process.env.PORT || 5000}`;
const label = process.argv[2] || "shots";
const withBoot = process.argv.includes("--boot");
const calmMode = process.argv.includes("--calm");
const OUT = path.join(ROOT, "qa/shots", label);
fs.mkdirSync(OUT, { recursive: true });

const STUB_SCRAMBLE = `gsap.registerPlugin({name:"scrambleText",init(t,v){this.t=t;this.v=typeof v==="object"?v.text:v;},render(r,d){if(r>=1)d.t.textContent=d.v;}});`;
const vendorMap = [
  [/gsap\/[\d.]+\/gsap\.min\.js/, "gsap.min.js"],
  [/gsap\/[\d.]+\/ScrollTrigger\.min\.js/, "ScrollTrigger.min.js"],
  [/gsap\/[\d.]+\/SplitText\.min\.js/, "SplitText.min.js"],
  [/gsap\/[\d.]+\/DrawSVGPlugin\.min\.js/, "DrawSVGPlugin.min.js"],
  [/lenis@[\d.]+\/dist\/lenis\.min\.js/, "lenis.min.js"],
  [/three@[\d.]+\/build\/three\.module(\.min)?\.js/, "three.module.min.js"],
  [/three@[\d.]+\/build\/three\.core(\.min)?\.js/, "three.core.min.js"],
];
const WX = { ok: true, city: "Chennai", country_code: "IN", current: { temp_c: 31, feels_like_c: 37, condition: "Partly cloudy (QA fixture)", code: 2, is_day: 1, humidity_pct: 70, wind_kmh: 14 }, today: { precip_prob: 20, uv_max: 8.1 }, forecast: ["Sat", "Sun", "Mon", "Tue", "Wed"].map((d, i) => ({ weekday: d, code: i % 2 ? 2 : 1, max_c: 33 - i, min_c: 26 })), sources: [{ url: "https://open-meteo.com/" }] };
const NEWS = { ok: true, headlines: [1, 2, 3, 4, 5, 6].map(i => ({ title: `QA fixture headline ${i}: placeholder text for layout`, source: "QA", link: "https://example.com", ago: `${i}h` })) };

const SECTIONS = ["sec-home", "quick", "sec-meet", "sec-understand", "sec-answer", "sec-tools", "sec-realtime", "sec-slides", "sec-automation", "sec-end"];

async function route(page) {
  await page.route(/cdnjs\.cloudflare\.com|cdn\.jsdelivr\.net|unpkg\.com/, r => {
    const url = r.request().url();
    for (const [re, f] of vendorMap) if (re.test(url)) return r.fulfill({ path: path.join(VENDOR, f), contentType: "application/javascript", headers: { "Access-Control-Allow-Origin": "*" } });
    if (/ScrambleTextPlugin/.test(url)) return r.fulfill({ body: STUB_SCRAMBLE, contentType: "application/javascript" });
    return r.fulfill({ body: "/* stub: not available offline */", contentType: "application/javascript" });
  });
  await page.route(/fonts\.(googleapis|gstatic)\.com/, r => r.fulfill({ body: "", contentType: "text/css" }));
  await page.route("**/api/weather**", r => r.fulfill({ json: WX }));
  await page.route("**/api/news**", r => r.fulfill({ json: NEWS }));
}

const browser = await chromium.launch({ args: ["--use-gl=swiftshader", "--enable-webgl", "--ignore-gpu-blocklist"] });
const report = [];
for (const [name, vp] of [["1440", { width: 1440, height: 900 }], ["390", { width: 390, height: 844 }]]) {
  const ctx = await browser.newContext({ viewport: vp, deviceScaleFactor: 1, reducedMotion: calmMode ? "reduce" : "no-preference" });
  const page = await ctx.newPage();
  const errors = [];
  page.on("pageerror", e => errors.push(String(e)));
  page.on("console", m => { if (m.type() === "error") errors.push(m.text()); });
  await route(page);
  // the cloud box has 2 cores; pretend to be a normal desktop so lowPower() doesn't disable WebGL at 1440
  if (vp.width > 860) await page.addInitScript(() => Object.defineProperty(navigator, "hardwareConcurrency", { get: () => 8 }));
  await page.addInitScript(() => { const g = HTMLCanvasElement.prototype.getContext; window.__gl = new Set(); HTMLCanvasElement.prototype.getContext = function (t, ...a) { const c = g.call(this, t, ...a); if (c && /webgl/.test(t)) window.__gl.add(this); return c; }; });
  if (!withBoot) await page.addInitScript(() => sessionStorage.setItem("aiaar.boot", "1"));
  await page.goto(BASE + "/", { waitUntil: "networkidle" });
  if (withBoot) {
    for (const t of [300, 1200, 2500, 4500, 7000, 9000]) {
      await page.waitForTimeout(t - (report.lastT || 0)); report.lastT = t;
      await page.screenshot({ path: path.join(OUT, `${name}-boot-${String(t).padStart(4, "0")}.png`) });
    }
    report.lastT = 0;
  }
  await page.waitForTimeout(2500);
  await page.screenshot({ path: path.join(OUT, `${name}-00-top.png`) });
  const scroller = "#scroll";
  for (const [i, id] of SECTIONS.entries()) {
    const info = await page.evaluate(([sel, id]) => {
      const sc = document.querySelector(sel), el = document.getElementById(id);
      if (!sc || !el) return null;
      const st = window.ScrollTrigger && ScrollTrigger.getAll().find(t => t.pin && (t.trigger === el || el.contains(t.trigger)));
      const top = st ? st.start : el.getBoundingClientRect().top - sc.getBoundingClientRect().top + sc.scrollTop;
      return { top, end: st ? st.end : null };
    }, [scroller, id]);
    if (!info) continue;
    const stops = info.end ? [["a", info.top], ["b", info.top + (info.end - info.top) * 0.5], ["c", info.end - 2]] : [["a", info.top]];
    for (const [tag, y] of stops) {
      await page.evaluate(([sel, y]) => {
        const sm = window.AIAAR && window.AIAAR.smooth;
        if (!(sm && sm.scrollTo && sm.scrollTo(y))) document.querySelector(sel).scrollTop = y;
        window.ScrollTrigger && ScrollTrigger.update();
      }, [scroller, y]);
      await page.waitForTimeout(1300);
      await page.screenshot({ path: path.join(OUT, `${name}-${String(i + 1).padStart(2, "0")}-${id}-${tag}.png`) });
    }
  }
  const metrics = await page.evaluate(() => ({
    scrollHeight: document.querySelector("#scroll")?.scrollHeight,
    webglContexts: window.__gl ? window.__gl.size : null,
    hOverflow: document.documentElement.scrollWidth > innerWidth,
  }));
  report.push({ viewport: name, errors: [...new Set(errors)].slice(0, 20), ...metrics });
  await ctx.close();
}
await browser.close();
fs.writeFileSync(path.join(OUT, "report.json"), JSON.stringify(report, null, 2));
console.log(JSON.stringify(report, null, 2));
