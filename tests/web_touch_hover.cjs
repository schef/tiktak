const { chromium } = require('playwright');
const { PNG } = require('pngjs');

(async () => {
  const browser = await chromium.launch({
    executablePath: process.env.CHROMIUM,
    args: ['--no-sandbox', '--enable-unsafe-swiftshader'],
  });
  const page = await browser.newPage({
    viewport: { width: 960, height: 600 },
    hasTouch: true,
    isMobile: true,
  });
  const errors = [];
  page.on('console', message => {
    if (message.type() === 'error') errors.push(message.text());
  });
  page.on('pageerror', error => errors.push(error.message));
  await page.addInitScript(() => {
    window.audioStarts = [];
    window.pointerMoves = { touch: 0, mouse: 0 };
    window.addEventListener('pointermove', event => {
      if (event.pointerType in window.pointerMoves) window.pointerMoves[event.pointerType]++;
    });
    const start = AudioBufferSourceNode.prototype.start;
    AudioBufferSourceNode.prototype.start = function (...args) {
      window.audioStarts.push(this.buffer?.duration);
      return start.apply(this, args);
    };
  });
  try {
    await page.goto(process.argv[2] || 'http://127.0.0.1:8789/', { waitUntil: 'networkidle' });
    await page.waitForFunction(() => !document.getElementById('status'));
    const session = await page.context().newCDPSession(page);
    // The finger stays far from the menu while the relative cursor reaches New Game.
    await session.send('Input.dispatchTouchEvent', {
      type: 'touchStart', touchPoints: [{ x: 900, y: 550, id: 0 }],
    });
    await session.send('Input.dispatchTouchEvent', {
      type: 'touchMove', touchPoints: [{ x: 900, y: 433, id: 0 }],
    });
    await page.waitForTimeout(100);
    const hoverCount = () => page.evaluate(() =>
      window.audioStarts.filter(duration => Math.abs(duration - 0.886375) < 0.01).length);
    const before = await hoverCount();
    for (let i = 0; i < 20; i++) {
      await session.send('Input.dispatchTouchEvent', {
        type: 'touchMove', touchPoints: [{ x: i % 2 ? 900 : 903, y: 433, id: 0 }],
      });
      await page.waitForTimeout(25);
    }
    await session.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    await page.waitForTimeout(100);
    const after = await hoverCount();
    console.log({ hoverSoundsOnEntry: before, hoverSoundsAfterDraggingInsideButton: after });
    if (before !== 1 || after !== before) {
      throw new Error('Hover repeatedly re-entered while the virtual cursor stayed inside one button');
    }
    if (await page.evaluate(() => window.audioStarts.some(duration => Math.abs(duration - 52.363625) < 0.01))) {
      throw new Error('Dragging activated New Game');
    }
    await page.mouse.move(480, 183);
    if (await page.evaluate(() => window.pointerMoves.mouse) === 0) {
      throw new Error('Real mouse motion was blocked');
    }
    await page.touchscreen.tap(900, 550);
    await page.waitForTimeout(2500);
    if (await page.evaluate(() => window.audioStarts.some(duration => Math.abs(duration - 52.363625) < 0.01))) {
      throw new Error('New Game must show the intro before starting level one');
    }
    await page.touchscreen.tap(900, 550);
    await page.waitForTimeout(5500);
    const levelStarts = await page.evaluate(() =>
      window.audioStarts.filter(duration => Math.abs(duration - 52.363625) < 0.01).length);
    if (levelStarts !== 1) throw new Error('A tap must activate New Game exactly once');

    // World objects use physics hit areas rather than GUI buttons. Verify the
    // virtual cursor keeps their description visible throughout a drag too.
    const worldAudioStart = await page.evaluate(() => window.audioStarts.length);
    await session.send('Input.dispatchTouchEvent', {
      type: 'touchStart', touchPoints: [{ x: 100, y: 400, id: 0 }],
    });
    await session.send('Input.dispatchTouchEvent', {
      type: 'touchMove', touchPoints: [{ x: 436, y: 511, id: 0 }],
    });
    const descriptionPixels = async () => {
      const image = PNG.sync.read(await page.screenshot());
      let count = 0;
      for (let y = 18; y < 72; y++) {
        for (let x = 96; x < 864; x++) {
          const offset = (y * image.width + x) * 4;
          if (image.data[offset] === 106 && image.data[offset + 1] === 190 && image.data[offset + 2] === 48) count++;
        }
      }
      return count;
    };
    const samples = [];
    for (let i = 0; i < 20; i++) {
      await session.send('Input.dispatchTouchEvent', {
        type: 'touchMove', touchPoints: [{ x: i % 2 ? 436 : 439, y: 511, id: 0 }],
      });
      await page.waitForTimeout(25);
      samples.push(await descriptionPixels());
    }
    await session.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
    await page.waitForTimeout(200);
    samples.push(await descriptionPixels());
    if (samples.some(count => count === 0 || count !== samples[0])) {
      throw new Error(`Room-one button hover was missing or unstable: ${samples.join(', ')}`);
    }
    if (await page.evaluate(after => window.audioStarts.slice(after).some(duration => Math.abs(duration - 4.363625) < 0.01), worldAudioStart)) {
      throw new Error('Dragging over the wall button activated it');
    }
    await page.touchscreen.tap(900, 550);
    await page.waitForFunction(after => window.audioStarts.slice(after).some(duration => Math.abs(duration - 4.363625) < 0.01), worldAudioStart, { timeout: 10000 });
    const activations = await page.evaluate(after => window.audioStarts.slice(after).filter(duration => Math.abs(duration - 4.363625) < 0.01).length, worldAudioStart);
    if (activations !== 1) throw new Error('Wall button tap must activate the sphere once');
    console.log({ roomButtonHoverSamples: samples.length, textPixelsPerSample: samples[0] });
    if (errors.length) throw new Error(errors.join('\n'));
    console.log('PASS: stable menu and room hover, no drag-click, one tap activation, physical mouse preserved.');
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exit(1);
});
