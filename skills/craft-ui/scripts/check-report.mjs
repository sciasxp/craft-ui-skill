// Checks an identity report (IDENTITY.md step 6, built from assets/identity.html) in headless Chromium:
// no external request, every image loads, no console error, light and dark, legible at 390 px (no horizontal
// scroll, no text under 12 px), contrast of every visible text (4.5:1, 3:1 for large text; opacity counted, disabled
// controls exempt; text the platform draws in its own style, marked data-platform="<what>", listed as noted) and of
// every declared pair (li[data-fg][data-bg][data-min]) in both appearances, the eight axes each with a status and
// evidence, every screen with a capture (or the reason it has none) framed in its own proportions (--device), a
// labelled mock and gains (a mock is drawn at 1 px per point: 11 px text passes in it), contrast measured once the
// entrance animations have ended, nav anchors that resolve, and no placeholder or example content left. A report of the new
// path (html[data-mode="new"], IDENTITY.md step 4c) has no axes: three directions in their place, one .chosen. Each
// screen's mock is written beside the page captures as mock-<n>-light.png and mock-<n>-dark.png, at 2x.
// It also checks the identity canvas (assets/canvas.html, html[data-canvas]): the same page checks, then in place of
// the report's structure the canvas's own: the Feels and Refuses lines, 3 to 6 one-line rules each with an exact value
// (a number, or a quoted string for voice), every required piece, at least 4 values on :root, focus styles, the
// caption under the palette bands, text in Components for every palette role marked data-text, and, when the optional
// Voice piece is there, at least 3 lines whose every .say Components or Application uses and no .never.
//
// Usage:   [PLAYWRIGHT_DIR=<dir>] node check-report.mjs <report.html | canvas.html> <captures-folder> [--example]
//            [--design <DESIGN.md>]
//          --example accepts the template's own worked example (html[data-example]); a real report must not.
//          --design (canvas only) also checks that the canvas's Feels line, rules and Refuses line appear in that
//          file as written (backticks, emphasis and spacing aside), and every color value on its :root, light and dark.
// Playwright is resolved from PLAYWRIGHT_DIR, then the current directory, then this script's folder, then the
// global npm root (the same order as profiles/web/scripts/web-shots.mjs).
// Exit codes: 0 every check passes, 1 a check failed, 2 usage error or Playwright missing.
import { createRequire } from 'node:module';
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

const args = process.argv.slice(2);
const example = args.includes('--example');
const di = args.indexOf('--design');
const design = di >= 0 ? args[di + 1] : null;
const [html, out] = args.filter((a, i) => a !== '--example' && !(di >= 0 && (i === di || i === di + 1)));
if (!html || !out || (di >= 0 && !design)) {
  console.error('Usage: node check-report.mjs <report.html | canvas.html> <captures-folder> [--example] [--design <DESIGN.md>]');
  process.exit(2);
}
for (const f of [html, design].filter(Boolean)) {
  if (!existsSync(f)) {
    console.error(`No such file: ${f}`);
    process.exit(2);
  }
}
mkdirSync(out, { recursive: true });

function loadChromium() {
  const bases = [process.env.PLAYWRIGHT_DIR, process.cwd()].filter(Boolean).map((d) => join(resolve(d), 'noop.js'));
  bases.push(import.meta.url);
  try { bases.push(join(execFileSync('npm', ['root', '-g'], { encoding: 'utf8' }).trim(), 'noop.js')); } catch {}
  for (const base of bases) {
    const req = createRequire(base);
    for (const name of ['playwright', '@playwright/test']) {
      try { return req(name).chromium; } catch {}
    }
  }
  console.error('Playwright not found. In a scratch folder run: npm i playwright && npx playwright install chromium; then pass PLAYWRIGHT_DIR=<that folder>.');
  process.exit(2);
}

const AXES = ['palette', 'typography', 'shape', 'iconography', 'motion', 'voice', 'structure', 'signature'];
const STATUSES = ['defined', 'implicit', 'drifting', 'absent', 'unverified'];
const SECTIONS = ['verdict', 'identity', 'screens', 'ux', 'migration', 'unverified'];
const PIECES = ['rules', 'palette', 'type', 'shape', 'components', 'signature', 'application'];

