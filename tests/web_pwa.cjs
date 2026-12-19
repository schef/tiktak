const { chromium } = require('playwright');
const fs = require('node:fs/promises');
const os = require('node:os');
const path = require('node:path');

(async () => {
  const profile = await fs.mkdtemp(path.join(os.tmpdir(), 'tiktak-pwa-'));
  const context = await chromium.launchPersistentContext(profile, {
    executablePath: process.env.CHROMIUM,
    args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
  });
  const page = await context.newPage();
  const url = process.argv[2] || 'http://127.0.0.1:8789/tiktak/';
  try {
    await page.goto(url, { waitUntil: 'networkidle' });
    await page.waitForFunction(() => !document.getElementById('status'));
    const manifest = await page.evaluate(async () => {
      const link = document.querySelector('link[rel="manifest"]');
      if (!link) throw new Error('Missing app manifest');
      return (await fetch(link.href)).json();
    });
    if (manifest.name !== 'Tiktak' || manifest.display !== 'standalone') {
      throw new Error('App must have its own name and standalone display');
    }
    const root = new URL(url).pathname;
    if (manifest.id !== root || manifest.start_url !== root || manifest.scope !== root) {
      throw new Error('Installed app identity and launch URL must stay stable across releases');
    }
    await page.evaluate(() => navigator.serviceWorker.ready);
    const scope = await page.evaluate(async () => (await navigator.serviceWorker.ready).scope);
    if (scope !== url) throw new Error(`Unexpected service-worker scope: ${scope}`);
    const session = await page.context().newCDPSession(page);
    const { installabilityErrors } = await session.send('Page.getInstallabilityErrors');
    if (installabilityErrors.length) throw new Error(JSON.stringify(installabilityErrors));
    // Reload once so the stable worker controls the launch page and caches it.
    await page.reload({ waitUntil: 'networkidle' });
    await page.waitForFunction(() => !document.getElementById('status'));
    await page.context().setOffline(true);
    await page.reload({ waitUntil: 'networkidle' });
    await page.waitForFunction(() => !document.getElementById('status'));
    console.log('PASS: Chromium installability, stable app identity and scope, standalone display, offline launch after caching.');
  } finally {
    await context.close();
    await fs.rm(profile, { recursive: true, force: true });
  }
})().catch(error => {
  console.error(error);
  process.exit(1);
});
