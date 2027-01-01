// Plays the web build in a phone-sized browser: loading, both taps, a drag, leaving and coming back.
// It serves the build from a subfolder, because the game never depends on where it's hosted.
// node tests/phone_check.mjs [folder for screenshots]
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { extname, join } from 'node:path';
const { chromium, devices } = createRequire(import.meta.url)('playwright');

const shots = process.argv[2] ?? '/tmp';
const web = new URL('../web', import.meta.url).pathname;
const types = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm', '.webmanifest': 'application/manifest+json', '.png': 'image/png' };
const missing = [];
const server = createServer(async (request, answer) => {
	const path = new URL(request.url, 'http://x').pathname;
	try {
		if (!path.startsWith('/games/thread/')) { throw new Error('outside the subfolder'); }
		const name = path.slice('/games/thread/'.length) || 'index.html';
		const body = await readFile(join(web, name));
		answer.writeHead(200, { 'content-type': types[extname(name)] ?? 'application/octet-stream' }).end(body);
	} catch { missing.push(path); answer.writeHead(404).end(); }
}).listen(0);
const address = `http://localhost:${server.address().port}/games/thread/`;
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
let wrong = 0;
const expect = (ok, what) => { console.log(ok ? '  ok    ' : '  WRONG ', what); if (!ok) { wrong++; } };

const page = await (await browser.newContext({ ...devices['Pixel 7'] })).newPage();
const errors = [];
page.on('console', (line) => { if (/error/i.test(line.type() + line.text())) { errors.push(line.text()); } });
page.on('pageerror', (error) => errors.push(String(error)));
// Playwright runs evaluate, waitForFunction and screenshot as if you had just tapped, which wakes the sound. So until the first
// real tap, the page reports on itself through the console.
await page.addInitScript(() => {
	const watch = setInterval(() => {
		if (document.readyState !== 'complete' || document.getElementById('status')) { return; }
		clearInterval(watch);
		setTimeout(() => console.log(`LOADED ${window.gameAudio?.state}`), 500);
	}, 50);
});
const loaded = page.waitForEvent('console', { predicate: (line) => line.text().startsWith('LOADED'), timeout: 60000 });
await page.goto(address);
const before = (await loaded).text();
await page.screenshot({ path: `${shots}/2_first_tap.png` });
const { width, height } = page.viewportSize();
const finger = await page.context().newCDPSession(page);
const touch = (type, x) => finger.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y: height * 0.85 }] });
// Where the bucket is, in page pixels, found by its color in a screenshot. null if it isn't there at full brightness.
const bucketAt = async () => {
	const picture = (await page.screenshot({ scale: 'css' })).toString('base64');
	return page.evaluate(async (data) => {
		const image = await createImageBitmap(await (await fetch(`data:image/png;base64,${data}`)).blob());
		const canvas = new OffscreenCanvas(image.width, image.height);
		const pen = canvas.getContext('2d');
		pen.drawImage(image, 0, 0);
		const pixels = pen.getImageData(0, 0, image.width, image.height).data;
		let sum = 0, count = 0;
		for (let i = 0; i < pixels.length; i += 4) {
			if (Math.abs(pixels[i] - 201) + Math.abs(pixels[i + 1] - 194) + Math.abs(pixels[i + 2] - 176) < 9) { sum += (i / 4) % image.width; count++; }
		}
		return count > 200 ? sum / count : null;
	}, picture);
};
const tap = async () => { await touch('touchStart', width / 2); await page.waitForTimeout(60); await touch('touchEnd'); await page.waitForTimeout(500); };
expect(before === 'LOADED suspended', `the sound is asleep before the first tap (${before})`);
await tap();
expect(await page.evaluate(() => window.gameAudio?.state === 'running'), 'the first tap wakes it');
await page.screenshot({ path: `${shots}/3_ready.png` });
// A palm lands, rests and lifts while the thumb keeps steering. Only a real browser shows this: Godot's web build
// measures a move from the wrong finger when two are down.
// It runs before the game begins, because a blast shakes the picture and would spoil the measuring.
const both = (type, points) => finger.send('Input.dispatchTouchEvent', { type, touchPoints: points.map(([id, x, y]) => ({ id, x, y: height * y })) });
const steps = [];
let from = await bucketAt();
const settle = async () => { await page.waitForTimeout(400); const at = await bucketAt(); steps.push(Math.round(at - from)); from = at; };
await both('touchStart', [[0, 200, 0.85]]);
await both('touchMove', [[0, 180, 0.85]]);
await settle();
await both('touchStart', [[0, 180, 0.85], [1, 350, 0.95]]);
await both('touchMove', [[0, 160, 0.85], [1, 350, 0.95]]);
await settle();
await both('touchEnd', [[1, 350, 0.95]]); // names the finger that lifts
await both('touchMove', [[0, 140, 0.85]]);
await settle();
await both('touchEnd', []);
expect(steps.every((step) => Math.abs(step + 28) < 6), `a thumb steers the same with a palm down and after it lifts: three drags of -20 each slide it about -28 (${steps})`);
await tap();
const start = await bucketAt();
await touch('touchStart', width / 2);
for (let i = 1; i <= 10; i++) { await touch('touchMove', width / 2 + i * 8); await page.waitForTimeout(30); }
await page.waitForTimeout(700);
await page.screenshot({ path: `${shots}/4_playing.png` });
const moved = (await bucketAt()) - start;
await touch('touchEnd');
expect(Math.abs(moved - 80 * 1.4) < 12, `a drag of 80 slides the bucket about 112 (${moved.toFixed(0)})`);
// Left alone at one side, the bucket misses until the game is lost. That screen dims everything behind it.
let lost = false;
for (let i = 0; i < 40 && !lost; i++) { await page.waitForTimeout(1000); lost = (await bucketAt()) === null; }
await page.screenshot({ path: `${shots}/5_lost.png` });
expect(lost, 'missing three times ends the game');
await page.waitForTimeout(500);
await tap();
expect((await bucketAt()) !== null, 'and a tap starts again');
const manifest = await page.evaluate(async () => {
	const link = document.querySelector('link[rel=manifest]').href;
	const data = await (await fetch(link)).json();
	return { start: new URL(data.start_url, link).href, icons: await Promise.all(data.icons.map(async (icon) => (await fetch(new URL(icon.src, link))).status)) };
});
expect(manifest.start === address && manifest.icons.every((status) => status === 200), 'the home screen copy starts in the same folder, with its icons');

const loading = await page.context().newPage();
await loading.goto(address);
await loading.waitForTimeout(300);
await loading.screenshot({ path: `${shots}/1_loading.png` });
await loading.close();

const wide = await (await browser.newContext({ viewport: { width: 1280, height: 720 } })).newPage();
await wide.goto(address);
await wide.waitForFunction(() => !document.getElementById('status'), null, { timeout: 60000 });
await wide.keyboard.press('Enter');
await wide.waitForTimeout(2500);
await wide.screenshot({ path: `${shots}/6_wide.png` });

expect(missing.every((path) => path === '/favicon.ico'), `every file was found in the subfolder ${missing}`);
expect(errors.length === 0, `no errors in the browser ${errors.slice(0, 3)}`);
console.log(`PHONE CHECK ${wrong === 0 ? 'PASSED' : 'FAILED'}`);
await browser.close();
server.close();
process.exit(wrong ? 1 : 0);
