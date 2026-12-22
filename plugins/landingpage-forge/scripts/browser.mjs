// landingpage-forge — browser engine behind lpf-shot and lpf-audit.
// Env from lib.sh: LPF_ROOT (site), LPF_OUT (output folder), LPF_TOOLS (playwright-core + axe-core cache).
import { createRequire } from 'node:module';
import { createServer } from 'node:http';
import { gzipSync } from 'node:zlib';
import fs from 'node:fs';
import path from 'node:path';

const { LPF_ROOT: ROOT, LPF_OUT: OUT, LPF_TOOLS: TOOLS } = process.env;
const require = createRequire(path.join(TOOLS, 'package.json'));
const { chromium } = require('playwright-core');

const HELP = `lpf-shot — screenshot contact sheets (default source: the built site in dist/)
  lpf-shot [options]                 sheet of N frames from top to bottom of the scroll
  --steps N          frames down the scroll (default 9)
  --at 0.2,0.25      only these scroll positions (0-1), instead of --steps
  --film MS          filmstrip: N evenly spaced frames of MS milliseconds, from page load or during --do
  --do "ACTIONS"     run before the shot (or during --film): click:SEL ; hover:SEL ; press:KEY ;
                     move:X,Y (0-1 of viewport) ; scroll:0.4 ; glide:0.2-0.5 (smooth scroll while filming) ; wait:MS
  --setup "ACTIONS"  with --film: run before filming starts
  --mobile           390x844, touch, 2x      --size WxH   custom viewport (default 1440x900)
  --reduced          prefers-reduced-motion  --nojs       JavaScript off
  --page /path  --url URL (dev server or live site)  --name NAME (output file name)
Every frame is also saved at full size in .landingpage-forge/out/<name>/.`;

const [mode, ...argv] = process.argv.slice(2);
const opt = parse(argv);
if (opt.help) { console.log(HELP); process.exit(0); }

function parse(a) {
  const o = { steps: 9, page: '/', size: '1440x900' };
  const flags = new Set(['mobile', 'reduced', 'nojs', 'help']);
  const values = new Set(['steps', 'at', 'film', 'do', 'setup', 'size', 'page', 'url', 'name']);
  for (let i = 0; i < a.length; i++) {
    const k = a[i].replace(/^--?/, '');
    if (k === 'h') o.help = true;
    else if (flags.has(k)) o[k] = true;
    else if (values.has(k) && a[i + 1] !== undefined) o[k] = a[++i];
    else die(`unknown or incomplete option ${a[i]} (see lpf-shot --help)`);
  }
  return o;
}
function die(m) { console.error(`[landingpage-forge] ERROR: ${m}`); process.exit(2); }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const rel = (p) => path.relative(ROOT, p).split(path.sep).join('/');
const kb = (n) => `${Math.round(n / 1024)} KB`;

// ---------- built site ----------
const MIME = { html: 'text/html; charset=utf-8', css: 'text/css', js: 'text/javascript', mjs: 'text/javascript', json: 'application/json', svg: 'image/svg+xml', png: 'image/png', jpg: 'image/jpeg', jpeg: 'image/jpeg', webp: 'image/webp', avif: 'image/avif', gif: 'image/gif', ico: 'image/x-icon', woff2: 'font/woff2', woff: 'font/woff', ttf: 'font/ttf', mp4: 'video/mp4', webm: 'video/webm', mp3: 'audio/mpeg', glb: 'model/gltf-binary', gltf: 'model/gltf+json', wasm: 'application/wasm', txt: 'text/plain', xml: 'application/xml', webmanifest: 'application/manifest+json' };
const TEXT = /^(text|application\/(json|xml|manifest|wasm)|image\/svg|model\/gltf\+json)/;

