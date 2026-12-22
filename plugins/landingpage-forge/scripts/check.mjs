// landingpage-forge — static lint behind lpf-check and the post-edit hook.
// Output: path:line: ERROR|WARN [code] message. Exit 1 if any ERROR.
import fs from 'node:fs';
import path from 'node:path';

const ROOT = process.env.LPF_ROOT || process.cwd();
const EXT = /\.(astro|html|css|scss|js|mjs|ts|jsx|tsx|vue|svelte)$/;
const SKIP = new Set(['node_modules', 'dist', 'out', 'build', '.astro', '.git', '.landingpage-forge', '.next', '.svelte-kit', '.vercel', '.netlify']);
const rel = (p) => path.relative(ROOT, p).split(path.sep).join('/');

function list(dir, acc = []) {
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    if (SKIP.has(e.name)) continue;
    const p = path.join(dir, e.name);
    if (e.isDirectory()) list(p, acc);
    else if (EXT.test(e.name) && !/\.(config|d)\.[a-z]+$|\.min\./.test(e.name)) acc.push(p);
  }
  return acc;
}

const args = process.argv.slice(2);
const files = (args.length ? args.map((a) => path.resolve(a)) : list(ROOT)).filter((f) => EXT.test(f) && fs.existsSync(f));
let errors = 0, warns = 0;
const report = (f, line, level, code, msg) => {
  level === 'ERROR' ? errors++ : warns++;
  console.log(`${rel(f)}:${line}: ${level} [${code}] ${msg}`);
};

