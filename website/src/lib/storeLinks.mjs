// Store links that say where a download came from. App Store links carry a campaign token
// (App Store Connect → Analytics → Campaigns) and Google Play links carry UTM tags (Play Console →
// store listing acquisition), so each page's store buttons count as their own campaign.

const APP_STORE_URL = 'https://apps.apple.com/app/nutrient-logger-food-tracker/id1536557332';
const APP_STORE_PROVIDER_TOKEN = '438865';
const GOOGLE_PLAY_URL = 'https://play.google.com/store/apps/details?id=com.jasonsapps.nutrientlogger';

/** App Store Connect rejects longer campaign names. */
export const MAX_CAMPAIGN_LENGTH = 30;

/**
 * Custom product pages (App Store Connect → Custom Product Pages → the page's Product Page ID), by
 * the name a blog post's `productPage` frontmatter uses. Until Apple approves a page, its link opens
 * the default product page, so a post can point at a page that's still in review.
 */
export const CUSTOM_PRODUCT_PAGES = {
  carnivore: '81ce0bb7-a36c-40ad-b80c-c953f35c2f33',
};

/** App Store link for a campaign, opening the named custom product page if there is one. */
export function appStoreUrl(campaign, productPage) {
  const page = productPage ? `ppid=${productPageId(productPage)}&` : '';
  return `${APP_STORE_URL}?${page}pt=${APP_STORE_PROVIDER_TOKEN}&ct=${checkedCampaign(campaign)}&mt=8`;
}

function productPageId(name) {
  const id = CUSTOM_PRODUCT_PAGES[name];
  if (!id) throw new Error(`No custom product page named "${name}". Add it to CUSTOM_PRODUCT_PAGES.`);
  return id;
}

export function googlePlayUrl(campaign) {
  const referrer = `utm_source=nutrientlogger.com&utm_medium=website&utm_campaign=${checkedCampaign(campaign)}`;
  return `${GOOGLE_PLAY_URL}&referrer=${encodeURIComponent(referrer)}`;
}

/** "blog-" and as many whole words of the post's slug as fit in 30 characters. */
export function blogCampaign(slug) {
  let campaign = 'blog';
  for (const word of slug.split('-')) {
    if (campaign.length + 1 + word.length > MAX_CAMPAIGN_LENGTH) break;
    campaign += `-${word}`;
  }
  return campaign;
}

function checkedCampaign(campaign) {
  if (!/^[a-z0-9-]+$/.test(campaign) || campaign.length > MAX_CAMPAIGN_LENGTH) {
    throw new Error(`Store link campaign "${campaign}" must be lowercase letters, digits and dashes, at most ${MAX_CAMPAIGN_LENGTH} characters.`);
  }
  return campaign;
}

const campaignsBySlug = new Map();

/**
 * Rehype plugin for blog posts: points every App Store and Google Play link in a post at that
 * post's campaign, and App Store links at the post's custom product page (its `productPage`
 * frontmatter) if it has one. Fails the build if two posts would share a campaign.
 */
export function rehypeStoreLinks() {
  return (tree, file) => {
    const path = file.path ?? file.history?.[0];
    const slug = path ? path.split('/').pop().replace(/\.mdx?$/, '') : null;
    if (!slug) return;
    const campaign = blogCampaign(slug);
    const owner = [...campaignsBySlug].find(([other, c]) => c === campaign && other !== slug);
    if (owner) {
      throw new Error(`Posts "${owner[0]}" and "${slug}" would share the store link campaign "${campaign}".`);
    }
    campaignsBySlug.set(slug, campaign);
    rewriteLinks(tree, campaign, file.data?.astro?.frontmatter?.productPage);
  };
}

function rewriteLinks(node, campaign, productPage) {
  if (node.type === 'element' && node.tagName === 'a' && typeof node.properties?.href === 'string') {
    const href = node.properties.href;
    if (href.startsWith(APP_STORE_URL)) node.properties.href = appStoreUrl(campaign, productPage);
    else if (href.startsWith(GOOGLE_PLAY_URL)) node.properties.href = googlePlayUrl(campaign);
  }
  for (const child of node.children ?? []) rewriteLinks(child, campaign, productPage);
}
