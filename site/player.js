'use strict';
const $ = id => document.getElementById(id);
const audio = $('audio');
const order = new Intl.Collator(undefined, {numeric: true, sensitivity: 'base'});
const message = text => { $('status').textContent = text; };
const duration = value => {
  const s = Math.max(0, Math.floor(Number.isFinite(value) ? value : 0));
  return s >= 3600 ? `${Math.floor(s / 3600)}:${String(Math.floor(s % 3600 / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}` : `${String(Math.floor(s / 60)).padStart(2, '0')}:${String(s % 60).padStart(2, '0')}`;
};
const request = req => new Promise((resolve, reject) => {
  req.onsuccess = () => resolve(req.result);
  req.onerror = () => reject(req.error);
});
const finished = tx => new Promise((resolve, reject) => {
  tx.oncomplete = resolve;
  tx.onerror = tx.onabort = () => reject(tx.error || new Error('Storage transaction interrupted.'));
});
const database = new Promise((resolve, reject) => {
  const req = indexedDB.open('crisperplayer-browser', 1);
  req.onupgradeneeded = () => {
    req.result.createObjectStore('books', {keyPath: 'id'});
    const tracks = req.result.createObjectStore('tracks', {keyPath: 'id'});
    tracks.createIndex('bookId', 'bookId');
  };
  req.onsuccess = () => {
    req.result.onversionchange = () => req.result.close();
    resolve(req.result);
  };
  req.onerror = () => reject(req.error);
  req.onblocked = () => message('Close other CrisperPlayer tabs to update browser storage.');
});
let books = [], selected = null, tracks = [], objectUrl = null;
let loading = false, pendingPosition = 0, playWhenReady = false, generation = 0;
let trackChange = 0, sourceGeneration = 0;
let trackWasPlaying = false;
// A temporary link has no library entry. Only the media element holds its URL.
let linkSession = null;
let lastCheckpoint = 0, beforeMute = 1;
let backupBusy = false, restoring = false, pendingRestore = null, editingBookmark = null;
const safe = fn => (...args) => Promise.resolve().then(() => fn(...args)).catch(e => message(e.message || String(e)));