function newest(dir) {
  let t = 0;
  if (!fs.existsSync(dir)) return 0;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    t = Math.max(t, e.isDirectory() ? newest(p) : fs.statSync(p).mtimeMs);
  }
  return t;
}
async function source() {
  if (opt.url) return { base: opt.url.replace(/\/$/, ''), close() {} };
  const dir = ['dist', 'out', 'build', '.'].map((d) => path.join(ROOT, d)).find((d) => fs.existsSync(path.join(d, 'index.html')));
  if (!dir) die('no built site (dist/index.html). Run lpf-build first, or pass --url');
  if (dir !== ROOT && Math.max(newest(path.join(ROOT, 'src')), newest(path.join(ROOT, 'public'))) > fs.statSync(path.join(dir, 'index.html')).mtimeMs + 1000)
    console.log(`WARN [STALE] ${rel(dir)}/ is older than the source: run lpf-build to see the latest changes`);
  const server = createServer((req, res) => {
    let p = path.normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname));
    let f = path.join(dir, p);
    if (!f.startsWith(dir)) { res.writeHead(403).end(); return; }
    if (fs.existsSync(f) && fs.statSync(f).isDirectory()) f = path.join(f, 'index.html');
    if (!fs.existsSync(f) && fs.existsSync(`${f}.html`)) f += '.html';
    if (!fs.existsSync(f)) { res.writeHead(404, { 'content-type': 'text/plain' }).end('not found'); return; }
    const type = MIME[path.extname(f).slice(1).toLowerCase()] || 'application/octet-stream';
    const body = fs.readFileSync(f);
    const range = /^bytes=(\d+)-(\d*)$/.exec(req.headers.range || '');
    if (range) { // video scrubbing needs ranges
      const s = +range[1], e = range[2] ? Math.min(+range[2], body.length - 1) : body.length - 1;
      res.writeHead(206, { 'content-type': type, 'accept-ranges': 'bytes', 'content-range': `bytes ${s}-${e}/${body.length}`, 'content-length': e - s + 1 }).end(body.subarray(s, e + 1));
    } else if (TEXT.test(type)) res.writeHead(200, { 'content-type': type, 'content-encoding': 'gzip' }).end(gzipSync(body));
    else res.writeHead(200, { 'content-type': type, 'accept-ranges': 'bytes', 'content-length': body.length }).end(body);
  });
  await new Promise((r) => server.listen(0, '127.0.0.1', r));
  return { base: `http://127.0.0.1:${server.address().port}`, close: () => { server.closeAllConnections?.(); server.close(); } };
}

