const {test, expect} = require('./fixtures');
function wav(name) {
  const samples = 8000 * 60, buffer = Buffer.alloc(44 + samples * 2);
  buffer.write('RIFF'); buffer.writeUInt32LE(buffer.length - 8, 4); buffer.write('WAVEfmt ', 8);
  buffer.writeUInt32LE(16, 16); buffer.writeUInt16LE(1, 20); buffer.writeUInt16LE(1, 22);
  buffer.writeUInt32LE(8000, 24); buffer.writeUInt32LE(16000, 28); buffer.writeUInt16LE(2, 32); buffer.writeUInt16LE(16, 34);
  buffer.write('data', 36); buffer.writeUInt32LE(samples * 2, 40);
  return {name, mimeType: 'audio/wav', buffer};
}
async function add(page, files = [wav('Chapter 10.wav'), wav('Chapter 2.wav')]) {
  await expect(page.locator('#files')).toBeEnabled();
  await page.locator('#files').setInputFiles(files);
  await expect(page.locator('#play')).toBeEnabled();
}
test('local audio playback, natural order, bookmarks and persistence without uploads', async ({page}) => {
  const errors = [], uploads = [];
  page.on('pageerror', e => errors.push(e.message));
  page.on('request', r => { if (!['GET', 'HEAD'].includes(r.method())) uploads.push(r.url()); });
  await page.goto('./'); await add(page);
  await expect(page.locator('#track-name')).toHaveText('Track 1 of 2 · Chapter 2.wav');
  await page.locator('#play').click();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBeGreaterThan(0.1);
  await page.locator('#play').click();
  await expect(page.locator('#play')).toHaveText('Play');
  await page.locator('#seek').fill('15');
  await page.locator('#speed').selectOption('1.5');
  await page.locator('#volume').fill('0.4');
  await page.locator('#bookmark-label').fill('Find this passage');
  await page.locator('#bookmark').click();
  await expect(page.locator('#bookmarks')).toContainText('Find this passage · Track 1, 00:15');
  await page.locator('#next').click();
  await expect(page.locator('#track-name')).toHaveText('Track 2 of 2 · Chapter 10.wav');
  await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.playbackRate)).toBe(1.5);
  await page.locator('#bookmarks .bookmark-go').click();
  await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(15);
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(15);
  await expect.poll(() => page.locator('#audio').evaluate(a => a.volume)).toBe(0.4);
  await expect(page.locator('#speed')).toHaveValue('1.5');
  await expect(page.locator('#bookmarks')).toContainText('Find this passage');
  await page.locator('#search').fill('absent'); await expect(page.locator('#books button')).toHaveCount(0);
  await page.locator('#search').fill('chapter'); await expect(page.locator('#books button')).toHaveCount(1);
  const download = page.waitForEvent('download'); await page.locator('#export').click();
  const artifact = await download;
  const stream = await artifact.createReadStream(); const chunks = []; for await (const part of stream) chunks.push(part);
  const data = JSON.parse(Buffer.concat(chunks).toString());
  expect(data.position).toBe(15); expect(data.bookmarks).toHaveLength(1); expect(data).not.toHaveProperty('blob');
  page.once('dialog', dialog => dialog.accept()); await page.locator('#delete').click();
  await expect(page.locator('#books button')).toHaveCount(0);
  await page.reload(); await expect(page.locator('#files')).toBeEnabled();
  await expect(page.locator('#books button')).toHaveCount(0);
  expect(uploads).toEqual([]); expect(errors).toEqual([]);
});
test('independent books do not inherit the previous track position', async ({page}) => {
  await page.goto('./'); await add(page, [wav('Book A.wav')]);
  await page.locator('#seek').fill('20');
  await add(page, [wav('Book B.wav')]);
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(0);
  await page.locator('#books button', {hasText:'Book A'}).click();
  await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(20);
});
test('mobile layout, literal filenames, About and version-independent downloads', async ({page}) => {
  await page.setViewportSize({width:320, height:568}); await page.goto('./');
  await add(page, [wav('<img src=x onerror=alert(1)> a very long audiobook title that must fit the controls.wav')]);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(320);
  await expect(page.locator('#title img')).toHaveCount(0);
  await page.locator('#play').scrollIntoViewIfNeeded(); await expect(page.locator('#play')).toBeInViewport();
  await page.locator('#about-open').click(); await expect(page.locator('#about')).toBeVisible();
  await expect(page.locator('#about')).toContainText('Christian Ströbele');
  await expect(page.locator('#about')).toContainText('Licenses and source');
  await page.locator('#about-close').click();
  await expect(page.getByRole('link', {name:'Windows x64', exact:true})).toHaveAttribute('href', /releases\/latest\/download\/CrisperPlayer-windows-x64.zip$/);
});

