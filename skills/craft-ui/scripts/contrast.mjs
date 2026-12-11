// Measures color and contrast in PNG captures, the way an F5 verdict is read off a screenshot: per region, the
// background (its most frequent color), the foreground (the color seen at least 3 times that contrasts most with the
// background: the core of antialiased text or of an icon) and their WCAG contrast ratio, against 4.5:1 (body text)
// and 3:1 (large text, meaningful icons, components). The capture already composites opacity, blur and vibrancy:
// what the region shows is what is measured.
//
// Usage:   node contrast.mjs <capture.png> [<capture.png> ...] <x0,y0,x1,y1[:label]> [...]
//          Coordinates are the capture's own pixels (a @3x capture has 3 per point), x1 and y1 exclusive. Take them from
//          the accessibility evidence, not from looking at the image: an element's frame in points times the scale
//          (rocketsim elements JSON `.frame`), the bounds of a uiautomator dump (already pixels), a Playwright box times
//          the device scale factor. Every region is measured in every capture, so the light and dark captures of one
//          screen take one call.
//          node contrast.mjs --pair <#fg> <#bg> [<#fg> <#bg> ...]
//          Values on paper (a direction's sketch, before anything is drawn): one row per pair,
//          pair|<#fg>|<#bg>|<ratio>:1|4.5 pass|fail, 3 pass|fail, cut to two decimals as below.
//          node contrast.mjs --share <capture.png> [...] <#hex:role> [<#hex:role> ...]
//          The area each role covers (a palette band's share): every pixel of every capture counts for the role whose
//          value is nearest; one row per role, share|<role>|<#hex>|<percent>%, largest first.
// Output:  per capture a header, `# <file> <W>x<H> <color space>`, then one row per region:
//          <file>|<label>|<region>|bg <#hex> <share>|fg <#hex> <share>|<ratio>:1|4.5 pass|fail, 3 pass|fail[|note: …]
//          The ratio is cut, never rounded up, to two decimals (4.499 prints 4.49). bg is the region's most frequent
//          color: on a filled icon cut tight it is the icon's fill and fg its mark; measure the fill against the row
//          with a region that holds more row than icon. A note flags a background under 30% of the region (text on
//          glass, a gradient, two surfaces): that ratio is not one text on one background.
// Color:   values are read as sRGB, as WCAG defines them. A PNG tagged with another profile (a Mac window capture
//          carries its display's) is converted with sips when it is there (macOS), and the header says so; without
//          sips the header says it was read unconverted. Translucent pixels are composited over white.
// Exit codes: 0 measured, 2 usage error, a region outside a capture, or a PNG it cannot read.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join } from 'node:path';
import { inflateSync } from 'node:zlib';

const die = (msg) => { console.error(msg); process.exit(2); };
const REGION = /^(\d+),(\d+),(\d+),(\d+)(?::(.*))?$/;
const args = process.argv.slice(2);
const pairs = args[0] === '--pair' ? args.slice(1) : null;
const ROLE = /^#?([0-9a-f]{6}):(.+)$/i;
const shares = args[0] === '--share' ? args.slice(1) : null;
const files = (shares ?? args).filter((a) => !REGION.test(a) && !(shares && ROLE.test(a)));
const regions = args.filter((a) => REGION.test(a)).map((a) => {
  const [, x0, y0, x1, y1, label = ''] = a.match(REGION);
  return { x0: +x0, y0: +y0, x1: +x1, y1: +y1, label: label.replace(/\|/g, '/'), spec: `${x0},${y0},${x1},${y1}` };
});
if (shares && (!files.length || !shares.some((a) => ROLE.test(a)))) die('Usage: node contrast.mjs --share <capture.png> [...] <#hex:role> [...]');
if (!pairs && !shares && (!files.length || !regions.length)) die('Usage: node contrast.mjs <capture.png> [<capture.png> ...] <x0,y0,x1,y1[:label]> [...]');

const SRGB_ICC = '/System/Library/ColorSync/Profiles/sRGB Profile.icc';
const CHANNELS = { 0: 1, 2: 3, 3: 1, 4: 2, 6: 4 };
const DEPTHS = { 0: [1, 2, 4, 8, 16], 2: [8, 16], 3: [1, 2, 4, 8], 4: [8, 16], 6: [8, 16] };

