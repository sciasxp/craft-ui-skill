// Captures tests/identity/app.html as the example report's "current" screens: <out>/home-light.png, empty-light.png.
// Usage: [PLAYWRIGHT_DIR=<dir>] node make-shots.mjs <out-dir>
import { createRequire } from 'node:module';
import { mkdirSync } from 'node:fs';
import { join, resolve, dirname } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const out = process.argv[2];
if (!out) { console.error('Usage: node make-shots.mjs <out-dir>'); process.exit(2); }
let chromium;
for (const d of [process.env.PLAYWRIGHT_DIR, process.cwd()].filter(Boolean)) {
  try { chromium = createRequire(join(resolve(d), 'noop.js'))('playwright').chromium; break; } catch {}
}
if (!chromium) { console.error('Playwright not found: pass PLAYWRIGHT_DIR'); process.exit(2); }
mkdirSync(out, { recursive: true });
const app = pathToFileURL(join(dirname(fileURLToPath(import.meta.url)), 'app.html')).href;
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: 390, height: 844 } });
for (const [name, hash] of [['home', ''], ['empty', '#empty']]) {
  await page.goto(app + hash);
  await page.reload();
  await page.screenshot({ path: join(out, `${name}-light.png`) });
}
await browser.close();
