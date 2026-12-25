// What an animal can see of the page it's on: only what is on the screen right now, and only what
// a person could see too. Runs in the page, changes nothing in it, and sends back plain text.
(() => {
  const ONLY_THE_FILM = false; // while it watches one it doesn't look at anything else
  const W = innerWidth, H = innerHeight;
  const clean = (s, n) => (s || '').replace(/\s+/g, ' ').trim().slice(0, n);
  const box = el => { const r = el.getBoundingClientRect(); return [Math.round(r.left), Math.round(r.top), Math.round(r.width), Math.round(r.height)]; };
  const onScreen = ([x, y, w, h]) => w > 3 && h > 3 && x + w > 0 && y + h > 0 && x < W && y < H;
  // The middle of the part you can see, and whether anything lies on top of it.
  const spot = ([x, y, w, h]) => [(Math.max(x, 0) + Math.min(x + w, W)) / 2, (Math.max(y, 0) + Math.min(y + h, H)) / 2];
  const reachable = (el, b) => { const p = spot(b), top = document.elementFromPoint(p[0], p[1]); return !!top && (el === top || el.contains(top) || top.contains(el)); };
  const shown = el => { const s = getComputedStyle(el); return s.visibility !== 'hidden' && s.display !== 'none' && +s.opacity > 0.05; };

  // Things to press, click or write in. Buttons inside open shadow roots count too.
  const all = [];
  const walk = (root, deep) => {
    for (const el of root.querySelectorAll('*')) {
      all.push(el);
      if (el.shadowRoot && deep < 4) walk(el.shadowRoot, deep + 1);
      if (all.length > 20000) return;
    }
  };
  if (ONLY_THE_FILM) all.push(...document.querySelectorAll('video'));
  else walk(document, 0);
  // What somebody paid for. It says so itself, in a small word, or it leads there by a detour that counts who came.
  const PAID = /^(sponsored|ads?|promoted|paid partnership|anzeige|gesponsert|sponsoris\u00e9|patrocinado|annonce)(\s*[\u00b7\u2022:|].*)?$/i;
  const DETOUR = /googleadservices\.|doubleclick\.|googlesyndication\.|\/aclk\?|\/aclick\?|\/pagead\/|\/sspa\/click|[?&]adurl=|\/y\.js\?/i;
  const paid = [];
  for (const el of all) {
    if (paid.length >= 30) break;
    if (/^(ytd-(ad-slot|in-feed-ad-layout|display-ad|promoted-video|promoted-sparkles-web|companion-slot)-renderer|ins)$/i.test(el.tagName)) { if (el.tagName !== 'INS' || /adsby/i.test(el.className)) paid.push(el); continue; }
    if (el.childElementCount > 1 || el.firstElementChild?.childElementCount || !el.textContent || el.textContent.length > 60 || /^(SCRIPT|STYLE|OPTION)$/.test(el.tagName) || !PAID.test(el.textContent.trim())) continue;
    // From the small word up to the box that has something to press in it, but never to half the page.
    let up = el;
    for (let i = 0; i < 9 && up.parentElement && up.parentElement !== document.body; i++) {
      const b = box(up.parentElement);
      if (b[3] > H * 0.7 || b[2] * b[3] > W * H * 0.4 || up.parentElement.querySelectorAll('a[href]').length > 9) break;
      up = up.parentElement;
      if (up.querySelector('a[href]') && box(up)[3] > 60) break;
    }
    if (up !== el) paid.push(up);
  }
  const isPaid = el => DETOUR.test(el.href || '') || paid.some(p => p.contains(el)) || !!el.closest('[id*="google_ads"],[class*="advert"],[class*="sponsor"],[aria-label*="dvertis"],[data-ad]');

  const things = [], taken = new Set();
  // A picture of a film often says only how long it is. What it's called stands next to it, on another link to the same place.
  const LONG = /^[\s\d:.,]*(now playing)?$/i;
  const address = el => el.href.split('#')[0].split('&')[0];
  const called = el => all.filter(o => o.tagName === 'A' && o !== el && o.href && address(o) === address(el)).map(o => clean(o.innerText || o.getAttribute('aria-label') || o.title, 90)).filter(w => !LONG.test(w)).sort((a, b) => b.length - a.length)[0] || '';
  // What stands in the menus of a site is about the site, and not about what one came for.
  const MENUS = 'nav,header,footer,[role=navigation],[role=banner],[role=contentinfo],[role=menu]';
  const FIELDS = ['text', 'search', '', 'url', 'number'];
  for (const el of all) {
    if (things.length >= 90) break;
    const tag = el.tagName, role = el.getAttribute('role') || '';
    let kind = '';
    if (tag === 'A' && el.href) kind = 'link';
    else if (tag === 'BUTTON' || role === 'button' || role === 'tab' || role === 'menuitem' || role === 'option' || tag === 'SUMMARY' || (tag === 'INPUT' && ['button', 'submit', 'checkbox', 'radio'].includes(el.type))) kind = 'button';
    else if (tag === 'TEXTAREA' || el.isContentEditable && !el.parentElement?.isContentEditable || tag === 'INPUT' && FIELDS.includes(el.type)) kind = 'field';
    else if (tag === 'CANVAS') kind = 'canvas';
    if (!kind || el.disabled) continue;
    const b = box(el);
    if (!onScreen(b) || !shown(el) || !reachable(el, b)) continue;
    const pic = el.querySelector?.('img');
    let words = clean(el.innerText || el.getAttribute('aria-label') || el.placeholder || el.title || el.value || pic?.alt || el.name, 90);
    if (kind === 'link' && LONG.test(words)) words = called(el);
    const p = spot(b), key = kind + '|' + words + '|' + (el.href || Math.round(p[0] / 8) + ',' + Math.round(p[1] / 8));
    if (taken.has(key) || (!words && kind !== 'canvas' && kind !== 'field')) continue;
    taken.add(key);
    things.push({ kind, words, at: b, to: kind === 'link' ? el.href.slice(0, 400) : '', ad: isPaid(el), side: !!el.closest(MENUS) });
  }

  // What a box offers under the words somebody is writing in it, whatever it's made of.
  const writing = document.activeElement, asked = writing && /^(INPUT|TEXTAREA)$/.test(writing.tagName) ? clean(writing.value, 80).toLowerCase() : '';
  if (asked.length > 2) {
    const under = box(writing), had = new Set(things.map(t => t.words.toLowerCase()));
    let many = 0;
    for (const el of all) {
      if (many >= 10) break;
      if (/^(SCRIPT|STYLE|INPUT|TEXTAREA|TITLE|BODY)$/.test(el.tagName) || (el.textContent || '').length > 160) continue;
      const words = clean(el.innerText, 90), b = box(el);
      if (words.length < asked.length + 2 || !words.toLowerCase().startsWith(asked) || words.toLowerCase().split(asked).length > 2 || had.has(words.toLowerCase()) || b[3] < 14 || b[3] > 80 || b[1] < under[1] + 8 || b[1] > under[1] + 560 || !onScreen(b) || !shown(el) || !reachable(el, b)) continue;
      had.add(words.toLowerCase());
      many++;
      things.push({ kind: 'button', words, at: b, to: '', ad: false });
    }
  }

  // Pictures worth looking at.
  const pictures = [];
  for (const el of all) {
    if (pictures.length >= 16) break;
    if (!['IMG', 'VIDEO', 'CANVAS', 'svg'].includes(el.tagName)) continue;
    const b = box(el);
    if (b[2] < 70 || b[3] < 70 || !onScreen(b) || !shown(el) || !reachable(el, b)) continue;
    const link = el.closest('a');
    pictures.push({ words: clean(el.alt || el.getAttribute('aria-label') || el.closest('figure')?.querySelector('figcaption')?.innerText || link?.title || '', 140), at: b, to: link?.href?.slice(0, 400) || '' });
  }

  // The biggest film on the screen: whether it runs, and how much of it is left.
  let film = null;
  for (const el of all) {
    if (el.tagName !== 'VIDEO') continue;
    const b = box(el);
    if (b[2] < 260 || b[3] < 140 || !onScreen(b) || !shown(el) || film && film.at[2] * film.at[3] >= b[2] * b[3]) continue;
    film = { el, at: b, runs: !el.paused && !el.ended && el.readyState > 2, rests: el.paused && !el.ended, over: el.ended, left: isFinite(el.duration) ? Math.max(el.duration - el.currentTime, 0) : 600, past: el.currentTime || 0, quiet: el.muted || el.volume < 0.01 };
  }
  // Something somebody paid for can run in front of it. Then there may be a button to skip that, and it often comes only after a while.
  if (film) {
    const [fx, fy, fw, fh] = film.at, inside = b => b[0] + b[2] / 2 > fx - 4 && b[0] + b[2] / 2 < fx + fw + 4 && b[1] + b[3] / 2 > fy - 4 && b[1] + b[3] / 2 < fy + fh + 60;
    const player = film.el.closest('.html5-video-player');
    film.ad = !!player && /\bad-(showing|interrupting)\b/.test(player.className);
    film.skip = film.play = film.words = null;
    film.says = clean([...(film.el.textTracks || [])].filter(t => t.mode === 'showing').flatMap(t => [...(t.activeCues || [])].map(c => c.text)).join(' '), 300);
    const around = (player || document).querySelectorAll('button,[role=button],div,span,a');
    let n = 0;
    for (const el of around) {
      if (++n > 3000) break;
      const own = clean(el.childElementCount > 4 ? '' : el.innerText || '', 60), label = clean(el.getAttribute('aria-label') || el.title, 60), button = el.tagName === 'BUTTON' || el.getAttribute('role') === 'button';
      if (!own && !label) continue;
      const b = box(el);
      if (b[2] < 8 || b[3] < 8 || b[2] > 420 || !inside(b)) continue;
      if (!film.ad && !button && /^((ad|sponsored)\b.{0,8}(\d+ of \d+.{0,40})?|advertisement|your video will (begin|resume).*|(video|skip) (will|in) .*\d.*)$/i.test(own)) film.ad = shown(el);
      if (/^skip( (the )?(ads?|advert(isement)?s?|video|intro))?\W*$/i.test(own || label) && shown(el) && (button || !film.skip)) film.skip = b;
      if (button && !film.play && /^(play|resume)\b/i.test(label || own) && !/playlist|next|all/i.test(label || own)) film.play = b;
      if (button && !film.words && /^(subtitles|closed captions|captions|cc)\b/i.test(label || own) && !/unavailable/i.test(label) && el.getAttribute('aria-pressed') !== 'true') film.words = b;
    }
    if (!film.says && player) film.says = clean([...player.querySelectorAll('.ytp-caption-segment')].map(e => e.innerText).join(' '), 300);
    if (film.skip && !film.ad && player) film.skip = null; // an intro of the film itself
    delete film.el;
  }

  // What can be read, top to bottom.
  const text = [];
  for (const el of document.querySelectorAll('h1,h2,h3,h4,p,li,blockquote,figcaption,td,dd,pre')) {
    if (text.length >= 24) break;
    const b = box(el);
    if (!onScreen(b) || b[1] < -20 || !shown(el)) continue;
    const words = clean(el.innerText, 1200);
    if (words.length < 4 || el.querySelector('p,li')) continue;
    text.push({ big: /^H[1-4]$/.test(el.tagName), words, at: b });
  }
  // Many pages say what they have to say in boxes that aren't called anything.
  if (text.reduce((n, t) => n + (t.big ? 0 : t.words.length), 0) < 500) {
    const got = [];
    for (const el of all) {
      if (text.length >= 24) break;
      if (!/^(DIV|SPAN|ARTICLE|SECTION|YT-FORMATTED-STRING|YT-ATTRIBUTED-STRING)$/i.test(el.tagName) || el.closest('nav,footer,button,a,h1,h2,h3,h4,p,li,[role=button],[role=navigation]') || got.some(g => g.contains(el))) continue;
      const own = [...el.childNodes].filter(n => n.nodeType === 3 || n.nodeType === 1 && /^(A|B|I|EM|STRONG|SPAN|BR)$/.test(n.tagName)).map(n => n.textContent).join('');
      if (clean(own, 60).length < 45 || !/[a-z]{3,} [a-z]/i.test(own)) continue;
      const b = box(el);
      if (!onScreen(b) || b[1] < -20 || !shown(el) || paid.some(p => p.contains(el))) continue;
      got.push(el);
      text.push({ big: false, words: clean(el.innerText, 1200), at: b });
    }
    text.sort((a, b) => a.at[1] - b.at[1]);
  }

  // A puzzle made of letters: tiles that say how right they are. The keys to press are left out.
  const tiles = [];
  for (const el of all) {
    const say = [el.dataset?.state, el.getAttribute?.('evaluation'), el.getAttribute?.('aria-label'), typeof el.className === 'string' ? el.className : ''].join(' ').toLowerCase();
    const how = /\babsent\b/.test(say) ? 0 : /\b(present|elsewhere|misplaced)\b/.test(say) ? 1 : /\bcorrect\b/.test(say) ? 2 : /\b(empty|tbd)\b/.test(say) ? -1 : -2;
    if (how === -2 || el.tagName === 'BUTTON' || el.closest('button,[role=button]')) continue;
    const letter = clean(el.innerText || el.getAttribute('letter') || '', 3);
    if (letter.length > 1 || (how >= 0 && !letter)) continue;
    const b = box(el);
    if (b[2] < 12 || b[2] > 140 || Math.abs(b[2] - b[3]) > b[2] * 0.6) continue;
    tiles.push([letter.toLowerCase(), how, b[0], b[1]]);
    if (tiles.length > 200) break;
  }

  // A square of numbers: 9, 6 or 4 fields each way, all the same size, with one digit or nothing in them.
  let grid = null;
  const squares = new Map();
  for (const el of all) {
    if (/^(SCRIPT|STYLE|svg|path)$/.test(el.tagName) || el.childElementCount > 12) continue;
    const r = el.getBoundingClientRect();
    if (r.width < 16 || r.width > 110 || Math.abs(r.width - r.height) > r.width * 0.2) continue;
    const said = (el.tagName === 'INPUT' ? el.value : el.innerText || '').trim() || (el.getAttribute('data-number') || el.getAttribute('data-value') || el.getAttribute('aria-label') || '').trim();
    if (el.tagName !== 'INPUT' && el.querySelector('input')) continue;
    const size = Math.round(r.width / 3);
    const key = Math.round((r.left + r.width / 2) / 4) + ',' + Math.round((r.top + r.height / 2) / 4);
    for (const k of [size, size + 1]) {
      if (!squares.has(k)) squares.set(k, new Map());
      const old = squares.get(k).get(key), digit = /^[1-9]$/.test(said) ? said : '';
      if (!old || digit && !old.digit) squares.get(k).set(key, { el, digit, x: r.left + r.width / 2, y: r.top + r.height / 2 });
    }
  }
  const lines = v => v.sort((a, b) => a - b).filter((a, i) => !i || a - v[i - 1] > 8);
  for (const cells of squares.values()) {
    // The keys to press are often as big as the fields, but there are never as many in a line.
    let list = [...cells.values()], n = 0;
    for (const want of [9, 6, 4]) {
      let left = list, before = -1;
      while (left.length !== before && left.length >= want * want) {
        before = left.length;
        left = left.filter(c => left.filter(d => Math.abs(d.x - c.x) < 5).length >= want && left.filter(d => Math.abs(d.y - c.y) < 5).length >= want);
      }
      if (left.length === want * want) { list = left; n = want; break; }
    }
    if (!n || cells.size > 400) continue;
    const xs = lines(list.map(c => c.x)), ys = lines(list.map(c => c.y));
    if (xs.length !== n || ys.length !== n || xs[0] < 0 || ys[0] < 0 || xs[n - 1] > W || ys[n - 1] > H) continue;
    if (list.filter((c, i) => i % 7 === 0 && !reachable(c.el, box(c.el))).length > 2) continue; // something lies on top of it
    const digits = Array(n * n).fill('.');
    const near = (v, p) => v.reduce((best, q, i) => Math.abs(q - p) < Math.abs(v[best] - p) ? i : best, 0);
    for (const c of list) digits[near(ys, c.y) * n + near(xs, c.x)] = c.digit || '.';
    if (digits.filter(d => d !== '.').length < n || digits.some(d => +d > n)) continue;
    grid = { n, at: [Math.round(xs[0]), Math.round(ys[0])], step: [(xs[n - 1] - xs[0]) / (n - 1), (ys[n - 1] - ys[0]) / (n - 1)], cells: digits.join('') };
    break;
  }

  // Words of which four each belong together: rows of four fields of one size, and a button to say so.
  let fours = [];
  if (all.some(el => (el.tagName === 'BUTTON' || el.getAttribute('role') === 'button') && /^submit$/i.test((el.innerText || '').trim()) && onScreen(box(el)))) { // it may sleep until four are chosen
    const sizes = new Map();
    for (const el of all) {
      if (!(el.tagName === 'LABEL' || el.tagName === 'BUTTON' || /^(button|checkbox|option)$/.test(el.getAttribute('role') || ''))) continue;
      const b = box(el), words = clean(el.innerText, 26);
      if (b[2] < 50 || b[3] < 30 || words.length < 1 || words.length > 24 || !onScreen(b) || !shown(el) || !reachable(el, b)) continue;
      const key = Math.round(b[2] / 6) + ',' + Math.round(b[3] / 6);
      const on = !!el.querySelector('input:checked') || el.getAttribute('aria-pressed') === 'true' || el.getAttribute('aria-checked') === 'true' || el.getAttribute('aria-selected') === 'true' || /(^|[\s_-])selected\b/i.test(typeof el.className === 'string' ? el.className : '');
      if (!sizes.has(key)) sizes.set(key, []);
      if (!sizes.get(key).some(t => t[0] === words)) sizes.get(key).push([words, Math.round(b[0] + b[2] / 2), Math.round(b[1] + b[3] / 2), on]);
    }
    for (const list of sizes.values()) {
      if (list.length % 4 || list.length > 16 || lines(list.map(t => t[1])).length !== 4 || lines(list.map(t => t[2])).length !== list.length / 4) continue;
      if (list.length > fours.length) fours = list;
    }
  }

  // Lists of numbers: names on one side, how much on the other.
  const tables = [];
  for (const el of document.querySelectorAll('table')) {
    if (tables.length >= 3) break;
    const b = box(el);
    if (!onScreen(b) || b[2] < 120 || el.querySelector('table') || !shown(el)) continue;
    const rows = [...el.rows].slice(0, 30).map(r => [...r.cells].map(c => clean(c.innerText, 60).replace(/\[[^\]]*\]/g, '').trim()));
    const head = rows.find(r => r.length > 1 && r.every(w => !/^\d/.test(w))) || [];
    const wide = Math.max(0, ...rows.map(r => r.length));
    const body = rows.filter(r => r !== head && r.length === wide);
    if (wide < 2 || body.length < 4) continue;
    const share = (i, test) => body.filter(r => test(r[i])).length / body.length;
    let name = -1, much = -1;
    for (let i = 0; i < wide; i++) {
      if (name < 0 && share(i, w => /^[^\d]*[A-Za-z]{2}/.test(w)) > 0.8) name = i;
      else if (much < 0 && name >= 0 && share(i, w => /^[^\dA-Za-z]{0,3}\d[\d,.  ]*/.test(w)) > 0.8 && !/year|date|rank|^#|^no/i.test(head[i] || '')) much = i;
    }
    if (name >= 0 && much >= 0) tables.push({ of: clean(head[much], 60), rows: body.slice(0, 12).map(r => [r[name], r[much]]) });
  }

  // Numbers that stand for something: the number, and the words that say of what.
  const numbers = [], named = new Set();
  const ONE = /^[^\d\s:]{0,3}\s?[-+\u2212]?\d[\d.,'\u00a0\u202f ]{0,16}\s?[^\d\s:\/]{0,10}$/;
  const says = s => clean((s || '').replace(/[\d.,:]+/g, ' '), 60);
  for (const el of all) {
    if (numbers.length >= 24) break;
    if (el.childElementCount || /^(SUP|SUB|TIME|OPTION|SCRIPT|STYLE|INPUT|TEXTAREA|BUTTON)$/.test(el.tagName)) continue;
    const words = clean(el.textContent, 30);
    if (!ONE.test(words) || /^(1[5-9]|20)\d\d$/.test(words)) continue;
    const b = box(el);
    if (!onScreen(b) || !shown(el) || el.closest('sup,time,nav,pre,code,[contenteditable]')) continue;
    const cell = el.closest('td,dd'), around = el.parentElement;
    let label = says(el.getAttribute('aria-label') || el.title);
    if (label.length < 3 && cell) label = says(cell.tagName === 'DD' ? cell.previousElementSibling?.innerText : cell.parentElement.cells?.[0] !== cell && cell.parentElement.cells?.[0]?.innerText);
    if (label.length < 3 && around && around.innerText.length < 90) label = says(around.innerText.replace(words, ' '));
    if (label.length < 3) label = says(el.previousElementSibling?.innerText || el.nextElementSibling?.innerText);
    if (label.length < 3) label = says(around?.previousElementSibling?.innerText || '');
    if (label.length < 3 || named.has(label)) continue;
    named.add(label);
    numbers.push([label, words]);
  }

  // Things on it that could be more than something to look at: where it is on Earth, where it tells its
  // news, shapes and sounds it offers, and text laid out letter by letter.
  const meta = n => document.querySelector(`meta[name="${n}"],meta[property="${n}"]`)?.content;
  const html = document.documentElement;
  const number = s => { const n = parseFloat(s); return isFinite(n) ? n : null; };
  const geo = document.querySelector('.geo')?.textContent.split(/[;,]/) || meta('geo.position')?.split(/[;,]/) || meta('ICBM')?.split(/[;,]/) || [meta('place:location:latitude'), meta('place:location:longitude')];
  const place = geo.length === 2 && number(geo[0]) !== null && number(geo[1]) !== null ? [number(geo[0]), number(geo[1])] : null;
  const feeds = [...document.querySelectorAll('link[rel~=alternate][type*="rss"],link[rel~=alternate][type*="atom"]')].slice(0, 2).map(l => l.href);
  const files = [];
  for (const el of document.querySelectorAll('a[href],audio[src],audio source[src]')) {
    if (files.length >= 12) break;
    const to = el.href || el.src || '', end = to.split(/[?#]/)[0].toLowerCase();
    const kind = /\.(glb|stl|obj)$/.test(end) ? 'shape' : /\.(ogg|oga|mp3|wav)$/.test(end) ? 'sound' : '';
    if (kind && !end.includes('/wiki/')) files.push({ kind, to: to.slice(0, 500), words: clean(el.innerText || el.title, 80) });
  }
  // A search engine that answers in words, above what it found. The words on top of it say so, or the name of the block does.
  let answer = '';
  if (/(^|\.)(brave|duckduckgo|bing|google)\.[a-z.]+$/.test(location.hostname)) {
    const long = el => clean(el?.innerText, 2600);
    const TALKS = /([a-z\u00e0-\u00ff']+,? ){5}[a-z]/; // a menu has words, but no sentence
    const named = [...document.querySelectorAll('[id*="chatllm" i],[class*="chatllm" i],[class*="llm-output" i],[data-testid*="assist" i],[data-testid*="duckassist" i],[class*="ai-answer" i],[data-attrid*="AIOverview" i],[data-type="llm"]')].map(long);
    const said = [];
    for (const el of all) {
      if (el.childElementCount > 3 || !/^(ai[- ](answers?|overview|generated)|answers? (with|by|from) ai|search assist|assist|quick answer|leo)\b/i.test((el.textContent || '').trim().slice(0, 40))) continue;
      let up = el;
      for (let i = 0; i < 6 && up && long(up).length < 160 && !TALKS.test(long(up)); i++) up = up.parentElement;
      while (up && up !== document.body && !TALKS.test(long(up)) && long(up).length < 900) up = up.parentElement;
      if (up && up !== document.body && up.innerText.length < 6000) said.push(long(up));
    }
    const asks = /^\/ask\b/.test(location.pathname); // there the answer is the page, and may be one short sentence
    if (asks && !named.length) named.push(long(document.querySelector('main article,main [class*="answer" i],main [class*="message" i],[role="main"],main')));
    answer = [...named, ...said].filter(s => s.length > (asks ? 3 : 80) && (asks || TALKS.test(s))).sort((a, b) => b.length - a.length)[0] || '';
  }
  const code = [...document.querySelectorAll('pre,textarea[readonly],.rle code')].filter(el => onScreen(box(el))).slice(0, 3).map(el => (el.value || el.innerText || '').slice(0, 5000));
  window.sendIpcMessage(JSON.stringify({
    eyes: 1, address: location.href.slice(0, 600), title: clean(document.title, 160), about: clean(document.querySelector('.shortdescription')?.textContent || meta('description') || meta('og:description'), 300),
    language: (html.lang || '').slice(0, 5), size: [W, H], down: Math.round(scrollY), tall: Math.round(Math.max(html.scrollHeight, document.body?.scrollHeight || 0)),
    secret: !!document.querySelector('input[type=password],input[autocomplete^="cc-"]'), writing: !!document.activeElement && /^(INPUT|TEXTAREA)$/.test(document.activeElement.tagName),
    things, pictures, text, tiles, grid, fours, tables, numbers, place, feeds, files, code, answer, film
  }));
})();