test('editable timecode validates input and supports Enter, touch stepping and mute', async ({page}) => {
  await page.goto('./'); await add(page, [wav('Test.wav')]);
  await page.locator('#volume').fill('0.35'); await page.locator('#mute').click();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.volume)).toBe(0);
  await page.locator('#mute').click(); await expect.poll(() => page.locator('#audio').evaluate(a => a.volume)).toBe(0.35);
  await page.locator('#elapsed').click(); await page.locator('#jump-input').fill('1:99');
  await page.locator('#jump-input').press('Enter'); await expect(page.locator('#jump-error')).toContainText('below 60');
  await page.locator('#jump-input').fill('00:10'); await page.locator('#jump-forward').click();
  await page.locator('#jump-input').press('Enter'); await expect(page.locator('#jump')).not.toBeVisible();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(40);
  await page.locator('#elapsed').click(); await page.locator('#jump-input').fill('00:05'); await page.locator('#jump-cancel').click();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(40);
});

async function exportProgress(page) {
  const waiting = page.waitForEvent('download');
  await page.locator('#export').click();
  const stream = await (await waiting).createReadStream(), chunks = [];
  for await (const part of stream) chunks.push(part);
  return JSON.parse(Buffer.concat(chunks).toString());
}
async function chooseBackup(page, data) {
  await page.locator('#restore-file').setInputFiles({name:'progress.json',mimeType:'application/json',buffer:Buffer.from(typeof data === 'string' ? data : JSON.stringify(data))});
}
async function bookmark(page, label) {
  await page.locator('#bookmark-label').fill(label); await page.locator('#bookmark').click();
  await expect(page.locator('#bookmarks')).toContainText(label);
}
async function removeBook(page) {
  page.once('dialog', dialog => dialog.accept()); await page.locator('#delete').click();
  await expect(page.locator('#books button')).toHaveCount(0);
}

test('browser backup restores a reimported book, merges bookmarks and preserves mute restoration', async ({page}) => {
  const uploads = []; page.on('request', r => {if (!['GET','HEAD'].includes(r.method())) uploads.push(r.url());});
  await page.goto('./'); await add(page);
  await page.locator('#seek').fill('15'); await bookmark(page, 'First passage');
  await page.locator('#next').click(); await expect(page.locator('#play')).toBeEnabled();
  await page.locator('#seek').fill('25'); await bookmark(page, 'Second passage');
  await page.locator('#speed').selectOption('1.5'); await page.locator('#volume').fill('0.35'); await page.locator('#mute').click();
  const backup = await exportProgress(page);
  expect(backup.schema).toBe(2); expect(backup.files).toHaveLength(2); expect(backup.position).toBe(25);
  expect(backup.files[0].fingerprint).toMatch(/^[a-f0-9]{64}$/);
  await removeBook(page); await add(page);
  await page.locator('#seek').fill('9'); await bookmark(page, 'Keep this bookmark');
  await chooseBackup(page, backup); await expect(page.locator('#restore-preview')).toBeVisible();
  await expect(page.locator('#restore-match')).toContainText('2 tracks match');
  await expect(page.locator('#restore-bookmarks')).toHaveText('Add 2 bookmarks. Keep all 1 existing bookmarks.');
  expect(await page.locator('#audio').evaluate(a => a.currentTime)).toBe(9);
  await page.locator('#restore-cancel').click();
  expect(await page.locator('#audio').evaluate(a => a.currentTime)).toBe(9);
  await expect(page.locator('#bookmarks .bookmark-go')).toHaveCount(1);
  await chooseBackup(page, backup); await expect(page.locator('#restore-preview')).toBeVisible();
  await page.locator('#restore-confirm').click(); await expect(page.locator('#play')).toBeEnabled();
  await expect(page.locator('#track-name')).toContainText('Track 2 of 2');
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(25);
  await expect.poll(() => page.locator('#audio').evaluate(a => a.volume)).toBe(0);
  await expect(page.locator('#speed')).toHaveValue('1.5');
  await expect(page.locator('#bookmarks .bookmark-go')).toHaveCount(3);
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(25);
  await page.locator('#mute').click(); await expect.poll(() => page.locator('#audio').evaluate(a => a.volume)).toBe(.35);
  await chooseBackup(page, backup); await expect(page.locator('#restore-preview')).toBeVisible();
  await expect(page.locator('#restore-bookmarks')).toHaveText('Add 0 bookmarks. Keep all 3 existing bookmarks.');
  await page.locator('#restore-confirm').click(); await expect(page.locator('#play')).toBeEnabled();
  await expect(page.locator('#bookmarks .bookmark-go')).toHaveCount(3);
  expect(uploads).toEqual([]);
});

