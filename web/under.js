// What lies under your pointer after a right click: a picture, a link, words you marked, or a spot on a map.
// Runs in the page, changes nothing in it, and sends back plain text.
(() => {
  const X = 0, Y = 0;
  const clean = (s, n) => (s || '').replace(/\s+/g, ' ').trim().slice(0, n);
  const all = [], into = root => {
    for (const el of root.elementsFromPoint(X, Y)) {
      if (all.includes(el)) continue;
      all.push(el);
      if (el.shadowRoot && all.length < 60) into(el.shadowRoot);
    }
  };
  into(document);
  const box = el => { const r = el.getBoundingClientRect(); return [Math.round(r.left), Math.round(r.top), Math.round(r.width), Math.round(r.height)]; };
  const link = all.map(el => el.closest('a[href]')).find(a => a);
  const behind = el => (getComputedStyle(el).backgroundImage.match(/url\("(https:[^"]+)"\)/) || [])[1];
  // Often something lies on top of the picture, so everything at this spot counts, and what stands in the same small box.
  let pic = all.find(el => /^(IMG|VIDEO|CANVAS|svg)$/.test(el.tagName) && box(el)[2] >= 40 && box(el)[3] >= 40);
  if (!pic) pic = all.find(el => el !== document.body && el !== document.documentElement && behind(el) && box(el)[2] < innerWidth * 0.98 && box(el)[2] >= 40);
  if (!pic && link) pic = [...link.querySelectorAll('img')].find(el => { const b = box(el); return b[2] >= 40 && b[3] >= 40 && X >= b[0] && Y >= b[1] && X <= b[0] + b[2] && Y <= b[1] + b[3]; });
  let picture = null;
  if (pic) {
    const near = pic.closest('figure,article,li,[class*="card" i],[class*="item" i],[class*="result" i]');
    let best = pic.currentSrc || pic.src || behind(pic) || '';
    const wide = s => parseFloat(s.trim().split(/\s+/)[1]) || 0; // the biggest one there is of it
    if (pic.srcset) best = pic.srcset.split(/,\s+/).filter(s => wide(s) <= 2400).sort((a, b) => wide(b) - wide(a))[0]?.trim().split(/\s+/)[0] || best;
    try { best = new URL(best, location.href).href; } catch { best = ''; }
    const name = [pic.alt, pic.getAttribute('aria-label'), pic.closest('figure')?.querySelector('figcaption')?.innerText, pic.title, link?.title, link?.getAttribute('aria-label'), near?.querySelector('h1,h2,h3,h4')?.innerText, near && near.innerText.length < 200 ? near.innerText : ''].map(s => clean(s, 140)).find(s => s.length > 2);
    picture = { at: box(pic), words: name || '', from: /^https:/.test(best) && best.length < 1500 ? best : '' };
  }
  // A map says in its address where its middle is, and how near it is.
  let place = null;
  const m = /openstreetmap\.org$/.test(location.hostname) && location.hash.match(/map=([\d.]+)\/(-?[\d.]+)\/(-?[\d.]+)/), map = document.querySelector('#map');
  if (m && map && all.some(el => map.contains(el))) {
    const b = box(map), one = 256 * 2 ** +m[1], rad = Math.PI / 180, lat = +m[2];
    const y = Math.asinh(Math.tan(lat * rad)) / Math.PI / 2 - (Y - b[1] - b[3] / 2) / one;
    if (+m[1] >= 15) place = [Math.atan(Math.sinh(y * 2 * Math.PI)) / rad, +m[3] + (X - b[0] - b[2] / 2) / one * 360];
  }
  const geo = document.querySelector('.geo')?.textContent.split(/[;,]/).map(Number);
  window.sendIpcMessage(JSON.stringify({ under: 1, wide: innerWidth, high: innerHeight, address: location.href.slice(0, 600), picture, link: link && /^https:/.test(link.href) ? { to: link.href.slice(0, 1400), words: clean(link.innerText || link.title || link.getAttribute('aria-label'), 90) } : null,
    marked: clean(String(getSelection()), 200), place, stands: !!geo && geo.length === 2 && geo.every(isFinite), title: clean(document.querySelector('h1')?.innerText || document.title, 90) }));
})();
