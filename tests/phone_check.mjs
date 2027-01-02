// Plays the web build in a phone-sized browser: loading, the first tap, Play, a drag, leaving and coming back, losing,
// signing up for the board, the volume sliders, and a notch. The board is a stand-in that runs the real server code, so
// no check ever writes to the real one.
// It serves the build from a subfolder, because the game never depends on where it's hosted.
// node tests/phone_check.mjs [folder for screenshots] [play, board or rest]
// It takes about two minutes. Naming a part runs only that one, so run the three at once to save time.
import { createServer } from 'node:http';
import { readFile } from 'node:fs/promises';
import { createRequire } from 'node:module';
import { extname, join } from 'node:path';
import { standIn } from '../server/test/stand_in.ts';
const { chromium, devices } = createRequire(import.meta.url)('playwright');

const shots = process.argv[2] ?? '/tmp';
const part = process.argv[3];
const doing = (name) => !part || part === name;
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
const board = standIn().listen(0);
const real = (await readFile(new URL('../project.godot', import.meta.url), 'utf8')).match(/^board\/address="(.*)"/m)[1];
const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
let wrong = 0;
const expect = (ok, what) => { console.log(ok ? '  ok    ' : '  WRONG ', what); if (!ok) { wrong++; } };

const phone = await browser.newContext({ ...devices['Pixel 7'] });
let offline = false;
const asked = [];
if (real) {
	await phone.route(`${real}/**`, async (route) => {
		asked.push(route.request().postDataJSON().path);
		if (offline) { await route.abort(); return; }
		const answer = await fetch(`http://localhost:${board.address().port}${new URL(route.request().url()).pathname}`, { method: 'POST', body: route.request().postData() });
		await route.fulfill({ status: 200, headers: { 'access-control-allow-origin': '*', 'content-type': 'application/json' }, body: await answer.text() });
	});
}
const page = await phone.newPage();
const errors = [];
page.on('console', (line) => { if (/error/i.test(line.type() + line.text())) { errors.push(line.text()); } });
page.on('pageerror', (error) => errors.push(String(error)));
// Playwright runs evaluate, waitForFunction and screenshot as if you had just tapped, which wakes the sound. So until the first
// real tap, the page reports on itself through the console.
await page.addInitScript(() => {
	// Listens in on everything that reaches the speaker.
	const connect = AudioNode.prototype.connect;
	AudioNode.prototype.connect = function (to, ...rest) {
		if (to === this.context.destination) {
			window.ear ??= this.context.createAnalyser();
			connect.call(this, window.ear);
		}
		return connect.call(this, to, ...rest);
	};
	const watch = setInterval(() => {
		if (document.readyState !== 'complete' || document.getElementById('status')) { return; }
		clearInterval(watch);
		setTimeout(() => console.log(`LOADED ${window.gameAudio?.state}`), 500);
	}, 50);
});
const loaded = page.waitForEvent('console', { predicate: (line) => line.text().startsWith('LOADED'), timeout: 60000 });
await page.goto(`${address}?group=porch`);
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
// Menus are laid out in the game's own units: the screen is 360 wide. Most buttons hang from the bottom.
const unit = width / 360;
const tapAt = async (x, y, wait = 500) => {
	await finger.send('Input.dispatchTouchEvent', { type: 'touchStart', touchPoints: [{ x: x * unit, y: y * unit }] });
	await page.waitForTimeout(60);
	await finger.send('Input.dispatchTouchEvent', { type: 'touchEnd', touchPoints: [] });
	await page.waitForTimeout(wait);
};
const tall = height / unit;
const press = { play: () => tapAt(180, tall - 267), again: () => tapAt(180, tall - 138), pause: () => tapAt(326, 36), resume: () => tapAt(180, tall - 292, 1400) };
const loudest = async (ms) => page.evaluate(async (time) => {
	const wave = new Float32Array(window.ear.fftSize);
	let most = 0;
	for (const end = performance.now() + time; performance.now() < end;) {
		window.ear.getFloatTimeDomainData(wave);
		most = Math.max(most, ...wave.map(Math.abs));
		await new Promise((next) => setTimeout(next, 20));
	}
	return most;
}, ms);
expect(before === 'LOADED suspended', `the sound is asleep before the first tap (${before})`);
await press.play(); // right where Play is about to be, which must not press it
expect(await page.evaluate(() => window.gameAudio?.state === 'running'), 'the first tap wakes it');
await page.screenshot({ path: `${shots}/3_title.png` });
const both = (type, points) => finger.send('Input.dispatchTouchEvent', { type, touchPoints: points.map(([id, x, y]) => ({ id, x, y: height * y })) });
if (doing('play')) {
// A palm lands, rests and lifts while the thumb keeps steering. Only a real browser shows this: Godot's web build
// measures a move from the wrong finger when two are down.
// It runs before the game begins, because a blast shakes the picture and would spoil the measuring.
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
await press.play();
const start = await bucketAt();
await touch('touchStart', width / 2);
for (let i = 1; i <= 10; i++) { await touch('touchMove', width / 2 + i * 8); await page.waitForTimeout(30); }
await page.waitForTimeout(700);
await page.screenshot({ path: `${shots}/4_playing.png` });
const moved = (await bucketAt()) - start;
await touch('touchEnd');
expect(Math.abs(moved - 80 * 1.4) < 12, `a drag of 80 slides the bucket about 112 (${moved.toFixed(0)})`);
// Leaving freezes the run, and the sound with it. The browser is told the page is hidden, the way locking a phone does.
const hide = (hidden) => page.evaluate((value) => {
	Object.defineProperty(document, 'hidden', { value, configurable: true });
	Object.defineProperty(document, 'visibilityState', { value: value ? 'hidden' : 'visible', configurable: true });
	document.dispatchEvent(new Event('visibilitychange'));
}, hidden);
expect(await loudest(1200) > 0.01, 'the game can be heard while you play');
await hide(true);
await page.waitForTimeout(900);
expect(await loudest(1200) < 0.001, 'locking the phone stops every sound');
await hide(false);
await page.waitForTimeout(300);
await page.screenshot({ path: `${shots}/5_paused.png` });
expect((await bucketAt()) === null, 'and the run is paused when you come back');
await press.resume();
expect((await bucketAt()) !== null, 'Resume goes back to it');
await press.pause();
expect((await bucketAt()) === null, 'the pause corner works');
await press.resume();
// Left alone at one side, the bucket misses until the game is lost. That screen dims everything behind it.
let lost = false;
for (let i = 0; i < 40 && !lost; i++) { await page.waitForTimeout(1000); lost = (await bucketAt()) === null; }
await page.screenshot({ path: `${shots}/6_lost.png` });
expect(lost, 'missing three times ends the game');
await page.waitForTimeout(500);
await press.again();
expect((await bucketAt()) !== null, 'and Play again starts again');
// Both volumes at 0, from the pause screen. Each slider's left end is at 20.
await press.pause();
await tapAt(180, tall - 217); // Settings
await page.screenshot({ path: `${shots}/7_settings.png` });
const slider = (y) => tapAt(22, y, 300);
await slider(297 + (tall - 740) / 3);
await slider(395 + (tall - 740) / 3);
await page.screenshot({ path: `${shots}/8_silent.png` });
await tapAt(180, tall - 70); // Back
await press.resume();
await page.waitForTimeout(600);
expect(await loudest(2500) < 0.001, 'with both sliders at 0, a running game is silent');
await press.pause();
await tapAt(180, tall - 155); // End this run
}
if (doing('board') && real) {
	await tapAt(98, tall - 198); // Leaderboard. The link already said which group, so it asks for a name.
	await page.screenshot({ path: `${shots}/9_name.png` });
	const keys = ['1234567890', 'QWERTYUIOP', "ASDFGHJKL'", 'ZXCVBNM-.&'];
	for (const letter of 'FERN') {
		const row = keys.findIndex((line) => line.includes(letter));
		await tapAt(27 + keys[row].indexOf(letter) * 34, tall - 306 + row * 48, 150);
	}
	await tapAt(270, tall - 48, 1500); // Done
	await page.screenshot({ path: `${shots}/10_board.png` });
	expect(asked[0] === 'board:join', `the web build reaches the board over HTTP (${[...new Set(asked)]})`);
	const rows = async () => (await (await fetch(`http://localhost:${board.address().port}/api/query`, { method: 'POST', body: JSON.stringify({ path: 'board:read', args: { group: 'PORCH' } }) })).json()).value.players.map((row) => row.name);
	expect((await rows()).join() === 'FERN', `and the name typed on the glass is on it (${await rows()})`);
	// The browser here has no share sheet, so the invite is copied instead.
	await phone.grantPermissions(['clipboard-read', 'clipboard-write']);
	await page.evaluate(() => { navigator.share = undefined; });
	await tapAt(180, tall - 124);
	const invite = await page.evaluate(() => navigator.clipboard.readText());
	expect(invite === `${address}?group=PORCH`, `an invite carries this page's address and the group (${invite})`);
	await page.screenshot({ path: `${shots}/10_invited.png` });
	// Twenty more people, and a drag up the list.
	for (let i = 0; i < 20; i++) {
		await fetch(`http://localhost:${board.address().port}/api/mutation`, { method: 'POST', body: JSON.stringify({ path: 'board:join', args: { group: 'PORCH', name: `FRIEND ${i}`, device: 'f'.repeat(32), itsMe: false, was: '', score: 1000 - i * 10, wave: 3, seconds: 20 } }) });
	}
	await page.waitForTimeout(6000);
	const list = async () => (await page.screenshot({ scale: 'css', clip: { x: 20, y: 120, width: width - 40, height: 300 } })).toString('base64');
	const still = await list();
	await both('touchStart', [[0, 200, 0.3]]);
	for (let y = 0.3; y < 0.65; y += 0.05) { await both('touchMove', [[0, 200, y]]); await page.waitForTimeout(30); }
	await both('touchEnd', []);
	await page.waitForTimeout(600);
	await page.screenshot({ path: `${shots}/10_scrolled.png` });
	expect((await list()) !== still, 'a drag on the rows scrolls a long board');
	offline = true;
	const before = asked.length;
	await page.waitForTimeout(15000);
	await page.screenshot({ path: `${shots}/11_offline.png` });
	offline = false;
	const during = asked.length;
	await page.waitForTimeout(9000);
	expect(during > before && asked.length > during, `with no connection it keeps trying, and finds its way back (${during - before}, ${asked.length - during})`);
}
if (doing('rest')) {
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

const notched = await phone.newPage();
await (await phone.newCDPSession(notched)).send('Emulation.setSafeAreaInsetsOverride', { insets: { top: 59, bottom: 34 } });
await notched.goto(address);
await notched.waitForFunction(() => !document.getElementById('status'), null, { timeout: 60000 });
await notched.touchscreen.tap(200, 760);
await notched.waitForTimeout(600);
await notched.touchscreen.tap(width / 2, (tall - 267) * unit);
await notched.waitForTimeout(1500);
await notched.screenshot({ path: `${shots}/12_notch.png` });
await notched.close();

const wide = await (await browser.newContext({ viewport: { width: 1280, height: 720 } })).newPage();
await wide.goto(address);
await wide.waitForFunction(() => !document.getElementById('status'), null, { timeout: 60000 });
await wide.keyboard.press('Enter');
await wide.waitForTimeout(2500);
await wide.screenshot({ path: `${shots}/13_wide.png` });
}

expect(missing.every((path) => path === '/favicon.ico'), `every file was found in the subfolder ${missing}`);
// Going offline on purpose logs a failed request.
expect(errors.filter((line) => !/ERR_FAILED|Failed to fetch/.test(line)).length === 0, `no errors in the browser ${errors.slice(0, 3)}`);
console.log(`PHONE CHECK ${wrong === 0 ? 'PASSED' : 'FAILED'}`);
await browser.close();
server.close();
board.close();
process.exit(wrong ? 1 : 0);