test('wrong audio, malformed backup and out-of-range bookmarks cannot change progress', async ({page}) => {
  await page.goto('./'); await add(page, [wav('Book.wav')]);
  await page.locator('#seek').fill('20'); const backup = await exportProgress(page);
  await removeBook(page);
  const other = wav('Book.wav'); other.buffer[100] = 1;
  await add(page, [other]); await page.locator('#seek').fill('9');
  await chooseBackup(page, backup); await expect(page.locator('#status')).toContainText('audio does not match');
  await expect(page.locator('#restore-preview')).not.toBeVisible();
  expect(await page.locator('#audio').evaluate(a => a.currentTime)).toBe(9);
  const matching = await exportProgress(page);
  for (const [data, error] of [
    ['{oops', 'not valid JSON'],
    [{...matching, position:-1}, 'Invalid playback position'],
    [{...matching, schema:99}, 'browser progress backup'],
    [{...matching, bookmarks:[{track:0, seconds:90, label:'Invalid'}]}, 'exceeds the duration'],
    [{...matching, files:[{size:123,fingerprint:'invalid'}]}, 'Invalid audio fingerprints'],
  ]) {
    await expect(page.locator('#restore')).toBeEnabled(); await chooseBackup(page, data);
    await expect(page.locator('#status')).toContainText(error);
    await expect(page.locator('#restore-preview')).not.toBeVisible();
    expect(await page.locator('#audio').evaluate(a => a.currentTime)).toBe(9);
  }
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(9);
});

test('legacy backups require review, render literal labels and support arbitrary valid speed', async ({page}) => {
  await page.setViewportSize({width:320,height:568});
  await page.goto('./'); await add(page, [wav('Book.wav')]);
  const data = {schema:1,browserPlayer:true,title:'<img src=x onerror=alert(1)>',names:['Book.wav'],track:0,position:12,speed:1.3,bookmarks:[{track:0,seconds:8,label:'<img src=x onerror=alert(1)>'}]};
  await chooseBackup(page, data); await expect(page.locator('#restore-preview')).toBeVisible();
  await expect(page.locator('#restore-match')).toContainText('only track names and order');
  await expect(page.locator('#restore-preview img')).toHaveCount(0);
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(320);
  await page.locator('#restore-confirm').click(); await expect(page.locator('#play')).toBeEnabled();
  await expect(page.locator('#speed')).toHaveValue('1.3');
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(12);
  await expect(page.locator('#bookmarks img')).toHaveCount(0);
  await expect(page.locator('#bookmarks')).toContainText(data.bookmarks[0].label);
});

