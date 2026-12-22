# WebGL recipes

Complete modules that work with the starter's `gl-stage.ts`. They are mechanics: the palette, shapes and movement come from the concept. Each returns `state`; drive it with scroll:
```ts
const { mountInk } = await import('../lib/ink');
const { state } = mountInk(host, ['#…', '#…', '#…']);
gsap.to(state, { progress: 1, ease: 'none', scrollTrigger: { trigger: host, start: 'top top', end: 'bottom top', scrub: true } });
```
With reduced motion nothing drives `state`: set `progress` to the best frame and call `stage?.redraw()`.
If the module loads after other triggers were created, set `refreshPriority` or create the trigger first on a plain `{ progress: 0 }` object and copy it in.

## Fragment shader material: `src/lib/ink.ts`
Domain-warped noise in three palette colors that the pointer pushes. Replace `fbm` with the pattern of the concept (contours: `fract(f * 12.0)`; weave: product of two sines; halftone: distance to a grid point against `f`).
```ts
import { Color, Mesh, OrthographicCamera, PlaneGeometry, Scene, ShaderMaterial, Vector2 } from 'three';
import { mountStage } from './gl-stage';

const vertexShader = /* glsl */ `varying vec2 vUv; void main() { vUv = uv; gl_Position = vec4(position.xy, 0.0, 1.0); }`;
const fragmentShader = /* glsl */ `
  uniform float uTime, uProgress; uniform vec2 uSize, uPointer; uniform vec3 uA, uB, uC;
  varying vec2 vUv;
  float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
  float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
  }
  float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * noise(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p; a *= 0.5; }
    return v;
  }
  void main() {
    vec2 ratio = vec2(uSize.x / uSize.y, 1.0), p = (vUv - 0.5) * ratio, m = (uPointer - 0.5) * ratio;
    p += (p - m) * -0.5 * exp(-10.0 * dot(p - m, p - m)); // the pointer pushes the material
    vec2 q = vec2(fbm(p * 2.0 + uTime * 0.05), fbm(p * 2.0 + 5.2));
    float f = fbm(p * 2.0 + q * 2.2 + uProgress);
    vec3 c = mix(uA, uB, smoothstep(0.3, 0.6, f));
    c = mix(c, uC, smoothstep(0.62, 0.7, f + q.x * 0.15));
    c += (hash(gl_FragCoord.xy) - 0.5) * 0.02; // against banding
    gl_FragColor = vec4(c, 1.0);
    #include <colorspace_fragment>
  }`;

/** Animate `state.progress` from ScrollTrigger. */
export function mountInk(host: HTMLElement, [a, b, c]: [string, string, string]) {
  const state = { progress: 0 };
  const target = new Vector2(0.5, 0.5);
  const onMove = (e: PointerEvent) => {
    const r = host.getBoundingClientRect();
    target.set((e.clientX - r.left) / r.width, 1 - (e.clientY - r.top) / r.height);
  };
  const stage = mountStage(host, (renderer) => {
    const uniforms = {
      uTime: { value: 0 }, uProgress: { value: 0 }, uSize: { value: new Vector2(1, 1) }, uPointer: { value: new Vector2(0.5, 0.5) },
      uA: { value: new Color(a) }, uB: { value: new Color(b) }, uC: { value: new Color(c) },
    };
    const material = new ShaderMaterial({ uniforms, vertexShader, fragmentShader, depthTest: false });
    const scene = new Scene(), camera = new OrthographicCamera(), quad = new PlaneGeometry(2, 2);
    const mesh = new Mesh(quad, material);
    mesh.frustumCulled = false;
    scene.add(mesh);
    host.addEventListener('pointermove', onMove);
    return {
      render(t, dt) {
        uniforms.uTime.value = t;
        uniforms.uProgress.value = state.progress;
        uniforms.uPointer.value.lerp(target, 1 - Math.exp(-6 * dt)); // same feel at any frame rate
        renderer.render(scene, camera);
      },
      resize: (w, h) => { uniforms.uSize.value.set(w, h); },
      dispose() { host.removeEventListener('pointermove', onMove); quad.dispose(); material.dispose(); },
    };
  }, 1.25);
  return { stage, state };
}
```