// The chunks this script reads.
function chunks(buf, file) {
  if (buf.length < 8 || buf.readUInt32BE(0) !== 0x89504e47 || buf.readUInt32BE(4) !== 0x0d0a1a0a) die(`${file}: not a PNG`);
  const png = { idat: [] };
  for (let o = 8; o + 8 <= buf.length;) {
    const len = buf.readUInt32BE(o), type = buf.toString('latin1', o + 4, o + 8), d = buf.subarray(o + 8, o + 8 + len);
    if (type === 'IHDR') png.ihdr = { w: d.readUInt32BE(0), h: d.readUInt32BE(4), depth: d[8], ctype: d[9], interlace: d[12] };
    else if (type === 'PLTE') png.plte = d;
    else if (type === 'tRNS') png.trns = d;
    else if (type === 'IDAT') png.idat.push(d);
    else if (type === 'iCCP') png.icc = d.toString('latin1', 0, d.indexOf(0));
    else if (type === 'sRGB') png.srgb = true;
    else if (type === 'cICP') png.cicp = d[0];
    else if (type === 'cHRM') png.redX = d.readUInt32BE(8) / 1e5;
    else if (type === 'IEND') break;
    o += 12 + len;
  }
  if (!png.ihdr || !png.idat.length) die(`${file}: no IHDR or IDAT chunk`);
  return png;
}

// What the PNG says its colors are; `other` names a space that is not sRGB.
function space(png) {
  if (png.srgb) return { name: 'sRGB' };
  if (png.icc !== undefined) return /srgb/i.test(png.icc) ? { name: png.icc } : { name: png.icc || 'ICC profile', other: true };
  if (png.cicp !== undefined && png.cicp !== 1) return { name: `cICP primaries ${png.cicp}`, other: true };
  if (png.redX !== undefined) return Math.abs(png.redX - 0.64) < 0.01 ? { name: 'sRGB primaries' } : { name: 'cHRM primaries not sRGB', other: true };
  return { name: 'untagged, read as sRGB' };
}