// ---------- browser ----------
async function launch() {
  const args = ['--enable-gpu', '--ignore-gpu-blocklist', '--enable-unsafe-swiftshader', '--hide-scrollbars'];
  // Installed Chrome first: its new headless mode uses the real GPU, which WebGL and fps checks need.
  const tries = [{ channel: 'chrome' }, { channel: 'msedge' }, { channel: 'chromium' }, {}];
  if (process.env.LPF_BROWSER) tries.unshift({ executablePath: process.env.LPF_BROWSER });
  for (const t of tries) {
    try { return await chromium.launch({ ...t, args }); } catch { /* next */ }
  }
  die(`no Chrome, Edge or Chromium found. Install one with: (cd "${TOOLS}" && npx playwright-core install chromium), or set LPF_BROWSER`);
}
async function open(browser, o) {
  const [w, h] = o.mobile ? [390, 844] : o.size.split('x').map(Number);
  if (!w || !h) die(`bad --size ${o.size}`);
  const ctx = await browser.newContext({
    viewport: { width: w, height: h }, deviceScaleFactor: o.mobile ? 2 : 1, isMobile: !!o.mobile, hasTouch: !!o.mobile,
    reducedMotion: o.reduced ? 'reduce' : 'no-preference', javaScriptEnabled: !o.nojs,
  });
  const page = await ctx.newPage();
  const errors = [];
  const add = (m) => { m = m.replace(/\s+/g, ' ').slice(0, 260); if (!errors.includes(m)) errors.push(m); };
  page.on('pageerror', (e) => add(`exception: ${e.message}`));
  page.on('console', (m) => { if (m.type() === 'error' && !/Failed to load resource/.test(m.text())) add(`console: ${m.text()}`); });
  page.on('response', (r) => { if (r.status() >= 400 && !/favicon\.ico$/.test(r.url())) add(`HTTP ${r.status()}: ${r.url()}`); });
  page.on('requestfailed', (r) => { if (!/ERR_ABORTED/.test(r.failure()?.errorText || '')) add(`request failed: ${r.url()} ${r.failure()?.errorText}`); });
  return { ctx, page, errors, w, h };
}
async function goto(page, url, settle = 1500) {
  const r = await page.goto(url, { waitUntil: 'load', timeout: 30000 }).catch((e) => die(`cannot open ${url}: ${e.message.split('\n')[0]}`));
  if (r && r.status() >= 400) die(`${url} answered ${r.status()}`);
  await page.waitForLoadState('networkidle', { timeout: 4000 }).catch(() => {});
  await page.evaluate(() => document.fonts.ready.then(() => 0)).catch(() => {});
  await sleep(settle);
}
const maxScroll = (page) => page.evaluate(() => Math.max(0, document.documentElement.scrollHeight - innerHeight));
const scrollY = (page) => page.evaluate(() => window.scrollY);
// Move in small steps so scroll triggers fire in order, as they do for a person.
async function scrollTo(page, target, ms = 320) {
  const from = await scrollY(page), n = Math.max(1, Math.round(ms / 32));
  for (let i = 1; i <= n; i++) {
    await page.evaluate((y) => window.scrollTo({ top: y, behavior: 'instant' }), from + ((target - from) * i) / n);
    await sleep(ms / n);
  }
}
async function run(page, script, vp) {
  for (const raw of script.split(';').map((s) => s.trim()).filter(Boolean)) {
    const i = raw.indexOf(':'), k = raw.slice(0, i), v = raw.slice(i + 1).trim();
    try {
      if (k === 'click') await page.click(v, { timeout: 4000 });
      else if (k === 'hover') await page.hover(v, { timeout: 4000 });
      else if (k === 'press') await page.keyboard.press(v);
      else if (k === 'wait') await sleep(+v);
      else if (k === 'move') { const [x, y] = v.split(',').map(Number); await page.mouse.move(x * vp.w, y * vp.h, { steps: 12 }); }
      else if (k === 'scroll') { await scrollTo(page, (await maxScroll(page)) * +v); await sleep(500); }
      else if (k === 'glide') {
        const [a, b] = v.split('-').map(Number), m = await maxScroll(page);
        await scrollTo(page, m * a, 1); await scrollTo(page, m * b, +(opt.film || 1500));
      } else die(`unknown action "${raw}"`);
    } catch (e) { die(`action "${raw}" failed: ${e.message.split('\n')[0]}`); }
  }
}