// Runs in the page: every problem it finds, as text.
function audit({ AXES, STATUSES, SECTIONS, PIECES }) {
  const problems = [];
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 1;
  const ctx = canvas.getContext('2d', { willReadFrequently: true });
  const rgba = (c) => {   // any CSS color to [r, g, b, a] through the canvas
    ctx.clearRect(0, 0, 1, 1); ctx.fillStyle = '#000'; ctx.fillStyle = c; ctx.fillRect(0, 0, 1, 1);
    const [r, g, b, a] = ctx.getImageData(0, 0, 1, 1).data; return [r, g, b, a / 255];
  };
  const over = (top, under) => top.slice(0, 3).map((v, i) => v * top[3] + under[i] * (1 - top[3])).concat(1);
  const lum = ([r, g, b]) => {
    const f = (v) => { v /= 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; };
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b);
  };
  const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
  // Composite the backgrounds from the root down to el. An ancestor (or el) with opacity under 1 fades its whole
  // subtree, text included, into the backdrop beneath it: alpha is the product of those opacities, and backdrop
  // the background under the outermost of them.
  const paint = (el) => {
    const chain = [];
    for (let e = el; e; e = e.parentElement) chain.push(getComputedStyle(e));
    let under = [255, 255, 255, 1], backdrop = null, alpha = 1;
    for (const st of chain.reverse()) {
      const op = Number(st.opacity);
      if (op < 1) { backdrop ??= under; alpha *= op; }
      under = over(rgba(st.backgroundColor), under);
    }
    return { bg: under, alpha, backdrop: backdrop ?? under };
  };
  const fade = (c, to, a) => c.map((v, i) => (i < 3 ? v * a + to[i] * (1 - a) : 1));
  const name = (el) => el.tagName.toLowerCase() + (el.className && typeof el.className === 'string' ? '.' + el.className.split(' ')[0] : '');

  // Visible text: size and contrast.
  const small = new Set(); const low = [];
  const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
  for (let n = walker.nextNode(); n; n = walker.nextNode()) {
    const el = n.parentElement;
    if (!n.textContent.trim() || !el || el.closest('script, style, [hidden]') || !el.getClientRects().length) continue;
    const st = getComputedStyle(el);
    if (st.visibility === 'hidden' || st.display === 'none') continue;
    const size = parseFloat(st.fontSize);
    // a mock is drawn at 1 CSS px per point, so its floor is the platform's smallest text style (11 pt)
    if (size < (el.closest('.mock') ? 11 : 12)) small.add(`${name(el)} ${size}px`);
    const { bg: under, alpha, backdrop } = paint(el);
    const bg = fade(under, backdrop, alpha);
    const fg = fade(over(rgba(st.color), under), backdrop, alpha);
    const large = size >= 24 || (size >= 18.66 && Number(st.fontWeight) >= 700);
    const r = ratio(fg, bg);
    // a disabled control is exempt from contrast (WCAG 1.4.3), not from size; text the platform draws in its own style
    // (a sample marked data-platform="<what>": iOS dims a pressed system button, a grouped list's section header) is
    // noted as the platform's, not failed (gates.md F5)
    if (r >= (large ? 3 : 4.5) || el.closest('[disabled], [aria-disabled="true"]')) continue;
    const said = `${name(el)} "${n.textContent.trim().slice(0, 30)}" ${r.toFixed(2)}:1`;
    const platform = el.closest('[data-platform]')?.dataset.platform.trim();
    if (platform) problems.push(`noted: ${said}, ${platform}`); else low.push(said);
  }
  if (small.size) problems.push('text under 12px (11 in a mock): ' + [...small].slice(0, 5).join(', '));
  if (low.length) problems.push('text contrast: ' + low.slice(0, 5).join('; '));

  // Declared pairs.
  for (const li of document.querySelectorAll('[data-fg][data-bg][data-min]')) {
    const r = ratio(over(rgba(li.dataset.fg), [255, 255, 255, 1]), over(rgba(li.dataset.bg), [255, 255, 255, 1]));
    if (r < Number(li.dataset.min)) problems.push(`pair contrast: ${li.dataset.fg} on ${li.dataset.bg} ${r.toFixed(2)}:1 < ${li.dataset.min}:1`);
  }

  // Structure: the canvas's, or the report's.
  const dead = [...document.querySelectorAll('a[href^="#"]')].map((a) => a.getAttribute('href').slice(1)).filter((id) => id && !document.getElementById(id));
  if (dead.length) problems.push('anchor without id: ' + dead.join(', '));
  if (/\{\{[^}]*\}\}/.test(document.documentElement.outerHTML)) problems.push('placeholder {{…}} left in');
  const unsaid = [...document.querySelectorAll('[data-platform]')].filter((e) => !e.dataset.platform.trim()).map(name);
  if (unsaid.length) problems.push('data-platform without what the platform draws: ' + unsaid.join(', '));
  const broken = [...document.images].filter((img) => !img.complete || !img.naturalWidth).map((img) => img.getAttribute('src'));
  if (broken.length) problems.push('image did not load: ' + broken.join(', '));
  if (document.documentElement.hasAttribute('data-canvas')) {
    const lead = (sel, word) => (document.querySelector(`#rules ${sel}`)?.textContent ?? '').replace(word, '').trim();
    if (!lead('.feels', 'Feels:')) problems.push('canvas: no Feels line');
    if (!lead('.refuses', 'Refuses:')) problems.push('canvas: no Refuses line');
    const rules = [...document.querySelectorAll('#rules ol.rules > li')].map((li) => li.textContent.trim());
    if (rules.length < 3 || rules.length > 6) problems.push(`canvas: ${rules.length} rules, want 3 to 6`);
    for (const r of rules) {
      if (r.length > 130) problems.push(`canvas: rule over 130 characters: "${r.slice(0, 40)}…"`);
      if (!/\d|["“][^"“”]+["”]/.test(r)) problems.push(`canvas: rule without an exact value (a number or a quoted string): "${r.slice(0, 40)}"`);
    }
    for (const p of PIECES) if (!document.querySelector(`[data-piece="${p}"]`)) problems.push(`canvas: piece missing: ${p}`);
    const css = [...document.styleSheets].flatMap((sh) => { try { return [...sh.cssRules]; } catch { return []; } });
    const values = new Set(css.filter((r) => r.selectorText === ':root').flatMap((r) => [...r.style].filter((n) => n.startsWith('--'))));
    if (values.size < 4) problems.push(`canvas: ${values.size} values on :root, want at least 4`);
    if (!css.some((r) => /:focus-visible/.test(r.selectorText ?? ''))) problems.push('canvas: no :focus-visible style');
    if (!document.querySelector('[data-piece="palette"] .bands ~ .cap')?.textContent.trim()) problems.push('canvas: palette bands without the .cap that says how the shares were read');
    // Every role the code sets as a text color shows text in Components, where the contrast above measures it.
    const inks = new Set();
    const comp = document.querySelector('[data-piece="components"]');
    if (comp) {
      const w = document.createTreeWalker(comp, NodeFilter.SHOW_TEXT);
      for (let n = w.nextNode(); n; n = w.nextNode()) {
        if (n.textContent.trim() && n.parentElement?.getClientRects().length) inks.add(rgba(getComputedStyle(n.parentElement).color).join());
      }
    }
    const roles = [...document.querySelectorAll('[data-piece="palette"] [data-text]')];
    if (!roles.length) problems.push('canvas: no palette role marked data-text (the roles the code sets as text colors)');
    for (const li of roles) {
      const sw = li.querySelector('i');
      if (!sw || !inks.has(rgba(getComputedStyle(sw).backgroundColor).join())) problems.push(`canvas: text role ${li.querySelector('b')?.textContent ?? '?'} has no text in Components`);
    }
    // The optional Voice piece: at least 3 lines, and Components and Application, which use the voice, say each .say
    // and no .never.
    const voice = document.querySelector('[data-piece="voice"]');
    if (voice) {
      const lines = [...voice.querySelectorAll('li')];
      if (lines.length < 3) problems.push(`canvas: voice has ${lines.length} lines, want at least 3`);
      const used = ['components', 'application'].map((p) => document.querySelector(`[data-piece="${p}"]`)?.textContent ?? '').join('\n');
      for (const li of lines) {
        const [say, never] = ['.say', '.never'].map((s) => li.querySelector(s)?.textContent.trim());
        if (!say || !never) { problems.push(`canvas: voice line without a .say and a .never: "${li.textContent.trim().slice(0, 40)}"`); continue; }
        if (!used.includes(say)) problems.push(`canvas: voice says "${say}", but Components and Application never do`);
        if (used.includes(never)) problems.push(`canvas: Components or Application say "${never}", which the voice replaces`);
      }
    }
    return problems;
  }
  // the new path (IDENTITY.md step 4c) takes no axis status: three directions, the user's pick .chosen, in its place
  const mode = document.documentElement.dataset.mode;
  if (mode !== undefined && mode !== 'new') problems.push(`data-mode "${mode}": "new" or no data-mode`);
  const isNew = mode === 'new';
  for (const id of isNew ? SECTIONS.filter((s) => s !== 'verdict').concat('directions') : SECTIONS) {
    if (!document.getElementById(id)) problems.push(`missing section #${id}`);
  }
  if (isNew) {
    const n = document.querySelectorAll('#directions .direction').length;
    if (n !== 3) problems.push(`#directions: ${n} .direction, the new path sketches 3`);
    if (document.querySelectorAll('#directions .direction.chosen').length !== 1) problems.push('#directions: exactly one .direction.chosen, the user\'s pick');
  } else {
    const axes = [...document.querySelectorAll('#verdict [data-axis]')];
    const seen = axes.map((a) => a.dataset.axis);
    const missing = AXES.filter((a) => !seen.includes(a));
    if (missing.length) problems.push('axis missing: ' + missing.join(', '));
    for (const a of axes) {
      if (!STATUSES.includes(a.dataset.status)) problems.push(`axis ${a.dataset.axis}: status "${a.dataset.status ?? ''}" not one of ${STATUSES.join(', ')}`);
      if (!a.querySelector('.evidence')?.textContent.trim()) problems.push(`axis ${a.dataset.axis}: no evidence`);
    }
  }
  const screens = [...document.querySelectorAll('#screens .screen')];
  if (!screens.length) problems.push('no .screen in #screens');
  screens.forEach((s, i) => {
    if (!s.querySelector('img.capture') && !s.querySelector('.no-capture')?.textContent.trim()) problems.push(`screen ${i + 1}: no img.capture and no .no-capture reason`);
    // a capture in a frame of other proportions is cropped without a word (object-fit: cover)
    for (const img of s.querySelectorAll('.device img.capture')) {
      const frame = img.closest('.device');
      const [a, b] = [img.naturalWidth / img.naturalHeight, frame.clientWidth / frame.clientHeight];
      if (img.naturalWidth && Math.abs(a / b - 1) > 0.01) problems.push(`${img.getAttribute('src')} is ${img.naturalWidth}x${img.naturalHeight}, its .device frame ${b.toFixed(3)}: set --device to the captured size`);
    }
    const mock = s.querySelector('.mock');
    if (!mock) problems.push(`screen ${i + 1}: no .mock`);
    else if (!/mock/i.test(mock.querySelector('.mock-label')?.textContent ?? '')) problems.push(`screen ${i + 1}: mock without its "Mock, not a render" label`);
    if (!s.querySelector('.gains tbody tr, .gains li')) problems.push(`screen ${i + 1}: no gains`);
  });
  if (!isNew && document.getElementById('directions') && document.querySelectorAll('#directions .direction.recommended').length !== 1) {
    problems.push('#directions: exactly one .direction.recommended');
  }
  return problems;
}

// The canvas's Feels line, rules and Refuses line, each found in DESIGN.md as written.
async function designSync(page) {
  const lines = await page.evaluate(() => {
    if (!document.documentElement.hasAttribute('data-canvas')) return null;
    const lead = (sel, word) => (document.querySelector(`#rules ${sel}`)?.textContent ?? '').replace(word, '').trim();
    return [['Feels', lead('.feels', 'Feels:')], ...[...document.querySelectorAll('#rules ol.rules > li')].map((li, i) => [`rule ${i + 1}`, li.textContent.trim()]), ['Refuses', lead('.refuses', 'Refuses:')]];
  });
  if (!lines) return ['--design applies to a canvas (html[data-canvas])'];
  const norm = (t) => t.replace(/[`*_]/g, '').replace(/\s+/g, ' ').trim().toLowerCase();
  const doc = norm(readFileSync(design, 'utf8'));
  // every color value on the canvas's :root, light and dark, is in the draft's tokens too
  const colors = await page.evaluate(() => [...document.styleSheets].flatMap((sh) => [...sh.cssRules])
    .filter((r) => /^(:root|\[data-theme=.?dark.?\])$/.test(r.selectorText ?? ''))
    .flatMap((r) => [...r.style].filter((p) => p.startsWith('--')).map((p) => [p, r.style.getPropertyValue(p).trim()]))
    .filter(([, v]) => /^#[0-9a-f]{3,8}$/i.test(v)));
  return lines.filter(([, t]) => t && !doc.includes(norm(t))).map(([k, t]) => `design: ${k} not in ${design}: "${t.slice(0, 50)}"`)
    .concat(colors.filter(([, v]) => !doc.includes(v.toLowerCase())).map(([p, v]) => `design: ${p} ${v} not in ${design}`));
}

const chromium = loadChromium();
const url = pathToFileURL(resolve(html)).href;
const browser = await chromium.launch();
const report = {};
let fail = false;

async function check(name, opts) {
  const ctx = await browser.newContext(opts);
  const page = await ctx.newPage();
  const problems = [];
  page.on('pageerror', (e) => problems.push('error: ' + e.message));
  page.on('console', (m) => { if (m.type() === 'error') problems.push('console: ' + m.text()); });
  page.on('request', (r) => { if (!/^(file|data|blob):/.test(r.url())) problems.push('external: ' + r.url()); });
  await page.goto(url, { waitUntil: 'load' });
  // measure the end state: an entrance that fades in would read as faint text mid-way (infinite loops stay as they are)
  await page.evaluate(() => document.getAnimations().filter((a) => a.effect?.getComputedTiming().endTime !== Infinity).forEach((a) => a.finish()));
  problems.push(...await page.evaluate(audit, { AXES, STATUSES, SECTIONS, PIECES }));
  const { scrollW, clientW } = await page.evaluate(() => ({ scrollW: document.documentElement.scrollWidth, clientW: document.documentElement.clientWidth }));
  if (scrollW > clientW) problems.push(`horizontal scroll: ${scrollW} > ${clientW}`);
  if (name === 'light' && !example && await page.evaluate(() => document.documentElement.hasAttribute('data-example'))) {
    problems.push('example content left in: replace it and remove data-example from <html>');
  }
  if (name === 'light' && design) problems.push(...await designSync(page));
  await page.screenshot({ path: join(out, `${name}.png`), fullPage: true, scale: 'css' });
  // each screen's mock, at 2x, for the blind reader of the new path (IDENTITY.md step 4c)
  if (name === 'light' || name === 'dark') {
    const mocks = page.locator('#screens .screen .mock');
    for (let i = 0; i < await mocks.count(); i++) {
      await mocks.nth(i).screenshot({ path: join(out, `mock-${i + 1}-${name}.png`) });
      shots.add(`mock-${i + 1}-${name}.png`);
    }
  }
  await ctx.close();
  const failed = [...new Set(problems.filter((p) => !p.startsWith('noted: ')))];
  for (const p of problems) if (p.startsWith('noted: ')) noted.add(`${p.slice(7)} (${name})`);
  report[name] = failed.length ? failed : 'ok';
  if (failed.length) fail = true;
}
const noted = new Set();
const shots = new Set();

await check('light', { viewport: { width: 1200, height: 900 }, colorScheme: 'light', deviceScaleFactor: 2 });
await check('dark', { viewport: { width: 1200, height: 900 }, colorScheme: 'dark', deviceScaleFactor: 2 });
await check('width-390', { viewport: { width: 390, height: 844 }, colorScheme: 'light' });
await check('width-390-dark', { viewport: { width: 390, height: 844 }, colorScheme: 'dark' });
await browser.close();

console.log(JSON.stringify(report, null, 1));
for (const n of noted) console.log(`Noted as the platform's (F5), not failed: ${n}`);
console.log(`Captures in ${resolve(out)}: light.png, dark.png, width-390.png, width-390-dark.png${shots.size ? ', ' + [...shots].sort().join(', ') : ''}.`);
process.exit(fail ? 1 : 0);
