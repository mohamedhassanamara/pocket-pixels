import { defineConfig } from 'vite';
import { renderBosses, renderStores, renderWorlds } from './src/render.ts';

// Full address of the page, for link previews. The workflow sets the real one.
process.env.VITE_SITE_URL ??= '';

export default defineConfig({
  // Relative paths: works at a domain root and under /<repository>/ on GitHub Pages.
  base: './',
  plugins: [
    {
      // The games are written into the HTML at build time, so the page has its
      // text before any script runs.
      name: 'pocket-pixels-html',
      transformIndexHtml: {
        order: 'pre',
        handler: (html) =>
          html
            .replace('<!--worlds-->', renderWorlds())
            .replace('<!--bosses-->', renderBosses())
            .replaceAll('<!--stores-->', renderStores()),
      },
    },
  ],
});