async function saveBook(book) {
  const db = await database;
  const tx = db.transaction('books', 'readwrite');
  const done = finished(tx);
  tx.objectStore('books').put(book);
  await done;
}
async function checkpoint() {
  if (!selected || loading) return;
  const book = selected;
  book.position = Number.isFinite(audio.currentTime) ? audio.currentTime : 0;
  book.speed = audio.playbackRate;
  book.volume = audio.volume;
  if (audio.volume > 0) book.unmutedVolume = audio.volume;
  book.updatedAt = Date.now();
  await saveBook(book);
}
function controls() {
  const playable = !loading && (selected || (linkSession && !audio.error));
  for (const id of ['play', 'speed', 'volume', 'mute']) $(id).disabled = !playable;
  for (const id of ['bookmark', 'export', 'export-notes', 'loop-a', 'restore', 'delete']) $(id).disabled = !selected || loading;
  $('book-tools').hidden = !!linkSession;
  $('close-link').hidden = !linkSession;
  for (const id of ['export', 'restore']) $(id).disabled ||= backupBusy;
  $('previous').disabled = !selected || loading || selected.track === 0;
  $('next').disabled = !selected || loading || selected.track >= tracks.length - 1;
  $('play').textContent = audio.paused ? 'Play' : 'Pause';
}
function seekWindow() {
  if (loading) return null;
  if (selected && Number.isFinite(audio.duration) && audio.duration > 0) return {start: 0, end: audio.duration};
  if (!linkSession || audio.error) return null;
  const ranges = audio.seekable;
  for (let i = 0; i < ranges.length; i++) {
    const start = ranges.start(i), end = ranges.end(i);
    if (Number.isFinite(end) && end > start && (audio.currentTime < end || i === ranges.length - 1)) {
      return {start, end};
    }
  }
  return null;
}
function progress() {
  const range = seekWindow();
  const pos = Number.isFinite(audio.currentTime) ? audio.currentTime : 0;
  const knownDuration = Number.isFinite(audio.duration);
  const total = linkSession && !knownDuration
    ? (audio.duration === Infinity ? 'Live' : 'Duration unknown')
    : duration(audio.duration);
  $('seek').min = range?.start ?? 0;
  $('seek').max = range?.end ?? 0;
  $('seek').value = pos;
  for (const id of ['seek', 'rewind', 'forward', 'elapsed']) $(id).disabled = !range;
  $('seek').setAttribute('aria-valuetext', knownDuration ? `${duration(pos)} of ${total}` : `${duration(pos)}, ${total}`);
  $('elapsed').textContent = range ? `${duration(pos)} ✎` : duration(pos);
  $('elapsed').setAttribute('aria-label', `${range ? 'Jump to time. ' : ''}Current track position ${duration(pos)}`);
  $('duration').textContent = total;
}
function clampToRange(target, range) {
  return Math.max(range.start, Math.min(range.end, target));
}
async function seekTo(target) {
  const range = seekWindow();
  if (!range || !Number.isFinite(target)) return;
  audio.currentTime = clampToRange(target, range);
  await checkpoint();
  progress();
}
function renderBooks() {
  const query = $('search').value.trim().toLocaleLowerCase();
  const list = $('books'); list.replaceChildren();
  for (const book of [...books].sort((a,b) => b.updatedAt - a.updatedAt)) {
    if (!book.title.toLocaleLowerCase().includes(query)) continue;
    const li = document.createElement('li'), button = document.createElement('button');
    button.textContent = `${book.title} · ${book.names.length} ${book.names.length === 1 ? 'track' : 'tracks'}`;
    button.setAttribute('aria-current', String(selected?.id === book.id));
    button.onclick = safe(() => selectBook(book.id, true));
    li.append(button); list.append(li);
  }
  $('empty').hidden = list.children.length !== 0;
  $('empty').textContent = books.length ? 'No matching books.' : 'Your next listen starts here. Add an audiobook.';
}
function renderTracks() {
  $('tracks').replaceChildren();
  if (!selected) return;
  selected.names.forEach((name, index) => {
    const li = document.createElement('li'), button = document.createElement('button');
    button.textContent = `${index + 1}. ${name}`;
    button.setAttribute('aria-current', String(index === selected.track));
    button.onclick = safe(() => switchTrack(index, 0, !audio.paused));
    li.append(button); $('tracks').append(li);
  });
}
function renderBookmarks() {
  $('bookmarks').replaceChildren();
  for (const mark of selected?.bookmarks || []) {
    const li = document.createElement('li'), button = document.createElement('button');
    button.textContent = `${mark.label || 'Bookmark'} · Track ${mark.track + 1}, ${duration(mark.seconds)}`;
    if (mark.note) {
      const note = document.createElement('span'); note.className = 'bookmark-note'; note.textContent = mark.note;
      button.append(note);
    }
    button.onclick = safe(() => switchTrack(mark.track, mark.seconds, false));
    button.className = 'bookmark-go';
    const actions = document.createElement('div'); actions.className = 'bookmark-actions';
    const edit = document.createElement('button'), remove = document.createElement('button');
    edit.textContent = 'Edit'; edit.setAttribute('aria-label', `Edit bookmark ${mark.label || 'Bookmark'}`);
    edit.onclick = () => {
      editingBookmark = {bookId: selected.id, generation, id: mark.id};
      $('bookmark-edit-label').value = mark.label; $('bookmark-edit-note').value = mark.note || '';
      $('bookmark-edit-error').textContent = '';
      $('bookmark-editor').showModal(); $('bookmark-edit-label').focus();
    };
    remove.textContent = 'Delete'; remove.className = 'danger';
    remove.setAttribute('aria-label', `Delete bookmark ${mark.label || 'Bookmark'}`);
    remove.onclick = safe(() => changeBookmarks(list => list.filter(value => value.id !== mark.id)));
    actions.append(edit, remove); li.append(button, actions); $('bookmarks').append(li);
  }
}
async function changeBookmarks(update) {
  if (!selected || loading) return;
  const book = selected, before = book.bookmarks;
  const next = update(before); book.bookmarks = next;
  try { await saveBook(book); }
  catch (error) { if (book.bookmarks === next) book.bookmarks = before; renderBookmarks(); throw error; }
  if (selected === book) renderBookmarks();
}
$('bookmark-edit-cancel').onclick = () => $('bookmark-editor').close();
$('bookmark-editor').onclose = () => { editingBookmark = null; };
$('bookmark-edit-form').addEventListener('submit', event => event.preventDefault());
$('bookmark-edit-form').onsubmit = safe(async () => {
  const target = editingBookmark;
  if (!target || selected?.id !== target.bookId || generation !== target.generation) throw new Error('The selected book changed. Open the bookmark again.');
  const label = $('bookmark-edit-label').value.trim(), note = $('bookmark-edit-note').value.trim();
  try {
    await changeBookmarks(list => list.map(mark => {
      if (mark.id !== target.id) return mark;
      const {note: _, ...rest} = mark;
      return note ? {...rest, label, note} : {...rest, label};
    }));
    $('bookmark-editor').close(); message('Bookmark updated.');
  } catch (error) { $('bookmark-edit-error').textContent = error.message; throw error; }
});
function selectSpeed(value) {
  if (![...$('speed').options].some(option => Number(option.value) === value)) $('speed').add(new Option(`${value}×`, String(value)));
  $('speed').value = String(value);
}
async function switchTrack(index, position = 0, autoplay = false) {
  if (!selected || index < 0 || index >= tracks.length) return;
  const book = selected, selection = generation, change = ++trackChange;
  const saved = checkpoint();
  loading = true; trackWasPlaying = false; controls(); progress();
  try { await saved; } catch (error) {
    if (change === trackChange && selection === generation) { loading = false; controls(); progress(); }
    throw error;
  }
  if (change !== trackChange || selection !== generation || selected !== book) return;
  audio.pause();
  selected.track = index; selected.position = position;
  pendingPosition = position; playWhenReady = autoplay;
  if (objectUrl) URL.revokeObjectURL(objectUrl);
  objectUrl = URL.createObjectURL(tracks[index].blob);
  sourceGeneration = selection;
  audio.src = objectUrl;
  audio.defaultPlaybackRate = selected.speed || 1;
  audio.playbackRate = selected.speed || 1;
  audio.volume = selected.volume ?? 1;
  beforeMute = selected.unmutedVolume ?? (audio.volume > 0 ? audio.volume : 1);
  selectSpeed(audio.playbackRate);
  $('volume').value = audio.volume;
  $('mute').textContent = audio.volume === 0 ? 'Unmute' : 'Mute';
  $('title').textContent = selected.title;
  $('track-name').textContent = `Track ${index + 1} of ${tracks.length} · ${selected.names[index]}`;
  audio.load(); renderTracks(); controls(); progress();
}
async function selectBook(id, scroll = false) {
  if (restoring) throw new Error('Wait for the restore to finish.');
  const book = books.find(b => b.id === id);
  if (!book) throw new Error('This book is no longer in the browser library.');
  const saved = checkpoint(), token = ++generation;
  loading = true; trackWasPlaying = false; controls(); progress(); audio.pause();
  try { await saved; } catch (error) {
    if (token === generation) { loading = false; controls(); progress(); }
    throw error;
  }
  if (token !== generation) return;
  const db = await database;
  const loaded = await request(db.transaction('tracks').objectStore('tracks').index('bookId').getAll(id));
  if (token !== generation) return;
  if (linkSession) message('');
  linkSession = null;
  selected = book; tracks = loaded.sort((a,b) => a.index - b.index);
  // Do not checkpoint the previous audio position into the newly selected book.
  await switchTrack(book.track || 0, book.position || 0, false);
  renderBooks(); renderBookmarks();
  if (scroll) $('player').scrollIntoView({block: 'start'});
}
async function importBook(files) {
  files = [...files].filter(f => f.size > 0 && (f.type.startsWith('audio/') || /\.(m4b|m4a|mp3|flac|ogg|wav|aac|opus|aiff?|wma)$/i.test(f.name)))
    .sort((a,b) => order.compare(a.name, b.name));
  if (!files.length) throw new Error('Select an audio file, or the tracks of one book.');
  message('Saving audio in this browser…');
  const db = await database;
  const book = {id: crypto.randomUUID(), title: files[0].name.replace(/\.[^.]+$/, ''), names: files.map(f => f.name), track: 0, position: 0, speed: 1, bookmarks: [], updatedAt: Date.now()};
  const tx = db.transaction(['books', 'tracks'], 'readwrite'), done = finished(tx);
  tx.objectStore('books').put(book);
  files.forEach((file, index) => tx.objectStore('tracks').put({id: `${book.id}:${index}`, bookId: book.id, index, blob: file}));
  try { await done; } catch (e) { throw new Error(`Could not save this book. Try a regular browser window and check available storage. ${e.message}`); }
  books.push(book); await selectBook(book.id, true);
  message('Book saved in this browser. Press Play to listen.');
  navigator.storage?.persist?.().catch(() => {});
}
$('open-link').onclick = () => {
  $('link-error').textContent = '';
  $('link-dialog').showModal();
  $('link-url').focus();
};
$('link-cancel').onclick = () => $('link-dialog').close();
$('link-dialog').onclose = () => { $('link-url').value = ''; };
$('link-form').onsubmit = event => {
  event.preventDefault();
  const input = $('link-url').value.trim();
  let url;
  try { url = new URL(input); } catch (_) { /* Display a generic error below. */ }
  if (!/^https:\/\//i.test(input) || url?.protocol !== 'https:' || url.username || url.password) {
    $('link-error').textContent = 'Enter a direct HTTPS audio link without a username or password.';
    $('link-url').focus();
    return;
  }
  $('link-url').value = '';
  $('link-dialog').close();
  safe(openAudioLink)(url.href);
};
async function openAudioLink(url) {
  if (restoring) throw new Error('Wait for the restore to finish.');
  const returnBookId = selected?.id ?? linkSession?.returnBookId;
  const saved = checkpoint(), token = ++generation;
  loading = true; trackWasPlaying = false;
  audio.pause(); controls(); progress();
  try { await saved; } catch (error) {
    if (token === generation) { loading = false; controls(); progress(); }
    throw error;
  }
  if (token !== generation) return;
  if (objectUrl) { URL.revokeObjectURL(objectUrl); objectUrl = null; }
  selected = null; tracks = []; playWhenReady = false;
  linkSession = {returnBookId};
  sourceGeneration = token;
  audio.src = url;
  audio.defaultPlaybackRate = audio.playbackRate = 1;
  selectSpeed(1);
  audio.load();
  loading = false;
  $('title').textContent = 'Linked audio';
  $('track-name').textContent = 'Temporary session';
  $('close-link').textContent = returnBookId ? 'Return to book' : 'Close audio link';
  renderBooks(); renderBookmarks(); renderTracks(); controls(); progress();
  message('Audio link opened. Press Play to listen.');
  $('play').focus();
}
$('close-link').onclick = safe(async () => {
  if (!linkSession) return;
  if (linkSession.returnBookId) {
    await selectBook(linkSession.returnBookId);
    $('title').focus();
    return;
  }
  ++generation; linkSession = null; loading = false;
  audio.pause(); audio.removeAttribute('src'); audio.load();
  $('title').textContent = 'Choose a book';
  $('track-name').textContent = 'Progress and bookmarks are saved locally.';
  controls(); progress(); message('Audio link closed.'); $('open-link').focus();
});
async function playCurrent() {
  const session = linkSession;
  try { await audio.play(); }
  catch (error) {
    if (!session) throw error;
    if (linkSession === session && error.name !== 'AbortError' && !audio.error) {
      message('Playback could not start. Press Play to retry or open another audio link.');
    }
  }
}
$('add-book').onclick = () => $('files').click();
$('files').onchange = safe(async event => {
  try { await importBook(event.target.files); } finally { event.target.value = ''; }
});
$('search').oninput = renderBooks;
$('play').onclick = safe(async () => { if (audio.paused) await playCurrent(); else audio.pause(); });
$('previous').onclick = safe(() => switchTrack(selected.track - 1, 0, !audio.paused));
$('next').onclick = safe(() => switchTrack(selected.track + 1, 0, !audio.paused));
$('rewind').onclick = safe(() => seekTo(audio.currentTime - 30));
$('forward').onclick = safe(() => seekTo(audio.currentTime + 30));
$('seek').oninput = safe(event => seekTo(Number(event.target.value)));
$('speed').onchange = safe(async event => { audio.playbackRate = Number(event.target.value); await checkpoint(); });
$('volume').oninput = safe(async event => { audio.volume = Number(event.target.value); await checkpoint(); });
function parseTime(text) {
  if (!/^\d+(?::\d{1,2}){0,2}(?:\.\d{1,3})?$/.test(text.trim())) throw new Error('Use seconds, MM:SS or HH:MM:SS.');
  let value = 0;
  for (const [index, part] of text.trim().split(':').entries()) {
    if (index > 0 && Number(part) >= 60) throw new Error('Minutes and seconds must be below 60.');
    value = value * 60 + Number(part);
  }
  const range = seekWindow();
  if (!range) throw new Error('Seeking is unavailable.');
  if (!Number.isFinite(value) || value < range.start || value > range.end) {
    throw new Error(`Enter a time from ${duration(range.start)} to ${duration(range.end)}.`);
  }
  return value;
}
$('elapsed').onclick = () => {
  $('jump-input').value = duration(audio.currentTime); $('jump-error').textContent = '';
  const range = seekWindow();
  if (!range) return;
  $('jump-limit').textContent = `Seek from ${duration(range.start)} to ${duration(range.end)}`;
  $('jump').showModal(); $('jump-input').focus(); $('jump-input').select();
};
$('jump-cancel').onclick = () => $('jump').close();
$('jump-form').addEventListener('submit', event => event.preventDefault());
$('jump-form').onsubmit = safe(async () => {
  try { await seekTo(parseTime($('jump-input').value)); $('jump').close(); }
  catch (error) { $('jump-error').textContent = error.message; }
});
for (const [id, change] of [['jump-back', -30], ['jump-forward', 30]]) {
  $(id).onclick = () => {
    let current; try { current = parseTime($('jump-input').value); } catch (_) { current = audio.currentTime; }
    const range = seekWindow();
    if (!range) return;
    $('jump-input').value = duration(clampToRange(current + change, range)); $('jump-error').textContent = '';
  };
}
$('mute').onclick = safe(async () => {
  if (audio.volume > 0) { beforeMute = audio.volume; if (selected) selected.unmutedVolume = beforeMute; audio.volume = 0; } else audio.volume = beforeMute;
  $('volume').value = audio.volume; $('mute').textContent = audio.volume === 0 ? 'Unmute' : 'Mute'; await checkpoint();
});
audio.onvolumechange = () => { $('volume').value = audio.volume; $('mute').textContent = audio.volume === 0 ? 'Unmute' : 'Mute'; };
$('bookmark-form').onsubmit = safe(async event => {
  if (!selected || loading) return;
  selected.bookmarks.push({id: crypto.randomUUID(), track: selected.track, seconds: audio.currentTime, label: $('bookmark-label').value.trim()});
  $('bookmark-label').value = ''; await checkpoint(); renderBookmarks(); message('Bookmark saved.');
});
// preventDefault must run synchronously, before the safe async handler yields.
$('bookmark-form').addEventListener('submit', event => event.preventDefault());
$('export').onclick = safe(async () => {
  if (!selected || loading || backupBusy) return;
  const book = selected, token = generation, files = tracks.slice();
  backupBusy = true; controls();
  try {
    const fingerprints = await ProgressBackup.fingerprints(files, (index, total) => { if (selected !== book || generation !== token) throw new Error('The selected book changed. Export again.'); message(`Preparing backup: track ${index} of ${total}…`); });
    if (selected !== book || generation !== token) throw new Error('The selected book changed. Export again.');
    await checkpoint();
    if (selected !== book || generation !== token) throw new Error('The selected book changed. Export again.');
    const {id, title, names, track, position, speed, bookmarks} = book;
    const data = {schema: 2, browserPlayer: true, id, title, names, track, position, speed, volume: book.volume ?? 1, unmutedVolume: book.unmutedVolume ?? 1, bookmarks, fingerprintAlgorithm: 'sha256-first-last-128k-v1', files: fingerprints};
    ProgressBackup.parse(data);
    const blob = new Blob([JSON.stringify(data, null, 2)], {type: 'application/json'});
    if (blob.size > ProgressBackup.maxBytes) throw new Error('This book’s progress exceeds the 5 MB backup limit.');
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a'); link.href = url; link.download = `${title.replace(/[^\p{L}\p{N} ._-]/gu, '_')}-progress.json`; link.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000); message('Progress backup exported. Keep the original audio files too.');
  } finally { backupBusy = false; controls(); }
});
$('restore').onclick = () => $('restore-file').click();
$('restore-file').onchange = safe(async event => {
  const file = event.target.files[0]; event.target.value = '';
  if (!file || !selected || loading || backupBusy) return;
  const book = selected, token = generation, files = tracks.slice();
  backupBusy = true; controls();
  try {
    if (file.size > ProgressBackup.maxBytes) throw new Error('Progress backups must be at most 5 MB and contain no audio.');
    let json; try { json = JSON.parse(await file.text()); } catch (_) { throw new Error('This file is not valid JSON. Choose an exported browser progress backup.'); }
    const data = ProgressBackup.parse(json);
    await ProgressBackup.verify(data, book.names, files, (index, total) => { if (selected !== book || generation !== token) throw new Error('The selected book changed. Select the backup again.'); message(`Checking audio: track ${index} of ${total}…`); });
    if (selected !== book || generation !== token) throw new Error('The selected book changed. Select the backup again.');
    const merged = ProgressBackup.mergeBookmarks(book.bookmarks, data.bookmarks);
    pendingRestore = {book, generation: token, data};
    $('restore-summary').textContent = `Backup “${data.title}” → current book “${book.title}”`;
    $('restore-match').textContent = data.schema === 2 ? `${files.length} tracks match by name, size and sampled audio fingerprint.` : 'Older backup: only track names and order can be checked. Verify that you selected the original audio before restoring.';
    $('restore-position').textContent = `Restore track ${data.track + 1} at ${duration(data.position)} · ${data.speed}× speed${data.volume === undefined ? '' : ` · ${Math.round(data.volume * 100)}% volume`}`;
    $('restore-bookmarks').textContent = `Add ${merged.length - book.bookmarks.length} bookmarks. Keep all ${book.bookmarks.length} existing bookmarks.`;
    $('restore-error').textContent = ''; $('restore-preview').showModal(); message('Backup checked. Review the restore preview.');
  } finally { backupBusy = false; controls(); }
});
$('restore-cancel').onclick = () => $('restore-preview').close();
$('restore-preview').onclose = () => { pendingRestore = null; };
$('restore-preview').addEventListener('cancel', event => { if (restoring) event.preventDefault(); });
$('restore-confirm').onclick = safe(async () => {
  const target = pendingRestore;
  if (!target || restoring) return;
  if (selected !== target.book || generation !== target.generation) throw new Error('The selected book changed. Select the backup again.');
  const book = selected, data = target.data;
  await checkpoint();
  if (selected !== book || generation !== target.generation) throw new Error('The selected book changed. Select the backup again.');
  const before = {track: book.track, position: book.position, speed: book.speed, volume: book.volume, unmutedVolume: book.unmutedVolume, bookmarks: book.bookmarks};
  const wasPlaying = !audio.paused;
  restoring = true; loading = true; trackWasPlaying = false; audio.pause(); controls();
  $('restore-confirm').disabled = $('restore-cancel').disabled = true;
  try {
    Object.assign(book, {track: data.track, position: data.position, speed: data.speed, volume: data.volume ?? book.volume, unmutedVolume: data.unmutedVolume ?? book.unmutedVolume, bookmarks: ProgressBackup.mergeBookmarks(book.bookmarks, data.bookmarks), updatedAt: Date.now()});
    try { await saveBook(book); }
    catch (error) { Object.assign(book, before); loading = false; if (wasPlaying) await audio.play(); throw error; }
    await switchTrack(data.track, data.position, false);
    renderBooks(); renderBookmarks(); $('restore-preview').close(); message('Progress restored. Existing bookmarks were kept.');
  } catch (error) { $('restore-error').textContent = error.message; throw error; } finally {
    restoring = false; $('restore-confirm').disabled = $('restore-cancel').disabled = false; controls();
  }
});
$('delete').onclick = safe(async () => {
  if (!selected || !confirm(`Remove “${selected.title}” from this browser? Original files are unchanged.`)) return;
  const id = selected.id;
  loading = true; audio.pause(); selected = null; tracks = []; generation++;
  if (objectUrl) { URL.revokeObjectURL(objectUrl); objectUrl = null; }
  audio.removeAttribute('src'); audio.load();
  const db = await database, tx = db.transaction(['books', 'tracks'], 'readwrite'), done = finished(tx);
  tx.objectStore('books').delete(id);
  const cursor = tx.objectStore('tracks').index('bookId').openKeyCursor(IDBKeyRange.only(id));
  cursor.onsuccess = () => { if (cursor.result) { tx.objectStore('tracks').delete(cursor.result.primaryKey); cursor.result.continue(); } };
  await done; books = books.filter(b => b.id !== id); loading = false;
  $('title').textContent = 'Choose a book'; $('track-name').textContent = 'Progress and bookmarks are saved locally.';
  renderBooks(); renderTracks(); renderBookmarks(); controls(); progress(); message('Book removed from this browser.');
});
async function seekLoadedTrack(target, source) {
  // Keep checkpoints disabled until the decoder confirms the initial seek.
  // Retry once if the decoder settles at a different position.
  for (let attempt = 0; attempt < 2; attempt++) {
    await new Promise((resolve, reject) => {
      const cleanup = () => { clearTimeout(timer); audio.removeEventListener('seeked', done); audio.removeEventListener('emptied', done); };
      const done = () => { cleanup(); resolve(); };
      const timer = setTimeout(() => { cleanup(); reject(new Error('The browser could not restore the track position. Try Jump to time.')); }, 10000);
      audio.addEventListener('seeked', done); audio.addEventListener('emptied', done);
      try {
        audio.currentTime = target;
        if (!audio.seeking && Math.abs(audio.currentTime - target) < .25) done();
      } catch (error) { cleanup(); reject(error); }
    });
    if (objectUrl !== source) return false;
    if (Math.abs(audio.currentTime - target) < .25) return true;
  }
  throw new Error('The browser could not restore the track position. Try Jump to time.');
}
audio.onloadedmetadata = safe(async () => {
  if (linkSession && sourceGeneration === generation) { controls(); progress(); return; }
  if (!selected || sourceGeneration !== generation) return;
  const source = objectUrl, token = sourceGeneration;
  try {
    const target = Math.max(0, Math.min(pendingPosition, Number.isFinite(audio.duration) ? audio.duration : pendingPosition));
    if (target > 0 && !await seekLoadedTrack(target, source)) return;
    if (objectUrl !== source || token !== generation) return;
    loading = false; controls(); progress(); await checkpoint();
    if (objectUrl === source && token === generation && playWhenReady) { playWhenReady = false; await audio.play(); }
  } catch (error) {
    if (objectUrl === source && token === generation) { loading = false; controls(); throw error; }
  }
});
audio.onprogress = audio.ondurationchange = () => { if (linkSession) progress(); };
audio.ontimeupdate = () => { progress(); if (Date.now() - lastCheckpoint > 5000) { lastCheckpoint = Date.now(); safe(checkpoint)(); } };
audio.onplay = () => { trackWasPlaying = true; controls(); };
audio.onpause = () => { if (!audio.ended) trackWasPlaying = false; controls(); safe(checkpoint)(); };
audio.onseeked = () => { progress(); safe(checkpoint)(); };
audio.onended = safe(async () => {
  const book = selected, token = generation;
  const advance = book && trackWasPlaying && !loading && !restoring &&
    !globalThis.crisperHoldAtTrackEnd?.();
  trackWasPlaying = false;
  await checkpoint();
  if (advance && book === selected && token === generation && book.track + 1 < tracks.length) await switchTrack(book.track + 1, 0, true);
  else controls();
});
audio.onerror = () => {
  if (!audio.error || !audio.getAttribute('src') || sourceGeneration !== generation) return;
  loading = false; controls(); progress();
  message(linkSession ? 'Could not load this audio link. Open another direct HTTPS audio link or close this session.' :
    'This browser could not decode this track. Try a supported MP3/M4A/WAV file or use the native app.');
};
document.addEventListener('visibilitychange', () => { if (document.hidden) safe(checkpoint)(); });
window.addEventListener('pagehide', () => { safe(checkpoint)(); });
$('about-open').onclick = () => $('about').showModal();
$('about-close').onclick = () => $('about').close();
if ('mediaSession' in navigator) {
  const actions = {
    play: playCurrent, pause: () => audio.pause(),
    seekbackward: () => seekTo(audio.currentTime - 30), seekforward: () => seekTo(audio.currentTime + 30),
    previoustrack: () => selected && switchTrack(selected.track - 1, 0, true),
    nexttrack: () => selected && switchTrack(selected.track + 1, 0, true),
  };
  for (const [action, handler] of Object.entries(actions)) {
    try { navigator.mediaSession.setActionHandler(action, safe(() => { if ((selected || linkSession) && !loading && !restoring) return handler(); })); } catch (_) { /* Browser-specific support. */ }
  }
}
$('files').disabled = true; $('add-book').disabled = true;
safe(async () => {
  const db = await database;
  books = await request(db.transaction('books').objectStore('books').getAll());
  $('files').disabled = false; $('add-book').disabled = false; renderBooks();
  if (books.length && generation === 0) await selectBook([...books].sort((a,b) => b.updatedAt - a.updatedAt)[0].id);
})();
