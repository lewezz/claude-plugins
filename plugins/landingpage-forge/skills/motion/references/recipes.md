# Motion recipes

All assume the starter's `motion()` helper and run inside its `setup`. They are mechanics, not looks: change what moves, the material and the timing to fit the concept. All were run in Chrome except the frame sequence and the dialog, marked "not run yet": check those with a filmstrip.

## Headline that rises line by line behind a mask
```ts
SplitText.create('.hero h1', {
  type: 'lines', mask: 'lines', linesClass: 'line', autoSplit: true,
  onSplit: (s) => {
    gsap.set(s.lines, { yPercent: 130 }); // with a staggered from() here, waiting lines flash in place first
    return gsap.to(s.lines, { yPercent: 0, duration: 1.1, ease: 'expo.out', stagger: 0.09 });
  },
});
```
`.line { padding-block: 0.12em; margin-block: -0.12em; }`. Avoid `text-wrap: balance` on split headings: line breaks may change after the split.

## Variable font answering scroll or pointer
```ts
gsap.fromTo('.word', { fontVariationSettings: '"wght" 100, "wdth" 75' }, {
  fontVariationSettings: '"wght" 900, "wdth" 125', ease: 'none',
  scrollTrigger: { trigger: '.word', start: 'top 90%', end: 'top 20%', scrub: true },
});
```
The font must include those axes. Width changes reflow the line: give the word its own block with fixed height.

## Pinned scene with a hold
Pin with CSS `sticky`, not ScrollTrigger's `pin`: no spacer, no trigger order problems, and no layout shift score.
```html
<section class="scene"><div class="scene-view">…frame, picture, caption…</div></section>
```
```css
.scene-view { position: sticky; top: 0; height: 100svh; overflow: clip; }
@media (prefers-reduced-motion: no-preference) { .js .scene { height: 350svh; } } /* 250svh of scroll */
```
```ts
gsap.timeline({ defaults: { ease: 'none' }, scrollTrigger: { trigger: '.scene', start: 'top top', end: 'bottom bottom', scrub: true } })
  .fromTo('.scene .frame', { clipPath: 'inset(35% 38% 35% 38%)' }, { clipPath: 'inset(0% 0% 0% 0%)', duration: 1 })
  .fromTo('.scene .picture', { scale: 1.5 }, { scale: 1, duration: 1 }, 0)
  .from('.scene .caption', { autoAlpha: 0, y: 40, duration: 0.3 }, 0.8)
  .to({}, { duration: 0.2 }); // hold: time to read
```
No ancestor may have `overflow: hidden | auto` (use `clip`).

## Horizontal scene
Default (mobile, reduced motion, no JavaScript): a row you can swipe. Desktop motion turns it into a sticky scene.
```html
<section class="travel"><div class="travel-view"><div class="track"><a class="item"><div class="inner">…</div></a>…</div></div></section>
```
```css
.travel-view { overflow-x: auto; }
.track { display: flex; width: max-content; }
.travel.on .travel-view { position: sticky; top: 0; height: 100svh; overflow: clip; }
```
```ts
if (desktop) {
  const travel = document.querySelector<HTMLElement>('.travel')!, track = travel.querySelector<HTMLElement>('.track')!;
  const distance = () => track.scrollWidth - innerWidth;
  const size = () => { travel.style.height = `${innerHeight + distance()}px`; };
  travel.classList.add('on');
  size();
  ScrollTrigger.addEventListener('refreshInit', size);
  const move = gsap.to(track, {
    x: () => -distance(), ease: 'none',
    scrollTrigger: { trigger: travel, start: 'top top', end: 'bottom bottom', scrub: true, invalidateOnRefresh: true },
  });
  gsap.utils.toArray<HTMLElement>('.track .item').forEach((item) => {
    gsap.from(item.querySelector('.inner'), {
      yPercent: 30, rotation: 4, ease: 'none',
      scrollTrigger: { trigger: item, containerAnimation: move, start: 'left right', end: 'center center', scrub: true },
    });
  });
  // Keyboard: bring a focused item into view
  const onFocus = (e: FocusEvent) => {
    const st = move.scrollTrigger!;
    const x = (e.target as HTMLElement).getBoundingClientRect().left - track.getBoundingClientRect().left;
    const p = gsap.utils.clamp(0, 1, (x - innerWidth / 3) / distance());
    getLenis()?.scrollTo(st.start + p * (st.end - st.start), { immediate: true });
  };
  track.addEventListener('focusin', onFocus);
  cleanup.push(() => {
    ScrollTrigger.removeEventListener('refreshInit', size);
    track.removeEventListener('focusin', onFocus);
    travel.classList.remove('on');
    travel.style.height = '';
  });
}
```
`cleanup` is an array of functions; `setup` returns `() => cleanup.forEach((f) => f())`. GSAP reverts its own work; listeners, classes and inline sizes are yours.

## Stacked sheets
Each `.sheet` is `position: sticky; top: 0; min-height: 100svh`. The one below covers the previous, which recedes:
```ts
const sheets = gsap.utils.toArray<HTMLElement>('.sheet');
sheets.slice(0, -1).forEach((s, i) => {
  gsap.to(s.querySelector('.sheet-inner'), {
    scale: 0.9, rotationX: -6, transformOrigin: '50% 0%', ease: 'none',
    scrollTrigger: { trigger: sheets[i + 1], start: 'top bottom', end: 'top top', scrub: true },
  });
});
```