// [regex, level, code, message]. Checked against text with comments blanked out.
const RULES = [
  [/\bmarkers\s*:\s*true/g, 'ERROR', 'MARKERS', 'ScrollTrigger debug markers left on'],
  [/lorem ipsum/gi, 'ERROR', 'PLACEHOLDER', 'write real copy'],
  [/<img(?![^>]*\balt\s*=)(?![^>]*\{\.\.\.)[^>]*>/g, 'ERROR', 'IMG-ALT', 'image without alt (use alt="" if decorative)'],
  [/new\s+(?:THREE\.)?Clock\s*\(/g, 'WARN', 'THREE-CLOCK', 'THREE.Clock is deprecated since r183: use THREE.Timer'],
  [/\boutputEncoding\b|\bsRGBEncoding\b/g, 'ERROR', 'THREE-OLD', 'removed from three: use outputColorSpace / SRGBColorSpace'],
  [/from\s+['"]three\/examples\/jsm\//g, 'WARN', 'THREE-OLD', "import from 'three/addons/...'"],
  [/addEventListener\(\s*['"]scroll['"]/g, 'WARN', 'SCROLL-LISTENER', 'use ScrollTrigger, IntersectionObserver or a CSS scroll timeline instead of a scroll listener'],
  [/transition(?:-property)?\s*:\s*all\b|\btransition-all\b/g, 'WARN', 'TRANSITION-ALL', 'name the properties to animate'],
  [/(?<![\w-])(?:min-)?height\s*:\s*100vh/g, 'WARN', '100VH', 'use 100svh: mobile browser bars cut 100vh'],
  [/outline\s*:\s*(?:none|0)\s*[;}]/g, 'WARN', 'FOCUS', 'outline removed: make sure :focus-visible has a clear style'],
  [/background-clip\s*:\s*text|\bbg-clip-text\b/g, 'WARN', 'TELL-GRADIENT-TEXT', 'gradient text is a generated-page tell: use weight, size or material'],
  [/#(?:667eea|764ba2|8b5cf6|7c3aed|6366f1|a855f7)\b|\b(?:from|via|to)-(?:purple|violet|indigo|fuchsia)-\d+/gi, 'WARN', 'TELL-PURPLE', 'default AI purple: take the color from the concept'],
  [/font-family\s*:\s*['"]?(?:Inter|Roboto|Poppins|Montserrat|Space Grotesk|Open Sans)\b|name\s*:\s*['"](?:Inter|Roboto|Poppins|Montserrat|Space Grotesk|Open Sans)['"]/g, 'WARN', 'TELL-FONT', 'reflex typeface: choose one that belongs to the concept'],
  [/\b(?:John|Jane) Doe\b|\bAcme\b/g, 'WARN', 'PLACEHOLDER', 'placeholder name'],
  [/https?:\/\/(?:via\.placeholder\.com|placehold\.co|picsum\.photos|images\.unsplash\.com|source\.unsplash\.com)/g, 'WARN', 'HOTLINK', 'host the image in the project'],
  [/href\s*=\s*["']#["']/g, 'WARN', 'DEAD-LINK', 'link goes nowhere'],
];

const blank = (s) => s.replace(/[^\n]/g, ' ');
const strip = (s) => s.replace(/\/\*[\s\S]*?\*\/|<!--[\s\S]*?-->/g, blank).replace(/(^|[\s;{}(,])\/\/[^\n]*/g, (m, p) => p + blank(m.slice(p.length)));
const lineAt = (s, i) => s.slice(0, i).split('\n').length;
// Text of the {...} block that starts at or after index i
function block(s, i) {
  const a = s.indexOf('{', i); if (a < 0) return '';
  let d = 0;
  for (let j = a; j < s.length; j++) { if (s[j] === '{') d++; else if (s[j] === '}' && --d === 0) return s.slice(a, j + 1); }
  return s.slice(a);
}

for (const f of files) {
  const src = strip(fs.readFileSync(f, 'utf8'));
  for (const [re, level, code, msg] of RULES) for (const m of src.matchAll(re)) report(f, lineAt(src, m.index), level, code, msg);

  for (const m of src.matchAll(/scrollTrigger\s*:\s*\{/g)) {
    const b = block(src, m.index);
    if (/\bscrub\s*:/.test(b) && /\btoggleActions\s*:/.test(b)) report(f, lineAt(src, m.index), 'WARN', 'SCRUB-TOGGLE', 'scrub and toggleActions together: scrub wins, remove one');
    if (/containerAnimation\s*:/.test(b) && /\b(?:pin|snap)\s*:/.test(b)) report(f, lineAt(src, m.index), 'ERROR', 'CONTAINER-PIN', 'pin and snap do not work with containerAnimation');
  }
  // CSS rules that hide content with no script guard. Keyframes and state selectors are fine.
  const css = src.replace(/@(?:-webkit-)?keyframes[^{]*\{(?:[^{}]*\{[^{}]*\})*[^{}]*\}/g, blank).replace(/@starting-style\s*\{(?:[^{}]*\{[^{}]*\})*[^{}]*\}/g, blank);
  const styles = /\.(css|scss)$/.test(f) ? [[css, 0]] : [...css.matchAll(/<style[^>]*>([\s\S]*?)<\/style>/g)].map((m) => [m[1], m.index + m[0].indexOf(m[1])]);
  for (const [text, base] of styles) for (const m of text.matchAll(/([^{};]+)\{([^{}]*)\}/g)) {
    if (!/(?:^|[;\s])(?:opacity\s*:\s*0(?:\.0+)?|visibility\s*:\s*hidden)\s*(?:;|$)/.test(m[2])) continue;
    if (/\.js\b|::|:not\(|\[data-|\[aria-|\[hidden|\.is-|:checked|canvas|\.sr-only/.test(m[1])) continue;
    report(f, lineAt(css, base + m.index + m[1].search(/\S/)), 'WARN', 'HIDDEN-DEFAULT', `"${m[1].trim().split('\n').pop().trim().slice(0, 40)}" is hidden by default: guard with .js or set the start state from the animation, so a failed script does not blank the page`);
  }
}

// Whole-site rules need every file, also when only one was passed (reported only on a full run).
if (!args.length && files.length) {
  const all = files.map((f) => [f, strip(fs.readFileSync(f, 'utf8'))]);
  const text = all.map(([, s]) => s).join('\n');
  const at = (re) => { for (const [f, s] of all) { const i = s.search(re); if (i >= 0) return [f, lineAt(s, i)]; } return [files[0], 1]; };
  if (/scrollTrigger\s*:|ScrollTrigger\.(create|batch)/.test(text) && !/registerPlugin\([^)]*ScrollTrigger/.test(text))
    report(...at(/scrollTrigger\s*:|ScrollTrigger\.(create|batch)/), 'ERROR', 'REGISTER', 'gsap.registerPlugin(ScrollTrigger) is missing');
  if (/SplitText\.create|new SplitText/.test(text) && !/registerPlugin\([^)]*SplitText/.test(text))
    report(...at(/SplitText\.create|new SplitText/), 'ERROR', 'REGISTER', 'gsap.registerPlugin(SplitText) is missing');
  if (/@keyframes|\bgsap\.|requestAnimationFrame|\.animate\(/.test(text) && !/prefers-reduced-motion/.test(text))
    report(...at(/@keyframes|\bgsap\.|requestAnimationFrame|\.animate\(/), 'ERROR', 'REDUCED-MOTION', 'the site animates but never checks prefers-reduced-motion');
}

if (!errors && !warns) console.log(`CHECK OK (${files.length} files)`);
else console.log(`CHECK: ${errors} errors, ${warns} warnings`);
process.exitCode = errors ? 1 : 0;
