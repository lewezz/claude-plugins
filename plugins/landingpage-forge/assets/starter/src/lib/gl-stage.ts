import { WebGLRenderer } from 'three';

export interface Scene {
  /** t: seconds of visible time, dt: seconds since the last frame */
  render(t: number, dt: number): void;
  resize?(width: number, height: number, dpr: number): void;
  dispose?(): void;
}

/**
 * Canvas inside `host` with the plumbing every WebGL section needs: capped and adaptive pixel ratio, pause
 * when off screen or in a hidden tab, one still frame with reduced motion, context-loss fallback, cleanup.
 * Returns undefined without WebGL: `host` must look good empty (CSS background). `host` gets .gl-on when live.
 * Load it lazily: const { mountStage } = await import('../lib/gl-stage').
 */
export function mountStage(host: HTMLElement, create: (renderer: WebGLRenderer) => Scene, maxDpr = 1.75) {
  const canvas = document.createElement('canvas');
  canvas.setAttribute('aria-hidden', 'true');
  let renderer: WebGLRenderer;
  try {
    renderer = new WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
  } catch {
    return undefined;
  }
  Object.assign(canvas.style, { position: 'absolute', inset: '0', width: '100%', height: '100%' });
  host.prepend(canvas);
  const scene = create(renderer);
  const reduced = matchMedia('(prefers-reduced-motion: reduce)');
  let dpr = Math.min(devicePixelRatio, maxDpr);
  let onScreen = false, id = 0, last = 0, t = 0, slow = 0, drops = 0;

  const draw = (dt: number) => scene.render((t += dt), dt);
  const resize = () => {
    const { clientWidth: w, clientHeight: h } = host;
    if (!w || !h) return;
    renderer.setPixelRatio(dpr);
    renderer.setSize(w, h, false);
    scene.resize?.(w, h, dpr);
    if (!id) draw(0);
  };
  const frame = (now: number) => {
    const raw = last ? (now - last) / 1000 : 0;
    last = now;
    // 40 slow frames in a row: lower the resolution, twice at most (a 30 fps power-saving cap is not fixable)
    slow = raw > 0.022 ? slow + 1 : 0;
    if (slow > 40 && drops < 2 && dpr > 1) { dpr = Math.max(1, dpr * 0.75); drops++; slow = 0; resize(); }
    draw(Math.min(raw, 0.05));
    id = requestAnimationFrame(frame);
  };
  const update = () => {
    const live = onScreen && !document.hidden && !reduced.matches;
    if (live && !id) { last = 0; id = requestAnimationFrame(frame); }
    else if (!live && id) { cancelAnimationFrame(id); id = 0; }
  };

  const ro = new ResizeObserver(resize);
  ro.observe(host);
  const io = new IntersectionObserver(([e]) => { onScreen = !!e?.isIntersecting; update(); }, { rootMargin: '100px' });
  io.observe(host);
  document.addEventListener('visibilitychange', update);
  reduced.addEventListener('change', update);

  const destroy = () => {
    cancelAnimationFrame(id);
    ro.disconnect();
    io.disconnect();
    document.removeEventListener('visibilitychange', update);
    reduced.removeEventListener('change', update);
    scene.dispose?.();
    renderer.dispose();
    canvas.remove();
    host.classList.remove('gl-on');
  };
  canvas.addEventListener('webglcontextlost', destroy, { once: true });
  resize();
  host.classList.add('gl-on');
  return { renderer, destroy, redraw: () => draw(0) };
}