test('bookmark labels can be edited, canceled, deleted and persisted during playback', async ({page}) => {
  await page.goto('./'); await add(page, [wav('Book.wav')]);
  await page.locator('#seek').fill('5'); await bookmark(page, 'Original label');
  await page.locator('#play').click();
  await page.getByRole('button',{name:'Edit bookmark Original label',exact:true}).click();
  await page.locator('#bookmark-edit-label').fill('Canceled'); await page.locator('#bookmark-edit-cancel').click();
  await expect(page.locator('#bookmarks')).toContainText('Original label');
  await page.getByRole('button',{name:'Edit bookmark Original label',exact:true}).click();
  await page.locator('#bookmark-edit-label').fill('Changed <b>label</b>'); await page.locator('#bookmark-edit-label').press('Enter');
  await expect(page.locator('#bookmark-editor')).not.toBeVisible();
  await expect(page.locator('#bookmarks')).toContainText('Changed <b>label</b>');
  expect(await page.locator('#audio').evaluate(a => a.paused)).toBe(false);
  await page.locator('#play').click(); await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await page.getByRole('button',{name:'Delete bookmark Changed <b>label</b>',exact:true}).click();
  await expect(page.locator('#bookmarks .bookmark-go')).toHaveCount(0);
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await expect(page.locator('#bookmarks .bookmark-go')).toHaveCount(0);
});

test('failed storage write rolls back a restore and keeps the current library', async ({page}) => {
  await page.goto('./'); await add(page, [wav('Book.wav')]);
  await page.locator('#seek').fill('30'); await bookmark(page, 'From backup'); const backup = await exportProgress(page);
  await removeBook(page); await add(page, [wav('Book.wav')]);
  await page.locator('#seek').fill('9'); await bookmark(page, 'Keep me');
  await chooseBackup(page, backup); await expect(page.locator('#restore-preview')).toBeVisible();
  await page.evaluate(() => {
    const put = IDBObjectStore.prototype.put;
    IDBObjectStore.prototype.put = function(value, ...args) {
      if (this.name === 'books' && value.position === 30) {
        IDBObjectStore.prototype.put = put;
        throw new DOMException('Test storage full', 'QuotaExceededError');
      }
      return put.call(this,value,...args);
    };
  });
  await page.locator('#restore-confirm').click(); await expect(page.locator('#restore-error')).toContainText('Test storage full');
  await page.locator('#restore-cancel').click();
  await expect(page.locator('#bookmarks .bookmark-go')).toHaveCount(1);
  await expect(page.locator('#bookmarks')).toContainText('Keep me');
  expect(await page.locator('#audio').evaluate(a => a.currentTime)).toBe(9);
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(9);
  await expect(page.locator('#bookmarks')).toContainText('Keep me');
});

test('switching books during restore preparation cannot overwrite the new selection', async ({page}) => {
  await page.goto('./'); await add(page, [wav('Book A.wav')]);
  await page.locator('#seek').fill('20'); const backup = await exportProgress(page);
  await add(page, [wav('Book B.wav')]); await page.locator('#seek').fill('7');
  await page.locator('#books button',{hasText:'Book A'}).click(); await expect(page.locator('#play')).toBeEnabled();
  await page.evaluate(() => {
    const verify = ProgressBackup.verify;
    ProgressBackup.verify = async (...args) => { await new Promise(resolve => setTimeout(resolve,300)); return verify(...args); };
  });
  await chooseBackup(page, backup); await page.locator('#books button',{hasText:'Book B'}).click();
  await expect(page.locator('#track-name')).toContainText('Book B.wav');
  await expect(page.locator('#status')).toContainText('selected book changed');
  await expect(page.locator('#restore-preview')).not.toBeVisible();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(7);
});

test('a decoder reporting zero on its first seek cannot erase restored progress', async ({page}) => {
  await page.goto('./'); await add(page, [wav('Book.wav')]);
  await page.locator('#seek').fill('20'); const backup = await exportProgress(page);
  await page.locator('#seek').fill('9'); await chooseBackup(page, backup);
  await expect(page.locator('#restore-preview')).toBeVisible();
  await page.evaluate(() => {
    const descriptor = Object.getOwnPropertyDescriptor(HTMLMediaElement.prototype, 'currentTime');
    let first = true;
    Object.defineProperty(audio, 'currentTime', {
      get() {return descriptor.get.call(this);},
      set(value) {if (first && value === 20) {first = false; value = 0;} descriptor.set.call(this,value);},
    });
  });
  await page.locator('#restore-confirm').click(); await expect(page.locator('#restore-preview')).not.toBeVisible();
  await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(20);
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(20);
});