// Pixels as RGB, translucent ones composited over white.
function decode(png, file) {
  const { w, h, depth, ctype, interlace } = png.ihdr;
  if (!DEPTHS[ctype]?.includes(depth)) die(`${file}: unsupported PNG (color type ${ctype}, depth ${depth})`);
  if (interlace) die(`${file}: interlaced PNG; save it again without interlacing`);
  if (ctype === 3 && !png.plte) die(`${file}: palette PNG without PLTE`);
  const ch = CHANNELS[ctype], bpp = Math.max(1, (ch * depth) >> 3), stride = (w * ch * depth + 7) >> 3;
  let raw;
  try { raw = inflateSync(Buffer.concat(png.idat)); } catch (e) { die(`${file}: image data does not inflate: ${e.message}`); }
  if (raw.length < h * (stride + 1)) die(`${file}: image data is truncated`);
  const max = (1 << Math.min(depth, 8)) - 1;
  const sample = (row, i) => depth === 16 ? row[i * 2] : depth === 8 ? row[i]
    : (row[(i * depth) >> 3] >> (8 - depth - ((i * depth) & 7))) & max;
  const rgb = new Uint8Array(w * h * 3);
  let prev = new Uint8Array(stride), cur = new Uint8Array(stride), translucent = 0;
  for (let y = 0; y < h; y++) {
    const at = y * (stride + 1), f = raw[at];
    for (let i = 0; i < stride; i++) {
      const a = i >= bpp ? cur[i - bpp] : 0, b = prev[i], c = i >= bpp ? prev[i - bpp] : 0;
      let p = 0;
      if (f === 1) p = a;
      else if (f === 2) p = b;
      else if (f === 3) p = (a + b) >> 1;
      else if (f === 4) { const pa = Math.abs(b - c), pb = Math.abs(a - c), pc = Math.abs(a + b - 2 * c); p = pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      else if (f !== 0) die(`${file}: unknown filter ${f} on row ${y}`);
      cur[i] = (raw[at + 1 + i] + p) & 255;
    }
    for (let x = 0; x < w; x++) {
      let r, g, b, alpha = 255;
      if (ctype === 3) {
        const k = sample(cur, x);
        [r, g, b] = [png.plte[k * 3], png.plte[k * 3 + 1], png.plte[k * 3 + 2]];
        if (png.trns && k < png.trns.length) alpha = png.trns[k];
      } else if (ctype === 0 || ctype === 4) {
        r = g = b = Math.round(sample(cur, x * ch) * 255 / max);
        if (ctype === 4) alpha = sample(cur, x * ch + 1);
      } else {
        [r, g, b] = [sample(cur, x * ch), sample(cur, x * ch + 1), sample(cur, x * ch + 2)];
        if (ctype === 6) alpha = sample(cur, x * ch + 3);
      }
      if (alpha < 255) {
        translucent++;
        const over = (v) => Math.round((v * alpha + 255 * (255 - alpha)) / 255);
        [r, g, b] = [over(r), over(g), over(b)];
      }
      const o = (y * w + x) * 3;
      rgb[o] = r; rgb[o + 1] = g; rgb[o + 2] = b;
    }
    [prev, cur] = [cur, prev];
  }
  return { w, h, rgb, translucent };
}

// A copy of the PNG converted to sRGB by ColorSync, or null.
function convert(file) {
  if (!existsSync(SRGB_ICC)) return null;
  const dir = mkdtempSync(join(tmpdir(), 'contrast-'));
  try {
    execFileSync('sips', ['--matchTo', SRGB_ICC, file, '--out', join(dir, 'srgb.png')], { stdio: 'ignore' });
    return readFileSync(join(dir, 'srgb.png'));
  } catch { return null; } finally { rmSync(dir, { recursive: true, force: true }); }
}

const lum = (k) => {
  const f = (v) => { v /= 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; };
  return 0.2126 * f(k >> 16) + 0.7152 * f((k >> 8) & 255) + 0.0722 * f(k & 255);
};
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
const hex = (k) => '#' + k.toString(16).toUpperCase().padStart(6, '0');
const verdict = (r) => [`${(Math.floor(r * 100) / 100).toFixed(2)}:1`, `4.5 ${r >= 4.5 ? 'pass' : 'fail'}, 3 ${r >= 3 ? 'pass' : 'fail'}`];
if (pairs) {
  const HEX = /^#?([0-9a-f]{6}|[0-9a-f]{3})$/i;
  if (!pairs.length || pairs.length % 2 || !pairs.every((v) => HEX.test(v))) die('Usage: node contrast.mjs --pair <#fg> <#bg> [<#fg> <#bg> ...] (hex, 3 or 6 digits)');
  const k = (v) => { let h = v.match(HEX)[1]; if (h.length === 3) h = [...h].map((c) => c + c).join(''); return parseInt(h, 16); };
  for (let i = 0; i < pairs.length; i += 2) {
    const [fg, bg] = [k(pairs[i]), k(pairs[i + 1])];
    console.log(['pair', hex(fg), hex(bg), ...verdict(ratio(fg, bg))].join('|'));
  }
  process.exit(0);
}
const share = (n, total) => { const p = Math.round((n * 100) / total); return p === 0 && n ? '<1%' : `${p}%`; };

function load(file) {
  if (!existsSync(file)) die(`No such file: ${file}`);
  let png = chunks(readFileSync(file), file);
  let { name, other } = space(png);
  if (other) {
    const copy = convert(file);
    if (copy) { png = chunks(copy, file); name += ', converted to sRGB with sips'; }
    else name += ', not sRGB and read unconverted (no sips): saturated colors may be off';
  }
  return { name, ...decode(png, file) };
}
if (shares) {
  const roles = shares.filter((a) => ROLE.test(a)).map((a) => { const [, h, role] = a.match(ROLE); const k = parseInt(h, 16); return { role, k, r: k >> 16, g: (k >> 8) & 255, b: k & 255, n: 0 }; });
  let total = 0;
  for (const file of files) {
    const { w, h, rgb, name } = load(file);
    console.log(`# ${basename(file)} ${w}x${h} ${name}`);
    for (let i = 0; i < w * h * 3; i += 3) {
      let best = roles[0], d = Infinity;
      for (const c of roles) { const e = (rgb[i] - c.r) ** 2 + (rgb[i + 1] - c.g) ** 2 + (rgb[i + 2] - c.b) ** 2; if (e < d) [best, d] = [c, e]; }
      best.n++; total++;
    }
  }
  for (const c of roles.sort((a, b) => b.n - a.n)) console.log(['share', c.role, hex(c.k), `${(c.n * 100 / total).toFixed(1)}%`].join('|'));
  process.exit(0);
}

for (const file of files) {
  const { w, h, rgb, translucent, name } = load(file);
  const note = translucent ? `, ${translucent} translucent pixels composited over white` : '';
  console.log(`# ${basename(file)} ${w}x${h} ${name}${note}`);
  for (const { x0, y0, x1, y1, label, spec } of regions) {
    if (x0 >= x1 || y0 >= y1 || x1 > w || y1 > h) die(`${file}: region ${spec} is empty or outside the ${w}x${h} capture`);
    const hist = new Map();
    for (let y = y0; y < y1; y++) {
      for (let x = x0; x < x1; x++) {
        const i = (y * w + x) * 3, k = (rgb[i] << 16) | (rgb[i + 1] << 8) | rgb[i + 2];
        hist.set(k, (hist.get(k) ?? 0) + 1);
      }
    }
    const total = (x1 - x0) * (y1 - y0);
    let bg = -1, bgN = 0;
    for (const [k, n] of hist) if (n > bgN) [bg, bgN] = [k, n];
    let fg = -1, fgN = 0, best = 1;
    for (const [k, n] of hist) {
      if (k === bg || n < 3) continue;
      const r = ratio(k, bg);
      if (r > best || (r === best && n > fgN)) [fg, fgN, best] = [k, n, r];
    }
    const row = [basename(file), label, spec, `bg ${hex(bg)} ${share(bgN, total)}`];
    if (fg < 0) row.push('fg none', '-', 'no second color seen 3 times');
    else {
      row.push(`fg ${hex(fg)} ${share(fgN, total)}`, ...verdict(best));
    }
    if (bgN * 100 < total * 30) row.push(`note: the background covers ${share(bgN, total)} of the region`);
    console.log(row.join('|'));
  }
}
