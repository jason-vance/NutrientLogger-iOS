import { defineCollection, z } from 'astro:content';
import { glob } from 'astro/loaders';
import { CUSTOM_PRODUCT_PAGES } from './lib/storeLinks.mjs';

const productPages = Object.keys(CUSTOM_PRODUCT_PAGES) as [string, ...string[]];

const blog = defineCollection({
  loader: glob({ pattern: '**/*.md', base: './src/content/blog' }),
  schema: z.object({
    title: z.string(),
    description: z.string(),
    date: z.coerce.date(),
    author: z.string().default('Jason Vance'),
    tags: z.array(z.string()).default([]),
    draft: z.boolean().default(false),
    // The custom product page this post's App Store links open (see CUSTOM_PRODUCT_PAGES).
    productPage: z.enum(productPages).optional(),
  }),
});

export const collections = { blog };
