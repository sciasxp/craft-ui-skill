// Writes the PNGs of the contrast test in tests/run.sh, every pixel known, rows cycling through the five PNG filters:
//   rgba.png     120x50 RGBA 8-bit, tagged sRGB, three 40x40 regions on white:
//                text   a #767676 block (400 px) in a #BBBBBB ring (84 px, the antialiasing), and 2 black pixels,
//                       under the 3 the foreground needs                                       -> fg #767676, 4.54:1
//                red    a #FF0000 block (400 px)                                               -> 3.99:1
//                faded  a black block at alpha 102 (400 px), composited over white             -> fg #999999, 2.84:1
//                and 0,35,5,40, white only                                                     -> fg none
//                and 0,40,40,50, four grays in turn, 25% each (white first)                    -> a note: no one background
//   gray16.png   40x40 gray 16-bit, untagged: the text block without ring or strays            -> fg #767676, 4.54:1
//   palette.png  40x40 palette 4-bit, untagged: the same                                       -> fg #767676, 4.54:1
// Usage: node make-png.mjs <out-dir>
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { deflateSync } from 'node:zlib';

const out = process.argv[2];
if (!out) { console.error('Usage: node make-png.mjs <out-dir>'); process.exit(2); }
mkdirSync(out, { recursive: true });

const table = Array.from({ length: 256 }, (_, n) => {
  let c = n;
  for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
  return c >>> 0;
});
const crc = (buf) => { let c = 0xffffffff; for (const b of buf) c = table[(c ^ b) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
const chunk = (type, data) => {
  const body = Buffer.concat([Buffer.from(type, 'latin1'), data]);
  const len = Buffer.alloc(4), sum = Buffer.alloc(4);
  len.writeUInt32BE(data.length); sum.writeUInt32BE(crc(body));
  return Buffer.concat([len, body, sum]);
};
const paeth = (a, b, c) => {
  const p = a + b - c, pa = Math.abs(p - a), pb = Math.abs(p - b), pc = Math.abs(p - c);
  return pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
};

// rows: the raw scanlines; row y is written with filter y % 5
function png(file, w, depth, ctype, bpp, rows, extra = []) {
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(rows.length, 4); ihdr[8] = depth; ihdr[9] = ctype;
  let prev = Buffer.alloc(rows[0].length);
  const lines = rows.map((row, y) => {
    const f = y % 5, line = Buffer.alloc(row.length + 1);
    line[0] = f;
    for (let i = 0; i < row.length; i++) {
      const a = i >= bpp ? row[i - bpp] : 0, b = prev[i], c = i >= bpp ? prev[i - bpp] : 0;
      line[i + 1] = (row[i] - [0, a, b, (a + b) >> 1, paeth(a, b, c)][f]) & 255;
    }
    prev = row;
    return line;
  });
  const sig = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]);
  writeFileSync(join(out, file), Buffer.concat([sig, chunk('IHDR', ihdr), ...extra, chunk('IDAT', deflateSync(Buffer.concat(lines))), chunk('IEND', Buffer.alloc(0))]));
}

const inBlock = (x, y, ox) => x >= ox + 10 && x < ox + 30 && y >= 10 && y < 30;
const inRing = (x, y) => x >= 9 && x < 31 && y >= 9 && y < 31 && !inBlock(x, y, 0);
const rgbaPixel = (x, y) => {
  if (y >= 40) return [[255, 255, 255, 255], [0xdd, 0xdd, 0xdd, 255], [0xbb, 0xbb, 0xbb, 255], [0x22, 0x22, 0x22, 255]][(x + y) % 4];
  if (inBlock(x, y, 0)) return [0x76, 0x76, 0x76, 255];
  if (inRing(x, y)) return [0xbb, 0xbb, 0xbb, 255];
  if (y === 2 && (x === 2 || x === 3)) return [0, 0, 0, 255];
  if (inBlock(x, y, 40)) return [255, 0, 0, 255];
  if (inBlock(x, y, 80)) return [0, 0, 0, 102];
  return [255, 255, 255, 255];
};
const rows = (w, h, px) => Array.from({ length: h }, (_, y) => Buffer.from(Array.from({ length: w }, (_, x) => px(x, y)).flat()));

png('rgba.png', 120, 8, 6, 4, rows(120, 50, rgbaPixel), [chunk('sRGB', Buffer.from([0]))]);
png('gray16.png', 40, 16, 0, 2, rows(40, 40, (x, y) => (inBlock(x, y, 0) ? [0x76, 0x76] : [0xff, 0xff])));
// 4-bit palette: index 0 white, 1 #767676; two pixels per byte, the left one in the high nibble
const index = (x, y) => (inBlock(x, y, 0) ? 1 : 0);
png('palette.png', 40, 4, 3, 1, rows(20, 40, (i, y) => [(index(2 * i, y) << 4) | index(2 * i + 1, y)]),
  [chunk('PLTE', Buffer.from([255, 255, 255, 0x76, 0x76, 0x76]))]);
