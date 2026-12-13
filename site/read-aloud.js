'use strict';
// Read aloud in the browser (CP-14, mirroring the apps' CP-10): local
// DRM-free EPUB or text files, read by an on-device voice through the Web
// Speech API. The text never leaves the browser and is not stored; only the
// place (chapter, paragraph, sentence) is remembered per file, by a hash of
// its bytes, in localStorage. Network ("remote") voices are not offered, so
// reading stays local.
(() => {
  const $ = id => document.getElementById(id);
  const say = text => { $('read-status').textContent = text; };
  const synth = 'speechSynthesis' in window ? window.speechSynthesis : null;
  const blocks = new Set(['p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'li', 'blockquote', 'dd', 'dt', 'pre', 'figcaption', 'td', 'th']);
  let doc = null, place = [0, 0, 0], key = null, reading = false, run = 0, voices = [];

  const clean = text => text.replace(/\s+/g, ' ').trim();
  const sentences = text => text.split(/(?<=[.!?…]["”’)\]]?)\s+(?=["“‘(\[]?[A-ZÀ-ÖØ-Þ0-9])/).map(s => s.trim()).filter(Boolean);

  // --- ZIP (stored and deflated entries) -------------------------------
  async function unzip(buffer) {
    const bytes = new Uint8Array(buffer), view = new DataView(buffer);
    let end = -1;
    for (let i = bytes.length - 22; i >= 0 && i >= bytes.length - 65557; i--) {
      if (view.getUint32(i, true) === 0x06054b50) { end = i; break; }
    }
    if (end < 0) throw new Error('This is not an EPUB file.');
    const entries = new Map();
    let at = view.getUint32(end + 16, true);
    const count = view.getUint16(end + 10, true);
    if (count > 20000) throw new Error('This EPUB has too many entries.');
    for (let i = 0; i < count; i++) {
      if (view.getUint32(at, true) !== 0x02014b50) throw new Error('This EPUB is damaged.');
      const nameLength = view.getUint16(at + 28, true);
      const name = new TextDecoder().decode(bytes.subarray(at + 46, at + 46 + nameLength));
      entries.set(name, {
        method: view.getUint16(at + 10, true),
        compressed: view.getUint32(at + 20, true),
        size: view.getUint32(at + 24, true),
        offset: view.getUint32(at + 42, true),
      });
      at += 46 + nameLength + view.getUint16(at + 30, true) + view.getUint16(at + 32, true);
    }
    const read = async name => {
      const e = entries.get(name);
      if (!e) throw new Error(`The EPUB is missing ${name}.`);
      if (e.size > 64 * 1024 * 1024) throw new Error('An EPUB entry is too large.');
      const start = e.offset + 30 + view.getUint16(e.offset + 26, true) + view.getUint16(e.offset + 28, true);
      const raw = bytes.subarray(start, start + e.compressed);
      if (e.method === 0) return new TextDecoder().decode(raw);
      if (e.method !== 8) throw new Error('This EPUB uses unsupported compression.');
      if (!('DecompressionStream' in window)) throw new Error('This browser cannot open EPUB files; try a text file or the app.');
      const stream = new Blob([raw]).stream().pipeThrough(new DecompressionStream('deflate-raw'));
      return new Response(stream).text();
    };
    return {names: entries, read};
  }

  // --- EPUB and plain text ----------------------------------------------
  const xml = text => new DOMParser().parseFromString(text, 'application/xml');
  function section(markup, number) {
    let page = new DOMParser().parseFromString(markup, 'application/xhtml+xml');
    if (page.querySelector('parsererror')) page = new DOMParser().parseFromString(markup, 'text/html');
    const paragraphs = []; let heading = null;
    const walk = element => {
      const name = element.localName.toLowerCase();
      if (['script', 'style', 'head'].includes(name)) return;
      if (blocks.has(name)) {
        const text = clean(element.textContent);
        if (!text) return;
        if (!heading && /^h[1-3]$/.test(name)) heading = text;
        paragraphs.push(sentences(text));
        return;
      }
      for (const child of element.children) walk(child);
    };
    walk(page.documentElement);
    return {title: heading || `Section ${number}`, paragraphs};
  }

  async function epub(buffer, fallback) {
    const zip = await unzip(buffer);
    if (zip.names.has('META-INF/encryption.xml') || zip.names.has('META-INF/rights.xml')) {
      throw new Error('This EPUB is protected (DRM) and cannot be read aloud.');
    }
    const root = xml(await zip.read('META-INF/container.xml')).querySelector('rootfile')?.getAttribute('full-path');
    if (!root) throw new Error('This is not an EPUB book.');
    const opf = xml(await zip.read(root));
    const base = root.includes('/') ? root.slice(0, root.lastIndexOf('/') + 1) : '';
    const meta = name => clean(opf.getElementsByTagNameNS('*', name)[0]?.textContent || '');
    const manifest = new Map([...opf.getElementsByTagNameNS('*', 'item')].map(i => [i.getAttribute('id'), i]));
    const normalize = path => path.split('/').reduce((out, part) => {
      if (part === '..') out.pop(); else if (part && part !== '.') out.push(part);
      return out;
    }, []).join('/');
    const sections = [];
    for (const ref of opf.getElementsByTagNameNS('*', 'itemref')) {
      if (ref.getAttribute('linear') === 'no') continue;
      const item = manifest.get(ref.getAttribute('idref'));
      const href = item?.getAttribute('href');
      if (!href || !(item.getAttribute('media-type') || '').includes('html')) continue;
      const path = normalize(base + decodeURI(href.split('#')[0]));
      if (!zip.names.has(path)) continue;
      const s = section(await zip.read(path), sections.length + 1);
      if (s.paragraphs.length) sections.push(s);
    }
    if (!sections.length) throw new Error('This EPUB has no readable text.');
    return {title: meta('title') || fallback, author: meta('creator'), sections};
  }

  function plain(text, title) {
    const paragraphs = text.replace(/\r\n/g, '\n').split(/\n\s*\n/).map(clean).filter(Boolean).map(sentences);
    if (!paragraphs.length) throw new Error('The text is empty.');
    return {title, author: '', sections: [{title, paragraphs}]};
  }

  // --- Place ------------------------------------------------------------
  function remember() {
    if (!key) return;
    try {
      localStorage.setItem(key, JSON.stringify({place, voice: $('read-voice').value, rate: $('read-rate').value}));
    } catch {
      say('This browser is not keeping data for this site, so your place will not be saved.');
    }
  }
  function recall() {
    try {
      const saved = JSON.parse(localStorage.getItem(key) || 'null');
      return saved && Array.isArray(saved.place) ? saved : null;
    } catch {
      return null;
    }
  }
  const valid = ([s, p, n]) => doc.sections[s]?.paragraphs[p]?.[n] !== undefined;
  function step([s, p, n], by) {
    n += by;
    while (true) {
      const list = doc.sections[s].paragraphs[p];
      if (n >= 0 && n < list.length) return [s, p, n];
      if (n >= list.length) {
        n -= list.length; p++;
        if (p >= doc.sections[s].paragraphs.length) { p = 0; s++; if (s >= doc.sections.length) return null; }
      } else {
        p--;
        if (p < 0) { s--; if (s < 0) return null; p = doc.sections[s].paragraphs.length - 1; }
        n += doc.sections[s].paragraphs[p].length;
      }
    }
  }

  // --- Voices and reading ---------------------------------------------
  function loadVoices() {
    voices = synth ? synth.getVoices().filter(v => v.localService) : [];
    const select = $('read-voice'), chosen = select.value;
    select.replaceChildren(new Option('Default voice', ''), ...voices.map(v => new Option(`${v.name} (${v.lang})`, v.voiceURI)));
    if (voices.some(v => v.voiceURI === chosen)) select.value = chosen;
    render();
  }

  function speak(text) {
    return new Promise(resolve => {
      const utterance = new SpeechSynthesisUtterance(text);
      const voice = voices.find(v => v.voiceURI === $('read-voice').value);
      if (voice) { utterance.voice = voice; utterance.lang = voice.lang; }
      utterance.rate = Number($('read-rate').value) || 1;
      utterance.onend = () => resolve(true);
      utterance.onerror = () => resolve(false);
      synth.speak(utterance);
    });
  }

  async function play() {
    if (!doc || reading || !voices.length) return;
    reading = true; const mine = ++run; render();
    while (reading && mine === run) {
      const [s, p, n] = place;
      const done = await speak(doc.sections[s].paragraphs[p][n]);
      if (!done || mine !== run) break;
      const next = step(place, 1);
      if (!next) { reading = false; break; }
      place = next; remember(); render();
    }
    if (mine === run) reading = false;
    render();
  }
  function stop() {
    run++; const was = reading; reading = false;
    if (was && synth) synth.cancel();
    render();
  }
  function go(next) {
    if (!doc || !next || !valid(next)) return;
    const resume = reading; stop();
    place = next; remember(); render();
    if (resume) play();
  }

  // --- View ---------------------------------------------------------------
  function render() {
    const has = !!doc;
    $('read-view').hidden = !has;
    if (!has) return;
    const [s, p, n] = place, sec = doc.sections[s];
    $('read-title').textContent = doc.author ? `${doc.title} · ${doc.author}` : doc.title;
    $('read-place').textContent = `${sec.title}, paragraph ${p + 1} of ${sec.paragraphs.length}`;
    const chapters = $('read-chapter');
    if (chapters.options.length !== doc.sections.length) {
      chapters.replaceChildren(...doc.sections.map((x, i) => new Option(x.title, String(i))));
    }
    chapters.value = String(s);
    const text = $('read-text');
    text.replaceChildren(...sec.paragraphs.map((list, i) => {
      const para = document.createElement('p');
      para.tabIndex = 0;
      para.addEventListener('click', () => go([s, i, 0]));
      para.addEventListener('keydown', e => { if (e.key === 'Enter') go([s, i, 0]); });
      list.forEach((sentence, j) => {
        const span = document.createElement('span');
        span.textContent = sentence + ' ';
        if (i === p && j === n) { span.className = 'current'; span.setAttribute('aria-current', 'true'); }
        para.append(span);
      });
      return para;
    }));
    text.querySelector('.current')?.scrollIntoView?.({block: 'nearest'});
    const mute = !voices.length;
    $('read-play').disabled = mute;
    $('read-play').textContent = reading ? 'Pause' : 'Read aloud';
    $('read-voice').disabled = mute;
    $('read-novoice').hidden = !mute;
  }

  async function open(file) {
    stop();
    if (file.size > 200 * 1024 * 1024) throw new Error('The file is too large.');
    const buffer = await file.arrayBuffer();
    const title = file.name.replace(/\.[^.]+$/, '');
    const lower = file.name.toLowerCase();
    if (lower.endsWith('.epub')) doc = await epub(buffer, title);
    else if (lower.endsWith('.txt') || lower.endsWith('.md')) doc = plain(new TextDecoder().decode(buffer), title);
    else throw new Error('Choose an EPUB or a plain-text file.');
    const digest = await crypto.subtle.digest('SHA-256', buffer);
    key = 'crisper-read:' + [...new Uint8Array(digest)].map(b => b.toString(16).padStart(2, '0')).join('');
    const saved = recall();
    place = saved && valid(saved.place) ? saved.place : [0, 0, 0];
    if (saved?.rate) $('read-rate').value = saved.rate;
    $('read-voice').value = '';
    if (saved?.voice) {
      if (voices.some(v => v.voiceURI === saved.voice)) $('read-voice').value = saved.voice;
      else say('The voice you chose before is not available here; the default voice is used.');
    }
    $('read-chapter').replaceChildren();
    render();
    $('read-title').focus();
  }

  const guard = fn => (...args) => Promise.resolve().then(() => fn(...args)).catch(e => say(e.message || String(e)));
  $('read-add').addEventListener('click', () => $('read-file').click());
  $('read-file').addEventListener('change', guard(async e => {
    const file = e.target.files[0]; e.target.value = '';
    if (file) { say(''); await open(file); }
  }));
  $('read-play').addEventListener('click', () => (reading ? stop() : play()));
  $('read-prev-sentence').addEventListener('click', () => go(step(place, -1)));
  $('read-next-sentence').addEventListener('click', () => go(step(place, 1)));
  $('read-prev-paragraph').addEventListener('click', () => go(place[1] > 0 ? [place[0], place[1] - 1, 0] : place[0] > 0 ? [place[0] - 1, 0, 0] : [0, 0, 0]));
  $('read-next-paragraph').addEventListener('click', () => {
    const [s, p] = place;
    go(p + 1 < doc.sections[s].paragraphs.length ? [s, p + 1, 0] : s + 1 < doc.sections.length ? [s + 1, 0, 0] : null);
  });
  $('read-chapter').addEventListener('change', e => go([Number(e.target.value), 0, 0]));
  for (const id of ['read-voice', 'read-rate']) {
    $(id).addEventListener('change', () => { const resume = reading; stop(); remember(); if (resume) play(); });
  }
  window.addEventListener('pagehide', stop);
  if (synth) {
    loadVoices();
    synth.addEventListener?.('voiceschanged', loadVoices);
  }
  render();
})();
