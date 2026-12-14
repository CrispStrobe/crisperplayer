'use strict';
// Sleep timer, A–B replay and Markdown notes for the browser player. Shares
// the page scope of player.js (audio, selected, tracks, $, message, …).
(() => {
  let sleepTimer = null, sleepUntil = 0, sleepTick = null, holdAtTrackEnd = false;
  let loopA = null, loopB = null;

  // player.js asks this before advancing to the next track.
  globalThis.crisperHoldAtTrackEnd = () => {
    if (!holdAtTrackEnd) return false;
    holdAtTrackEnd = false; showSleep(); message('Sleep timer: stopped at the end of the track.');
    return true;
  };

  function showSleep() {
    const state = $('sleep-state');
    if (holdAtTrackEnd) state.textContent = 'Stops at the end of this track';
    else if (sleepTimer) state.textContent = `Stops in ${duration((sleepUntil - Date.now()) / 1000)}`;
    else state.textContent = '';
  }
  function clearSleep() {
    clearTimeout(sleepTimer); clearInterval(sleepTick);
    sleepTimer = sleepTick = null; holdAtTrackEnd = false;
  }
  $('sleep').onchange = () => {
    clearSleep();
    const value = $('sleep').value;
    if (value === 'track') holdAtTrackEnd = true;
    else if (value !== 'off') {
      const ms = Number(value) * 60000;
      sleepUntil = Date.now() + ms;
      sleepTimer = setTimeout(() => {
        clearSleep(); $('sleep').value = 'off'; audio.pause(); showSleep();
        message('Sleep timer: playback paused.');
      }, ms);
      sleepTick = setInterval(showSleep, 1000);
    }
    showSleep();
  };
  audio.addEventListener('ended', () => {
    // Without the hold, playback goes on to the next track; keep the label right.
    if (!holdAtTrackEnd && $('sleep').value === 'track') { $('sleep').value = 'off'; showSleep(); }
  });

  // A–B replay within the current track: when playback crosses B it goes
  // back to A. A seek past B is the listener's choice and is not undone.
  let last = 0;
  function showLoop() {
    $('loop-a').setAttribute('aria-pressed', String(loopA !== null));
    $('loop-b').setAttribute('aria-pressed', String(loopB !== null));
    $('loop-clear').disabled = loopA === null && loopB === null;
    $('loop-b').disabled = loopA === null;
    $('loop-state').textContent = loopA === null ? '' : loopB === null
      ? `Replay from ${duration(loopA)} · mark B`
      : `Replaying ${duration(loopA)}–${duration(loopB)}`;
  }
  function clearLoop() { loopA = loopB = null; showLoop(); }
  $('loop-a').onclick = () => {
    if (!selected) return;
    loopA = audio.currentTime;
    if (loopB !== null && loopB <= loopA) loopB = null;
    showLoop();
  };
  $('loop-b').onclick = () => {
    if (loopA === null || audio.currentTime <= loopA + 0.5) {
      message('Mark B after A.'); return;
    }
    loopB = audio.currentTime; showLoop();
  };
  $('loop-clear').onclick = clearLoop;
  audio.addEventListener('timeupdate', () => {
    const now = audio.currentTime;
    if (loopA !== null && loopB !== null && !audio.paused &&
        last < loopB && now >= loopB && now - last < 3) {
      audio.currentTime = loopA;
      last = loopA;
      return;
    }
    last = now;
  });
  audio.addEventListener('seeked', () => { last = audio.currentTime; });
  // Another track or book: the passage no longer applies.
  audio.addEventListener('emptied', clearLoop);

  // Bookmarks as Markdown, by track, with times.
  const escape = text => text.replace(/([\\`*_{}[\]()#+\-.!|<>])/g, '\\$1');
  globalThis.crisperNotesMarkdown = book => {
    const lines = [`# ${escape(book.title)}`, ''];
    const marks = [...(book.bookmarks || [])].sort((a, b) => a.track - b.track || a.seconds - b.seconds);
    if (!marks.length) lines.push('No bookmarks yet.', '');
    let track = -1;
    for (const mark of marks) {
      if (mark.track !== track) {
        if (track !== -1) lines.push('');
        track = mark.track;
        lines.push(`## Track ${track + 1} · ${escape(book.names[track] || '')}`, '');
      }
      lines.push(`- **${duration(mark.seconds)}** ${escape(mark.label || 'Bookmark')}`);
      if (mark.note) for (const line of mark.note.split(/\r?\n/)) lines.push(line.trim() ? `  > ${escape(line)}` : '  >');
    }
    if (marks.length) lines.push('');
    return lines.join('\n');
  };
  $('export-notes').onclick = () => {
    if (!selected) return;
    const blob = new Blob([globalThis.crisperNotesMarkdown(selected)], {type: 'text/markdown'});
    const link = document.createElement('a');
    link.href = URL.createObjectURL(blob);
    link.download = `${selected.title.replace(/[\\/:*?"<>|]+/g, '_')} notes.md`;
    link.click();
    setTimeout(() => URL.revokeObjectURL(link.href), 1000);
  };
  showLoop();

  // Listening map: the ranges this browser actually played, per track,
  // kept with the book. A seek never counts as listening; gaps stay gaps.
  const join = spans => {
    const out = [];
    for (const [s, e] of [...spans].sort((a, b) => a[0] - b[0])) {
      if (out.length && s <= out[out.length - 1][1] + 0.25) out[out.length - 1][1] = Math.max(out[out.length - 1][1], e);
      else out.push([s, e]);
    }
    return out.slice(-2000);
  };
  globalThis.crisperJoinSpans = join;
  let heardFrom = null, heardBook = null, heardTrack = -1;
  function record() {
    const now = audio.currentTime;
    if (!selected || audio.paused || !Number.isFinite(now)) { heardFrom = null; return; }
    if (heardFrom !== null && heardBook === selected && heardTrack === selected.track) {
      const step = now - heardFrom;
      // Only continuous playback: a forward jump bigger than a few seconds
      // of play is a seek, and going back starts a new range.
      if (step > 0 && step < 3 * Math.max(1, audio.playbackRate)) {
        const map = selected.coverage ||= {};
        map[selected.track] = join([...(map[selected.track] || []), [heardFrom, now]]);
      }
    }
    heardFrom = now; heardBook = selected; heardTrack = selected.track;
  }
  audio.addEventListener('timeupdate', record);
  audio.addEventListener('seeking', () => { heardFrom = null; });
  audio.addEventListener('pause', () => { record(); heardFrom = null; renderMap(); });
  audio.addEventListener('emptied', () => { heardFrom = null; });
  audio.addEventListener('loadedmetadata', () => {
    if (!selected || !Number.isFinite(audio.duration) || audio.duration <= 0) return;
    (selected.durations ||= {})[selected.track] = audio.duration;
    renderMap();
  });

  function renderMap() {
    const list = $('map-tracks'); list.replaceChildren();
    if (!selected) { $('map-summary').textContent = ''; return; }
    let heard = 0, known = 0, total = 0;
    selected.names.forEach((name, index) => {
      const spans = selected.coverage?.[index] || [];
      const length = selected.durations?.[index];
      const sum = spans.reduce((n, [s, e]) => n + e - s, 0);
      const li = document.createElement('li');
      const label = document.createElement('span');
      const bar = document.createElement('div'); bar.className = 'map-bar';
      bar.setAttribute('role', 'img');
      if (length) {
        known++; total += length; heard += Math.min(sum, length);
        const share = Math.min(100, Math.round(sum / length * 100));
        label.textContent = `${index + 1}. ${name} · ${share}% heard`;
        bar.setAttribute('aria-label', `Track ${index + 1}: ${share}% heard`);
        for (const [s, e] of spans) {
          const part = document.createElement('span');
          part.style.left = `${s / length * 100}%`;
          part.style.width = `${Math.max(0.3, (e - s) / length * 100)}%`;
          bar.append(part);
        }
      } else {
        label.textContent = `${index + 1}. ${name} · ${sum ? `${duration(sum)} heard` : 'not played here yet'}`;
        bar.setAttribute('aria-label', `Track ${index + 1}: length not known yet`);
      }
      li.append(label, bar); list.append(li);
    });
    $('map-summary').textContent = known === selected.names.length && total
      ? `${Math.round(heard / total * 100)}% of the book heard in this browser`
      : 'Play a track once to see its share.';
    $('map-clear').disabled = !Object.values(selected.coverage || {}).some(s => s.length);
  }
  globalThis.crisperRenderMap = renderMap;
  $('map').addEventListener('toggle', renderMap);
  audio.addEventListener('loadstart', renderMap);
  setInterval(() => { if (!audio.paused && $('map').open) renderMap(); }, 5000);
  $('map-clear').onclick = safe(async () => {
    if (!selected || !confirm('Clear the listening map of this book? Your place and bookmarks stay.')) return;
    selected.coverage = {}; heardFrom = null;
    await saveBook(selected); renderMap(); message('Listening map cleared.');
  });
})();
