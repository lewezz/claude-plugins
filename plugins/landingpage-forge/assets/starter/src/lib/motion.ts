import gsap from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { SplitText } from 'gsap/SplitText';
import Lenis from 'lenis';

gsap.registerPlugin(ScrollTrigger, SplitText);

export { gsap, ScrollTrigger, SplitText };

let lenis: Lenis | undefined;
/** The smooth scroller, or undefined with reduced motion. Use lenis.stop() / start() around modals. */
export const getLenis = () => lenis;

function startSmoothScroll() {
  lenis = new Lenis({ anchors: true });
  lenis.on('scroll', ScrollTrigger.update);
  const raf = (time: number) => lenis?.raf(time * 1000);
  gsap.ticker.add(raf);
  gsap.ticker.lagSmoothing(0);
  return () => {
    gsap.ticker.remove(raf);
    lenis?.destroy();
    lenis = undefined;
  };
}

type Tools = { gsap: typeof gsap; ScrollTrigger: typeof ScrollTrigger; SplitText: typeof SplitText; desktop: boolean };

/**
 * Run the page's motion after fonts load, only when motion is allowed. Everything created inside `setup`
 * is reverted and rebuilt when the breakpoint or the motion preference changes. Create triggers top to bottom.
 * `calm` runs instead with reduced motion: short fades or nothing. Call motion() once per page.
 */
export async function motion(setup: (t: Tools) => void | (() => void), calm?: (t: Tools) => void) {
  // A slow font must not hold the page hostage
  await Promise.race([document.fonts.ready, new Promise((r) => setTimeout(r, 1200))]);
  const show = () => document.documentElement.classList.add('ready');
  gsap.matchMedia().add(
    { full: '(prefers-reduced-motion: no-preference)', calm: '(prefers-reduced-motion: reduce)', desktop: '(min-width: 800px)' },
    (ctx) => {
      const { full, desktop } = ctx.conditions as { full: boolean; desktop: boolean };
      const tools = { gsap, ScrollTrigger, SplitText, desktop };
      try {
        if (!full) { calm?.(tools); return; }
        const stop = startSmoothScroll();
        const clean = setup(tools);
        return () => { clean?.(); stop(); };
      } finally {
        show();
      }
    },
  );
}
