import { defineConfig } from 'astro/config';

export default defineConfig({
  // site: 'https://example.com', // the real domain: canonical and og:image need it
  // Fonts are downloaded at build time and self-hosted, with metric-matched fallbacks.
  // Add `fontProviders` to the import above, then in <head>: <Font cssVariable="--font-display" preload />
  // fonts: [
  //   { provider: fontProviders.google(), name: '<display face>', cssVariable: '--font-display', weights: ['100 900'] },
  // ],
});
