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
  const escape = text => text.replace(/([\\`*_{}[\]()#+\-.!|>])/g, '\\$1');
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
})();