// ---------- shot ----------
async function sheet(browser, frames, file, vp) {
  const cols = vp.w < vp.h ? Math.min(6, frames.length) : Math.min(3, frames.length);
  const fw = vp.w < vp.h ? 300 : Math.min(vp.w, 640);
  const page = await browser.newPage({ viewport: { width: cols * (fw + 8) + 8, height: 400 } });
  await page.setContent(`<style>body{margin:8px;background:#777;display:grid;grid-template-columns:repeat(${cols},${fw}px);gap:8px;font:13px system-ui}figure{margin:0;background:#fff}img{display:block;width:100%}figcaption{padding:2px 6px}</style>${frames.map((f) => `<figure><figcaption>${f.label}</figcaption><img src="data:image/${f.type};base64,${f.data.toString('base64')}"></figure>`).join('')}`);
  await page.waitForFunction(() => [...document.images].every((i) => i.complete));
  // Real viewport size instead of fullPage, which can repeat the first tile
  const height = await page.evaluate(() => document.body.scrollHeight + 16);
  await page.setViewportSize({ width: page.viewportSize().width, height });
  await page.screenshot({ path: file });
  await page.close();
}
async function shot() {
  const src = await source(), browser = await launch();
  const s = await open(browser, opt), url = src.base + opt.page;
  const n = Math.max(1, +opt.steps || 9);
  const name = opt.name || [opt.film ? 'film' : 'scroll', opt.mobile ? 'mobile' : opt.size, opt.reduced && 'reduced', opt.nojs && 'nojs'].filter(Boolean).join('-');
  const frames = [];
  if (opt.film) {
    const cdp = await s.ctx.newCDPSession(s.page), raw = [];
    cdp.on('Page.screencastFrame', (f) => { raw.push({ t: f.metadata.timestamp * 1000, data: f.data }); cdp.send('Page.screencastFrameAck', { sessionId: f.sessionId }).catch(() => {}); });
    if (opt.do) await goto(s.page, url);
    if (opt.setup) await run(s.page, opt.setup, s);
    raw.length = 0;
    await cdp.send('Page.startScreencast', { format: 'jpeg', quality: 80, everyNthFrame: 1 });
    const t0 = Date.now();
    if (opt.do) await run(s.page, opt.do, s);
    else await s.page.goto(url, { waitUntil: 'commit' });
    await sleep(Math.max(0, +opt.film - (Date.now() - t0)));
    await cdp.send('Page.stopScreencast');
    if (!raw.length) die('no frames captured (nothing moved)');
    // Frames arrive only when pixels change: for each instant take the last frame painted before it.
    for (let i = 0; i < n; i++) {
      const at = (+opt.film * i) / Math.max(1, n - 1);
      const f = raw.filter((r) => r.t - t0 <= at).pop() || raw[0];
      frames.push({ label: `${Math.round(at)} ms`, type: 'jpeg', data: Buffer.from(f.data, 'base64') });
    }
  } else {
    await goto(s.page, url);
    const list = opt.at ? String(opt.at).split(',').map(Number) : Array.from({ length: n }, (_, i) => (n === 1 ? 0 : i / (n - 1)));
    for (const p of list) {
      await scrollTo(s.page, (await maxScroll(s.page)) * p);
      await sleep(700);
      if (opt.do) await run(s.page, opt.do, s);
      frames.push({ label: `${Math.round(p * 100)}% · y=${Math.round(await scrollY(s.page))}`, type: 'png', data: await s.page.screenshot() });
    }
  }
  const dir = path.join(OUT, name), file = path.join(OUT, `${name}.png`);
  fs.rmSync(dir, { recursive: true, force: true });
  fs.mkdirSync(dir, { recursive: true });
  frames.forEach((f, i) => fs.writeFileSync(path.join(dir, `${String(i + 1).padStart(2, '0')}.${f.type === 'png' ? 'png' : 'jpg'}`), f.data));
  await sheet(browser, frames, file, s);
  await browser.close(); src.close();
  console.log(`SHOT OK ${rel(file)} (${frames.length} frames, ${s.w}x${s.h}; full size in ${rel(dir)}/)`);
  if (s.errors.length) { console.log(`PAGE ERRORS: ${s.errors.length}`); s.errors.slice(0, 8).forEach((e) => console.log(`- ${e}`)); }
}