test('slow checkpoint disables controls before a track change and seeks the new track', async ({page}) => {
  await page.goto('./'); await add(page);
  await page.evaluate(() => {
    const original = saveBook; let delay = true;
    saveBook = async book => {if (delay) {delay = false; await new Promise(resolve => setTimeout(resolve,500));} return original(book);};
  });
  await page.locator('#next').click();
  await expect(page.locator('#play')).toBeDisabled(); await expect(page.locator('#seek')).toBeDisabled();
  await page.locator('#seek').fill('25');
  await expect(page.locator('#track-name')).toContainText('Track 2 of 2');
  await bookmark(page, 'New track');
  await expect(page.locator('#bookmarks')).toContainText('New track · Track 2, 00:25');
  const backup = await exportProgress(page);
  expect(backup.position).toBe(25); expect(backup.track).toBe(1);
});

test('preview cancellation keeps playing and restoring a track end stays paused', async ({page}) => {
  await page.goto('./'); await add(page);
  const backup = {schema:1,browserPlayer:true,title:'End position',names:['Chapter 2.wav','Chapter 10.wav'],track:0,position:60,speed:1,bookmarks:[]};
  await page.locator('#seek').fill('3'); await page.locator('#play').click();
  await chooseBackup(page, backup); await expect(page.locator('#restore-preview')).toBeVisible();
  expect(await page.locator('#audio').evaluate(a => a.paused)).toBe(false);
  await page.locator('#restore-cancel').click();
  expect(await page.locator('#audio').evaluate(a => a.paused)).toBe(false);
  await chooseBackup(page, backup); await expect(page.locator('#restore-preview')).toBeVisible();
  await page.locator('#restore-confirm').click(); await expect(page.locator('#restore-preview')).not.toBeVisible();
  await expect(page.locator('#play')).toBeEnabled();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(60);
  await expect(page.locator('#track-name')).toContainText('Track 1 of 2');
  expect(await page.locator('#audio').evaluate(a => a.paused)).toBe(true);
});

test('natural playback completion still continues to the next track', async ({page}) => {
  await page.goto('./'); await add(page);
  await page.locator('#play').click();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBeGreaterThan(.1);
  await page.locator('#seek').fill('59.7');
  await expect(page.locator('#track-name')).toContainText('Track 2 of 2', {timeout:10000});
  await expect(page.locator('#play')).toHaveText('Pause');
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBeGreaterThan(.1);
});

