// Tries web/eyes.js on home-made pages in a real browser: node tools/eyes_test.js (needs Playwright).
// The pages look like the ones out there: a film with an ad in front of it, a search that offers words, results somebody paid for.
const { chromium } = require('playwright');
const eyes = require('fs').readFileSync(__dirname + '/../web/eyes.js', 'utf8');
const under = require('fs').readFileSync(__dirname + '/../web/under.js', 'utf8');
let bad = 0;
const check = (ok, what) => { console.log((ok ? 'ok    ' : 'FAIL  ') + what); bad += !ok; };
const film = (state, more) => `<title>A film - YouTube</title><div class="html5-video-player ${state}" style="position:relative;width:640px;height:360px;background:#222"><video style="width:640px;height:360px"></video>
  <button aria-label="Play keyboard shortcut k" style="position:absolute;left:8px;bottom:4px;width:40px;height:30px"></button>
  <button aria-label="Subtitles/closed captions keyboard shortcut c" aria-pressed="false" style="position:absolute;right:90px;bottom:4px;width:40px;height:30px"></button>${more}</div>
  <h1>How a lighthouse works</h1><div><span>In this film we climb all the stairs of an old lighthouse and look at the lens. <span>It turns once a minute.</span></span></div>
  <a href="https://www.youtube.com/watch?v=abc&pp=1" style="display:block;width:200px;height:90px">49:38</a><a href="https://www.youtube.com/watch?v=abc" style="display:block">How to crochet an owl</a>`;