## Points from a solid to a word: `src/lib/morph.ts`
Works between any two sets of points: `fromGeometry` takes any geometry (also from a GLB), `fromText` any loaded font. The word must also exist as real text for screen readers.
```ts
import { BufferAttribute, BufferGeometry, Color, Mesh, PerspectiveCamera, Points, Scene, ShaderMaterial, TorusKnotGeometry, Vector3 } from 'three';
import { MeshSurfaceSampler } from 'three/addons/math/MeshSurfaceSampler.js';
import { mountStage } from './gl-stage';

/** Points on the surface of any geometry. */
function fromGeometry(geometry: BufferGeometry, count: number) {
  const sampler = new MeshSurfaceSampler(new Mesh(geometry)).build(), v = new Vector3(), out = new Float32Array(count * 3);
  for (let i = 0; i < count; i++) { sampler.sample(v); v.toArray(out, i * 3); }
  return out;
}
/** Points inside a word, drawn in a loaded font. `width` in world units. */
function fromText(text: string, font: string, count: number, width: number) {
  const c = document.createElement('canvas'), g = c.getContext('2d', { willReadFrequently: true })!;
  c.width = 1024; c.height = 256;
  g.font = `200px ${font}`;
  const size = Math.min(200, (200 * 980) / g.measureText(text).width);
  g.font = `${size}px ${font}`; g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillText(text, 512, 128);
  const data = g.getImageData(0, 0, 1024, 256).data, inside: number[] = [];
  for (let i = 3, n = 0; i < data.length; i += 4, n++) if (data[i]! > 128) inside.push(n);
  const out = new Float32Array(count * 3);
  for (let i = 0; i < count; i++) {
    const n = inside[(Math.random() * inside.length) | 0] ?? 0;
    out[i * 3] = ((n % 1024) / 1024 - 0.5) * width;
    out[i * 3 + 1] = -(Math.floor(n / 1024) / 1024 - 0.125) * width;
    out[i * 3 + 2] = (Math.random() - 0.5) * 0.08;
  }
  return out;
}

const vertexShader = /* glsl */ `
  attribute vec3 aTo; attribute float aSeed;
  uniform float uTime, uProgress, uSize; varying float vSeed;
  void main() {
    float k = smoothstep(aSeed * 0.5, aSeed * 0.5 + 0.5, uProgress); // each point leaves at its own time
    vec3 p = mix(position, aTo, k);
    float flight = sin(k * 3.14159);
    p += flight * 0.6 * vec3(sin(aSeed * 90.0 + uTime), cos(aSeed * 70.0 + uTime), sin(aSeed * 50.0));
    vec4 v = modelViewMatrix * vec4(p, 1.0);
    gl_Position = projectionMatrix * v;
    gl_PointSize = uSize * (0.6 + aSeed * 0.8) / -v.z;
    vSeed = aSeed;
  }`;
const fragmentShader = /* glsl */ `
  uniform vec3 uA, uB; varying float vSeed;
  void main() {
    if (length(gl_PointCoord - 0.5) > 0.5) discard;
    gl_FragColor = vec4(mix(uA, uB, step(0.8, vSeed)), 1.0);
    #include <colorspace_fragment>
  }`;

/** A solid that turns into a word (or any other set of points). Call after fonts are loaded. */
export function mountMorph(host: HTMLElement, word: string, font: string, [a, b]: [string, string]) {
  const state = { progress: 0 };
  const count = innerWidth < 800 ? 12000 : 40000;
  const stage = mountStage(host, (renderer) => {
    const solid = new TorusKnotGeometry(0.9, 0.32, 200, 32), geometry = new BufferGeometry();
    geometry.setAttribute('position', new BufferAttribute(fromGeometry(solid, count), 3));
    geometry.setAttribute('aTo', new BufferAttribute(fromText(word, font, count, 4), 3));
    geometry.setAttribute('aSeed', new BufferAttribute(Float32Array.from({ length: count }, Math.random), 1));
    solid.dispose();
    const uniforms = { uTime: { value: 0 }, uProgress: { value: 0 }, uSize: { value: 1 }, uA: { value: new Color(a) }, uB: { value: new Color(b) } };
    const material = new ShaderMaterial({ uniforms, vertexShader, fragmentShader });
    const points = new Points(geometry, material), scene = new Scene(), camera = new PerspectiveCamera(30, 1, 0.1, 50);
    points.frustumCulled = false;
    scene.add(points);
    return {
      render(t) {
        uniforms.uTime.value = t;
        uniforms.uProgress.value = state.progress;
        points.rotation.y = (1 - state.progress) * (0.6 + t * 0.15); // faces the visitor when the word is formed
        renderer.render(scene, camera);
      },
      resize(w, h, dpr) {
        camera.aspect = w / h;
        camera.position.z = 2.35 / Math.tan((camera.fov * Math.PI) / 360) / Math.min(camera.aspect, 1.4);
        camera.updateProjectionMatrix();
        uniforms.uSize.value = h * dpr * 0.022;
      },
      dispose() { geometry.dispose(); material.dispose(); },
    };
  });
  return { stage, state };
}
```