// ---------- audit ----------
// Runs in the page. Marks text and controls that are really visible now; returns those never seen when asked.
function visibility(finish) {
  const seen = (window.__lpfSeen ||= new WeakSet());
  const missing = [];
  for (const el of document.querySelectorAll('h1,h2,h3,h4,p,li,a,button,blockquote,figcaption')) {
    if (seen.has(el) || el.closest('[hidden],dialog:not([open]),[aria-hidden=true],details:not([open]),template,noscript,[inert]')) continue;
    const w = document.createTreeWalker(el, NodeFilter.SHOW_TEXT);
    let t; while ((t = w.nextNode()) && !t.data.trim());
    if (!t) continue;
    const range = document.createRange(); range.selectNodeContents(t);
    const r = range.getBoundingClientRect();
    if (r.width <= 1 || r.height <= 1) continue;
    let alpha = 1, clipped = false, srOnly = false, sideways = false;
    for (let n = t.parentElement; n; n = n.parentElement) {
      const c = getComputedStyle(n);
      alpha *= +c.opacity;
      if (c.visibility === 'hidden' && n === t.parentElement) alpha = 0;
      if (c.overflowX !== 'visible' || c.overflowY !== 'visible') {
        const b = n.getBoundingClientRect();
        if (n !== document.body && n !== document.documentElement) {
          if (b.width <= 2 || b.height <= 2) srOnly = true;
          // Reachable by swiping its own scroll area
          if (/auto|scroll/.test(c.overflowX) && n.scrollWidth > n.clientWidth + 1) sideways = true;
          if (r.bottom <= b.top + 1 || r.top >= b.bottom - 1 || r.right <= b.left + 1 || r.left >= b.right - 1) clipped = true;
        }
      }
    }
    if (srOnly || (sideways && alpha > 0.1)) continue;
    // Off-canvas on purpose (skip links)
    if (r.bottom + scrollY < 0) continue;
    const inView = r.bottom > 0 && r.top < innerHeight && r.right > 0 && r.left < innerWidth;
    if (inView && alpha > 0.1 && !clipped) seen.add(el);
    else if (finish) missing.push(`<${el.tagName.toLowerCase()}> "${el.textContent.trim().replace(/\s+/g, ' ').slice(0, 50)}"`);
  }
  return missing;
}
async function walk(page) {
  const vh = page.viewportSize().height;
  await page.evaluate(visibility, false);
  let y = 0;
  for (let i = 0; i < 80; i++) {
    const m = await maxScroll(page);
    if (y >= m) break;
    y = Math.min(m, y + Math.max(vh * 0.5, m / 70));
    await scrollTo(page, y, 64);
    await sleep(180);
    await page.evaluate(visibility, false);
  }
  await sleep(900);
  return page.evaluate(visibility, true);
}
function overflow() {
  const vw = document.documentElement.clientWidth;
  // scrollWidth ignores overflow:clip/hidden wrappers, so this is what a person can really scroll sideways to
  const extra = document.documentElement.scrollWidth - vw;
  if (extra <= 1) return null;
  const bad = [...document.body.querySelectorAll('*')].filter((e) => {
    const r = e.getBoundingClientRect();
    if (r.right <= vw + 1 || !r.width) return false;
    for (let p = e.parentElement; p && p !== document.body; p = p.parentElement) if (getComputedStyle(p).overflowX !== 'visible') return false;
    return true;
  }).slice(0, 3).map((e) => `<${e.tagName.toLowerCase()}${e.className && typeof e.className === 'string' ? '.' + e.className.trim().split(/\s+/)[0] : ''}>`);
  return `${extra}px wider than the screen: ${bad.join(', ') || 'unknown element'}`;
}