const SKIP = '<button style="position:absolute;right:10px;bottom:60px;width:90px;height:36px;color:white"><div>Skip</div></button>';
(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1120, height: 632 } });
  const look = async (html, field, script = eyes) => {
    await page.setContent(html);
    await page.evaluate(() => { window.sendIpcMessage = m => { window.got = JSON.parse(m); }; });
    if (field) await page.focus(field);
    await page.evaluate(script);
    return page.evaluate(() => window.got);
  };
  let p = await look(film('ad-showing', '<div style="position:absolute;left:10px;bottom:50px">Sponsored · 1 of 2 usbank.com</div>' + SKIP));
  check(p.film.past === 0, 'it can say how far into a film one is');
  check(p.film.ad && p.film.skip && p.film.skip[2] === 90, 'an ad in front of a film, and the button to skip it');
  check(p.things.filter(t => t.kind === 'link').every(t => t.words === 'How to crochet an owl'), 'a film is called what it is called, not how long it is');
  check(p.text.some(t => t.words.includes('climb all the stairs')), 'what stands under the film can be read');
  p = await look(film('ad-showing', SKIP), '', eyes.replace('ONLY_THE_FILM = false', 'ONLY_THE_FILM = true'));
  check(p.film.ad && p.film.skip && !p.things.length, 'while watching it only looks at the film, and still sees the ad');
  p = await look(film('ad-showing', ''));
  check(p.film.ad && !p.film.skip, 'an ad nobody can skip yet');
  p = await look(film('', '<span class="ytp-caption-segment" style="position:absolute;left:80px;bottom:60px">the lens is made of glass</span>'));
  check(!p.film.ad && p.film.says === 'the lens is made of glass' && p.film.play && p.film.words, 'the film itself: what is said in it, and the buttons for it');
  p = await look('<title>x</title><video style="width:640px;height:360px"></video><div style="position:absolute;left:20px;top:300px">Ad 1 of 2</div><div role=button style="position:absolute;left:540px;top:300px;width:80px;height:30px">Skip Ad</div>');
  check(p.film.ad && p.film.skip, 'the same on another site');
  p = await look('<title>s</title><input id=q value="why are there" style="width:400px"><ul style="list-style:none">' + ['so many crabs', 'leap years'].map(w => `<div style="height:30px"><span>why are there</span><b> ${w}</b></div>`).join('') + '</ul>', '#q');
  check(p.things.filter(t => t.kind === 'button').map(t => t.words).join() === 'why are there so many crabs,why are there leap years', 'what a search offers while one types');
  p = await look('<title>r</title><div style="height:140px"><span>Sponsored</span><h3><a href="https://jeep.example.com/x">2027 Jeep</a></h3><p>Buy it today.</p></div><div style="height:140px"><h3><a href="https://en.wikipedia.org/wiki/Jeep">Jeep - Wikipedia</a></h3></div><a href="https://www.googleadservices.com/pagead/aclk?sa=L">Cat toys</a><a href="https://a.example.com/adding">Adding numbers</a>');
  check(p.things.filter(t => t.ad).map(t => t.words).join() === '2027 Jeep,Cat toys', 'which links somebody paid for');
  const at = (x, y) => under.replace('X = 0, Y = 0', `X = ${x}, Y = ${y}`);
  const PIC = 'data:image/gif;base64,R0lGODlhAQABAAAAACwAAAAAAQABAAA=';
  p = await look(`<title>t</title><figure style="margin:0;position:relative"><a href="https://a.example.com/x"><img src="${PIC}" srcset="https://a.example.com/s.jpg 200w, https://a.example.com/b.jpg 1600w" style="width:300px;height:200px"></a><div style="position:absolute;inset:0"></div><figcaption>An old lighthouse</figcaption></figure>`, '', at(100, 100));
  check(p.picture.words === 'An old lighthouse' && p.picture.at[2] === 300 && p.picture.from === 'https://a.example.com/b.jpg', 'a right click on a picture, with something lying over it');
  p = await look('<title>t</title><p style="margin:0">Only words here <a href="https://a.example.com/owl.stl">an owl</a></p>', 'body', at(130, 8));
  check(!p.picture && p.link.to === 'https://a.example.com/owl.stl' && p.link.words === 'an owl', 'and on a link');
  p = await look('<title>n</title><nav><a href="https://a.example.com/talk">Talk</a></nav><p><a href="https://a.example.com/owl">Owl</a></p>');
  check(p.things.map(t => t.words + t.side).join() === 'Talktrue,Owlfalse', 'what belongs to the menu of a site');
  await page.route('https://duckduckgo.com/**', r => r.fulfill({ contentType: 'text/html', body: '<title>d</title><header><div><a>DuckDuckGo</a> <a>Open menu</a> <a>All</a> <a>Images</a> <a>Videos</a> <a>News</a> <a>More</a> <a>Search Assist</a> <a>Ask Duck.ai</a> <a>Search Settings and everything else</a></div></header>' + (r.request().url().includes('yes') ? '<section><h2><span>Search Assist</span></h2><div>To juggle three balls, start with one ball and throw it in a gentle arc from hand to hand at eye level.</div></section>' : '') }));
  const answer = async to => { await page.goto(to); await page.evaluate(() => { window.sendIpcMessage = m => { window.got = JSON.parse(m); }; }); await page.evaluate(eyes); return (await page.evaluate(() => window.got)).answer; };
  check(await answer('https://duckduckgo.com/?q=no') === '', 'a menu is no answer');
  check((await answer('https://duckduckgo.com/?q=yes')).includes('start with one ball'), 'and an answer is one');
  await page.route('https://www.openstreetmap.org/**', r => r.fulfill({ contentType: 'text/html', body: '<title>map</title><body style="margin:0"><div id=map style="position:absolute;left:0;top:32px;width:1120px;height:600px"></div>' }));
  await page.goto('https://www.openstreetmap.org/#map=18/41.8902/12.4922');
  const spot = async (x, y) => { await page.evaluate(() => { window.sendIpcMessage = m => { window.got = JSON.parse(m); }; }); await page.evaluate(at(x, y)); return (await page.evaluate(() => window.got)).place; };
  const mid = await spot(560, 332), right = await spot(660, 332), up = await spot(560, 232), m = 156543.034 * Math.cos(41.8902 * Math.PI / 180) / 2 ** 18 * 100;
  check(Math.abs(mid[0] - 41.8902) < 1e-6 && Math.abs(mid[1] - 12.4922) < 1e-6 && Math.abs((right[1] - mid[1]) * 111320 * Math.cos(41.8902 * Math.PI / 180) - m) < 1 && Math.abs((up[0] - mid[0]) * 111320 - m) < 1, 'and on a map: which spot on Earth that is');
  await browser.close();
  console.log(bad ? 'FAILED' : 'All checks passed');
  process.exit(bad ? 1 : 0);
})();
