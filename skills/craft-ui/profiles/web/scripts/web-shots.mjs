#!/usr/bin/env node
// Capture a page in headless Chromium (Playwright) as light, dark, largest-text, high-contrast, forced-colors and
// lengthened-text PNGs, plus text evidence: the ARIA snapshot, the hit targets, the running animations under
// reduced motion and the Tab focus order.
//
// Usage: [SHOTS="light dark text a11y"] [VIEWPORT=mobile|tablet|desktop|<W>x<H>] [SETTLE=<ms>] [FULL_PAGE=1]
//        [TABS=<n>] [SETUP=<module.mjs>] [STORAGE_STATE=<auth.json>] [PLAYWRIGHT_DIR=<dir>]
//        web-shots.mjs <url or file> <out-dir> <screen>
// Writes <out-dir>/<screen>-<shot>.png per picture shot, and <screen>-glance.png (scripts/glance.sh) after light.
//   light     prefers-color-scheme light, no reduced motion, no forced colors, browser font size 16 px
//   dark      prefers-color-scheme dark
//   text      the browser's font size at 32 px (200%, Chrome's "Very large" is 24): rem and em grow, px does not
//   contrast  prefers-contrast: more
//   forced    forced-colors: active (Windows High Contrast)
//   long      every visible text node lengthened by about 40% after load (C5); file <screen>-long.png
//   min       a 320 px wide viewport (WCAG 1.4.10 reflow, a 1280 px window at 400% zoom)
//   wide      a 1920 x 1080 viewport
//   motion    prefers-reduced-motion: reduce; writes <screen>-motion.txt, the animations still running
//   a11y      light; writes <screen>-aria.yml (ARIA snapshot) and <screen>-targets.txt (one row per control:
//             role|name|W x H css px, "<24px" below the WCAG 2.5.8 minimum)
//   focus     light; presses Tab TABS times (default 20) and writes <screen>-focus.txt, one row per stop
// VIEWPORT: mobile 390x844 (touch, 3x), tablet 820x1180 (touch, 2x), desktop 1440x900 (1x); default mobile.
// Every shot opens its own browser context, so nothing carries over and nothing on the machine changes.
// SETUP is an ES module whose default export, async (page) => {}, runs after each load: the way to reach a screen
// that needs clicks or input. SETTLE is the wait after load and setup (default 800 ms).
// Playwright is resolved from PLAYWRIGHT_DIR, then the current directory, then this script's folder, then the
// global npm root (the same order as scripts/check-report.mjs).
import { createRequire } from "node:module";
import { execFileSync } from "node:child_process";
import { accessSync, constants, existsSync, statSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const die = (msg) => {
  console.error(`web-shots: ${msg}`);
  process.exit(1);
};

const [target, out, screen] = process.argv.slice(2);
if (!target || !out || !screen) die("usage: web-shots.mjs <url or file> <out-dir> <screen>");
const KNOWN = ["light", "dark", "text", "contrast", "forced", "long", "min", "wide", "motion", "a11y", "focus"];
const shots = (process.env.SHOTS ?? "light dark text a11y").split(/\s+/).filter(Boolean);
if (!shots.length) die("SHOTS is empty");
for (const s of shots) if (!KNOWN.includes(s)) die(`unknown shot "${s}" (use ${KNOWN.join(", ")})`);
const settle = Number(process.env.SETTLE ?? 800);
if (!Number.isFinite(settle) || settle < 0) die(`SETTLE must be milliseconds, got "${process.env.SETTLE}"`);
const tabs = Number(process.env.TABS ?? 20);
if (!Number.isInteger(tabs) || tabs < 1) die(`TABS must be a positive integer, got "${process.env.TABS}"`);
try {
  if (!statSync(out).isDirectory()) throw new Error();
  accessSync(out, constants.W_OK);
} catch {
  die(`out-dir "${out}" is not a writable directory`);
}

const VIEWPORTS = {
  mobile: { viewport: { width: 390, height: 844 }, deviceScaleFactor: 3, isMobile: true, hasTouch: true },
  tablet: { viewport: { width: 820, height: 1180 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true },
  desktop: { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1, isMobile: false, hasTouch: false },
};
const vp = process.env.VIEWPORT ?? "mobile";
let device = VIEWPORTS[vp];
if (!device) {
  const m = vp.match(/^(\d+)x(\d+)$/);
  if (!m) die(`VIEWPORT must be mobile, tablet, desktop or <W>x<H>, got "${vp}"`);
  device = { viewport: { width: +m[1], height: +m[2] }, deviceScaleFactor: 1, isMobile: false, hasTouch: false };
}
const url = existsSync(target) ? pathToFileURL(path.resolve(target)).href : target;
const here = path.dirname(fileURLToPath(import.meta.url));
const glance = path.join(here, "../../../scripts/glance.sh");

function loadPlaywright() {
  const bases = [process.env.PLAYWRIGHT_DIR, process.cwd(), here];
  try {
    bases.push(execFileSync("npm", ["root", "-g"], { encoding: "utf8" }).trim());
  } catch {}
  for (const base of bases.filter(Boolean)) {
    const req = createRequire(path.join(path.resolve(base), "noop.js"));
    for (const name of ["playwright", "@playwright/test"]) {
      try {
        return req(name);
      } catch {}
    }
  }
  die("Playwright not found: install it in a scratch dir (npm i playwright && npx playwright install chromium) " +
    "and pass PLAYWRIGHT_DIR=<that dir>, or run from a project that has it");
}
const { chromium } = loadPlaywright();
const setup = process.env.SETUP ? (await import(pathToFileURL(path.resolve(process.env.SETUP)).href)).default : null;
if (process.env.SETUP && typeof setup !== "function") die(`SETUP ${process.env.SETUP} has no default export function`);

// Lengthen every visible text node by about 40%, bracketed so clipping shows at either end.
const LENGTHEN = () => {
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT, {
    acceptNode: (n) => (n.parentElement && !n.parentElement.closest("script,style,noscript") && n.textContent.trim()
      ? NodeFilter.FILTER_ACCEPT : NodeFilter.FILTER_REJECT),
  });
  const nodes = [];
  while (walker.nextNode()) nodes.push(walker.currentNode);
  for (const n of nodes) {
    const t = n.textContent.trim();
    n.textContent = n.textContent.replace(t, `[${t} ${t.slice(0, Math.ceil(t.length * 0.4))}]`);
  }
};

// One row per control: role|name|W x H. Inline links inside running text are exempt from 2.5.8.
const TARGETS = () => {
  const sel = "a[href],button,input:not([type=hidden]),select,textarea,summary,[role=button],[role=link]," +
    "[role=checkbox],[role=switch],[role=tab],[role=menuitem],[role=option],[tabindex]:not([tabindex='-1'])";
  const rows = [];
  for (const el of document.querySelectorAll(sel)) {
    const r = el.getBoundingClientRect();
    const st = getComputedStyle(el);
    if (!r.width || !r.height || st.visibility === "hidden" || st.display === "none") continue;
    const role = el.getAttribute("role") || el.tagName.toLowerCase() + (el.type && el.tagName === "INPUT" ? `[${el.type}]` : "");
    const name = (el.getAttribute("aria-label") || el.textContent || el.getAttribute("title") || el.getAttribute("alt") ||
      el.getAttribute("placeholder") || "").replace(/\s+/g, " ").trim().slice(0, 60);
    const inline = el.tagName === "A" && st.display === "inline" && el.parentElement?.closest("p,li,td,dd");
    const small = !inline && (r.width < 24 || r.height < 24) ? "  <24px" : "";
    rows.push(`${role}|${name || "(no name)"}|${Math.round(r.width)}x${Math.round(r.height)}${inline ? "  inline" : ""}${small}`);
  }
  return rows;
};

const MOTION = () => document.getAnimations()
  .filter((a) => a.playState === "running")
  .map((a) => {
    const t = a.effect?.getComputedTiming?.() ?? {};
    const el = a.effect?.target;
    const where = el ? el.tagName.toLowerCase() + (el.id ? `#${el.id}` : "") +
      (typeof el.className === "string" && el.className.trim() ? "." + el.className.trim().split(/\s+/).slice(0, 2).join(".") : "") : "?";
    const name = a.animationName || a.transitionProperty || a.id || "(script)";
    return `${a.constructor.name}|${name}|${where}|${Math.round(t.duration || 0)} ms|iterations ${t.iterations}`;
  });

const FOCUSED = () => {
  const el = document.activeElement;
  if (!el || el === document.body) return null;
  const st = getComputedStyle(el);
  const ring = (st.outlineStyle !== "none" && parseFloat(st.outlineWidth) > 0) || st.boxShadow !== "none";
  const name = (el.getAttribute("aria-label") || el.textContent || el.getAttribute("title") || el.getAttribute("placeholder") || "")
    .replace(/\s+/g, " ").trim().slice(0, 60);
  const role = el.getAttribute("role") || el.tagName.toLowerCase();
  const r = el.getBoundingClientRect();
  return { text: `${role}|${name || "(no name)"}|${ring ? "ring" : "no outline or shadow"}` +
    `${r.bottom < 0 || r.top > innerHeight ? "|off-screen" : ""}` };
};

const browser = await chromium.launch();
const written = [];
const write = (file, text) => {
  writeFileSync(file, text);
  written.push(file);
};
try {
  for (const shot of shots) {
    const opts = { ...device, colorScheme: "light", reducedMotion: "no-preference", forcedColors: "none" };
    if (shot === "dark") opts.colorScheme = "dark";
    if (shot === "contrast") opts.contrast = "more";
    if (shot === "forced") opts.forcedColors = "active";
    if (shot === "motion") opts.reducedMotion = "reduce";
    if (shot === "min") opts.viewport = { width: 320, height: device.viewport.height };
    if (shot === "wide") Object.assign(opts, { viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1, isMobile: false, hasTouch: false });
    if (process.env.STORAGE_STATE) opts.storageState = process.env.STORAGE_STATE;
    const context = await browser.newContext(opts);
    const page = await context.newPage();
    if (shot === "text") {
      const cdp = await context.newCDPSession(page);
      await cdp.send("Page.setFontSizes", { fontSizes: { standard: 32, fixed: 26 } });
    }
    const res = await page.goto(url, { waitUntil: "load" }).catch((e) => die(`cannot load ${url}: ${e.message.split("\n")[0]}`));
    if (res && !res.ok()) die(`${url} answered ${res.status()}`);
    if (setup) await setup(page);
    if (shot === "long") await page.evaluate(LENGTHEN);
    await page.waitForTimeout(settle);

    const base = path.join(out, `${screen}-${shot}`);
    if (shot === "a11y") {
      write(`${base.replace(/-a11y$/, "")}-aria.yml`, (await page.locator("body").ariaSnapshot()) + "\n");
      const rows = await page.evaluate(TARGETS);
      write(`${base.replace(/-a11y$/, "")}-targets.txt`, `# role|name|W x H css px (viewport ${opts.viewport.width}x${opts.viewport.height})\n${rows.join("\n")}\n`);
    } else if (shot === "motion") {
      const rows = await page.evaluate(MOTION);
      write(`${base}.txt`, `# running under prefers-reduced-motion: reduce, ${settle} ms after load\n# type|name|target|duration|iterations\n` +
        (rows.length ? rows.join("\n") : "none") + "\n");
    } else if (shot === "focus") {
      const rows = [];
      let prev = await page.evaluateHandle(() => document.activeElement);
      for (let i = 1; i <= tabs; i++) {
        await page.keyboard.press("Tab");
        const handle = await page.evaluateHandle(() => document.activeElement);
        const same = await page.evaluate(([a, b]) => a === b, [handle, prev]);
        const row = await page.evaluate(FOCUSED).then((f) => f?.text ?? "(body: focus left the page or went nowhere)");
        rows.push(`${i}. ${row}${same ? "|same as before" : ""}`);
        prev = handle;
      }
      write(`${base}.txt`, `# Tab stops: role|name|focus indicator; "no outline or shadow" needs a look at the capture\n${rows.join("\n")}\n`);
    } else {
      await page.screenshot({ path: `${base}.png`, fullPage: process.env.FULL_PAGE === "1" });
      written.push(`${base}.png`);
      if (shot === "light") {
        execFileSync(glance, [`${base}.png`, path.join(out, `${screen}-glance.png`)], { stdio: ["ignore", "ignore", "inherit"] });
        written.push(path.join(out, `${screen}-glance.png`));
      }
    }
    await context.close();
  }
} finally {
  await browser.close();
}
for (const f of written) console.log(f);