async function audit() {
  const src = await source(), browser = await launch(), url = src.base + opt.page;
  const E = [], W = [], info = [];
  const noteErrors = (label, s) => s.errors.forEach((e) => { const m = `[CONSOLE] ${e}`; if (!E.some((x) => x.startsWith(m))) E.push(`${m} (${label})`); });
  const noteMissing = (label, list) => { if (list.length) E.push(`[HIDDEN] ${list.length} text elements never become visible ${label}: ${list.slice(0, 4).join(', ')}`); };

  // Frame rate this browser can reach on an empty page: power saving modes cap it at 30.
  const blankPage = await browser.newPage();
  const base = await blankPage.evaluate(() => new Promise((done) => {
    const a = []; let p = performance.now();
    const t = (n) => { a.push(n - p); p = n; a.length < 50 ? requestAnimationFrame(t) : done(a.slice(10).sort((x, y) => x - y)[20]); };
    requestAnimationFrame(t);
  }));
  await blankPage.close();

  // 1. Desktop, alone: weight, vitals and scroll fps must not compete with other pages.
  const d = await open(browser, { size: '1440x900' });
  let js = 0, total = 0, heavy = [];
  const pending = [];
  d.page.on('requestfinished', (r) => pending.push(r.sizes().then((z) => {
    const n = z.responseBodySize; total += n;
    if (r.resourceType() === 'script') js += n;
    if (n > 400 * 1024) heavy.push(`${new URL(r.url()).pathname} ${kb(n)}`);
  }).catch(() => {})));
  await d.page.addInitScript(() => {
    const v = (window.__lpfVitals = { lcp: 0, lcpEl: '', cls: 0, win: 0, start: 0, last: 0, shift: '' });
    const tag = (n) => (n ? `<${n.tagName?.toLowerCase()}${typeof n.className === 'string' && n.className ? '.' + n.className.split(' ')[0] : ''}>` : '');
    new PerformanceObserver((l) => l.getEntries().forEach((e) => { v.lcp = e.startTime; v.lcpEl = tag(e.element); })).observe({ type: 'largest-contentful-paint', buffered: true });
    new PerformanceObserver((l) => l.getEntries().forEach((e) => {
      if (e.hadRecentInput) return;
      if (e.startTime - v.last > 1000 || e.startTime - v.start > 5000) { v.win = 0; v.start = e.startTime; }
      v.last = e.startTime; v.win += e.value;
      if (v.win > v.cls) { v.cls = v.win; v.shift = tag(e.sources?.[0]?.node); }
    })).observe({ type: 'layout-shift', buffered: true });
  });
  await goto(d.page, url);
  const jsLoad = js, m0 = await maxScroll(d.page);
  await d.page.mouse.move(700, 450);
  await d.page.evaluate(() => { const f = (window.__lpfF = []); let p = performance.now(); const t = (n) => { f.push(n - p); p = n; window.__lpfR = requestAnimationFrame(t); }; requestAnimationFrame(t); });
  const dist = Math.min(m0, 900 * 12), t0 = Date.now(), dur = 5000;
  let sent = 0;
  while (Date.now() - t0 < dur) {
    const want = (dist * (Date.now() - t0)) / dur;
    if (want - sent > 1) { await d.page.mouse.wheel(0, want - sent); sent = want; }
    await sleep(12);
  }
  const f = await d.page.evaluate(() => { cancelAnimationFrame(window.__lpfR); return window.__lpfF.slice(5); });
  const gpu = await d.page.evaluate(() => { const c = document.createElement('canvas').getContext('webgl2'); const e = c?.getExtension('WEBGL_debug_renderer_info'); return e ? c.getParameter(e.UNMASKED_RENDERER_WEBGL) : 'none'; });
  const soft = /swiftshader|llvmpipe|none|software/i.test(gpu);
  const sorted = [...f].sort((a, b) => a - b), p95 = sorted[Math.floor(sorted.length * 0.95)] || 0;
  const fps = Math.round(1000 / (f.reduce((a, b) => a + b, 0) / f.length)), slow = f.filter((x) => x > Math.max(50, base * 2.5)).length;
  const top = Math.round(1000 / base);
  info.push(`scroll: ${fps} fps of ${top} possible here, p95 frame ${p95.toFixed(1)} ms, ${slow} long frames${soft ? ' (software GL: not representative)' : ''}`);
  if (top < 50) info.push(`this machine caps the browser at ${top} fps (power saving?): fps problems between ${top} and 60 cannot be seen here`);
  if (!soft && (fps < top * 0.8 || p95 > base * 2.1)) E.push(`[FPS] scroll runs at ${fps} of ${top} possible fps (p95 ${p95.toFixed(1)} ms) on this machine; phones will be worse`);
  else if (!soft && slow > 3) W.push(`[JANK] ${slow} long frames while scrolling (shader compile, image decode or layout work)`);

  // 2. Everything else at the same time.
  const variant = async (label, o, extra) => {
    const s = await open(browser, { size: '1440x900', ...o });
    await goto(s.page, url, 1000);
    const over = await s.page.evaluate(overflow);
    if (over) E.push(`[OVERFLOW] ${s.w}px: ${over}`);
    if (extra) await extra(s);
    noteErrors(label, s);
    await s.ctx.close();
  };
  await Promise.all([
    (async () => { await sleep(1500); /* smooth scroll must stop first */ await scrollTo(d.page, 0, 400); await sleep(600); noteMissing('while scrolling (desktop)', await walk(d.page)); })(),
    variant('mobile', { mobile: true }, async (s) => {
      const small = await s.page.evaluate(() => [...document.querySelectorAll('a,button,input,select')].filter((e) => {
        const r = e.getBoundingClientRect();
        return r.width > 1 && r.height > 1 && (r.height < 24 || r.width < 24) && getComputedStyle(e).display !== 'inline';
      }).map((e) => `"${(e.textContent || e.ariaLabel || e.tagName).trim().slice(0, 24)}"`));
      if (small.length) W.push(`[TAP] ${small.length} controls under 24px on mobile: ${small.slice(0, 4).join(', ')}`);
      noteMissing('while scrolling (mobile)', await walk(s.page));
    }),
    variant('reduced motion', { reduced: true }, async (s) => {
      noteMissing('with reduced motion', await walk(s.page));
      const running = await s.page.evaluate(() => document.getAnimations().filter((a) => a.playState === 'running' && a.effect?.getTiming().iterations === Infinity).length);
      if (running) W.push(`[REDUCED] ${running} endless CSS animations still run with reduced motion`);
      await scrollTo(s.page, 0, 100);
      await s.page.addScriptTag({ path: require.resolve('axe-core/axe.min.js') });
      const r = await s.page.evaluate(() => window.axe.run(document, { resultTypes: ['violations'], runOnly: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa'] }));
      for (const v of r.violations) {
        const line = `[A11Y] ${v.id}: ${v.help} (${v.nodes.length}×, e.g. ${v.nodes[0].target.join(' ').slice(0, 80)})`;
        (['serious', 'critical'].includes(v.impact) ? E : W).push(line);
      }
      const unknown = r.incomplete.find((v) => v.id === 'color-contrast');
      if (unknown) W.push(`[A11Y] contrast not measurable on ${unknown.nodes.length} elements (over canvas, image or gradient): check them in a screenshot`);
    }),
    variant('no JavaScript', { nojs: true }, async (s) => { noteMissing('without JavaScript', await walk(s.page)); }),
    variant('320px', { size: '320x640' }),
    variant('768px', { size: '768x1024' }),
  ]);
  await Promise.all(pending);

  const v = await d.page.evaluate(() => window.__lpfVitals);
  info.push(`load (localhost): LCP ${Math.round(v.lcp)} ms ${v.lcpEl}, CLS ${v.cls.toFixed(3)}`);
  info.push(`weight: ${kb(total)} total, ${kb(jsLoad)} JS at load${js > jsLoad ? `, ${kb(js - jsLoad)} JS later` : ''}`);
  if (v.cls > 0.1) E.push(`[CLS] ${v.cls.toFixed(3)} (max 0.1), first culprit ${v.shift || 'unknown'}`);
  if (jsLoad > 350 * 1024) W.push(`[WEIGHT] ${kb(jsLoad)} of JS at load: load WebGL code with import() when idle or near the viewport`);
  if (total > 3 * 1024 * 1024) W.push(`[WEIGHT] ${kb(total)} in total`);
  if (heavy.length) W.push(`[WEIGHT] heavy files: ${heavy.slice(0, 4).join(', ')}`);

  const h = await d.page.evaluate(() => {
    const q = (s) => document.querySelector(s), c = (s) => q(s)?.getAttribute('content')?.trim();
    return { lang: document.documentElement.lang, title: document.title.trim(), desc: c('meta[name=description]'), og: c('meta[property="og:image"]'), vp: c('meta[name=viewport]'), icon: !!q('link[rel~=icon]'), h1: document.querySelectorAll('h1').length, main: !!q('main') };
  });
  if (!h.title) E.push('[HEAD] missing <title>');
  if (!h.vp) E.push('[HEAD] missing viewport meta');
  if (h.h1 !== 1) E.push(`[HEAD] ${h.h1} <h1> elements (need exactly 1)`);
  if (!h.lang) W.push('[HEAD] missing <html lang>');
  if (!h.desc) W.push('[HEAD] missing meta description');
  if (!h.og) W.push('[HEAD] missing og:image');
  else if (!/^https?:/.test(h.og)) W.push('[HEAD] og:image must be an absolute URL');
  if (!h.icon) W.push('[HEAD] missing favicon link');
  if (!h.main) W.push('[HEAD] missing <main>');
  noteErrors('desktop', d);

  await browser.close(); src.close();
  console.log(E.length ? `AUDIT FAILED: ${E.length} errors, ${W.length} warnings` : `AUDIT OK (${W.length} warnings)`);
  E.forEach((x) => console.log(`ERROR ${x}`));
  W.forEach((x) => console.log(`WARN ${x}`));
  info.forEach((x) => console.log(`INFO ${x}`));
  process.exitCode = E.length ? 1 : 0;
}

await (mode === 'audit' ? audit() : shot());
