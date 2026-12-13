const {test, expect} = require('./fixtures');
const zlib = require('node:zlib');

// A minimal ZIP writer: stored entries, or raw-deflated when asked.
function zip(entries) {
  const locals = [], centrals = []; let offset = 0;
  for (const [name, text, deflate] of entries) {
    const data = Buffer.from(text), body = deflate ? zlib.deflateRawSync(data) : data;
    const crc = zlib.crc32(data), nameBytes = Buffer.from(name);
    const local = Buffer.alloc(30);
    local.writeUInt32LE(0x04034b50, 0); local.writeUInt16LE(20, 4); local.writeUInt16LE(deflate ? 8 : 0, 8);
    local.writeUInt32LE(crc, 14); local.writeUInt32LE(body.length, 18); local.writeUInt32LE(data.length, 22);
    local.writeUInt16LE(nameBytes.length, 26);
    const central = Buffer.alloc(46);
    central.writeUInt32LE(0x02014b50, 0); central.writeUInt16LE(20, 4); central.writeUInt16LE(20, 6);
    central.writeUInt16LE(deflate ? 8 : 0, 10); central.writeUInt32LE(crc, 16);
    central.writeUInt32LE(body.length, 20); central.writeUInt32LE(data.length, 24);
    central.writeUInt16LE(nameBytes.length, 28); central.writeUInt32LE(offset, 42);
    locals.push(local, nameBytes, body); centrals.push(central, nameBytes);
    offset += 30 + nameBytes.length + body.length;
  }
  const directory = Buffer.concat(centrals), end = Buffer.alloc(22);
  end.writeUInt32LE(0x06054b50, 0); end.writeUInt16LE(entries.length, 8); end.writeUInt16LE(entries.length, 10);
  end.writeUInt32LE(directory.length, 12); end.writeUInt32LE(offset, 16);
  return Buffer.concat([...locals, directory, end]);
}
const page = (title, body) => `<?xml version="1.0"?><html xmlns="http://www.w3.org/1999/xhtml"><head><title>x</title></head><body><h1>${title}</h1>${body}</body></html>`;
function epub({drm = false} = {}) {
  const entries = [
    ['mimetype', 'application/epub+zip'],
    ['META-INF/container.xml', '<?xml version="1.0"?><container xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="OEBPS/content.opf" media-type="application/oebps-package+xml"/></rootfiles></container>'],
    ['OEBPS/content.opf', `<?xml version="1.0"?><package xmlns="http://www.idpf.org/2007/opf" version="3.0"><metadata xmlns:dc="http://purl.org/dc/elements/1.1/"><dc:title>Sample Book</dc:title><dc:creator>Ann Writer</dc:creator></metadata><manifest><item id="nav" href="nav.xhtml" media-type="application/xhtml+xml"/><item id="c1" href="text/one.xhtml" media-type="application/xhtml+xml"/><item id="c2" href="text/two.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="nav" linear="no"/><itemref idref="c1"/><itemref idref="c2"/></spine></package>`],
    ['OEBPS/nav.xhtml', page('Contents', '<p>Navigation only.</p>')],
    ['OEBPS/text/one.xhtml', page('Chapter One', '<p>First sentence here. Second sentence follows.</p><p>Another paragraph.</p>'), true],
    ['OEBPS/text/two.xhtml', page('Chapter Two', '<p>The second chapter begins.</p>')],
  ];
  if (drm) entries.push(['META-INF/encryption.xml', '<encryption/>']);
  return {name: drm ? 'locked.epub' : 'sample.epub', mimeType: 'application/epub+zip', buffer: zip(entries)};
}

// Deterministic speech: each utterance "finishes" after 30 ms, and every
// spoken sentence, voice and rate is recorded on window.spoken.
async function fakeSpeech(page, voices = [{name: 'Local Ann', lang: 'en-US', voiceURI: 'ann', localService: true}, {name: 'Cloud', lang: 'en-US', voiceURI: 'cloud', localService: false}]) {
  await page.addInitScript(list => {
    window.spoken = [];
    let timer = null, current = null;
    window.SpeechSynthesisUtterance = class { constructor(text) { this.text = text; } };
    const synth = new EventTarget();
    synth.getVoices = () => list;
    synth.speak = u => {
      current = u; window.spoken.push({text: u.text, voice: u.voice && u.voice.voiceURI, rate: u.rate});
      timer = setTimeout(() => { current = null; u.onend && u.onend(); }, window.speechDelay ?? 30);
    };
    synth.cancel = () => { clearTimeout(timer); const u = current; current = null; if (u && u.onerror) u.onerror(); };
    Object.defineProperty(window, 'speechSynthesis', {value: synth, configurable: true});
  }, voices);
}

