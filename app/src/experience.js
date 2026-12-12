/* Spirit of Islam app – the "experience" layer (19 Nov design round), joined onto app.js at build time.
   1. Welcome slides on the first launch, ending with sign-in (Google, Apple, email, or "Not now").
   2. Issue pages: full-bleed cover hero with glass back/share, a reading path (done / in progress / not started),
      a bottom bar (Play all, PDF), a mini player and a full-screen player, and the quiz on its own full page.
   3. Quotes: one quote at a time on a nature photo; Random in the middle, previous/next either side;
      listen, share as a picture, save, read the article. The full list is one tap away.
   Nature photos only (site/photos), no people. Everything prefixed soi. */
(function () {
  function $(s, r) { return (r || document).querySelector(s); }
  function $$(s, r) { return Array.prototype.slice.call((r || document).querySelectorAll(s)); }
  function esc(s) { return String(s == null ? '' : s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }
  function LSget(k, d) { try { var v = JSON.parse(localStorage.getItem(k)); return v == null ? d : v; } catch (e) { return d; } }
  function LSset(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
  function remote() { var c = window.soiApp && window.soiApp.cfg ? window.soiApp.cfg() : {}; return (c && c.remote) || ''; }
  function abs(u) { return !u ? u : /^https?:/.test(u) ? u : remote() + u; }
  function mmss(t) { t = Math.max(0, Math.floor(t || 0)); return Math.floor(t / 60) + ':' + ('0' + t % 60).slice(-2); }
  function svg(d, cls) { return '<svg' + (cls ? ' class="' + cls + '"' : '') + ' viewBox="0 0 24 24" aria-hidden="true">' + d + '</svg>'; }
  var I = {
    back: svg('<path d="M15 5l-7 7 7 7"/>'), share: svg('<path d="M12 3v12M7 8l5-5 5 5"/><path d="M5 13v6a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2v-6"/>'),
    next: svg('<path d="M9 5l7 7-7 7"/>'), prev: svg('<path d="M15 5l-7 7 7 7"/>'), close: svg('<path d="M6 6l12 12M18 6 6 18"/>'), down: svg('<path d="M6 9l6 6 6-6"/>'),
    play: svg('<path class="f" d="M8 5v14l11-7z"/>'), pause: svg('<path class="f" d="M7 5h4v14H7zM13 5h4v14h-4z"/>'),
    shuffle: svg('<path d="M3 7h3.5c2.2 0 3.6 1 4.8 3l1.4 2.2c1.2 2 2.6 3 4.8 3H21M17.5 12 21 15.5 17.5 19M3 17h3.5c1.4 0 2.5-.4 3.4-1.3M14.1 8.3c.9-.9 2-1.3 3.4-1.3H21M17.5 3.5 21 7l-3.5 3.5"/>'),
    head: svg('<path d="M4 14v-2a8 8 0 0 1 16 0v2"/><rect x="3" y="14" width="4" height="6" rx="1.5"/><rect x="17" y="14" width="4" height="6" rx="1.5"/>'),
    save: svg('<path d="M6 3.5h12a1 1 0 0 1 1 1v16l-7-4.5-7 4.5v-16a1 1 0 0 1 1-1z"/>'), book: svg('<path d="M12 6.5C10 5 7 4.5 3.5 5v13c3.5-.5 6.5 0 8.5 1.5 2-1.5 5-2 8.5-1.5V5C17 4.5 14 5 12 6.5zM12 6.5v13"/>'),
    list: svg('<path d="M8 6h13M8 12h13M8 18h13M3.5 6h.01M3.5 12h.01M3.5 18h.01"/>'), pdf: svg('<path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5M9 13h6M9 17h4"/>'),
    check: svg('<path d="M5 12l5 5 9-10"/>'), mail: svg('<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3.5 7 8.5 6 8.5-6"/>'),
    google: '<svg viewBox="0 0 48 48" aria-hidden="true"><path fill="#EA4335" d="M24 9.5c3.5 0 6.6 1.2 9 3.5l6.7-6.7C35.6 2.4 30.2 0 24 0 14.6 0 6.6 5.4 2.6 13.2l7.8 6c1.9-5.6 7.2-9.7 13.6-9.7z"/><path fill="#4285F4" d="M46.5 24.5c0-1.6-.1-3.1-.4-4.5H24v9h12.7c-.6 3-2.3 5.5-4.8 7.2l7.6 5.9c4.4-4.1 7-10.1 7-17.6z"/><path fill="#FBBC05" d="M10.4 28.8c-.5-1.4-.8-3-.8-4.8s.3-3.3.8-4.8l-7.8-6C1 16.5 0 20.1 0 24s1 7.5 2.6 10.8z"/><path fill="#34A853" d="M24 48c6.5 0 11.9-2.1 15.9-5.8l-7.6-5.9c-2.1 1.4-4.9 2.3-8.3 2.3-6.4 0-11.8-4.3-13.7-10l-7.8 6C6.6 42.6 14.6 48 24 48z"/></svg>',
    apple: '<svg viewBox="0 0 17 20" aria-hidden="true"><path fill="currentColor" d="M14.1 10.6c0-2.6 2.1-3.8 2.2-3.9-1.2-1.8-3.1-2-3.7-2-1.6-.2-3.1.9-3.9.9-.8 0-2-.9-3.4-.9C3.6 4.8 2 5.8 1.1 7.4c-1.8 3.2-.5 7.9 1.3 10.5.9 1.3 1.9 2.7 3.2 2.6 1.3-.1 1.8-.8 3.3-.8s2 .8 3.4.8c1.4 0 2.3-1.3 3.1-2.6 1-1.5 1.4-2.9 1.4-3-.1 0-2.7-1-2.7-4.3zM11.6 3c.7-.9 1.2-2 1.1-3.2-1 0-2.3.7-3 1.5-.7.8-1.2 2-1.1 3.1 1.2.1 2.3-.6 3-1.4z"/></svg>'
  };
  /* the owner's nature photos (site/photos/n, checked: no people). Portraits for tall places, wide ones for banners. */
  var NP = { por: ['n04', 'n05', 'n06', 'n08', 'n10', 'n11', 'n17', 'n18', 'n20', 'n21', 'n22', 'n23', 'n24', 'n25', 'n26', 'n28', 'n29', 'n33', 'n34', 'n35', 'n36', 'n38', 'n40', 'n41', 'n42', 'n43', 'n44', 'n46'],
             land: ['n01', 'n02', 'n03', 'n07', 'n09', 'n12', 'n14', 'n15', 'n16', 'n27', 'n30', 'n37', 'n45', 'n47', 'n48', 'n49'] };
  var PH49 = []; for (var _i = 1; _i <= 49; _i++) PH49.push('n' + (_i < 10 ? '0' : '') + _i);
  NP.por = NP.por.concat(['n19', 'n31', 'n32', 'n39']); NP.land.push('n13');     /* the five held back are approved too */
  var USED = {};
  function take(key) { /* a photo nobody else on this screen is using; the same key always gets the same one */
    if (USED[key]) return USED[key];
    var taken = {}; Object.keys(USED).forEach(function (k) { taken[USED[k]] = 1; });
    TOPICS.forEach(function (t) { taken[t[1]] = 1; });
    var start = hsh(key) % PH49.length;
    for (var i = 0; i < PH49.length; i++) { var n = PH49[(start + i) % PH49.length]; if (!taken[n]) return (USED[key] = n); }
    return (USED[key] = PH49[start]);
  }
  function hsh(s) { var h = 7; s = String(s); for (var i = 0; i < s.length; i++) h = (h * 31 + s.charCodeAt(i)) | 0; return Math.abs(h); }
  function nph(key, shape, small) { return '/assets/photos/n/' + take(key) + (small ? '-s' : '') + '.webp'; }
  window.soiNP = nph;
  var TOPICS = [['God', 't-god'], ['Knowledge & Wisdom', 'n15'], ['Peace', 'n04'], ['Prayer & Worship', 'n47'], ['Hereafter', 'n41'], ['Patience', 'n05'], ['Gratitude', 'n01'], ['Character', 'n37'], ['Positive Thinking', 'n49'], ['Quran & the Prophet', 'n06'], ['Society & Family', 'n14'], ["Life's Purpose", 'n43']];
  var LOGO = '<img src="/assets/brand/Peogen-logo.png" alt="" width="470" height="453"><span class="soi-x-rule"></span><img src="/assets/brand/soi-mark-white.svg" alt="Spirit of Islam" width="790" height="511">';
  function toast(t) { if (window.soi && window.soi.toast) window.soi.toast(t); }

  /* ================= 1. Welcome slides + sign-in =================
     One teal colour throughout. The logo first, then four illustrated slides that animate in,
     then sign-in. No Skip: readers go through every slide; "Not now – just read" is on the sign-in page. */
  var COV = ['2026-07', '2026-09', '2026-11'];
  function wave(n) { return '<span class="soi-w-wave">' + Array.apply(null, Array(n)).map(function (_, k) { return '<i style="height:' + (6 + Math.round(22 * Math.abs(Math.sin(k * 1.9) * Math.cos(k * .7)))) + 'px;animation-delay:' + (k % 5) * .12 + 's"></i>'; }).join('') + '</span>'; }
  function welcome(force) {
    if (!force && LSget('soiWelcomed', 0)) return;
    var w = document.createElement('div'); w.id = 'soi-x-welcome'; w.setAttribute('role', 'dialog'); w.setAttribute('aria-label', 'Welcome to Spirit of Islam');
    var arts = [
      '<div class="soi-w-logo"><img class="soi-w-dove" src="/assets/brand/Peogen-logo.png" alt=""><span class="soi-w-line"></span><img class="soi-w-mark" src="/assets/brand/soi-mark-white.svg" alt="Spirit of Islam">' +
        '<p class="soi-w-tag">Towards Global Peace &amp; Spiritual Living</p><p class="soi-w-type"><span>Read · Listen · Reflect</span></p></div>',
      '<div class="soi-w-stack">' + COV.map(function (c, k) { return '<span class="soi-w-cv s' + k + '" style="background-image:url(/assets/covers/' + c + '.webp)"></span>'; }).join('') + '</div>',
      '<div class="soi-w-listen"><span class="soi-w-cv" style="background-image:url(/assets/covers/' + COV[2] + '.webp)"></span><b>The Superior Solution</b>' + wave(15) + '<span class="soi-w-pp">' + I.pause + '</span></div>',
      '<div class="soi-w-quotes"><div class="soi-w-q a"><span>❝</span><p class="soi-w-qt1">A mistake turns into a virtue when it gives rise to humility within a person.</p><small>Share as a picture ›</small></div><div class="soi-w-q b"><span>❝</span><p class="soi-w-qt2">&nbsp;</p></div></div>',
      '<div class="soi-w-grow"><span class="soi-w-ring"><svg viewBox="0 0 120 120"><circle cx="60" cy="60" r="50"/><circle class="soi-w-rf" cx="60" cy="60" r="50"/></svg><b>72%</b></span><span class="soi-w-gem">' + svg('<path d="M6.5 3.5h11l4 5.5L12 20.5 2.5 9z"/><path d="M2.5 9h19M9 3.5 7.5 9 12 20.5 16.5 9 15 3.5"/>') + '+40 gems this week</span></div>'
    ];
    var heads = [
      ['', ''],
      ['The archive', 'Every issue since 2013, in your pocket', 'Save any issue on your phone and read it without internet.'],
      ['Listen', 'Listen to every article', 'The text follows the voice, and it keeps playing with the screen off.'],
      ['Reflect', 'Wisdom to share', 'Quotes on beautiful pictures to keep and send to the people you love.'],
      ['Grow', 'Grow a little every day', 'Your progress, a short quiz after each issue, and gems as you go.']
    ];
    var n = arts.length;
    w.innerHTML = arts.map(function (art, k) {
      var h = heads[k];
      return '<section class="soi-x-slide' + (k === 0 ? ' soi-w-first' : '') + '"><div class="soi-w-panel" style="--wph:url(' + nph('welcome' + k) + ')"><div class="soi-w-art">' + art + '</div>' +
        (h[1] ? '<div class="soi-w-txt"><span class="soi-x-k">' + h[0] + '</span><h2>' + h[1] + '</h2><p>' + h[2] + '</p></div>' : '') + '</div></section>';
    }).join('') +
      '<section class="soi-x-slide soi-x-sign"><div class="soi-w-panel" style="--wph:url(' + nph('welcome-sign') + ')"><div class="soi-w-art"><div class="soi-w-logo is-small"><img class="soi-w-dove" src="/assets/brand/Peogen-logo.png" alt=""><span class="soi-w-line"></span><img class="soi-w-mark" src="/assets/brand/soi-mark-white.svg" alt="Spirit of Islam"></div></div>' +
      '<div class="soi-w-txt"><h2>Welcome</h2><p>Sign in to keep your progress, saved articles and gems on every phone and on the website.</p>' +
      '<a class="soi-x-sbtn is-w" href="/profile.html?signin=google">' + I.google + 'Continue with Google</a>' +
      '<a class="soi-x-sbtn is-w" href="/profile.html?signin=apple">' + I.apple + 'Continue with Apple</a>' +
      '<a class="soi-x-sbtn is-d" href="/profile.html?signin=email">' + I.mail + 'Continue with email</a>' +
      '<button type="button" class="soi-x-notnow">Not now – just read</button></div></div></section>' +
      '<div class="soi-x-bars">' + arts.map(function () { return '<i><b></b></i>'; }).join('') + '</div>' +
      '<div class="soi-x-nav"><button type="button" class="soi-x-back" aria-label="Previous">' + I.prev + '</button><button type="button" class="soi-x-go">Continue</button><button type="button" class="soi-x-fwd" aria-label="Next">' + I.next + '</button></div>';
    document.body.appendChild(w); document.documentElement.classList.add('soi-x-lock');
    var at = 0, timer = null;
    fetch('/assets/quotes.json').then(function (r) { return r.json(); }).then(function (d) {    /* two real, short quotes */
      var short = d.quotes.filter(function (q) { return q.t.length < 60 && q.t.length > 25 && !q.hd; }); if (short.length < 2) return;
      var k = Math.floor(Date.now() / 864e5) % short.length;
      $('.soi-w-qt1', w).textContent = short[k].t; $('.soi-w-qt2', w).textContent = short[(k + 7) % short.length].t;
    }).catch(function () {});
    fetch('/issues.json').then(function (r) { return r.json(); }).then(function (j) {          /* the real number of issues */
      var c = (j.issues || []).length; if (c > 20) $('.soi-x-slide:nth-child(2) h2', w).textContent = c + ' issues since 2013, in your pocket';
    }).catch(function () {});
    function done() { LSset('soiWelcomed', 1); clearTimeout(timer); w.classList.add('is-out'); document.documentElement.classList.remove('soi-x-lock'); setTimeout(function () { w.remove(); }, 500); }
    function show(k) {
      at = Math.max(0, Math.min(n, k)); clearTimeout(timer);
      $$('.soi-x-slide', w).forEach(function (s, j) { s.classList.toggle('is-on', j === at); });
      $$('.soi-x-bars i', w).forEach(function (b, j) { b.className = j < at ? 'is-done' : j === at ? 'is-on' : ''; });
      w.classList.toggle('is-last', at === n); w.classList.toggle('is-first', at === 0);
      $('.soi-x-go', w).textContent = at === 0 ? 'Begin' : at === n - 1 ? 'Get started' : 'Continue';
      if (at < n) timer = setTimeout(function () { show(at + 1); }, at === 0 ? 4200 : 6500);
    }
    w.addEventListener('click', function (e) {
      if (e.target.closest('.soi-x-go') || e.target.closest('.soi-x-fwd')) show(at + 1);
      else if (e.target.closest('.soi-x-back')) show(at - 1);
      else if (e.target.closest('.soi-x-notnow')) done();
      else if (e.target.closest('.soi-x-sbtn')) LSset('soiWelcomed', 1);
    });
    var x0 = null;
    w.addEventListener('touchstart', function (e) { x0 = e.touches[0].clientX; }, { passive: true });
    w.addEventListener('touchend', function (e) { if (x0 == null) return; var dx = e.changedTouches[0].clientX - x0; x0 = null; if (Math.abs(dx) > 50) show(at + (dx < 0 ? 1 : -1)); });
    requestAnimationFrame(function () { show(0); });
  }

  /* ================= 2. Issue pages (light) =================
     Nature cover photo with a curved edge, the year's issues on the curve, title + issue number,
     tabs with icons (Read & Listen · Audio only · PDF · Quiz), article cards whose number sits inside a
     progress ring, a mini player with a close button, and the full player. */
  function mins(it) { var dd = $('[data-duration]', it); if (dd && +dd.getAttribute('data-duration')) return Math.max(1, Math.round(+dd.getAttribute('data-duration') / 60)); var m = (($('.ev-meta', it) || {}).textContent || '').match(/(\d+)\s*min/); return m ? +m[1] : 0; }
  function artFrac(slug) { return (LSget('soiArtFrac', {})[slug]) || {}; }
  function setFrac(slug, id, f) { var m = LSget('soiArtFrac', {}); m[slug] = m[slug] || {}; if ((m[slug][id] || 0) < f) { m[slug][id] = Math.round(f * 100) / 100; LSset('soiArtFrac', m); } }
  function ring(n, f, done) {
    var C = 2 * Math.PI * 17, off = C * (1 - (done ? 1 : f));
    return '<span class="soi-x-ring' + (done ? ' is-done' : f > 0 ? ' is-part' : '') + '"><svg viewBox="0 0 40 40" aria-hidden="true"><circle cx="20" cy="20" r="17"/><circle class="p" cx="20" cy="20" r="17" style="stroke-dasharray:' + C.toFixed(1) + ';stroke-dashoffset:' + off.toFixed(1) + '"/></svg>' +
      '<b>' + (done ? '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12l5 5 9-10"/></svg>' : n) + '</b></span>';
  }
  var ICT = {
    read: svg('<path d="M12 6.5C10 5 7 4.5 3.5 5v13c3.5-.5 6.5 0 8.5 1.5 2-1.5 5-2 8.5-1.5V5C17 4.5 14 5 12 6.5zM12 6.5v13"/>'),
    audio: svg('<path d="M4 14v-2a8 8 0 0 1 16 0v2"/><rect x="3" y="14" width="4" height="6" rx="1.5"/><rect x="17" y="14" width="4" height="6" rx="1.5"/>'),
    pdf: svg('<path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5M9 13h6M9 17h4"/>'),
    quiz: svg('<path d="M2.5 9 12 4.5 21.5 9 12 13.5z"/><path d="M6.5 11v4.5c1.5 1.5 3.4 2.2 5.5 2.2s4-.7 5.5-2.2V11M21.5 9v5"/>')
  };
  function issuePage(meta) {
    var slug = meta.content, label = meta.getAttribute('data-label') || '', ev = $('.soi-ev');
    if (!ev || $('#soi-x-hero')) return;
    document.documentElement.classList.add('soi-x-issue');
    var head = $('.soi-issue-head'), kicker = head ? ($('.soi-kicker', head) || {}).textContent || '' : '', h1 = head ? $('h1', head) : null;
    var title = h1 && h1.firstChild ? h1.firstChild.textContent.trim() : label, num = (kicker.match(/\d+/) || [''])[0];
    var items = $$('.ev-item', ev), withAudio = items.filter(function (it) { return $('audio', it); });
    var year = (label.match(/(19|20)\d\d/) || [''])[0];
    var hero = document.createElement('section'); hero.id = 'soi-x-hero';
    hero.innerHTML = '<div class="soi-x-hph" style="background-image:url(' + nph('issue' + slug) + ')"></div>' +
      '<div class="soi-x-htop"><button type="button" class="soi-x-wbtn soi-x-hback" aria-label="Back">' + I.back + '</button><span></span>' +
      '<button type="button" class="soi-x-wbtn soi-x-hshare" aria-label="Share this issue">' + I.share + '</button><button type="button" class="soi-x-wbtn soi-x-hsave" aria-label="Save this issue on the phone">' + I.save + '</button></div>' +
      '';
    var sheet = document.createElement('div'); sheet.id = 'soi-x-sheet';
    sheet.innerHTML = '<p class="soi-x-src"><img src="/assets/brand/Peogen-logo.png" alt="">Spirit of Islam' + (year ? ' · ' + year : '') + '</p>' +
      '<div class="soi-x-trow"><h1>' + esc(title) + '</h1><span class="soi-x-badge">' + (num ? '<b>' + num + '</b><small>Issue</small>' : '') + '</span></div>' +
      '<p class="soi-x-meta">' + items.length + ' articles · ' + withAudio.length + ' to listen</p>' +
      '<div class="soi-x-ystrip"><div class="soi-x-years" aria-label="Other issues of ' + year + '"></div></div>' +
      '<div class="soi-x-tabs" role="tablist"><button type="button" role="tab" aria-selected="true" data-tab="read">' + ICT.read + 'Read &amp; Listen</button>' +
      '<button type="button" role="tab" aria-selected="false" data-tab="audio">' + ICT.audio + 'Audio only</button>' +
      '<button type="button" data-tab="quiz">' + ICT.quiz + 'Quiz</button><a class="soi-x-tpdf" href="#" hidden>' + ICT.pdf + 'PDF</a></div>' +
      '<div class="soi-x-alist" role="list" hidden></div>';
    var main = $('main') || document.body, first = $('.soi-issue') || ev;
    main.insertBefore(hero, main.firstChild);
    first.parentNode.insertBefore(sheet, first);
    var fbar = document.createElement('div'); fbar.id = 'soi-x-fbar';
    fbar.innerHTML = '<button type="button" class="soi-x-wbtn soi-x-hback" aria-label="Back">' + I.back + '</button><b>' + esc(title) + '</b><button type="button" class="soi-x-wbtn soi-x-hshare" aria-label="Share this issue">' + I.share + '</button>';
    document.body.appendChild(fbar);
    function onScroll() { fbar.classList.toggle('is-on', window.scrollY > hero.offsetHeight - 60); }
    window.addEventListener('scroll', onScroll, { passive: true }); onScroll();
    $$('.soi-x-hback').forEach(function (b) { b.addEventListener('click', function () { if (history.length > 1) history.back(); else location.href = '/index.html'; }); });
    $$('.soi-x-hshare').forEach(function (b) { b.addEventListener('click', function () { if (window.soi) window.soi.share(label, '/issues/' + slug + '/'); }); });
    $('.soi-x-hsave', hero).addEventListener('click', function () {
      var b = this; if (!window.soiApp || !window.soiApp.download) return; toast('Saving for offline…');
      window.soiApp.download(slug).then(function () { b.classList.add('is-on'); toast('Saved on this phone'); }, function () { toast('No internet – try again later'); });
    });
    if (window.soiApp) window.soiApp.manifest(false).then(function (l) {
      var same = l.filter(function (x) { return (x.period || '').indexOf(year) >= 0; }).slice(-6), it = l.filter(function (x) { return x.slug === slug; })[0];
      var MS = { January: 'Jan', February: 'Feb', March: 'Mar', April: 'Apr', May: 'May', June: 'Jun', July: 'Jul', August: 'Aug', September: 'Sep', October: 'Oct', November: 'Nov', December: 'Dec' };
      $('.soi-x-years', sheet).innerHTML = same.slice().reverse().map(function (x) {
        var m = x.period.replace(/\s*\d{4}$/, '').replace(/[A-Z][a-z]+/g, function (w) { return MS[w] || w; });
        return '<a href="/issues/' + x.slug + '/" class="soi-x-yc' + (x.slug === slug ? ' is-on' : '') + '" aria-label="' + esc(x.period) + '"><span style="background-image:url(/assets/covers/' + x.slug + '.webp)"></span><b>' + esc(m) + '</b><small>No. ' + (x.number || '') + '</small></a>';
      }).join('') + '<a href="/archive/#y' + year + '" class="soi-x-yc soi-x-yall"><span>' + svg('<path d="M4 4h3.2v16H4zM9.4 4h3.2v16H9.4zM14.6 5.1l3.1-.8 3.8 15-3.1.8z"/>') + '</span><b>All</b><small>issues</small></a>';
      var on = $('.soi-x-yc.is-on', sheet), yr = $('.soi-x-years', sheet); if (on) yr.scrollLeft = on.offsetLeft - yr.clientWidth / 2 + on.offsetWidth / 2;
      if (it && it.pdf) { var a = $('.soi-x-tpdf', sheet); a.href = abs(it.pdf); a.hidden = false; pdfHref = abs(it.pdf); }
    }).catch(function () {});
    function minsX(it) { var dd = $('[data-duration]', it); if (dd && +dd.getAttribute('data-duration')) return Math.max(1, Math.round(+dd.getAttribute('data-duration') / 60)); var m = (($('.ev-meta', it) || {}).textContent || '').match(/(\d+)\s*min/); return m ? +m[1] : 0; }
    function stat(it) { var read = (LSget('soiRead', {})[slug]) || {}, fr = artFrac(slug), p = LSget('soiProgress', null), id = it.id.replace(/^soi-/, ''), f = fr[id] || (p && p.slug === slug && p.id === id ? p.frac || 0 : 0); return { done: !!read[id] || f >= .97, f: f }; }
    function line(it) { var s = stat(it), m = mins(it); return '<span class="soi-x-im">' + (s.done ? '<em>' + svg('<path d="M5 12l5 5 9-10"/>') + 'Finished</em>' : (withAudio.indexOf(it) >= 0 ? I.head : I.book) + (m ? m + ' min' : '') + (s.f > 0 ? ' · ' + Math.round(s.f * 100) + '%' : '')) + '</span><span class="soi-x-ib"><i style="width:' + (s.done ? 100 : Math.round(s.f * 100)) + '%"></i></span>'; }
    function paint() {
      items.forEach(function (it, k) {
        var s = stat(it), key = (s.done ? 'd' : '') + Math.round(s.f * 50);
        it.setAttribute('data-x', s.done ? 'done' : s.f > 0 ? 'now' : '');
        var n = $('.ev-num', it); if (n && !n.getAttribute('data-n')) { n.setAttribute('data-n', 1); n.innerHTML = '<span class="soi-x-bign">' + ('0' + (k + 1)).slice(-2) + '</span>'; }
        var tt = $('.ev-tab-text', it), box = tt && $('.soi-x-ir', tt); if (tt && !box) { box = document.createElement('span'); box.className = 'soi-x-ir'; tt.appendChild(box); }
        if (box && box.getAttribute('data-k') !== key) { box.setAttribute('data-k', key); box.innerHTML = line(it); }
      });
      $$('.soi-x-arow', sheet).forEach(function (r) { var it = document.getElementById(r.getAttribute('data-id')), s = stat(it); r.setAttribute('data-x', s.done ? 'done' : ''); $('.soi-x-ir', r).innerHTML = line(it); });
    }
    $('.soi-x-alist', sheet).innerHTML = withAudio.map(function (it) {
      var dd = $('[data-duration]', it), d = dd ? +dd.getAttribute('data-duration') || 0 : 0;
      return '<div class="soi-x-arow" role="listitem" data-id="' + it.id + '"><span class="soi-x-bign">' + ('0' + (items.indexOf(it) + 1)).slice(-2) + '</span><span class="soi-x-at"><small>' + esc(($('.ev-kicker', it) || {}).textContent || '') + '</small><b>' + esc(($('.ev-tab-title', it) || {}).textContent || '') + '</b><span class="soi-x-ir"></span></span>' +
        '<button type="button" class="soi-x-aplay" aria-label="Play">' + I.play + '</button></div>';
    }).join('');
    paint(); setInterval(paint, 3000);
    ev.classList.add('soi-x-cards');
    /* the end of every article: where to go next (next article, the quiz, the printed magazine, all articles) */
    var pdfHref = '';
    items.forEach(function (it, k) {
      var box = $('.ev-panel-inner', it); if (!box || $('.soi-x-end', box)) return;
      var nx = items[k + 1], e = document.createElement('div'); e.className = 'soi-x-end';
      e.innerHTML = '<p class="soi-x-end-k">' + svg('<path d="M5 12l5 5 9-10"/>') + 'You reached the end of this article</p>' +
        (nx ? '<button type="button" class="soi-x-end-next" data-end="next"><small>Next article · ' + ('0' + (k + 2)).slice(-2) + '</small><b>' + esc(($('.ev-tab-title', nx) || {}).textContent || '') + '</b><span aria-hidden="true">' + I.next + '</span></button>' : '<p class="soi-x-end-last">That was the last article of this issue.</p>') +
        '<div class="soi-x-end-row"><button type="button" data-end="quiz"><span>' + svg('<path d="M3 9l9-5 9 5-9 5z"/><path d="M7 11v5c3 2 7 2 10 0v-5"/>') + '</span>Take the quiz</button>' +
        '<button type="button" data-end="pdf"><span>' + svg('<path d="M7 3h7l5 5v13H7z"/><path d="M14 3v5h5"/>') + '</span>Read the PDF</button>' +
        '<button type="button" data-end="all"><span>' + svg('<path d="M4 6h16M4 12h16M4 18h10"/>') + '</span>All articles</button></div>';
      box.appendChild(e);
      e.addEventListener('click', function (ev2) {
        var b = ev2.target.closest('[data-end]'); if (!b) return; var a = b.getAttribute('data-end');
        if (a === 'next' && nx) { var tb = $('.ev-tab', nx); if (tb) tb.click(); if (cur && !cur.paused && $('audio', nx)) playItem(nx, false); }
        else if (a === 'quiz') quiz(slug, num, title);
        else if (a === 'pdf') { if (pdfHref) location.href = pdfHref; else toast('The PDF is not available for this issue'); }
        else if (a === 'all') { var t2 = $('.ev-tab', it); if (t2 && it.classList.contains('is-open')) t2.click(); window.scrollTo({ top: sheet.offsetTop - 70, behavior: 'smooth' }); }
      });
    });
    $('.soi-x-tabs', sheet).addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) return; var t = b.getAttribute('data-tab');
      if (t === 'quiz') { quiz(slug, num, title); return; }
      $$('button[role="tab"]', this).forEach(function (x) { x.setAttribute('aria-selected', x === b ? 'true' : 'false'); });
      $('.soi-x-alist', sheet).hidden = t !== 'audio'; document.documentElement.classList.toggle('soi-x-audioonly', t === 'audio');
    });
    $('.soi-x-alist', sheet).addEventListener('click', function (e) { var r = e.target.closest('.soi-x-arow'); if (r) playItem(document.getElementById(r.getAttribute('data-id')), true); });
    player(items, withAudio, slug, title, num, label);
    if (/[?&]resume=1/.test(location.search) || /[?&]play=1/.test(location.search)) {     /* "Continue" plays straight away */
      var tgt = location.hash && document.getElementById(location.hash.slice(1));
      if (tgt && $('audio', tgt)) setTimeout(function () { playItem(tgt, false); }, 700);
    }
    else resumeHere(slug, 600);                                  /* came back to this issue while its voice was playing elsewhere */
    (function settle() {                                       /* an article opened by its link: make sure it is open and on screen,
                                                                  even when photos or fonts arrive late and push it down */
      var id = location.hash.slice(1), touched = false; if (!/^soi-/.test(id)) return;
      ['touchstart', 'wheel'].forEach(function (ev2) { window.addEventListener(ev2, function () { touched = true; }, { passive: true, once: true }); });
      [350, 900, 1700].forEach(function (ms) {
        setTimeout(function () {
          var it = document.getElementById(id); if (!it || touched) return;
          if (!it.classList.contains('is-open')) { var tb = $('.ev-tab', it); if (tb) tb.click(); }
          var r = it.getBoundingClientRect(); if (r.top > innerHeight - 80 || r.bottom < 80) window.scrollTo(0, window.scrollY + r.top - 72);   /* only when it is off screen */
        }, ms);
      });
    })();
    if (/[#&?]soi-quiz|quiz=1/.test(location.hash + location.search)) setTimeout(function () { quiz(slug, num, title); }, 300);
  }

  /* ----- the player. The page's own player makes the sound (one Audio element); this follows it and drives it ----- */
  var cur = null, openFull = function () {}, playItem = function () {};
  function plph(slug, k, small) { return '/assets/photos/n/' + take('card' + slug + k) + (small ? '-s' : '') + '.webp'; }
  function player(items, withAudio, slug, issueTitle, num, label) {
    var cover = remote() + '/assets/covers/' + slug + '.webp';
    var mini = document.createElement('div'); mini.id = 'soi-x-mini'; mini.className = 'soi-x-live'; mini.hidden = true;
    mini.innerHTML = '<div class="soi-x-lv1"><span class="soi-x-ldot"></span><b class="soi-x-lst">Listening now</b><span class="soi-x-left"></span><button type="button" class="soi-x-auto" aria-pressed="' + (LSget('soiAutoplay', 1) ? 'true' : 'false') + '"><i></i>Autoplay</button><button type="button" class="soi-x-mx" aria-label="Stop and close">' + I.close + '</button></div>' +
      '<div class="soi-x-cd" hidden><span>Next in <b>3</b> s · <em></em></span><button type="button" class="soi-x-nnow">Play now</button><button type="button" class="soi-x-nno">Cancel</button></div>' +
      '<div class="soi-x-lv2"><span class="soi-x-mcv" style="background-image:url(/assets/covers/' + slug + '.webp)"></span><span class="soi-x-mt"><b></b><small></small></span>' +
      '<button type="button" class="soi-x-mpp" aria-label="Play or pause"><svg class="soi-x-mring" viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="24" r="21"/><circle class="p" cx="24" cy="24" r="21"/></svg><span>' + I.pause + '</span></button></div>' +
      '<div class="soi-x-steps">' + withAudio.map(function () { return '<i><b></b></i>'; }).join('') + '</div>';
    var full = document.createElement('div'); full.id = 'soi-x-full'; full.hidden = true;
    full.innerHTML = '<div class="soi-x-pbg"></div>' +
      '<div class="soi-x-ftop"><button type="button" class="soi-x-fclose" aria-label="Close player">' + I.down + '</button><small>' + (num ? 'Issue ' + num + ' · ' : '') + esc(issueTitle) + '</small><button type="button" class="soi-x-fshare" aria-label="Share">' + I.share + '</button></div>' +
      '<div class="soi-x-lyr" aria-live="polite"><div class="soi-x-lyr-in"></div></div>' +
      '<div class="soi-x-car"><div class="soi-x-car-in"></div></div>' +
      '<div class="soi-x-ft"><small></small><b></b><span></span></div>' +
      '<button type="button" class="soi-x-readbtn" aria-pressed="false"><span class="soi-x-rb-ic">' + svg('<path d="M4 6h16M4 10h16M4 14h10M4 18h7"/>') + '</span><span class="soi-x-rb-t"><b>Read along</b><small>See the words as they are spoken</small></span><i class="soi-x-sw"></i></button>' +
      '<div class="soi-x-prog"><input type="range" class="soi-x-seek" min="0" max="1000" value="0" aria-label="Position"><div class="soi-x-times"><span>0:00</span><span>0:00</span></div></div>' +
      '<div class="soi-x-ctl"><button type="button" class="soi-x-prev" aria-label="Previous article">' + svg('<path d="M18 6 9 12l9 6zM6 6v12"/>') + '</button><button type="button" class="soi-x-b15" aria-label="Back 15 seconds">' + svg('<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>') + '<i>15</i></button>' +
      '<button type="button" class="soi-x-big" aria-label="Play or pause">' + I.pause + '</button><button type="button" class="soi-x-f15" aria-label="Forward 15 seconds">' + svg('<path d="M21 12a9 9 0 1 1-3-6.7L21 8"/><path d="M21 3v5h-5"/>') + '<i>15</i></button>' +
      '<button type="button" class="soi-x-next" aria-label="Next article">' + svg('<path d="m6 6 9 6-9 6zM18 6v12"/>') + '</button></div>' +
      '<div class="soi-x-row"><button type="button" class="soi-x-speed"><b>1×</b><small>Speed</small></button><button type="button" class="soi-x-timer"><b>' + svg('<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 2M9 2h6"/>') + '</b><small>Sleep</small></button><button type="button" class="soi-x-goto"><b>' + svg('<path d="M12 6.5C10 5 7 4.5 3.5 5v13c3.5-.5 6.5 0 8.5 1.5 2-1.5 5-2 8.5-1.5V5C17 4.5 14 5 12 6.5zM12 6.5v13"/>') + '</b><small>Article</small></button></div>' +
      '';
    document.body.appendChild(mini); document.body.appendChild(full);
    var sh = document.createElement('div'); sh.className = 'soi-x-sheet2'; sh.hidden = true; sh.innerHTML = '<div class="soi-x-sh-in"><b class="soi-x-sh-t"></b><div class="soi-x-sh-opts"></div></div>'; document.body.appendChild(sh);
    var curItem = null, sents = [], lastS = -1;
    $('.soi-x-car-in', full).innerHTML = withAudio.map(function (it, k) {
      return '<button type="button" class="soi-x-card" data-k="' + k + '" aria-label="' + esc(($('.ev-tab-title', it) || {}).textContent || '') + '"><span class="soi-x-cimg" style="background-image:url(' + plph(slug, k, true) + ')"></span>' +
        '<span class="soi-x-cnum">' + ('0' + (items.indexOf(it) + 1)).slice(-2) + '</span></button>';
    }).join('');
    function idOfSrc(src) { var it = null; withAudio.some(function (x) { var a = $('audio', x), s = a && (a.getAttribute('src') || ''); if (s && src && (src === s || src.split('/').pop() === s.split('/').pop())) { it = x; return true; } }); return it; }
    function place() {
      var k = withAudio.indexOf(curItem);
      $$('.soi-x-card', full).forEach(function (c, j) { var d = j - k; c.style.setProperty('--d', d); c.classList.toggle('is-on', d === 0); c.hidden = Math.abs(d) > 2; });
      $('.soi-x-pbg', full).style.backgroundImage = 'url(' + plph(slug, Math.max(0, k)) + ')';
    }
    function info() {
      if (!curItem) return;
      var t = ($('.ev-tab-title', curItem) || {}).textContent || '', k = ($('.ev-kicker', curItem) || {}).textContent || '', who = (($('.ev-meta span', curItem) || {}).textContent || '');
      $('.soi-x-mt b', mini).textContent = t; $('.soi-x-mt small', mini).textContent = 'Article ' + (items.indexOf(curItem) + 1) + ' of ' + items.length + (num ? ' · Issue ' + num : ''); $('.soi-x-ft b', full).textContent = t; $('.soi-x-ft small', full).textContent = k;
      $('.soi-x-ft span', full).textContent = (who && !/min/.test(who) ? who + ' · ' : '') + 'Article ' + (items.indexOf(curItem) + 1) + ' of ' + items.length;
      sents = $$('.ev-content .ev-s[data-t]', curItem).map(function (s) { return { t: +s.getAttribute('data-t'), x: s.textContent }; }); lastS = -1;
      place(); lyrics(true);
      try {                                                   /* lock screen: article title and the issue cover */
        if ('mediaSession' in navigator && window.MediaMetadata) setTimeout(function () { navigator.mediaSession.metadata = new MediaMetadata({ title: t, artist: 'Spirit of Islam', album: (num ? 'Issue ' + num + ' · ' : '') + label, artwork: [{ src: cover, sizes: '600x850', type: 'image/webp' }] }); }, 80);
      } catch (e) {}
    }
    function lyrics(force) {
      if (!cur || !full.classList.contains('is-read')) return;
      if (!sents.length) { $('.soi-x-lyr-in', full).innerHTML = '<p class="is-on">The words of this article appear here as they are read.</p>'; return; }
      var t = cur.currentTime + 0.45 * (cur.playbackRate || 1), k = 0; for (var i = 0; i < sents.length; i++) { if (sents[i].t <= t) k = i; else break; }
      if (k === lastS && !force) return; lastS = k;
      var from = Math.max(0, k - 1);
      $('.soi-x-lyr-in', full).innerHTML = sents.slice(from, k + 4).map(function (s, j) { return '<p class="' + (from + j === k ? 'is-on' : from + j < k ? 'is-past' : '') + '">' + esc(s.x) + '</p>'; }).join('');
    }
    var seeking = false;
    function tick() {
      if (!cur) return; var d = isFinite(cur.duration) ? cur.duration : 0, p = d ? cur.currentTime / d : 0;
      var RC = 2 * Math.PI * 21; $('.soi-x-mring .p', mini).style.strokeDasharray = RC; $('.soi-x-mring .p', mini).style.strokeDashoffset = RC * (1 - p);
      $('.soi-x-left', mini).textContent = d ? Math.max(1, Math.ceil((d - cur.currentTime) / 60)) + ' min left' : '';
      var ka = withAudio.indexOf(curItem); $$('.soi-x-steps i', mini).forEach(function (s, j) { var fr2 = artFrac(slug)[withAudio[j].id.replace(/^soi-/, '')] || 0; $('b', s).style.width = (j === ka ? p * 100 : fr2 >= .97 ? 100 : fr2 * 100) + '%'; s.classList.toggle('is-cur', j === ka); });
      b2tick(p);
      if (curItem && p > 0) setFrac(slug, curItem.id.replace(/^soi-/, ''), p > .97 ? 1 : p);
      if (!full.hidden) {
        var seek = $('.soi-x-seek', full);
        if (!seeking) { seek.value = Math.round(p * 1000); seek.style.setProperty('--p', (p * 100) + '%'); }
        var ts = $$('.soi-x-times span', full); ts[0].textContent = mmss(cur.currentTime); ts[1].textContent = d ? '-' + mmss(d - cur.currentTime) : '';
        lyrics();
      }
    }
    function state() {
      var on = !!(cur && !cur.paused && !cur.ended);
      if (mini.getAttribute('data-on') !== String(on)) { mini.setAttribute('data-on', on); $('.soi-x-mpp span', mini).innerHTML = on ? I.pause : I.play; $('.soi-x-big', full).innerHTML = on ? I.pause : I.play; $('.soi-x-lst', mini).textContent = on ? 'Listening now' : 'Paused'; }
      $$('.soi-x-b2').forEach(function (c) { var mine = c.closest('.ev-item') === curItem; c.classList.toggle('is-playing', mine && on); var pb = $('.soi-x-b2p', c); if (pb.getAttribute('data-on') !== String(mine && on)) { pb.setAttribute('data-on', mine && on); pb.innerHTML = mine && on ? I.pause : I.play; } });
      full.classList.toggle('is-playing', on);
    }
    var bound = [];
    function adopt(a) {
      if (!a || a.tagName !== 'AUDIO') return;
      var it = a.closest ? a.closest('.ev-item') : null; it = it || idOfSrc(a.currentSrc || a.src); if (!it) return;
      if (cur && cur !== a && !cur.paused) cur.pause();
      cur = a; if (curItem !== it) { curItem = it; info(); }
      mini.hidden = false; mini.style.display = ''; document.body.classList.add('soi-x-has-mini');
      var rt = LSget('soiRate', 1); if (rt !== 1 && a.playbackRate !== rt) a.playbackRate = rt;
      var nowSave = function () { if (a !== cur || !curItem) return; saveNow({ slug: slug, id: curItem.id.replace(/^soi-/, ''), title: ($('.ev-tab-title', curItem) || {}).textContent || '', label: (num ? 'Issue ' + num + ' · ' : '') + label, src: a.currentSrc || a.src, t: a.currentTime, dur: isFinite(a.duration) ? a.duration : 0, playing: !a.paused && !a.ended }); };
      if (!a.soiNowBound) { a.soiNowBound = 1; ['play', 'pause', 'ended'].forEach(function (ev) { a.addEventListener(ev, nowSave); }); a.addEventListener('timeupdate', function () { if (Math.floor(a.currentTime) % 3 === 0) nowSave(); }); window.addEventListener('pagehide', nowSave); }
      sessionStorage.removeItem('soiNowX'); var rb = $('#soi-x-resume'); if (rb) rb.remove();
      if (bound.indexOf(a) < 0) { bound.push(a); ['play', 'pause', 'ended', 'playing', 'waiting'].forEach(function (n) { a.addEventListener(n, function () { if (a === cur) state(); }); }); a.addEventListener('timeupdate', function () { if (a === cur) tick(); }); a.addEventListener('ended', function () { if (a === cur && LSget('soiAutoplay', 1) && LSget('soiAutoNext', 1)) countdown(); }); }
      state(); tick();
    }
    document.addEventListener('play', function (e) { adopt(e.target); }, true);
    document.addEventListener('soi-audio-play', function (e) { adopt(e.detail); });
    setInterval(function () { if (cur) { state(); if (!document.hidden) tick(); } }, 700);
    (function raf() { if (cur && !cur.paused && full.classList.contains('is-read') && !full.hidden) lyrics(); requestAnimationFrame(raf); })();    /* keeps the buttons true even when the lock screen controls are used */
    function sitePlay(it) {                                   /* press the article's own play button, so the page player, the lock screen and progress stay in step */
      var b = $('.ev-pl-play', it); if (b) { b.click(); return true; }
      var a = $('audio', it); if (a) { a.play().catch(function () { toast('Audio needs internet'); }); return true; }
      return false;
    }
    playItem = function (it, show) { if (!it) return; if (cur && !cur.paused) cur.pause(); curItem = it; info(); sitePlay(it); mini.hidden = false; mini.style.display = ''; document.body.classList.add('soi-x-has-mini'); if (show) openFull(); };
    openFull = function () { full.hidden = false; document.documentElement.classList.add('soi-x-lock'); requestAnimationFrame(function () { full.classList.add('is-open'); }); place(); tick(); lyrics(true); };
    function btn(sel, fn) { $(sel, full).addEventListener('click', fn); }
    function toggle() { if (!cur) { if (curItem) sitePlay(curItem); return; } if (cur.paused) cur.play().catch(function () {}); else cur.pause(); setTimeout(state, 60); }
    $('.soi-x-mpp', mini).addEventListener('click', function (e) { e.stopPropagation(); toggle(); });
    $('.soi-x-mx', mini).addEventListener('click', function (e) { e.preventDefault(); e.stopPropagation(); if (cur) cur.pause(); mini.hidden = true; mini.style.display = 'none'; document.body.classList.remove('soi-x-has-mini'); });
    mini.addEventListener('click', function (e) { if (!e.target.closest('button')) openFull(); });
    function close() { full.classList.remove('is-open'); document.documentElement.classList.remove('soi-x-lock'); setTimeout(function () { full.hidden = true; }, 350); }
    btn('.soi-x-fclose', close);
    btn('.soi-x-big', toggle);
    btn('.soi-x-b15', function () { if (cur) cur.currentTime = Math.max(0, cur.currentTime - 15); });
    btn('.soi-x-f15', function () { if (cur) cur.currentTime = Math.min(cur.duration || 0, cur.currentTime + 15); });
    btn('.soi-x-prev', function () { jump(-1); }); btn('.soi-x-next', function () { jump(1); });
    btn('.soi-x-readbtn', function () { var on = full.classList.toggle('is-read'); this.setAttribute('aria-pressed', on); LSset('soiReadAlong', on ? 1 : 0); lastS = -1; lyrics(true); });
    if (LSget('soiReadAlong', 0)) { full.classList.add('is-read'); $('.soi-x-readbtn', full).setAttribute('aria-pressed', 'true'); }
    btn('.soi-x-goto', function () { close(); var rt = $('.soi-x-tabs [data-tab="read"]'); if (rt && rt.getAttribute('aria-selected') !== 'true') rt.click(); if (curItem) setTimeout(function () { var tab = $('.ev-tab', curItem); if (tab && tab.getAttribute('aria-expanded') !== 'true') tab.click(); var to = function () { if (curItem) window.scrollTo({ top: window.scrollY + curItem.getBoundingClientRect().top - 72, behavior: 'smooth' }); }; to(); setTimeout(to, 650); }, 360); });
    btn('.soi-x-fshare', function () { if (window.soi && curItem) window.soi.share(($('.ev-tab-title', curItem) || {}).textContent || issueTitle, '/issues/' + slug + '/#' + curItem.id); });
    /* a small sheet for Speed and Sleep, with words, so nobody has to guess what "1×" means */
    var sleepT = null;
    function choose(title, opts, onPick) {
      $('.soi-x-sh-t', sh).textContent = title;
      $('.soi-x-sh-opts', sh).innerHTML = opts.map(function (o, k) { return '<button type="button" data-k="' + k + '" aria-pressed="' + !!o[2] + '"><b>' + o[0] + '</b><small>' + o[1] + '</small></button>'; }).join('');
      sh.hidden = false; requestAnimationFrame(function () { sh.classList.add('is-open'); });
      sh.onclick = function (e) { var b = e.target.closest('button'); if (b) onPick(+b.getAttribute('data-k')); if (b || e.target === sh) { sh.classList.remove('is-open'); setTimeout(function () { sh.hidden = true; }, 250); } };
    }
    function speed() {
      var r = cur ? cur.playbackRate : 1, S = [[.75, 'Slower'], [1, 'Normal'], [1.25, 'A little faster'], [1.5, 'Faster'], [2, 'Twice as fast']];
      choose('Reading speed', S.map(function (x) { return [x[0] + '×', x[1], x[0] === r]; }), function (k) { LSset('soiRate', S[k][0]); if (cur) cur.playbackRate = S[k][0]; $('.soi-x-speed b', full).textContent = S[k][0] + '×'; $$('.soi-x-b2s').forEach(function (b) { b.innerHTML = '<b>' + S[k][0] + '×</b> Speed'; }); });
    }
    btn('.soi-x-speed', speed);
    function sleep() {
      var T = [[0, 'Off'], [10, '10 minutes'], [20, '20 minutes'], [30, '30 minutes'], [-1, 'End of this article']];
      choose('Sleep timer', T.map(function (x) { return [x[1], x[0] > 0 ? 'Stop playing after ' + x[1] : x[0] < 0 ? 'Stop when this article ends' : 'Keep playing', false]; }), function (k) {
        clearTimeout(sleepT); LSset('soiAutoNext', T[k][0] < 0 ? 0 : 1); var bt = $('.soi-x-timer', full); bt.classList.toggle('is-on', T[k][0] !== 0);
        if (T[k][0] > 0) { sleepT = setTimeout(function () { if (cur) cur.pause(); bt.classList.remove('is-on'); }, T[k][0] * 60000); toast('Stops in ' + T[k][1]); }
        else if (T[k][0] < 0) toast('Stops at the end of this article');
      });
    }
    btn('.soi-x-timer', sleep);
    /* B2: a sound-wave card inside every opened article that has a recording */
    function b2tick(p) { if (!curItem) return; var c = $('.soi-x-b2', curItem); if (!c) return; $$('.soi-x-b2w i', c).forEach(function (w, j, all) { w.classList.toggle('on', j / all.length < p); }); $('.soi-x-b2t', c).textContent = mmss(cur.currentTime) + (isFinite(cur.duration) ? ' / ' + mmss(cur.duration) : ''); }
    withAudio.forEach(function (it) {
      var spot = $('.ev-pl-spot', it); if (!spot || $('.soi-x-b2', it)) return;
      var c = document.createElement('div'); c.className = 'soi-x-b2';
      c.innerHTML = '<div class="soi-x-b2w">' + Array.apply(null, Array(32)).map(function (_, k) { return '<i style="height:' + (7 + Math.round(24 * Math.abs(Math.sin(k * 1.3 + it.id.length) * Math.cos(k * .5)))) + 'px"></i>'; }).join('') + '</div>' +
        '<div class="soi-x-b2c"><button type="button" class="soi-x-b2b" aria-label="Back 15 seconds">' + svg('<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>') + '<i>15</i></button><button type="button" class="soi-x-b2p" aria-label="Play or pause">' + I.play + '</button>' +
        '<button type="button" class="soi-x-b2f" aria-label="Forward 15 seconds">' + svg('<path d="M21 12a9 9 0 1 1-3-6.7L21 8"/><path d="M21 3v5h-5"/>') + '<i>15</i></button></div><span class="soi-x-b2t">' + (mins(it) ? mins(it) + ' min to listen' : '') + '</span>' +
        '<div class="soi-x-b2ch"><button type="button" class="soi-x-b2r" aria-pressed="' + (localStorage.getItem('soiAudioFollow') !== '0') + '">' + svg('<path d="M4 6h16M4 10h16M4 14h10M4 18h7"/>') + 'Read along</button><button type="button" class="soi-x-b2s"><b>' + LSget('soiRate', 1) + '×</b> Speed</button><button type="button" class="soi-x-b2z">' + svg('<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 2M9 2h6"/>') + 'Sleep</button></div>';
      spot.insertBefore(c, spot.firstChild);
      c.addEventListener('click', function (e) {
        var b = e.target.closest('button'); if (!b) return; var mine = curItem === it && cur;
        if (b.classList.contains('soi-x-b2p')) { if (mine) toggle(); else playItem(it, false); }
        else if (b.classList.contains('soi-x-b2b')) { if (mine) cur.currentTime = Math.max(0, cur.currentTime - 15); }
        else if (b.classList.contains('soi-x-b2f')) { if (mine) cur.currentTime = Math.min(cur.duration || 0, cur.currentTime + 15); }
        else if (b.classList.contains('soi-x-b2r')) {               /* follow the words here, on this page */
          var on = !(localStorage.getItem('soiAudioFollow') !== '0'), o = $('.ev-pl-o-follow', it);
          if (o) o.click(); else try { localStorage.setItem('soiAudioFollow', on ? '1' : '0'); } catch (x) {}
          $$('.soi-x-b2r').forEach(function (r) { r.setAttribute('aria-pressed', on); });
          toast(on ? 'Read along on: the page follows the voice' : 'Read along off');
          if (on && !mine) playItem(it, false);
        }
        else if (b.classList.contains('soi-x-b2s')) speed();
        else if (b.classList.contains('soi-x-b2z')) sleep();
      });
    });
    var cdT = null;
    function countdown() {                                   /* autoplay: the next article starts after 3 seconds, or now */
      var k = withAudio.indexOf(curItem) + 1, nx = withAudio[k], box = $('.soi-x-cd', mini); if (!nx) return;
      var n = 3; $('em', box).textContent = ($('.ev-tab-title', nx) || {}).textContent || ''; $('b', box).textContent = n; box.hidden = false;
      clearInterval(cdT); cdT = setInterval(function () { n--; $('b', box).textContent = n; if (n <= 0) { clearInterval(cdT); box.hidden = true; playItem(nx, false); } }, 1000);
    }
    mini.addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) return;
      if (b.classList.contains('soi-x-auto')) { e.stopPropagation(); var on = !LSget('soiAutoplay', 1); LSset('soiAutoplay', on ? 1 : 0); b.setAttribute('aria-pressed', on); toast(on ? 'Autoplay on: the next article plays after 3 seconds' : 'Autoplay off'); }
      else if (b.classList.contains('soi-x-nnow')) { e.stopPropagation(); clearInterval(cdT); $('.soi-x-cd', mini).hidden = true; jump(1); }
      else if (b.classList.contains('soi-x-nno')) { e.stopPropagation(); clearInterval(cdT); $('.soi-x-cd', mini).hidden = true; }
    }, true);
    function jump(dir) { var k = withAudio.indexOf(curItem) + dir; if (withAudio[k]) playItem(withAudio[k], false); }
    $('.soi-x-car-in', full).addEventListener('click', function (e) { var c = e.target.closest('.soi-x-card'); if (!c) return; var k = +c.getAttribute('data-k'); if (withAudio[k] !== curItem) playItem(withAudio[k], false); });
    var seek = $('.soi-x-seek', full);
    seek.addEventListener('input', function () { seeking = true; seek.style.setProperty('--p', seek.value / 10 + '%'); });
    seek.addEventListener('change', function () { seeking = false; if (cur && cur.duration) cur.currentTime = seek.value / 1000 * cur.duration; });
    var x0 = null, y0 = null;
    full.addEventListener('touchstart', function (e) { if (e.target.closest('input,.soi-x-lyr')) { x0 = null; return; } x0 = e.touches[0].clientX; y0 = e.touches[0].clientY; }, { passive: true });
    full.addEventListener('touchend', function (e) {
      if (x0 == null) return; var dx = e.changedTouches[0].clientX - x0, dy = e.changedTouches[0].clientY - y0; x0 = null;
      if (dy > 110 && Math.abs(dx) < 60) close(); else if (Math.abs(dx) > 60 && Math.abs(dx) > Math.abs(dy) && e.target.closest('.soi-x-car')) jump(dx < 0 ? 1 : -1);
    });
  }

  /* ================= the quiz: lesson cards (C1), the dove asks (C2), timer · streak · gems (C3) =================
     Uses the issue's own questions (the QUESTIONS list inside the page), one per screen. */
  function quizData() {
    var src = $$('script').map(function (x) { return x.textContent; }).filter(function (t) { return t.indexOf('var QUESTIONS') >= 0; })[0];
    if (!src) return null;
    var a = src.indexOf('[', src.indexOf('var QUESTIONS')), depth = 0, i = a, q = null, inS = null;
    for (; i < src.length; i++) {                                     /* find the matching ] (strings may hold brackets) */
      var ch = src[i];
      if (inS) { if (ch === '\\') { i++; continue; } if (ch === inS) inS = null; continue; }
      if (ch === "'" || ch === '"') { inS = ch; continue; }
      if (ch === '[') depth++; else if (ch === ']') { depth--; if (!depth) break; }
    }
    try { q = new Function('return ' + src.slice(a, i + 1))(); } catch (e) { q = null; }
    var sec = +((src.match(/var SECONDS\s*=\s*(\d+)/) || [])[1] || 30);
    return q && q.length ? { q: q, sec: sec } : null;
  }
  function quiz(slug, num, title) {
    var D = quizData(); if (!D) { var inv = $('#soi-quiz .z-invite'); if (inv) { inv.click(); $('#soi-quiz').scrollIntoView(); } return; }
    var Q = D.q, SEC = D.sec, at = 0, score = 0, streak = 0, best = 0, gems = 0, left = SEC, tmr = null, locked = false, answers = [];
    var DOVE = '<span class="soi-q-dove"><img src="/assets/brand/Peogen-logo.png" alt=""></span>';
    var box = document.createElement('section'); box.id = 'soi-x-quiz'; box.setAttribute('role', 'dialog'); box.setAttribute('aria-label', 'Quiz');
    document.body.appendChild(box); document.documentElement.classList.add('soi-x-lock');
    function close() { clearInterval(tmr); box.classList.add('is-out'); document.documentElement.classList.remove('soi-x-lock'); setTimeout(function () { box.remove(); }, 350); }
    function head() {
      return '<div class="soi-q-top"><button type="button" class="soi-q-x" aria-label="Close quiz">' + I.close + '</button><div class="soi-q-seg">' + Q.map(function (_, k) { return '<i class="' + (k < at ? (answers[k] ? 'ok' : 'no') : k === at ? 'cur' : '') + '"></i>'; }).join('') + '</div></div>' +
        '<div class="soi-q-stats"><span class="soi-q-chip">🔥 ' + streak + '</span><span class="soi-q-chip">💎 ' + gems + '</span><span class="soi-q-tm"><svg viewBox="0 0 40 40"><circle cx="20" cy="20" r="17"/><circle class="p" cx="20" cy="20" r="17"/></svg><b>' + Math.ceil(left) + '</b></span><span class="soi-q-n">' + (at + 1) + ' / ' + Q.length + '</span></div>';
    }
    function intro() {
      var prev = (LSget('soiQuizBest', {})[slug]);
      box.innerHTML = '<div class="soi-q-top"><button type="button" class="soi-q-x" aria-label="Close quiz">' + I.close + '</button><b class="soi-q-tt">Quiz · ' + esc(title) + '</b></div>' +
        '<div class="soi-q-chat"><div class="soi-q-b">' + DOVE + '<p>Assalamu alaikum! Here are <b>' + Q.length + ' short questions</b> from ' + (num ? 'Issue ' + num : 'this issue') + '.</p></div>' +
        '<div class="soi-q-b">' + DOVE + '<p>You have ' + SEC + ' seconds for each. A right answer earns <b>10 gems</b>, and three in a row add a bonus.</p></div>' +
        (prev != null ? '<div class="soi-q-b">' + DOVE + '<p>Your best so far: <b>' + prev + ' of ' + Q.length + '</b>. Shall we try again?</p></div>' : '') + '</div>' +
        '<div class="soi-q-foot"><button type="button" class="soi-q-go">Begin the quiz</button></div>';
    }
    function ask() {
      locked = false; left = SEC;
      var q = Q[at];
      box.innerHTML = head() + '<div class="soi-q-body"><div class="soi-q-b soi-q-ask">' + DOVE + '<div><small>From “' + esc(q.article || '') + '”</small><p>' + esc(q.q) + '</p></div></div>' +
        '<div class="soi-q-opts">' + q.options.map(function (o, k) { return '<button type="button" class="soi-q-o" data-k="' + k + '"><span class="soi-q-l">' + 'ABCD'[k] + '</span><span class="soi-q-ot">' + esc(o[0]) + '</span></button>'; }).join('') + '</div>' +
        '<div class="soi-q-reply"></div></div><div class="soi-q-foot"><button type="button" class="soi-q-go" disabled>Check</button></div>';
      var C = 2 * Math.PI * 17, p = $('.soi-q-tm .p', box); p.style.strokeDasharray = C;
      clearInterval(tmr); var t0 = Date.now();
      tmr = setInterval(function () {
        left = Math.max(0, SEC - (Date.now() - t0) / 1000); p.style.strokeDashoffset = C * (1 - left / SEC); $('.soi-q-tm b', box).textContent = Math.ceil(left);
        $('.soi-q-tm', box).classList.toggle('is-low', left <= 10); if (left <= 0) { clearInterval(tmr); answer(-1); }
      }, 200);
    }
    function answer(k) {
      if (locked) return; locked = true; clearInterval(tmr);
      var q = Q[at], ok = k === q.answer; answers[at] = ok;
      if (ok) { score++; streak++; best = Math.max(best, streak); var g = 10 + (streak % 3 === 0 ? 10 : 0); gems += g; } else streak = 0;
      $$('.soi-q-o', box).forEach(function (b, j) { b.disabled = true; b.classList.toggle('is-ok', j === q.answer); b.classList.toggle('is-no', j === k && !ok); if (j === q.answer) b.insertAdjacentHTML('beforeend', '<em>' + svg('<path d="M5 12l5 5 9-10"/>') + '</em>'); });
      var why = k >= 0 ? q.options[k][1] : '', link = q.link ? '/issues/' + slug + '/#' + q.link : '';
      $('.soi-q-reply', box).innerHTML = '<div class="soi-q-b ' + (ok ? 'is-ok' : 'is-no') + '">' + DOVE + '<div><b>' + (ok ? (['Masha’Allah, right!', 'Well done!', 'Correct!'][at % 3]) + ' +' + (10 + (streak % 3 === 0 && ok ? 10 : 0)) + ' 💎' : k < 0 ? 'Time is up.' : 'Not quite.') + '</b>' +
        '<p>' + esc(ok ? (q.rationale || why) : (why ? why + ' ' : '') + (q.rationale ? q.rationale : '')) + '</p>' + (link ? '<a href="' + link + '" class="soi-q-src">' + I.book + 'Read it in the article' + (q.page ? ' · page ' + q.page : '') + '</a>' : '') + '</div></div>';
      $$('.soi-q-chip', box)[0].textContent = '🔥 ' + streak; $$('.soi-q-chip', box)[1].textContent = '💎 ' + gems;
      var go = $('.soi-q-go', box); go.disabled = false; go.textContent = at < Q.length - 1 ? 'Continue' : 'See my result'; go.classList.add(ok ? 'is-ok' : 'is-no');
      setTimeout(function () { var r = $('.soi-q-reply', box); if (r) r.scrollIntoView({ behavior: 'smooth', block: 'nearest' }); }, 60);
    }
    function result() {
      var C = 2 * Math.PI * 52, pct = score / Q.length, b = LSget('soiQuizBest', {}); b[slug] = Math.max(b[slug] || 0, score); LSset('soiQuizBest', b);
      LSset('soiGems', LSget('soiGems', 0) + gems); LSset('soiQuizDay', new Date().toISOString().slice(0, 10));
      var msg = pct >= .9 ? 'Masha’Allah! Excellent.' : pct >= .6 ? 'Very good, well done.' : pct >= .3 ? 'A good start. Read again and try once more.' : 'Every reading teaches something. Try again.';
      box.innerHTML = '<div class="soi-q-top"><button type="button" class="soi-q-x" aria-label="Close quiz">' + I.close + '</button><b class="soi-q-tt">Your result</b></div>' +
        '<div class="soi-q-res"><div class="soi-q-conf">' + Array.apply(null, Array(18)).map(function (_, k) { return '<i style="left:' + (k * 37 % 100) + '%;animation-delay:' + (k % 6) * .25 + 's;background:' + ['#D4CC73', '#EA3451', '#7FA7B5', '#204E60'][k % 4] + '"></i>'; }).join('') + '</div>' +
        '<span class="soi-q-ring"><svg viewBox="0 0 120 120"><circle cx="60" cy="60" r="52"/><circle class="p" cx="60" cy="60" r="52" style="stroke-dasharray:' + C + ';stroke-dashoffset:' + C * (1 - pct) + '"/></svg><b>' + score + '<small>/' + Q.length + '</small></b></span>' +
        '<div class="soi-q-b">' + DOVE + '<p><b>' + msg + '</b><br>You earned <b>' + gems + ' gems</b>' + (best >= 3 ? ' and your best run was <b>' + best + ' in a row</b>' : '') + '.</p></div>' +
        '<div class="soi-q-sum">' + Q.map(function (q, k) { return '<span class="' + (answers[k] ? 'ok' : 'no') + '">' + (k + 1) + '</span>'; }).join('') + '</div></div>' +
        '<div class="soi-q-foot is-2"><button type="button" class="soi-q-share">' + I.share + 'Share my score</button><button type="button" class="soi-q-again">Try again</button><button type="button" class="soi-q-go">Back to the issue</button></div>';
    }
    box.addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) { if (e.target.closest('.soi-q-src')) close(); return; }
      if (b.classList.contains('soi-q-x')) close();
      else if (b.classList.contains('soi-q-o')) { $$('.soi-q-o', box).forEach(function (x) { x.classList.toggle('is-sel', x === b); }); var g = $('.soi-q-go', box); g.disabled = false; g.setAttribute('data-k', b.getAttribute('data-k')); }
      else if (b.classList.contains('soi-q-again')) { at = score = streak = best = gems = 0; answers = []; ask(); }
      else if (b.classList.contains('soi-q-share')) { if (window.soi) window.soi.share('I scored ' + score + ' of ' + Q.length + ' in the Spirit of Islam quiz' + (num ? ' (Issue ' + num + ')' : ''), '/issues/' + slug + '/#soi-quiz'); }
      else if (b.classList.contains('soi-q-go')) {
        if (!$('.soi-q-opts', box)) { if ($('.soi-q-res', box)) close(); else { at = 0; ask(); } return; }
        if (!locked) { var k = b.getAttribute('data-k'); if (k != null) answer(+k); return; }
        if (at < Q.length - 1) { at++; ask(); } else result();
      }
    });
    intro();
  }

  /* ================= 3. Quotes (app): stacked cards to swipe, Random, search, categories ================= */
  var QD = null;
  function qdata() { return QD || (QD = fetch('/assets/quotes.json').then(function (r) { return r.json(); })); }
  function quotesPage(asOverlay) {
    if ($('#soi-x-q3')) return;
    var box = document.createElement('section'); box.id = 'soi-x-q3'; if (asOverlay) box.className = 'is-overlay';
    box.innerHTML = '<div class="soi-q3-top"><button type="button" class="soi-x-wbtn soi-q3-back" aria-label="Back">' + I.back + '</button>' +
      '<div class="soi-q3-h"><h1>Quotes</h1><p>Read · Listen · Reflect · Share</p></div><button type="button" class="soi-x-wbtn soi-q3-rand" aria-label="A random quote">' + I.shuffle + '</button></div>' +
      '<label class="soi-q3-search">' + svg('<circle cx="11" cy="11" r="7"/><path d="m20.5 20.5-4.5-4.5"/>') + '<input type="search" placeholder="Search 1,700+ quotes" aria-label="Search quotes"><button type="button" class="soi-q3-clr" hidden aria-label="Clear">' + I.close + '</button></label>' +
      '<div class="soi-q3-cats" role="tablist"></div>' +
      '<div class="soi-q3-stage"><div class="soi-q3-stack"></div>' +
      '<div class="soi-q3-nav"><button type="button" class="soi-q3-prev" aria-label="Previous quote">' + I.prev + '</button><span class="soi-q3-pos"></span><button type="button" class="soi-q3-next" aria-label="Next quote">' + I.next + '</button></div>' +
      '<p class="soi-q3-hint"' + (LSget('soiQ3Swiped', 0) ? ' hidden' : '') + '><span class="soi-q3-hand">' + svg('<path d="M9 11V5.5a1.5 1.5 0 0 1 3 0V11m0-1.5a1.5 1.5 0 0 1 3 0V11m0-.5a1.5 1.5 0 0 1 3 0V15a6 6 0 0 1-6 6h-.6a6 6 0 0 1-4.9-2.5L4 15.4a1.5 1.5 0 0 1 2.3-1.9L9 16"/>') + '</span>Swipe the card for the next quote</p></div>' +
      '<div class="soi-q3-results" hidden></div>' +
      '<div class="soi-q3-acts"><button type="button" data-a="listen">' + I.head + '<span>Listen</span></button><button type="button" data-a="share">' + I.share + '<span>Share</span></button>' +
      '<button type="button" data-a="save">' + I.save + '<span>Save</span></button><button type="button" data-a="read">' + I.book + '<span>Article</span></button></div>' +
      '<div class="soi-q3-lh"><h2>All quotes</h2><span class="soi-q3-n"></span></div><div class="soi-q3-list"></div><button type="button" class="soi-q3-more" hidden>Show more</button>';
    var host = asOverlay ? document.body : (($('main') || document.body));
    if (asOverlay) document.body.appendChild(box); else host.insertBefore(box, host.firstChild);
    document.documentElement.classList.add(asOverlay ? 'soi-x-lock' : 'soi-x-q3mode');
    var all = [], list = [], at = 0, cat = '', qtext = '', shown = 0, audio = null;
    function ph(k) { return '/assets/photos/n/' + PH49[(k + 7) % PH49.length]; }
    function clean(t) { return t.replace(/^\s*["“”']+|["“”']+\s*$/g, ''); }
    function card(q, k, depth) {
      var t = clean(q.t), sz = t.length > 220 ? ' is-xl' : t.length > 130 ? ' is-l' : '';
      var veil = Math.min(.72, .3 + t.length / 700);
      return '<article class="soi-q3-card' + sz + '" data-d="' + depth + '" style="--d:' + depth + ';--veil:' + veil.toFixed(2) + '"><span class="soi-q3-img" style="background-image:url(' + ph(all.indexOf(q)) + '.webp)"></span>' +
        '<div class="soi-q3-body">' + '<svg class="soi-q3-qm" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 6.5A1.5 1.5 0 0 1 6.5 5h2A1.5 1.5 0 0 1 10 6.5V11c0 3.4-1.5 5.8-4.6 7.2M14 6.5A1.5 1.5 0 0 1 15.5 5h2A1.5 1.5 0 0 1 19 6.5V11c0 3.4-1.5 5.8-4.6 7.2M5 11h5M14 11h5"/></svg>' + '<p>' + esc(t) + '</p>' +
        (q.hd === 'saying' ? '<b class="soi-q3-hd">— Prophet Muhammad ﷺ' + (q.ref ? ' (' + esc(q.ref) + ')' : '') + '</b>' : '') +
        '<small>' + esc(q.at) + ' · ' + esc(q.p) + '</small>' + ((q.tp || [])[0] ? '<i>#' + esc(q.tp[0].toLowerCase().replace(/[^a-z]+/g, '')) + '</i>' : '') + '</div></article>';
    }
    function stack() {
      var s = $('.soi-q3-stack', box);
      if (!list.length) { s.innerHTML = '<p class="soi-q3-none">No quotes match. Try another word.</p>'; $('.soi-q3-pos', box).textContent = ''; return; }
      s.innerHTML = [2, 1, 0].map(function (d) { var q = list[(at + d) % list.length]; return d < list.length ? card(q, at + d, d) : ''; }).join('');
      $('.soi-q3-pos', box).textContent = (at + 1).toLocaleString() + ' of ' + list.length.toLocaleString();
      if (!LSget('soiQ3Swiped', 0)) { var tp = $('.soi-q3-card[data-d="0"]', box); if (tp) tp.classList.add('is-peek'); }
      var q = list[at], saved = window.soi && window.soi.store.hasQuote(q);
      var sv = $('[data-a="save"]', box); sv.classList.toggle('is-on', !!saved); $('span', sv).textContent = saved ? 'Saved' : 'Save';
      $('[data-a="listen"]', box).hidden = !q.au; stopA(); drag();
    }
    function go(dir) { if (!list.length) return; if (!LSget('soiQ3Swiped', 0)) { LSset('soiQ3Swiped', 1); var h = $('.soi-q3-hint', box); if (h) h.hidden = true; } var top = $('.soi-q3-card[data-d="0"]', box); if (top) { top.classList.add(dir > 0 ? 'out-l' : 'out-r'); } setTimeout(function () { at = (at + dir + list.length) % list.length; stack(); }, 260); }
    function drag() {
      var top = $('.soi-q3-card[data-d="0"]', box); if (!top) return; var x0 = null, dx = 0;
      top.addEventListener('touchstart', function (e) { x0 = e.touches[0].clientX; top.style.transition = 'none'; }, { passive: true });
      top.addEventListener('touchmove', function (e) { if (x0 == null) return; dx = e.touches[0].clientX - x0; top.style.transform = 'translateX(' + dx + 'px) rotate(' + dx / 20 + 'deg)'; }, { passive: true });
      top.addEventListener('touchend', function () { top.style.transition = ''; if (Math.abs(dx) > 70) go(dx < 0 ? 1 : -1); else top.style.transform = ''; x0 = null; dx = 0; });
    }
    function row(q) { var t = clean(q.t); return '<button type="button" class="soi-q3-row" data-i="' + all.indexOf(q) + '" style="--veil:' + Math.min(.75, .35 + t.length / 600).toFixed(2) + '"><span style="background-image:url(' + ph(all.indexOf(q)) + '-s.webp)"></span>' + '<svg class="soi-q3-qm" viewBox="0 0 24 24" aria-hidden="true"><path d="M5 6.5A1.5 1.5 0 0 1 6.5 5h2A1.5 1.5 0 0 1 10 6.5V11c0 3.4-1.5 5.8-4.6 7.2M14 6.5A1.5 1.5 0 0 1 15.5 5h2A1.5 1.5 0 0 1 19 6.5V11c0 3.4-1.5 5.8-4.6 7.2M5 11h5M14 11h5"/></svg>' + '<p>' + esc(t.length > 170 ? t.slice(0, 165).replace(/\s\S*$/, '') + '…' : t) + '</p><small>' + esc(q.at) + '</small></button>'; }
    function more() { var L = $('.soi-q3-list', box); L.insertAdjacentHTML('beforeend', list.slice(shown, shown + 20).map(row).join('')); shown += 20; $('.soi-q3-more', box).hidden = shown >= list.length; }
    function apply(keepAt) {
      var w = qtext.toLowerCase().split(/\s+/).filter(Boolean);
      list = all.filter(function (q) { if (cat && (q.tp || []).indexOf(cat) < 0) return false; if (!w.length) return true; var h = (q.t + ' ' + q.at).toLowerCase(); return w.every(function (x) { return h.indexOf(x) >= 0; }); });
      if (!keepAt) at = 0; at = Math.min(at, Math.max(0, list.length - 1));
      $('.soi-q3-lh h2', box).textContent = qtext ? 'Results' : cat || 'All quotes'; $('.soi-q3-n', box).textContent = list.length + ' quote' + (list.length === 1 ? '' : 's');
      $('.soi-q3-list', box).innerHTML = ''; shown = 0; more(); stack();
      var searching = !!qtext; box.classList.toggle('is-searching', searching);
      $('.soi-q3-results', box).hidden = !searching; $('.soi-q3-stage', box).hidden = searching; $('.soi-q3-acts', box).hidden = searching;
      if (searching) $('.soi-q3-results', box).innerHTML = '<p class="soi-q3-rh">' + (list.length ? list.length + ' quote' + (list.length === 1 ? '' : 's') + ' with “' + esc(qtext) + '” · tap one to open it' : 'No quotes with “' + esc(qtext) + '”. Try one word, e.g. patience.') + '</p>';
    }
    function stopA() { if (audio) { audio.pause(); audio = null; } var b = $('[data-a="listen"]', box); b.classList.remove('is-on'); $('span', b).textContent = 'Listen'; }
    qdata().then(function (d) {
      all = d.quotes.filter(function (q) { return q.t && q.t.length < 420; });
      $('.soi-q3-cats', box).innerHTML = '<button type="button" role="tab" data-c="" aria-selected="true">All</button>' + (d.topics || []).map(function (t) { return '<button type="button" role="tab" data-c="' + esc(t) + '" aria-selected="false">' + esc(t) + '</button>'; }).join('');
      apply(); at = Math.floor(Date.now() / 864e5) % list.length; stack();
      LSset('soiQuoteDay', new Date().toISOString().slice(0, 10));
    }).catch(function () { $('.soi-q3-stack', box).innerHTML = '<p class="soi-q3-none">Quotes could not load.</p>'; });
    var inp = $('input', box), tmr;
    inp.addEventListener('input', function () { clearTimeout(tmr); $('.soi-q3-clr', box).hidden = !inp.value; tmr = setTimeout(function () { qtext = inp.value.trim(); apply(); }, 180); });
    box.addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) return;
      if (b.classList.contains('soi-q3-back')) { if (asOverlay) { stopA(); box.remove(); document.documentElement.classList.remove('soi-x-lock'); } else if (history.length > 1) history.back(); else location.href = '/index.html'; }
      else if (b.classList.contains('soi-q3-rand')) { b.classList.remove('spin'); void b.offsetWidth; b.classList.add('spin'); if (list.length > 1) { var k; do { k = Math.floor(Math.random() * list.length); } while (k === at); at = k; stack(); } }
      else if (b.classList.contains('soi-q3-clr')) { inp.value = ''; b.hidden = true; qtext = ''; apply(); }
      else if (b.getAttribute('role') === 'tab') { cat = b.getAttribute('data-c'); $$('.soi-q3-cats button', box).forEach(function (x) { x.setAttribute('aria-selected', x === b ? 'true' : 'false'); }); apply(); }
      else if (b.classList.contains('soi-q3-more')) more();
      else if (b.classList.contains('soi-q3-row')) { var q = all[+b.getAttribute('data-i')]; at = Math.max(0, list.indexOf(q)); box.classList.remove('is-searching'); $('.soi-q3-stage', box).hidden = false; $('.soi-q3-acts', box).hidden = false; $('.soi-q3-results', box).hidden = true; stack(); (asOverlay ? box : window).scrollTo({ top: 0, behavior: 'smooth' }); }
      else if (b.classList.contains('soi-q3-prev')) go(-1); else if (b.classList.contains('soi-q3-next')) go(1);
      else if (b.dataset.a) {
        var q2 = list[at]; if (!q2) return;
        if (b.dataset.a === 'share' && window.soi) window.soi.quoteImage(q2, ph(all.indexOf(q2)) + '.webp', 'share', '“' + clean(q2.t) + '”\n— Spirit of Islam · https://spiritofislam.co.in/quotes/');
        else if (b.dataset.a === 'read') location.href = '/issues/' + q2.s + '/#soi-' + q2.a;
        else if (b.dataset.a === 'save' && window.soi) { var on = window.soi.store.toggleQuote(q2); b.classList.toggle('is-on', !!on); $('span', b).textContent = on ? 'Saved' : 'Save'; toast(on ? 'Quote saved' : 'Removed from saved'); }
        else if (b.dataset.a === 'listen') {
          if (audio) { stopA(); return; }
          audio = new Audio(abs(q2.au)); var a0 = q2.a0 || 0, a1 = q2.a1 || 0;
          audio.addEventListener('loadedmetadata', function () { if (a0) audio.currentTime = a0; });
          audio.addEventListener('timeupdate', function () { if (a1 && audio && audio.currentTime >= a1) stopA(); });
          audio.addEventListener('ended', stopA); audio.play().catch(function () { stopA(); toast('Audio needs internet'); });
          b.classList.add('is-on'); $('span', b).textContent = 'Stop';
        }
      }
    });
    $('.soi-q3-stack', box).addEventListener('click', function (e) { if (e.target.closest('.soi-q3-card[data-d="0"]')) go(1); });
  }

  /* ================= Search (app): one search for articles, issues, Quran verses and quotes ================= */
  var QR = null;
  function qrdata() { return QR || (QR = fetch('/assets/quran.json').then(function (r) { return r.json(); })); }
  function search(start) {
    if ($('#soi-x-s')) return;
    var box = document.createElement('section'); box.id = 'soi-x-s'; box.setAttribute('role', 'dialog'); box.setAttribute('aria-label', 'Search');
    document.body.appendChild(box); document.documentElement.classList.add('soi-x-lock');
    var D = {}, scope = '', q = '';
    var COL = [['articles', 'Articles', 'Every article since 2013'], ['issues', 'Issues', 'All magazine issues'], ['quran', 'Quran verses', 'Verses quoted in the magazine'], ['quotes', 'Quotes', 'Wisdom to keep and share']];
    box.innerHTML = '<div class="soi-s-top"><button type="button" class="soi-x-wbtn soi-s-x" aria-label="Close">' + I.back + '</button><b class="soi-s-t">Search</b><span></span></div>' +
      '<label class="soi-q3-search soi-s-field">' + svg('<circle cx="11" cy="11" r="7"/><path d="m20.5 20.5-4.5-4.5"/>') + '<input type="search" placeholder="Search articles, issues, Quran 2:255, quotes" aria-label="Search" enterkeyhint="search"><button type="button" class="soi-q3-clr" hidden aria-label="Clear">' + I.close + '</button></label>' +
      '<div class="soi-s-body"></div>';
    var body = $('.soi-s-body', box), inp = $('input', box);
    function close() { box.classList.add('is-out'); document.documentElement.classList.remove('soi-x-lock'); setTimeout(function () { box.remove(); }, 250); }
    function load() {
      return Promise.all([arts(), window.soiApp.manifest(false), qrdata(), qdata()]).then(function (r) { D.a = r[0]; D.i = r[1]; D.r = r[2].v; D.q = r[3].quotes; return D; });
    }
    function fan(imgs) { return '<span class="soi-s-fan">' + imgs.slice(0, 3).map(function (u, k) { return '<i style="background-image:url(' + u + ')" class="f' + k + '"></i>'; }).join('') + '</span>'; }
    function counts() { return { articles: D.a.a.length, issues: D.i.length, quran: D.r.length, quotes: D.q.length }; }
    function home() {
      var c = counts(), last = D.i[D.i.length - 1];
      var imgs = { articles: [PH49[3], PH49[8], PH49[14]].map(function (n) { return '/assets/photos/n/' + n + '-s.webp'; }), issues: D.i.slice(-3).map(function (x) { return '/assets/covers/' + x.slug + '.webp'; }),
        quran: [PH49[20], PH49[26], PH49[31]].map(function (n) { return '/assets/photos/n/' + n + '-s.webp'; }), quotes: [PH49[40], PH49[44], PH49[47]].map(function (n) { return '/assets/photos/n/' + n + '-s.webp'; }) };
      body.innerHTML = '<p class="soi-s-lbl">Showing all</p>' + COL.map(function (k) {
        return '<button type="button" class="soi-s-col" data-s="' + k[0] + '"><span class="soi-s-ch"><b>' + k[1] + '</b><small>' + k[2] + '</small></span><span class="soi-s-cn">' + c[k[0]].toLocaleString() + '</span>' + fan(imgs[k[0]]) + '</button>';
      }).join('') + '<p class="soi-s-lbl">Try</p><div class="soi-s-try">' + ['patience', 'gratitude', '41:34', 'peace of mind', last.period, 'hereafter'].map(function (t) { return '<button type="button" data-try="' + esc(t) + '">' + esc(t) + '</button>'; }).join('') + '</div>';
    }
    function words(s) { return s.toLowerCase().split(/\s+/).filter(Boolean); }
    function has(h, w) { h = h.toLowerCase(); return w.every(function (x) { return h.indexOf(x) >= 0; }); }
    function find(kind, w) {
      var ref = q.match(/^(\d{1,3})\s*[:.]\s*(\d{1,3})?$/);
      if (kind === 'articles') return D.a.a.filter(function (a) { return has(a[2] + ' ' + a[4].join(' '), w); }).reverse();
      if (kind === 'issues') {                                  /* "nov-dec 2015", "sept 2019", "issue 120": word starts are enough */
        var qw = q.toLowerCase().replace(/[-–—,./]/g, ' ').split(/\s+/).filter(Boolean).map(function (x) { return x === 'sept' ? 'sep' : x; });
        return D.i.filter(function (x) { var hw = (x.period + ' issue no ' + (x.number || '') + ' ' + x.year).toLowerCase().replace(/[-–—,]/g, ' ').split(/\s+/); return qw.every(function (y) { return hw.some(function (h) { return h.indexOf(y) === 0; }); }); }).reverse();
      }
      if (kind === 'quran') return D.r.filter(function (v) { if (ref) return ref[2] ? v[2] === ref[1] + ':' + ref[2] || v[2].indexOf(ref[1] + ':' + ref[2] + '-') === 0 : v[2].split(':')[0] === ref[1]; return has(v[3] + ' quran ' + v[2], w); });
      return D.q.filter(function (x) { return has(x.t + ' ' + x.at, w); });
    }
    function item(kind, x) {
      if (kind === 'articles') { var is = D.a.issues[x[0]] || ['']; return '<a class="soi-s-r" href="/issues/' + x[0] + '/#soi-' + x[1] + '"><img src="/assets/covers/' + x[0] + '.webp" alt="" loading="lazy"><span><b>' + esc(x[2]) + '</b><small>' + esc(is[0]) + ' · ' + x[3] + ' min</small></span></a>'; }
      if (kind === 'issues') return '<a class="soi-s-r" href="/issues/' + x.slug + '/"><img src="/assets/covers/' + x.slug + '.webp" alt="" loading="lazy"><span><b>' + esc(x.period) + '</b><small>Issue ' + (x.number || '') + ' · ' + x.articles + ' articles</small></span></a>';
      if (kind === 'quran') return '<a class="soi-s-r is-q" href="/issues/' + x[0] + '/#soi-' + x[1] + '"><em>' + esc(x[2]) + '</em><span><b>' + esc(x[3]) + '</b><small>Quran ' + esc(x[2]) + ' · ' + esc((D.a.issues[x[0]] || [''])[0]) + '</small></span></a>';
      return '<button type="button" class="soi-s-r is-q" data-quote="' + D.q.indexOf(x) + '"><em>❝</em><span><b>' + esc(x.t.replace(/^["“]|["”]$/g, '')) + '</b><small>' + esc(x.at) + ' · ' + esc(x.p) + '</small></span></button>';
    }
    function results() {
      var w = words(q);
      if (!w.length && !scope) { home(); return; }
      var kinds = scope ? [scope] : COL.map(function (k) { return k[0]; }), html = '';
      kinds.forEach(function (k) {
        var r = w.length ? find(k, w) : (k === 'articles' ? D.a.a.slice().reverse() : k === 'issues' ? D.i.slice().reverse() : k === 'quran' ? D.r : D.q);
        var name = COL.filter(function (c) { return c[0] === k; })[0][1], lim = scope ? 60 : 4;
        if (!r.length && !scope) return;
        html += '<div class="soi-s-g"><div class="soi-s-gh"><h3>' + name + '</h3><span>' + r.length.toLocaleString() + '</span>' + (!scope && r.length > lim ? '<button type="button" data-s="' + k + '">See all</button>' : '') + '</div>' +
          (r.length ? r.slice(0, lim).map(function (x) { return item(k, x); }).join('') : '<p class="soi-s-none">Nothing found.</p>') + '</div>';
      });
      body.innerHTML = html || '<p class="soi-s-none">Nothing found for “' + esc(q) + '”. Try fewer words.</p>';
    }
    function setScope(s) {
      scope = s; var c = COL.filter(function (k) { return k[0] === s; })[0];
      $('.soi-s-t', box).textContent = c ? c[1] : 'Search'; inp.placeholder = c ? 'Search ' + c[1].toLowerCase() : 'Search articles, issues, Quran 2:255, quotes';
      results(); body.scrollTop = 0;
    }
    load().then(function () { if (start) setScope(start); else home(); setTimeout(function () { if (!start) inp.focus(); }, 300); }).catch(function () { body.innerHTML = '<p class="soi-s-none">Search could not load.</p>'; });
    var tmr; inp.addEventListener('input', function () { clearTimeout(tmr); $('.soi-q3-clr', box).hidden = !inp.value; tmr = setTimeout(function () { q = inp.value.trim(); if (D.a) results(); }, 160); });
    box.addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) return;
      if (b.classList.contains('soi-s-x')) { if (scope) { setScope(''); } else close(); }
      else if (b.classList.contains('soi-q3-clr')) { inp.value = ''; b.hidden = true; q = ''; results(); }
      else if (b.dataset.s) setScope(b.dataset.s);
      else if (b.dataset.try) { inp.value = b.dataset.try; q = b.dataset.try; $('.soi-q3-clr', box).hidden = false; results(); }
      else if (b.dataset.quote) { close(); setTimeout(function () { quotesPage(true); }, 50); }
    });
  }
  window.soiSearch = search;
  /* search, quotes and topics open over the current screen instead of loading a page */
  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('a[href]'); if (!a || !document.documentElement.classList.contains('soi-app')) return;
    var h = a.getAttribute('href') || '';
    if (/^\/search(\.html|\/)?(\?|$)/.test(h)) { e.preventDefault(); e.stopPropagation(); search(); }
    else if (/^\/quotes\/?(index\.html)?$/.test(h)) { e.preventDefault(); e.stopPropagation(); quotesPage(true); }
  }, true);

  /* ================= 4. Archive in the app (E1): search, year chips, the newest issue, a swipeable row per year ================= */
  function archivePage() {
    if ($('#soi-x-arch') || !window.soiApp) return;
    var main = $('main') || document.body, box = document.createElement('section'); box.id = 'soi-x-arch';
    main.insertBefore(box, main.firstChild); document.documentElement.classList.add('soi-x-archmode');
    function draw(list) {
      if (!list || !list.length) return;
      var years = {}, order = [];
      list.forEach(function (x) { var y = x.year || +(x.period.match(/\d{4}/) || [0])[0]; if (!years[y]) { years[y] = []; order.push(y); } years[y].push(x); });
      order.sort(function (a, b) { return b - a; });
      var last = list[list.length - 1], read = LSget('soiRead', {});
      function card(x) { var n = Object.keys(read[x.slug] || {}).length; return '<a class="soi-x-ac is-full" href="/issues/' + x.slug + '/"><span class="soi-x-acv"><img src="/assets/covers/' + x.slug + '.webp" alt="" loading="lazy" width="600" height="850"><span class="soi-x-acn">' + (x.number || '') + '</span>' + (n ? '<i style="width:' + Math.round(n / Math.max(1, x.articles) * 100) + '%"></i>' : '') + '</span><b>' + esc(x.period.replace(/\s*\d{4}$/, '')) + '</b></a>'; }
      box.innerHTML = '<div class="soi-x-ah"><small>Archive</small><h1>Every issue since ' + order[order.length - 1] + '</h1></div>' +
        '<a class="soi-x-asrch" href="/search.html?focus=1">' + svg('<circle cx="11" cy="11" r="7"/><path d="m20.5 20.5-4.5-4.5"/>') + '<span>Search an issue or article…</span></a>' +
        '<div class="soi-x-ych" role="tablist">' + order.map(function (y, k) { return '<button type="button" data-y="' + y + '" aria-selected="' + (k === 0) + '">' + y + '</button>'; }).join('') + '</div>' +
        '<div class="soi-x-arow2"><h2>Featured</h2><span>Latest</span></div>' +
        '<a class="soi-x-afeat" href="/issues/' + last.slug + '/" style="background-image:url(' + nph('issue' + last.slug, 'land') + ')"><div><small>Issue ' + last.number + '</small><b>' + esc(last.period) + '</b><span>' + last.articles + ' articles' + (last.audio ? ' · ' + last.audio + ' to listen' : '') + '</span></div></a>' +
        order.map(function (y) { var l = years[y].slice().reverse(); return '<section class="soi-x-ay" id="y' + y + '"><div class="soi-x-arow2"><h2>' + y + '</h2><span>' + l.length + ' issue' + (l.length > 1 ? 's' : '') + '</span></div><div class="soi-x-arail">' + l.map(card).join('') + '</div></section>'; }).join('');
      var target = (location.hash.match(/^#y(\d{4})$/) || [])[1]; if (target) { var el = document.getElementById('y' + target); if (el) setTimeout(function () { el.scrollIntoView({ block: 'start' }); }, 50); }
    }
    box.addEventListener('click', function (e) {
      var b = e.target.closest('.soi-x-ych button'); if (!b) return;
      $$('.soi-x-ych button', box).forEach(function (x) { x.setAttribute('aria-selected', x === b ? 'true' : 'false'); });
      var el = document.getElementById('y' + b.getAttribute('data-y')); if (el) window.scrollTo({ top: el.getBoundingClientRect().top + window.scrollY - 70, behavior: 'smooth' });
    });
    function spy() {                                          /* the year chip follows the year on screen */
      var ys = $$('.soi-x-ay', box), cur = null; ys.forEach(function (y) { if (y.getBoundingClientRect().top < 180) cur = y; });
      if (!cur) return; var y = cur.id.slice(1);
      $$('.soi-x-ych button', box).forEach(function (x) { var on = x.getAttribute('data-y') === y; if ((x.getAttribute('aria-selected') === 'true') !== on) { x.setAttribute('aria-selected', on); if (on) x.parentNode.scrollTo({ left: x.offsetLeft - 60, behavior: 'smooth' }); } });
    }
    window.addEventListener('scroll', function () { requestAnimationFrame(spy); }, { passive: true });
    window.soiApp.manifest(false).then(function (l) { draw(l); soiReady(); return window.soiApp.manifest(true); }).then(draw).catch(function () { soiReady(); });
  }
  function soiReady() { document.documentElement.classList.add('soi-ready'); }

  /* ================= Topics: a photo card per topic; a topic opens its articles, newest first ================= */
  var ART = null;
  function arts() { return ART || (ART = fetch('/assets/articles.json').then(function (r) { return r.json(); })); }
  function topics(open) {
    if ($('#soi-x-topics')) return;
    var box = document.createElement('section'); box.id = 'soi-x-topics'; box.setAttribute('role', 'dialog'); box.setAttribute('aria-label', 'Topics');
    document.body.appendChild(box); document.documentElement.classList.add('soi-x-lock');
    function close() { box.classList.add('is-out'); document.documentElement.classList.remove('soi-x-lock'); setTimeout(function () { box.remove(); }, 300); if (/#topics/.test(location.hash)) history.replaceState(null, '', location.pathname + location.search); }
    function grid(d) {
      var c = {}; d.a.forEach(function (a) { a[4].forEach(function (t) { c[t] = (c[t] || 0) + 1; }); });
      box.innerHTML = '<div class="soi-t-top"><button type="button" class="soi-x-wbtn soi-t-x" aria-label="Close">' + I.back + '</button><b>Topics</b><span></span></div>' +
        '<p class="soi-t-lead">Every article of every issue, gathered by what it is about.</p><div class="soi-t-grid">' +
        TOPICS.map(function (t) { return '<button type="button" class="soi-t-card" data-t="' + esc(t[0]) + '" style="background-image:url(/assets/photos/n/' + t[1] + '-s.webp)"><b>' + esc(t[0]) + '</b><small>' + (c[t[0]] || 0) + ' articles</small></button>'; }).join('') + '</div>';
      box.scrollTop = 0;
    }
    function list(d, t) {
      var ph = (TOPICS.filter(function (x) { return x[0] === t; })[0] || [0, 'n04'])[1], L = d.a.filter(function (a) { return a[4].indexOf(t) >= 0; }).reverse(), n = 30;
      var read = LSget('soiRead', {});
      function rows(from) { return L.slice(from, from + n).map(function (a) { var is = d.issues[a[0]] || ['']; return '<a class="soi-t-row" href="/issues/' + a[0] + '/#soi-' + a[1] + '"><img src="/assets/covers/' + a[0] + '.webp" alt="" loading="lazy" width="44" height="62"><span><b>' + esc(a[2]) + '</b><small>' + esc(is[0]) + ' · ' + a[3] + ' min</small></span>' + (read[a[0]] && read[a[0]][a[1]] ? '<em>' + svg('<path d="M5 12l5 5 9-10"/>') + '</em>' : '') + '</a>'; }).join(''); }
      box.innerHTML = '<div class="soi-t-hero" style="background-image:url(/assets/photos/n/' + ph + '.webp)"><div class="soi-t-top"><button type="button" class="soi-x-wbtn soi-t-back" aria-label="All topics">' + I.back + '</button><span></span><button type="button" class="soi-x-wbtn soi-t-x" aria-label="Close">' + I.close + '</button></div></div>' +
        '<div class="soi-t-sheet"><small>Topic</small><h2>' + esc(t) + '</h2><p>' + L.length + ' articles, newest first</p><div class="soi-t-list">' + rows(0) + '</div>' + (L.length > n ? '<button type="button" class="soi-t-more">Show more</button>' : '') + '</div>';
      box.scrollTop = 0;
      var m = $('.soi-t-more', box), at = n;
      if (m) m.addEventListener('click', function () { $('.soi-t-list', box).insertAdjacentHTML('beforeend', rows(at)); at += n; if (at >= L.length) m.remove(); });
    }
    box.addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) return;
      if (b.classList.contains('soi-t-x')) close();
      else if (b.classList.contains('soi-t-back')) arts().then(grid);
      else if (b.classList.contains('soi-t-card')) { var t = b.getAttribute('data-t'); arts().then(function (d) { list(d, t); }); }
    });
    arts().then(function (d) { if (open) list(d, open); else grid(d); }).catch(function () { box.innerHTML = '<div class="soi-t-top"><button type="button" class="soi-x-wbtn soi-t-x" aria-label="Close">' + I.back + '</button></div><p class="soi-t-lead">Topics need the article list. Please check your internet.</p>'; });
  }
  window.soiTopics = topics;
  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('a[href]'); if (!a) return;
    var m = (a.getAttribute('href') || '').match(/#topics(?:=(.+))?$/);
    if (m) { e.preventDefault(); e.stopPropagation(); topics(m[1] ? decodeURIComponent(m[1]) : null); }
  }, true);
  function homeTopics() {
    var q = $('.soi-app-quick'); if (!q || $('#soi-h-topics')) return;
    var s = document.createElement('div'); s.id = 'soi-h-topics';
    s.innerHTML = '<div class="soi-app-hrow"><h2>Explore by topic</h2><a href="#topics">All topics</a></div><div class="soi-h-trail">' +
      TOPICS.map(function (t) { return '<a href="#topics=' + encodeURIComponent(t[0]) + '" class="soi-h-tc" style="background-image:url(/assets/photos/n/' + t[1] + '-s.webp)"><b>' + esc(t[0]) + '</b></a>'; }).join('') + '</div>';
    q.parentNode.insertBefore(s, q.nextSibling);
  }

  /* ================= About (app) and the designer's page ================= */
  function sheetPage(id, html) {
    if ($('#' + id)) return null;
    var box = document.createElement('section'); box.id = id; box.className = 'soi-x-page'; box.setAttribute('role', 'dialog');
    box.innerHTML = html; document.body.appendChild(box); document.documentElement.classList.add('soi-x-lock');
    box.addEventListener('click', function (e) { if (e.target.closest('.soi-pg-x')) { box.classList.add('is-out'); document.documentElement.classList.remove('soi-x-lock'); setTimeout(function () { box.remove(); }, 250); } });
    return box;
  }
  function about(part) {
    var COVER = [['Islamic Teachings', 'Understanding the Quran, Sunnah and the fundamental principles of Islam.', 'n06'], ['God-Realization', 'Reflecting on the Creator, the purpose of life and the signs of God in the universe.', 'n46'],
      ['Spiritual Development', 'Purification of the heart, sincerity, humility and strengthening one’s relationship with God.', 'n47'], ['Global Peace', 'Promoting tolerance, forgiveness, peaceful coexistence and harmony among communities.', 'n04'],
      ['Personality Development', 'Cultivating positive thinking, patience, wisdom and intellectual maturity.', 'n49'], ['Contemporary Issues', 'Exploring modern challenges, science, society and human relationships in the light of Islamic teachings.', 'n14'],
      ['Life and the Hereafter', 'Reflecting on life’s purpose, accountability, death and the eternal life to come.', 'n41']];
    var TEAM = [['Editor-in-Chief', 'Prof. Farida Khanam'], ['Publisher', 'Fathima Sarah'], ['Editorial Director', 'Dr. Naghma Siddiqi'], ['Senior Editor', 'Mohammad Usman'], ['Deputy Editor', 'Subia Kauser'], ['Advisor', 'Inayathullah Umri'], ['Advisor', 'Prof. Zaheeruddin']];
    sheetPage('soi-x-about', '<div class="soi-pg-hero" style="background-image:url(/assets/photos/n/n36.webp)"><div class="soi-pg-top"><button type="button" class="soi-x-wbtn soi-pg-x" aria-label="Back">' + I.back + '</button></div>' +
      '<div class="soi-pg-ht"><span class="soi-x-logo">' + LOGO + '</span></div></div>' +
      '<div class="soi-pg-sheet"><small class="soi-pg-k">About us</small><h1>Spirit of Islam Magazine</h1>' +
      '<p>Spirit of Islam (SOI) is an English-language magazine based on the teachings, writings and intellectual approach of the late Maulana Wahiduddin Khan (1925–2021), a renowned Islamic scholar and founder of the Centre for Peace and Spirituality (CPS International).</p>' +
      '<p>The magazine aims to present the true spirit of Islam in a contemporary, thoughtful and accessible manner, drawing inspiration from the Quran and the Sunnah. It seeks to develop a deeper understanding of religion by encouraging reflection, reason, spirituality and positive thinking.</p>' +
      '<h2>What does it cover?</h2><div class="soi-pg-rail">' + COVER.map(function (c) { return '<div class="soi-pg-cc" style="background-image:url(/assets/photos/n/' + c[2] + '-s.webp)"><b>' + c[0] + '</b><small>' + c[1] + '</small></div>'; }).join('') + '</div>' +
      '<div class="soi-pg-vision"><small class="soi-pg-k">Our vision</small><p>Through its articles and thought-provoking insights, Spirit of Islam seeks to inspire readers to become spiritually awakened, intellectually developed and positive-minded individuals who contribute towards a peaceful and better society.</p><p>The magazine is intended not only for Muslims but also for anyone interested in understanding Islam, spirituality, peace and the purpose of human existence.</p></div>' +
      '<h2 id="soi-pg-founder">Our founder</h2><div class="soi-pg-founder"><b>Maulana Wahiduddin Khan</b><small>1925–2021</small><p>Born in Azamgarh, Uttar Pradesh. Trained in classical Islamic learning, he went on to study modern science and thought on his own, and spent his life showing that faith and reason do not conflict. In 1976 he started Al-Risala, an Urdu monthly, and in 2001 he founded the Centre for Peace and Spirituality (CPS International). He wrote more than two hundred books, among them a translation of and commentary on the Quran.</p>' +
      '<p>He received the Padma Bhushan in 2000 and the Padma Vibhushan in 2021. His central message, that peace is the heart of Islam and that patience and positive thinking can turn every problem into an opportunity, is the message this magazine carries on.</p></div>' +
      '<h2 id="soi-pg-team">The SOI team</h2><p class="soi-pg-lead">Spirit of Islam is prepared by a team trained and guided by Maulana Wahiduddin Khan.</p><div class="soi-pg-team">' + TEAM.map(function (t) { return '<div><small>' + t[0] + '</small><b>' + t[1] + '</b></div>'; }).join('') + '</div>' +
      '<p class="soi-pg-office">Spirit of Islam, Bengaluru, Karnataka, India</p>' +
      '<div class="soi-pg-btns"><a class="soi-app-btn" href="/archive/">Browse the archive</a><a class="soi-app-btn is-line" href="#contact">Contact us</a></div></div>');
    if (part) setTimeout(function () { var pg = $('#soi-x-about'), h = $('#soi-pg-' + part); if (pg && h) pg.scrollTo({ top: h.offsetTop + $('.soi-pg-sheet', pg).offsetTop - 70, behavior: 'smooth' }); }, 380);
  }
  /* Contact: the same two-step form as the website (code by email, spam checks), drawn inside the app */
  function contact(topic) {
    var box = sheetPage('soi-x-contact', '<div class="soi-pg-hero is-short" style="background-image:url(/assets/photos/n/n20.webp)"><div class="soi-pg-top"><button type="button" class="soi-x-wbtn soi-pg-x" aria-label="Back">' + I.back + '</button></div></div>' +
      '<div class="soi-pg-sheet soi-pg-contact"><small class="soi-pg-k">Contact us</small><h1>How may we help you?</h1><p class="soi-pg-lead">A question about an article, feedback or a suggestion: we read every message and reply by email.</p><div class="soi-pg-form"><p class="soi-pg-wait">Loading the form…</p></div></div>');
    if (!box) return;
    fetch('/contact/index.html').then(function (r) { return r.text(); }).then(function (h) {
      var t = document.createElement('div'); t.innerHTML = h;
      var f = $('#soi-contact', t), js = [].filter.call(t.querySelectorAll('script'), function (x) { return x.textContent.indexOf("getElementById('soi-contact')") > -1; })[0];
      if (!f || !js) throw 0;
      f.setAttribute('action', remote() + '/api/contact');
      var slot = $('.soi-pg-form', box); slot.innerHTML = ''; slot.appendChild(f);
      var run = document.createElement('script'); run.textContent = js.textContent; slot.appendChild(run);
      if (topic) { var li = [].filter.call(f.querySelectorAll('.soi-dd-list li'), function (x) { return x.getAttribute('data-v') === topic; })[0]; if (li) li.click(); }
      if ($('.cf-turnstile', f)) {
        if (window.turnstile) try { turnstile.render($('.cf-turnstile', f)); } catch (e) {}
        else { var ts = document.createElement('script'); ts.src = 'https://challenges.cloudflare.com/turnstile/v0/api.js'; ts.async = true; document.head.appendChild(ts); }
      }
    }).catch(function () { $('.soi-pg-form', box).innerHTML = '<p>The form needs an internet connection. You can also write to <a href="mailto:developer@spiritofislam.co.in">developer@spiritofislam.co.in</a>.</p>'; });
  }
  function designer() {
    sheetPage('soi-x-dev', '<div class="soi-pg-hero is-short" style="background-image:url(/assets/photos/n/n44.webp)"><div class="soi-pg-top"><button type="button" class="soi-x-wbtn soi-pg-x" aria-label="Back">' + I.back + '</button></div></div>' +
      '<div class="soi-pg-sheet soi-pg-dev"><small class="soi-pg-k">About this app</small><h1>Made with care</h1>' +
      '<p>The Spirit of Islam website and app were designed and developed by Md Abullais, with the aim of presenting the beautiful message of Islam to people everywhere, in a way that is easy to read, listen to and share.</p>' +
      '<p>Have a suggestion, a comment, or a feature you would like to see? Your message helps make Spirit of Islam better.</p>' +
      '<div class="soi-pg-btns"><a class="soi-app-btn" href="#contact-feedback">Send a suggestion</a></div></div>');
  }
  window.soiAbout = about; window.soiDesigner = designer;
  document.addEventListener('click', function (e) {
    var a = e.target.closest && e.target.closest('a[href]'); if (!a || !document.documentElement.classList.contains('soi-app')) return;
    var h = a.getAttribute('href') || '';
    if (/^\/about\/|^\/contact\/|^#contact|^#designer/.test(h) && a.closest('#soi-app-drawer')) { var cb = $('#soi-app-drawer .soi-app-drawer-top button'); if (cb) cb.click(); }
    if (/^\/about\/?(index\.html)?$|^\/about\/our-mission\/?$/.test(h)) { e.preventDefault(); e.stopPropagation(); about(); }
    else if (h === '#designer') { e.preventDefault(); e.stopPropagation(); designer(); }
    else if (/^\/about\/our-founder\/?$|^\/about\/#founder$/.test(h)) { e.preventDefault(); e.stopPropagation(); about('founder'); }
    else if (/^\/about\/team\/?$|^\/about\/#team$/.test(h)) { e.preventDefault(); e.stopPropagation(); about('team'); }
    else if (/^\/contact\/?(index\.html)?$|^#contact$/.test(h)) { e.preventDefault(); e.stopPropagation(); contact(); }
    else if (h === '#contact-feedback') { e.preventDefault(); e.stopPropagation(); var d = $('#soi-x-dev'); if (d) d.remove(); contact('Feedback or a suggestion'); }
  }, true);

  /* ================= 5. The listening bar on every screen =================
     The issue page saves what is playing (soiNow). Every other screen shows the same bar: play/pause keeps the
     article going right here; tapping the bar opens the issue at that article and carries on from the same second. */
  function saveNow(o) { if (window.soiLeaving) return LSget('soiNow', {}); var n = LSget('soiNow', {}) || {}; for (var k in o) n[k] = o[k]; n.at = Date.now(); LSset('soiNow', n); return n; }
  /* Leaving a page: note exactly where the voice was and whether it was playing, then stop every sound at once,
     so two pages never talk over each other while the next one opens (the next page carries on from that second). */
  function leaveHooks() {
    window.addEventListener('pagehide', function () {
      var live = null;
      $$('audio').concat(window.soiNowAudio ? [window.soiNowAudio] : []).forEach(function (a) { if (!a.paused && !a.ended) live = a; });
      var n = LSget('soiNow', null);
      if (n) { n.playing = !!live; if (live && isFinite(live.currentTime)) n.t = live.currentTime; n.at = Date.now(); LSset('soiNow', n); }
      window.soiLeaving = true;
      $$('audio').forEach(function (a) { try { a.pause(); } catch (e) {} }); if (window.soiNowAudio) try { window.soiNowAudio.pause(); } catch (e) {}
    });
    window.addEventListener('pageshow', function (e) {
      window.soiLeaving = false;
      if (!e.persisted) return;                                 /* came back to a page kept in memory: pick up the same voice */
      var meta = $('meta[name="soi-issue"]');
      if (meta) resumeHere(meta.content, 150);
      else { var r = $('#soi-x-resume'); if (r) { r.remove(); document.body.classList.remove('soi-x-has-resume'); } window.soiNowAudio = null; nowBar(); }
    });
  }
  function resumeHere(slug, wait) {
    var n = LSget('soiNow', null);
    if (!n || !n.playing || n.slug !== slug || !n.id || Date.now() - (n.at || 0) > 30000) return false;
    var tgt = document.getElementById('soi-' + n.id); if (!tgt || !$('audio', tgt)) return false;
    setTimeout(function () {
      playItem(tgt, false);
      var a = $('audio', tgt), fix = function () { if (Math.abs(a.currentTime - n.t) > 1.5) try { a.currentTime = n.t; } catch (e) {} a.removeEventListener('playing', fix); };
      a.addEventListener('playing', fix);
    }, wait);
    return true;
  }
  function nowBar() {
    var n = LSget('soiNow', null), p = LSget('soiProgress', null);
    if (!n && p && p.slug && (p.frac || 0) < .97) n = { slug: p.slug, id: p.id, title: p.title, label: p.label, t: p.t || 0, dur: p.dur || 0, playing: false };
    if (!n || !n.slug || !n.src && !n.id || sessionStorage.getItem('soiNowX') === n.slug + n.id || $('#soi-x-resume')) return;
    if ($('meta[name="soi-issue"]') && $('meta[name="soi-issue"]').content === n.slug) return;     /* the issue page has its own bar */
    if (!n.playing && document.body && document.body.getAttribute('data-screen') === 'home') return;   /* home has its Continue card; the bar is for audio that is playing */
    var C = 2 * Math.PI * 21, au = null;
    var c = document.createElement('div'); c.id = 'soi-x-resume'; c.className = 'soi-x-live';
    if (!$('#soi-app-tabs')) c.classList.add('is-low');           /* no tab bar on this screen: sit at the very bottom */
    c.innerHTML = '<div class="soi-x-lv1"><span class="soi-x-ldot is-paused"></span><b class="soi-x-lst">' + (n.playing ? 'Listening now' : 'Continue listening') + '</b><span class="soi-x-left"></span><button type="button" class="soi-x-mx" aria-label="Stop and close">' + I.close + '</button></div>' +
      '<div class="soi-x-lv2"><span class="soi-x-mcv" style="background-image:url(/assets/covers/' + n.slug + '.webp)"></span><span class="soi-x-mt"><b>' + esc(n.title || '') + '</b><small>' + esc(String(n.label || '').replace(/(Issue \d+)( · \1)+/g, '$1')) + '</small></span>' +
      '<button type="button" class="soi-x-mpp" aria-label="Play or pause"><svg class="soi-x-mring" viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="24" r="21"/><circle class="p" cx="24" cy="24" r="21"/></svg><span>' + I.play + '</span></button></div>';
    document.body.appendChild(c); document.body.classList.add('soi-x-has-resume');
    function draw() {
      var t = au ? au.currentTime : n.t || 0, d = (au && isFinite(au.duration) ? au.duration : n.dur) || 0, on = !!(au && !au.paused);
      $('.soi-x-mring .p', c).style.strokeDasharray = C; $('.soi-x-mring .p', c).style.strokeDashoffset = C * (1 - (d ? t / d : 0));
      $('.soi-x-left', c).textContent = d ? Math.max(1, Math.ceil((d - t) / 60)) + ' min left' : '';
      $('.soi-x-mpp span', c).innerHTML = on ? I.pause : I.play; $('.soi-x-lst', c).textContent = on ? 'Listening now' : 'Paused'; $('.soi-x-ldot', c).classList.toggle('is-paused', !on);
    }
    function play() {
      if (!n.src) { go(); return; }
      if (!au) { au = window.soiNowAudio = new Audio(abs(n.src)); au.preload = 'auto'; au.playbackRate = LSget('soiRate', 1);
        au.addEventListener('loadedmetadata', function () { if (n.t) try { au.currentTime = n.t; } catch (e) {} });
        au.addEventListener('timeupdate', function () { draw(); if (Math.floor(au.currentTime) % 3 === 0) saveNow({ t: au.currentTime, dur: au.duration, playing: !au.paused }); });
        ['play', 'pause', 'ended'].forEach(function (ev) { au.addEventListener(ev, function () { saveNow({ playing: !au.paused && !au.ended, t: au.currentTime }); draw(); }); });
        try { if ('mediaSession' in navigator && window.MediaMetadata) navigator.mediaSession.metadata = new MediaMetadata({ title: n.title || '', artist: 'Spirit of Islam', album: n.label || '', artwork: [{ src: remote() + '/assets/covers/' + n.slug + '.webp', sizes: '600x850', type: 'image/webp' }] }); } catch (e) {}
      }
      au.play().catch(function () { draw(); });
    }
    function go() {                                           /* open the issue at this article, same second, playing */
      var t = au ? au.currentTime : n.t || 0; if (au) au.pause();
      var pr = LSget('soiProgress', {}) || {}; if (pr.slug === n.slug && pr.id === n.id) { pr.t = t; pr.off = 0; LSset('soiProgress', pr); }   /* land on the article's heading */
      else LSset('soiProgress', { slug: n.slug, id: n.id, title: n.title, label: n.label, t: t, dur: n.dur, frac: n.dur ? t / n.dur : 0 });
      saveNow({ t: t });
      location.href = '/issues/' + n.slug + '/?resume=1#soi-' + n.id;
    }
    c.addEventListener('click', function (e) {
      var b = e.target.closest('button');
      if (b && b.classList.contains('soi-x-mx')) { if (au) au.pause(); saveNow({ playing: false }); sessionStorage.setItem('soiNowX', n.slug + n.id); c.remove(); document.body.classList.remove('soi-x-has-resume'); return; }
      if (b && b.classList.contains('soi-x-mpp')) { if (au && !au.paused) au.pause(); else play(); return; }
      go();
    });
    draw();
    if (n.playing && n.src) play();                           /* it was playing on the last screen: carry on */
    window.addEventListener('pagehide', function () { if (au) saveNow({ t: au.currentTime, playing: !au.paused }); });
  }
  function liveResume() { nowBar(); }

  /* home: the top bar floats over the sky and takes its colour, so the two read as one */
  function homeTop() {
    var tries = 0;
    (function wait() {
      var sky = $('.soi-h-sky'), top = $('#soi-app-top');
      if (!sky || !top) { if (tries++ < 40) setTimeout(wait, 50); return; }
      document.documentElement.classList.add('soi-x-home'); document.documentElement.setAttribute('data-tod', sky.getAttribute('data-tod'));
      function on() { top.classList.toggle('is-solid', window.scrollY > 24); }
      window.addEventListener('scroll', on, { passive: true }); on();
    })();
  }

  /* ================= start ================= */
  window.soiExp = function () {
    var meta = $('meta[name="soi-issue"]'), screen = document.body && document.body.getAttribute('data-screen');
    var waitArch = false;
    leaveHooks();
    if (meta) issuePage(meta);
    else if (/^\/quotes\/(index\.html)?$/.test(location.pathname)) quotesPage();
    else if (/^\/archive\/(index\.html)?$/.test(location.pathname)) { archivePage(); waitArch = true; }
    if (!waitArch) requestAnimationFrame(soiReady);
    setTimeout(liveResume, 400);
    if (screen === 'home') { homeTop(); setTimeout(homeTopics, 60); }
    if (location.hash === '#topics') setTimeout(function () { topics(null); }, 100);
    if (screen === 'home') { var f = /[?&]welcome=1/.test(location.search); welcome(f); }
  };
  window.soiWelcome = function () { welcome(true); };
})();