## Ground color that follows the section
```ts
gsap.utils.toArray<HTMLElement>('[data-ground]').forEach((s) => {
  ScrollTrigger.create({
    trigger: s, start: 'top 55%', end: 'bottom 55%',
    onToggle: (st) => st.isActive && gsap.to('body', { backgroundColor: s.dataset.ground, color: s.dataset.ink, duration: 0.6, overwrite: 'auto' }),
  });
});
```
Set the first section's colors on `body` in CSS, or they change right after load. Check contrast in the middle of the change, and give each section its own colors in CSS for no-JS.

## Drawing an SVG line with scroll
```ts
gsap.utils.toArray<SVGPathElement>('.draw path').forEach((p) => {
  const n = p.getTotalLength();
  gsap.fromTo(p, { strokeDasharray: n, strokeDashoffset: n }, {
    strokeDashoffset: 0, ease: 'none', scrollTrigger: { trigger: '.draw', start: 'top 70%', end: 'bottom 60%', scrub: true },
  });
});
```
`gsap/DrawSVGPlugin`, `gsap/MorphSVGPlugin`, `gsap/MotionPathPlugin` and `gsap/Flip` are in the same free npm package; register each before use.

## Marquee that feels the scroll
```ts
const loop = gsap.to('.marquee-inner', { xPercent: -50, duration: 24, ease: 'none', repeat: -1 });
const skew = gsap.quickTo('.marquee-inner', 'skewX', { duration: 0.4, ease: 'power3' });
ScrollTrigger.create({
  trigger: '.marquee', start: 'top bottom', end: 'bottom top',
  onToggle: (st) => (st.isActive ? loop.play() : loop.pause()),
  onUpdate: (st) => {
    const v = gsap.utils.clamp(-1, 1, st.getVelocity() / 2500);
    skew(v * -10);
    gsap.to(loop, { timeScale: 1 + Math.abs(v) * 4, duration: 0.2, overwrite: true });
    gsap.to(loop, { timeScale: 1, duration: 0.8, delay: 0.2 });
  },
});
```
Content twice inside `.marquee-inner`, the second copy `aria-hidden="true"`. It moves by itself: add a pause button.

## Magnetic control
```ts
const mm = matchMedia('(hover: hover) and (pointer: fine)');
if (mm.matches) document.querySelectorAll<HTMLElement>('[data-magnetic]').forEach((el) => {
  const inner = el.firstElementChild as HTMLElement;
  const x = gsap.quickTo(inner, 'x', { duration: 0.5, ease: 'power3' });
  const y = gsap.quickTo(inner, 'y', { duration: 0.5, ease: 'power3' });
  el.addEventListener('pointermove', (e) => {
    const r = el.getBoundingClientRect();
    x((e.clientX - r.left - r.width / 2) * 0.3);
    y((e.clientY - r.top - r.height / 2) * 0.3);
  });
  el.addEventListener('pointerleave', () => { x(0); y(0); });
});
```
Move the inner element, not the target: a target that runs from the pointer flickers.

## Frame sequence on scroll (not run yet)
```ts
const canvas = document.querySelector<HTMLCanvasElement>('.sequence canvas')!;
const ctx2d = canvas.getContext('2d')!;
const total = desktop ? 96 : 48, frames: (HTMLImageElement | undefined)[] = Array(total);
const state = { f: 0 };
const draw = () => {
  let i = Math.round(state.f);
  while (i > 0 && !frames[i]) i--; // nearest loaded frame
  const im = frames[i];
  if (im) ctx2d.drawImage(im, 0, 0, canvas.width, canvas.height);
};
const load = async (i: number) => {
  if (frames[i]) return;
  const im = new Image();
  im.src = `/seq/${String(Math.round((i * 95) / (total - 1))).padStart(3, '0')}.webp`;
  await im.decode().catch(() => {});
  if (im.naturalWidth) frames[i] = im;
  if (i <= state.f) draw();
};
ScrollTrigger.create({
  trigger: '.sequence', start: 'top 200%', once: true,
  onEnter: async () => { for (const step of [8, 4, 2, 1]) await Promise.all(Array.from({ length: Math.ceil(total / step) }, (_, k) => load(k * step))); },
});
gsap.to(state, { f: total - 1, ease: 'none', onUpdate: draw, scrollTrigger: { trigger: '.sequence', start: 'top top', end: 'bottom bottom', scrub: true } });
```

`.sequence` is a tall section and the canvas sits in a sticky child, as in the pinned scene.

## CSS only: reveal tied to the viewport
```css
@media (prefers-reduced-motion: no-preference) {
  @supports (animation-timeline: view()) {
    .develop { animation: develop linear both; animation-timeline: view(); animation-range: entry 10% cover 40%; }
  }
}
@keyframes develop { from { clip-path: inset(0 100% 0 0); filter: contrast(0.3) brightness(1.6); } }
```

## Dialog or detail that grows from its trigger (not run yet)
```ts
const change = () => dialog.showModal();
if (document.startViewTransition) {
  card.style.viewTransitionName = 'detail';
  const t = document.startViewTransition(() => { card.style.viewTransitionName = ''; dialog.style.viewTransitionName = 'detail'; change(); });
  t.finished.finally(() => { dialog.style.viewTransitionName = ''; });
} else change();
```
