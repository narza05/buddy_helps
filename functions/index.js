// To switch search provider:
// 1. Go to Firebase Console → Remote Config
// 2. Set parameter `use_scrapingbee` (Boolean) to true for ScrapingBee, false for SerpAPI
// 3. Publish changes — takes effect within ~5 minutes (cache TTL)
// No redeploy needed.

const { onRequest } = require('firebase-functions/v2/https');
const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();
const { defineSecret } = require("firebase-functions/params");

const SCRAPINGBEE_KEY = defineSecret("SCRAPINGBEE_KEY");
// Flutter web calls https://…/apiProxy/<route>?<params>
// req.path arrives as /serp, /barcode, or /upc
const UPSTREAM = {
  serp: 'https://serpapi.com/search.json',
  barcode: 'https://api.barcodelookup.com/v3/products',
  upc: 'https://api.upcitemdb.com/prod/trial/lookup',
};

let providerCache = { value: 'serp', expiresAt: 0 };

async function getActiveProvider() {
  if (Date.now() < providerCache.expiresAt) return providerCache.value;
  try {
    const template = await admin.remoteConfig().getTemplate();
    const params = template.parameters || {};
    const p = params.use_scrapingbee;
    let val = 'serp';
    if (p && p.defaultValue && typeof p.defaultValue.value === 'string') {
      const raw = p.defaultValue.value.toLowerCase();
      if (raw === 'true' || raw === '1') val = 'scrapingbee';
    }
    providerCache = { value: val, expiresAt: Date.now() + 5 * 60 * 1000 };
    return providerCache.value;
  } catch (e) {
    return 'serp';
  }
}

exports.apiProxy = onRequest({ secrets: [SCRAPINGBEE_KEY] }, { timeoutSeconds: 20, cors: true }, async (req, res) => {
  const route = req.path.split('/').filter(Boolean)[0];
  if (!route) {
    res.status(404).send('Unknown proxy route: ' + route);
    return;
  }
  console.log('Received request for route:', route, 'with query:', req.query);
  // Special handling for /serp: choose provider based on Remote Config
  if (route === 'serp') {
    const provider = await getActiveProvider();
    console.log('Using search provider:', provider);
    if (provider === 'scrapingbee') {
      // Build ScrapingBee URL and only forward allowed params
      const sbUrl = new URL('https://app.scrapingbee.com/api/v1/store/google_shopping');
      const apiKey = SCRAPINGBEE_KEY.value();
      if (!apiKey) {
        res.status(500).send('ScrapingBee API key not configured');
        return;
      }
      sbUrl.searchParams.set('api_key', apiKey);
      for (const k of ['q', 'gl', 'hl', 'num']) {
        if (req.query[k]) sbUrl.searchParams.set(k, String(req.query[k]));
      }
      let upstream;
      try {
        upstream = await fetch(sbUrl.toString(), { signal: AbortSignal.timeout(15_000) });
      } catch (e) {
        res.status(502).send('Upstream request failed: ' + e.message);
        return;
      }
      const body = await upstream.text();
      res.set('Content-Type', upstream.headers.get('content-type') ?? 'application/json');
      res.status(upstream.status).send(body);
      return;
    }
    // else fall through to SerpAPI
  }

  const baseUrl = UPSTREAM[route];
  if (!baseUrl) {
    res.status(404).send('Unknown proxy route: ' + route);
    return;
  }

  const url = new URL(baseUrl);
  for (const [k, v] of Object.entries(req.query)) {
    url.searchParams.set(k, String(v));
  }

  let upstream;
  try {
    upstream = await fetch(url.toString(), { signal: AbortSignal.timeout(15_000) });
  } catch (e) {
    res.status(502).send('Upstream request failed: ' + e.message);
    return;
  }

  const body = await upstream.text();
  res.set('Content-Type', upstream.headers.get('content-type') ?? 'application/json');
  res.status(upstream.status).send(body);
});