test('reads an EPUB in spine order, keeps its place across reloads, stays local', async ({page}) => {
  const errors = [], outbound = [];
  page.on('pageerror', e => errors.push(e.message));
  await fakeSpeech(page);
  await page.goto('./');
  page.on('request', r => { if (!r.url().startsWith('http://127.0.0.1:8765/')) outbound.push(r.url()); });
  await page.locator('#read-file').setInputFiles(epub());
  await expect(page.locator('#read-title')).toHaveText('Sample Book · Ann Writer');
  await expect(page.locator('#read-place')).toHaveText('Chapter One, paragraph 1 of 3');
  await expect(page.locator('#read-chapter option')).toHaveText(['Chapter One', 'Chapter Two']);
  // Only on-device voices are offered.
  await expect(page.locator('#read-voice option')).toHaveText(['Default voice', 'Local Ann (en-US)']);
  await page.locator('#read-voice').selectOption('ann');
  await page.locator('#read-rate').selectOption('1.5');
  await page.locator('#read-play').click();
  await expect(page.locator('#read-place')).toHaveText('Chapter Two, paragraph 2 of 2');
  await expect(page.locator('#read-play')).toHaveText('Read aloud');
  const spoken = await page.evaluate(() => window.spoken);
  expect(spoken.map(s => s.text)).toEqual(['Chapter One', 'First sentence here.', 'Second sentence follows.', 'Another paragraph.', 'Chapter Two', 'The second chapter begins.']);
  expect(spoken.every(s => s.voice === 'ann' && s.rate === 1.5)).toBe(true);

  await page.locator('#read-chapter').selectOption('0');
  await page.locator('#read-next-paragraph').click();
  await page.locator('#read-next-sentence').click();
  await expect(page.locator('#read-text .current')).toHaveText('Second sentence follows. ');
  await page.reload();
  await page.locator('#read-file').setInputFiles(epub());
  await expect(page.locator('#read-text .current')).toHaveText('Second sentence follows. ');
  await expect(page.locator('#read-voice')).toHaveValue('ann');
  await expect(page.locator('#read-rate')).toHaveValue('1.5');
  expect(outbound).toEqual([]);
  expect(errors).toEqual([]);
});

test('pausing stops speech at the sentence; tapping a paragraph starts there', async ({page}) => {
  await fakeSpeech(page);
  await page.goto('./');
  await page.evaluate(() => { window.speechDelay = 60000; });
  await page.locator('#read-file').setInputFiles({name: 'notes.txt', mimeType: 'text/plain', buffer: Buffer.from('One. Two.\n\nThree.\n\nFour.')});
  await page.locator('#read-play').click();
  await expect(page.locator('#read-play')).toHaveText('Pause');
  await page.locator('#read-play').click();
  await expect(page.locator('#read-play')).toHaveText('Read aloud');
  await expect(page.locator('#read-text .current')).toHaveText('One. ');
  await page.locator('#read-text p').nth(2).click();
  await expect(page.locator('#read-place')).toHaveText('notes, paragraph 3 of 3');
});

test('refuses DRM and unknown files, and explains a browser without voices', async ({page}) => {
  await fakeSpeech(page, []);
  await page.goto('./');
  await page.locator('#read-file').setInputFiles(epub({drm: true}));
  await expect(page.locator('#read-status')).toHaveText('This EPUB is protected (DRM) and cannot be read aloud.');
  await expect(page.locator('#read-view')).toBeHidden();
  await page.locator('#read-file').setInputFiles({name: 'song.mp3', mimeType: 'audio/mpeg', buffer: Buffer.from('x')});
  await expect(page.locator('#read-status')).toHaveText('Choose an EPUB or a plain-text file.');
  await page.locator('#read-file').setInputFiles({name: 'a.txt', mimeType: 'text/plain', buffer: Buffer.from('Hello there.')});
  await expect(page.locator('#read-novoice')).toBeVisible();
  await expect(page.locator('#read-play')).toBeDisabled();
  await expect(page.locator('#read-text')).toContainText('Hello there.');
});

test('a voice that disappeared falls back, and blocked storage is reported', async ({page}) => {
  await fakeSpeech(page);
  await page.goto('./');
  const text = {name: 'a.txt', mimeType: 'text/plain', buffer: Buffer.from('Alpha. Beta.')};
  await page.locator('#read-file').setInputFiles(text);
  await page.locator('#read-voice').selectOption('ann');
  // Same file, now in a browser whose voice list lost "ann".
  const page2 = await page.context().newPage();
  await fakeSpeech(page2, [{name: 'Other', lang: 'de-DE', voiceURI: 'other', localService: true}]);
  await page2.goto('./');
  await page2.locator('#read-file').setInputFiles(text);
  await expect(page2.locator('#read-status')).toHaveText('The voice you chose before is not available here; the default voice is used.');
  await expect(page2.locator('#read-voice')).toHaveValue('');
  // Storage denied: reading still works, and the reader is told.
  await page2.evaluate(() => { Storage.prototype.setItem = () => { throw new DOMException('denied', 'SecurityError'); }; });
  await page2.locator('#read-next-sentence').click();
  await expect(page2.locator('#read-status')).toHaveText('This browser is not keeping data for this site, so your place will not be saved.');
  await expect(page2.locator('#read-text .current')).toHaveText('Beta. ');
});
