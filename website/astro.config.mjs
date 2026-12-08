import { defineConfig } from 'astro/config';
import { rehypeStoreLinks } from './src/lib/storeLinks.mjs';

export default defineConfig({
  site: 'https://nutrientlogger.com',
  base: '/',
  markdown: {
    rehypePlugins: [rehypeStoreLinks],
  },
});