const linkedAudioUrl = 'https://audio.example.test/recording.wav?signature=private-fixture-token';
async function serveLinkedAudio(page) {
  const requests = [];
  const file = wav('Linked.wav').buffer;
  await page.route(linkedAudioUrl, async route => {
    const headers = await route.request().allHeaders();
    requests.push(headers);
    const range = /^bytes=(\d+)-(\d*)$/.exec(headers.range ?? '');
    const start = range ? Number(range[1]) : 0;
    const end = range?.[2] ? Math.min(Number(range[2]), file.length - 1) : file.length - 1;
    if (start > end) {
      await route.fulfill({status: 416, headers: {'content-range': 'bytes */' + file.length}});
      return;
    }
    const responseHeaders = {'content-type': 'audio/wav', 'accept-ranges': 'bytes'};
    if (range) responseHeaders['content-range'] = `bytes ${start}-${end}/${file.length}`;
    await route.fulfill({status: range ? 206 : 200, headers: responseHeaders, body: file.subarray(start, end + 1)});
  });
  return requests;
}
async function openAudioLink(page, url) {
  await page.getByRole('button', {name: 'Open audio link', exact: true}).click();
  await page.getByLabel('Direct HTTPS audio URL').fill(url);
  await page.getByRole('button', {name: 'Open link', exact: true}).click();
}
test('a temporary HTTPS recording plays, seeks and returns to the saved offline book', async ({page}) => {
  const requests = await serveLinkedAudio(page);
  await page.goto('./'); await add(page, [wav('Offline.wav')]);
  await page.locator('#seek').fill('17');
  await bookmark(page, 'Offline marker');
  await page.locator('#speed').selectOption('1.5');
  await page.getByRole('button', {name: 'Open audio link', exact: true}).click();
  await page.getByLabel('Direct HTTPS audio URL').fill(linkedAudioUrl);
  expect(requests).toHaveLength(0);
  await page.getByRole('button', {name: 'Open link', exact: true}).click();
  await expect(page.locator('#title')).toHaveText('Linked audio');
  await expect(page.locator('#export')).toBeHidden();
  await expect(page.locator('#books button')).toHaveCount(1);
  await page.getByRole('button', {name: 'Play', exact: true}).click();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBeGreaterThan(.1);
  await page.locator('#play').click();
  await expect.poll(() => page.locator('#audio').evaluate(a => a.paused)).toBe(true);
  await page.locator('#seek').fill('25');
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(25);
  await page.locator('#mute').click(); await page.locator('#mute').click();
  await expect(page.getByLabel('Direct HTTPS audio URL', {exact: true})).toHaveValue('');
  expect(await page.locator('body').innerText()).not.toContain('private-fixture-token');
  expect(requests.length).toBeGreaterThan(0);
  expect(requests.every(headers => !headers.referer)).toBe(true);
  await page.getByRole('button', {name: 'Return to book'}).click();
  await expect(page.locator('#play')).toBeEnabled();
  await expect(page.locator('#speed')).toHaveValue('1.5');
  await expect(page.locator('#bookmarks')).toContainText('Offline marker');
  const backup = await exportProgress(page);
  expect(backup.position).toBe(17);
  expect(JSON.stringify(backup)).not.toContain('example.test');
  await openAudioLink(page, linkedAudioUrl);
  await expect(page.locator('#duration')).toHaveText('01:00');
  await page.reload();
  await expect(page.locator('#title')).toHaveText('Offline');
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime)).toBe(17);
  await expect(page.locator('#close-link')).toBeHidden();
  await expect(page.locator('#audio')).toHaveAttribute('src', /^blob:/);
  // A fresh tab has the same IndexedDB and its own request stream. The old
  // document can still send a final range request as it is discarded.
  const address = page.url(), context = page.context();
  await page.close();
  const fresh = await context.newPage();
  try {
    const freshRequests = await serveLinkedAudio(fresh);
    await fresh.goto(address);
    await expect(fresh.locator('#title')).toHaveText('Offline');
    await expect(fresh.locator('#play')).toBeEnabled();
    expect(freshRequests).toHaveLength(0);
  } finally { await fresh.close(); }
});
test('invalid and unavailable links are recoverable with an empty library', async ({page}) => {
  await page.goto('./');
  await page.getByRole('button', {name: 'Open audio link', exact: true}).click();
  for (const url of ['not a URL', 'http://audio.example.test/a', 'https://user:password@audio.example.test/a']) {
    await page.getByLabel('Direct HTTPS audio URL').fill(url);
    await page.getByRole('button', {name: 'Open link', exact: true}).click();
    await expect(page.locator('#link-error')).toHaveText('Enter a direct HTTPS audio link without a username or password.');
    await expect(page.locator('#audio')).not.toHaveAttribute('src', /.+/);
  }
  await page.getByRole('button', {name: 'Cancel', exact: true}).click();
  await page.route('https://audio.example.test/missing*', route => route.fulfill({status: 403, body: 'Forbidden'}));
  await openAudioLink(page, 'https://audio.example.test/missing?signature=secret');
  await expect(page.locator('#status')).toContainText('Could not load this audio link');
  await expect(page.locator('#play')).toBeDisabled();
  expect(await page.locator('body').innerText()).not.toContain('signature=secret');
  await serveLinkedAudio(page);
  await openAudioLink(page, linkedAudioUrl);
  await expect(page.locator('#duration')).toHaveText('01:00');
  await page.getByRole('button', {name: 'Close audio link'}).click();
  await expect(page.locator('#title')).toHaveText('Choose a book');
  await expect(page.locator('#books button')).toHaveCount(0);
  await expect(page.locator('#audio')).not.toHaveAttribute('src', /.+/);
});
test('linked controls follow a missing duration and a changing live seek window', async ({page}) => {
  await serveLinkedAudio(page);
  await page.goto('./'); await openAudioLink(page, linkedAudioUrl);
  await expect(page.locator('#duration')).toHaveText('01:00');
  const ranges = async (total, seekable) => page.evaluate(({total, seekable}) => {
    const a = document.getElementById('audio');
    // Simulate the same duration/range transitions a browser exposes for live media.
    Object.defineProperty(a, 'duration', {configurable: true, get: () => total === 'live' ? Infinity : NaN});
    Object.defineProperty(a, 'seekable', {configurable: true, get: () => ({
      length: seekable ? 1 : 0, start: () => 40, end: () => 65,
    })});
    a.dispatchEvent(new Event('durationchange'));
  }, {total, seekable});
  await ranges('unknown', false);
  await expect(page.locator('#duration')).toHaveText('Duration unknown');
  await expect(page.locator('#seek')).toBeDisabled();
  await ranges('live', false);
  await expect(page.locator('#duration')).toHaveText('Live');
  for (const id of ['seek', 'elapsed', 'rewind', 'forward']) await expect(page.locator('#' + id)).toBeDisabled();
  await ranges('live', true);
  await expect(page.locator('#seek')).toBeEnabled();
  await expect(page.locator('#seek')).toHaveAttribute('min', '40');
  await expect(page.locator('#seek')).toHaveAttribute('max', '65');
  await page.locator('#elapsed').click();
  await page.locator('#jump-input').fill('12');
  await page.locator('#jump-input').press('Enter');
  await expect(page.locator('#jump-error')).toContainText('00:40 to 01:05');
});
test('sleep timer, A–B replay and notes as Markdown', async ({page}) => {
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  await page.clock.install();
  await page.goto('./'); await add(page);
  await expect(page.locator('#loop-a')).toBeEnabled();
  await expect(page.locator('#loop-b')).toBeDisabled();

  // A–B: crossing B in playback goes back to A.
  await page.locator('#seek').fill('10');
  await page.locator('#loop-a').click();
  await page.locator('#seek').fill('12');
  await page.locator('#loop-b').click();
  await expect(page.locator('#loop-state')).toHaveText('Replaying 00:10–00:12');
  await page.locator('#seek').fill('11');
  await page.locator('#audio').evaluate(a => { a.muted = true; return a.play(); });
  await page.clock.runFor(4000);
  await expect.poll(() => page.locator('#audio').evaluate(a => a.currentTime), {timeout: 10000}).toBeLessThan(12);
  await page.waitForTimeout(2500);
  const t = await page.locator('#audio').evaluate(a => a.currentTime);
  expect(t).toBeGreaterThanOrEqual(10); expect(t).toBeLessThan(12.6);
  // Another track clears the passage.
  await page.locator('#next').click();
  await expect(page.locator('#loop-state')).toHaveText('');
  await expect(page.locator('#loop-clear')).toBeDisabled();

  // Sleep timer pauses after the chosen time.
  await page.locator('#audio').evaluate(a => a.play());
  await page.locator('#sleep').selectOption('15');
  await expect(page.locator('#sleep-state')).toContainText('Stops in');
  await page.clock.runFor(15 * 60 * 1000 + 1000);
  await expect.poll(() => page.locator('#audio').evaluate(a => a.paused)).toBe(true);
  await expect(page.locator('#sleep')).toHaveValue('off');
  await expect(page.locator('#status')).toHaveText('Sleep timer: playback paused.');

  // Notes as Markdown, by track.
  await page.locator('#bookmark-label').fill('A *key* idea');
  await page.locator('#bookmark').click();
  await expect(page.locator('#bookmarks')).toContainText('A *key* idea');
  const download = page.waitForEvent('download'); await page.locator('#export-notes').click();
  const artifact = await download;
  expect(artifact.suggestedFilename()).toBe('Chapter 2 notes.md');
  const stream = await artifact.createReadStream(); const chunks = []; for await (const part of stream) chunks.push(part);
  const text = Buffer.concat(chunks).toString();
  expect(text).toContain('# Chapter 2');
  expect(text).toContain('## Track 2 · Chapter 10\\.wav');
  expect(text).toMatch(/- \*\*00:\d\d\*\* A \\\*key\\\* idea/);
  expect(errors).toEqual([]);
});
test('sleep at the end of the track does not go on to the next one', async ({page}) => {
  await page.goto('./'); await add(page);
  await page.locator('#sleep').selectOption('track');
  await expect(page.locator('#sleep-state')).toHaveText('Stops at the end of this track');
  await page.locator('#seek').fill('59');
  await page.locator('#audio').evaluate(a => { a.muted = true; return a.play(); });
  await expect(page.locator('#status')).toHaveText('Sleep timer: stopped at the end of the track.', {timeout: 10000});
  await expect(page.locator('#track-name')).toHaveText('Track 1 of 2 · Chapter 2.wav');
  await expect.poll(() => page.locator('#audio').evaluate(a => a.paused)).toBe(true);
});
test('listening map shows what was played, never what was skipped', async ({page}) => {
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  await page.goto('./'); await add(page);
  const play = seconds => page.locator('#audio').evaluate((a, ms) => { a.muted = true; return a.play().then(() => new Promise(r => setTimeout(() => { a.pause(); r(); }, ms))); }, seconds * 1000);
  await play(2);
  await page.locator('#seek').fill('40');
  await play(2);
  await page.locator('#map summary').click();
  const spans = await page.evaluate(() => selected.coverage[0]);
  expect(spans).toHaveLength(2);
  expect(spans[0][0]).toBeLessThan(0.5); expect(spans[0][1]).toBeGreaterThan(1);
  expect(spans[1][0]).toBeGreaterThanOrEqual(39.9); expect(spans[1][1]).toBeLessThan(43);
  await expect(page.locator('#map-tracks li').first()).toContainText(/1\. Chapter 2\.wav · [5-9]% heard/);
  await expect(page.locator('#map-tracks .map-bar').first().locator('span')).toHaveCount(2);
  await expect(page.locator('#map-tracks li').nth(1)).toContainText('not played here yet');
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await page.locator('#map summary').click();
  await expect(page.locator('#map-tracks .map-bar').first().locator('span')).toHaveCount(2);
  page.once('dialog', d => d.accept());
  await page.locator('#map-clear').click();
  await expect(page.locator('#status')).toHaveText('Listening map cleared.');
  await expect(page.locator('#map-tracks .map-bar').first().locator('span')).toHaveCount(0);
  expect(errors).toEqual([]);
});
test('bookmark notes: edit, show, export as Markdown and keep in backups', async ({page}) => {
  await page.goto('./'); await add(page);
  await page.locator('#seek').fill('5');
  await page.locator('#bookmark-label').fill('Clue'); await page.locator('#bookmark').click();
  await page.getByRole('button', {name: 'Edit bookmark Clue'}).click();
  await page.locator('#bookmark-edit-note').fill('The butler\nwas <b>there</b>');
  await page.getByRole('button', {name: 'Save bookmark'}).click();
  await expect(page.locator('#bookmarks .bookmark-note')).toHaveText('The butler\nwas <b>there</b>');
  await page.reload(); await expect(page.locator('#play')).toBeEnabled();
  await expect(page.locator('#bookmarks .bookmark-note')).toContainText('The butler');
  const download = page.waitForEvent('download'); await page.locator('#export-notes').click();
  const stream = await (await download).createReadStream(); const chunks = []; for await (const part of stream) chunks.push(part);
  expect(Buffer.concat(chunks).toString()).toContain('- **00:05** Clue\n  > The butler\n  > was \\<b\\>there\\</b\\>');
  const merged = await page.evaluate(() => {
    const data = ProgressBackup.parse({schema: 1, browserPlayer: true, title: 't', names: ['a'], track: 0, position: 0, speed: 1,
      bookmarks: [{track: 0, seconds: 5, label: 'Clue', note: 'from backup'}, {track: 0, seconds: 9, label: 'New', note: 'kept'}]});
    return ProgressBackup.mergeBookmarks([{id: 'x', track: 0, seconds: 5, label: 'Clue', note: 'mine'}], data.bookmarks);
  });
  expect(merged.map(m => [m.label, m.note])).toEqual([['Clue', 'mine\n\nfrom backup'], ['New', 'kept']]);
  const tooLong = await page.evaluate(() => { try { ProgressBackup.parse({schema: 1, browserPlayer: true, title: 't', names: ['a'], track: 0, position: 0, speed: 1, bookmarks: [{track: 0, seconds: 1, label: '', note: 'x'.repeat(20001)}]}); return 'accepted'; } catch (e) { return e.message; } });
  expect(tooLong).toBe('Invalid bookmark in backup.');
});