## Lit object turned by scroll: `src/lib/object.ts`
Environment light, key and rim, tone mapping that keeps brand colors. Swap the lathe for an `ExtrudeGeometry` (from an SVG path), a tube or a GLB.
```ts
import { DirectionalLight, LatheGeometry, Mesh, MeshPhysicalMaterial, NeutralToneMapping, PerspectiveCamera, PMREMGenerator, Scene, Vector2 } from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { mountStage } from './gl-stage';

/** A turned object that rotates and tips as `state.progress` goes 0 → 1. `profile`: [radius, height] pairs. */
export function mountObject(host: HTMLElement, profile: [number, number][], color: string, rim: string) {
  const state = { progress: 0 };
  const stage = mountStage(host, (renderer) => {
    renderer.toneMapping = NeutralToneMapping; // keeps brand colors
    const scene = new Scene(), camera = new PerspectiveCamera(28, 1, 0.1, 50);
    const pmrem = new PMREMGenerator(renderer), room = new RoomEnvironment();
    const environment = pmrem.fromScene(room, 0.04);
    room.dispose(); pmrem.dispose();
    scene.environment = environment.texture;
    scene.environmentIntensity = 0.6;
    const key = new DirectionalLight('#fff', 2.5), back = new DirectionalLight(rim, 4);
    key.position.set(3, 4, 5); back.position.set(-4, 2, -4);
    const geometry = new LatheGeometry(profile.map(([r, y]) => new Vector2(r, y)), 128);
    const material = new MeshPhysicalMaterial({ color, roughness: 0.35, clearcoat: 1, clearcoatRoughness: 0.15, side: 2 });
    const object = new Mesh(geometry, material);
    scene.add(object, key, back);
    camera.position.set(0, 0, 8);
    return {
      render(t) {
        const p = state.progress;
        object.rotation.set(0.35 + p * 1.6, p * Math.PI * 2, Math.sin(t * 0.6) * 0.04);
        object.position.y = Math.sin(t * 0.9) * 0.05;
        renderer.render(scene, camera);
      },
      resize(w, h) {
        camera.aspect = w / h;
        camera.position.z = 8 / Math.min(1, camera.aspect);
        camera.updateProjectionMatrix();
      },
      dispose() { geometry.dispose(); material.dispose(); environment.dispose(); },
    };
  });
  return { stage, state };
}
```
