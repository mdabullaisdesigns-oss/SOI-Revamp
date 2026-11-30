/* Spirit of Islam app – the four tab screens and the gems page (approved canvas "SOI Redesign").
   Real on this phone: latest issue, Continue where you left, saved issues/articles/quotes, search, quote of the day.
   Sample data until sign-in exists (Firebase, later): the name, gems, rank, leaderboard and the reading dashboard. */
window.soiScreens = function () {
  var A = window.soiApp, S = window.soi, esc = A.esc, CFG = A.cfg();
  var screen = document.body.getAttribute('data-screen'), root = document.getElementById('soi-app-screen');
  if (!screen || !root) return;
  var SAMPLE = {
    name: 'Aisha', gems: 1240, rankWeek: 18, rankAll: 240, since: 'November 2026',
    streak: 12, finished: 34, listened: '5 h 20 m', quiz: '8.2 / 10', days: [1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1],
    boards: {
      'This week': [['1', 'Yusuf', '2,980'], ['2', 'Maryam', '2,640'], ['3', 'Imran', '2,410'], ['…', '', ''], ['18', 'Aisha (you)', '1,240'], ['19', 'Sana', '1,210']],
      'This issue': [['1', 'Maryam', '410'], ['2', 'Bilal', '385'], ['3', 'Yusuf', '360'], ['…', '', ''], ['9', 'Aisha (you)', '245'], ['10', 'Hamza', '240']],
      'All time': [['1', 'Imran', '48,200'], ['2', 'Yusuf', '45,930'], ['3', 'Fatima', '44,100'], ['…', '', ''], ['240', 'Aisha (you)', '1,240'], ['241', 'Zaid', '1,235']]
    },
    earn: [['Finish an article (read or listen)', '+10'], ['Each correct quiz answer', '+5'], ['Quiz score 7 or more', '+20'], ['Daily reading streak', '+5 a day'], ['Finish a whole issue', '+50']]
  };
  var GEM = '<svg viewBox="0 0 24 24" aria-hidden="true" class="soi-gem"><path d="M12 2l4 6-4 14-4-14z"/><path d="M4 8h16l-8 14z" opacity=".6"/></svg>';
  var PLAY = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M7 4l13 8-13 8z"/></svg>';
  var SAVE = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M6 3h12v18l-6-4-6 4z"/></svg>';
  var GUIDES = [['guide-1-read-along', 'Listen with read-along', '0:40'], ['guide-2-offline', 'Save issues for offline', '0:36'], ['guide-3-quizzes', 'Earn gems with quizzes', '0:30'], ['guide-4-share', 'Share an article', '0:27']];
  function short(p) { return p.replace(/January|February|March|April|June|July|August|September|October|November|December/g, function (m) { return m === 'June' || m === 'July' ? m.slice(0, 3) : m.slice(0, 3); }); }
  function lab(i) { return (i.number ? 'Issue ' + i.number + ' · ' : '') + short(i.period); }
  function cover(i, big) {
    return '<span class="soi-cover"><span class="soi-cover-fb" aria-hidden="true"><b>Spirit of Islam</b><i>' + esc(i.period) + '</i></span>' +
      '<img class="is-in" alt="" loading="lazy" src="/assets/covers/' + i.slug + '.webp" onerror="if(this.dataset.f){this.remove()}else{this.dataset.f=1;this.src=\'/assets/covers/' + i.slug + '.webp\'}"></span>';
  }
  function sample(t) { return '<span class="soi-app-sample">' + (t || 'Sample') + '</span>'; }
  function soon(e) { if (e) e.preventDefault(); S.toast('Coming with sign-in'); }
  function offline(slug, have) { return CFG.bundled.indexOf(slug) >= 0 || !!have[slug]; }
  function haveMap() { return A.store.keys().then(function (k) { var h = {}; k.forEach(function (s) { h[s] = 1; }); return h; }); }
  function readCount(i) { var r = S.store.read()[i.slug] || {}; return Object.keys(r).length; }

  /* ================= Home ================= */
  var GREET = {                                          /* the heading already says good morning/evening; these add something new */
    dawn: ['Start the day with one good thought.', 'A short read to set the tone of your day.', 'Morning is the best time to reflect. Today’s pick is ready.', 'Begin with gratitude; the rest follows.'],
    day: ['A five-minute pause with a good read?', 'A thoughtful break in the middle of the day.', 'Something worth sharing is waiting for you.', 'Listen to an article while you work.'],
    eve: ['Slow down with an article to unwind.', 'Let the day end on a reflective note.', 'A calm read after a long day.', 'An evening thought is waiting for you.'],
    night: ['A peaceful thought before you rest.', 'Quiet hours are good for reflection.', 'Listen to an article and let the day settle.', 'One gentle read, then sleep well.']
  };
  function greeting() {
    var h = new Date().getHours(), set = h < 5 ? GREET.night : h < 12 ? GREET.dawn : h < 17 ? GREET.day : h < 21 ? GREET.eve : GREET.night;
    var k = Number(S.LS.get('soiGreetN', 0)) || 0; S.LS.set('soiGreetN', k + 1);
    var p = S.store.progress();
    if (p && p.title && k % 3 === 2) return 'Pick up “' + p.title + '” where you left off.';
    return set[k % set.length];
  }
  var QUICK = [
    ['Archive', '/archive/', '<path d="M4 4h3.2v16H4zM9.4 4h3.2v16H9.4zM14.6 5.1l3.1-.8 3.8 15-3.1.8z"/>'],
    ['Quotes', '/quotes/', '<path d="M4.5 4.5h15a1.5 1.5 0 0 1 1.5 1.5v10a1.5 1.5 0 0 1-1.5 1.5H11l-4.5 3.5v-3.5h-2A1.5 1.5 0 0 1 3 16V6a1.5 1.5 0 0 1 1.5-1.5z"/><path d="M8.5 9h2.2v2c0 1.3-.7 2.1-2 2.5M13.3 9h2.2v2c0 1.3-.7 2.1-2 2.5"/>'],
    ['Saved', '/saved.html', '<path d="M6 3.5h12a1 1 0 0 1 1 1v16l-7-4.5-7 4.5v-16a1 1 0 0 1 1-1z"/>'],
    ['Gems', '/gems.html', '<path d="M6.5 3.5h11l4 5.5L12 20.5 2.5 9z"/><path d="M2.5 9h19M9 3.5 7.5 9 12 20.5 16.5 9 15 3.5"/>'],
    ['Topics', '#topics', '<circle cx="12" cy="12" r="8.5"/><path d="M12 3.5v8.5l6 6"/>'],
    ['Search', '/search.html?focus=1', '<circle cx="11" cy="11" r="7"/><path d="m20.5 20.5-4.5-4.5"/>'],
    ['About', '/about/', '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20.5v-1A4.5 4.5 0 0 1 7 15h4a4.5 4.5 0 0 1 4.5 4.5v1M16 4.6a3.5 3.5 0 0 1 0 6.8M18.5 15.2a4.5 4.5 0 0 1 3 4.3v1"/>'],
    ['Contact', '/contact/', '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3.5 7 8.5 6 8.5-6"/>']
  ];
  function home() {
    var hr = new Date().getHours(), tod = hr < 5 ? 'night' : hr < 12 ? 'dawn' : hr < 17 ? 'day' : hr < 20 ? 'eve' : 'night';
    var part = { dawn: 'Good morning', day: 'Good afternoon', eve: 'Good evening', night: 'Good night' }[tod];
    var today = new Date().toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' });
    root.innerHTML =
      '<section class="soi-h-sky" data-tod="' + tod + '"><span class="soi-h-orb" aria-hidden="true"></span><span class="soi-h-stars" aria-hidden="true">' + '<i></i>'.repeat(9) + '</span>' +
      '<small>' + esc(today) + '</small><h1><span>' + part + ',</span>Assalamu alaikum</h1><p class="soi-app-greet">' + esc(greeting()) + '</p>' +
      '<a class="soi-h-search" href="/search.html?focus=1"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="m20.5 20.5-4.5-4.5"/></svg><span>Search articles, topics, Quran 51:56…</span></a></section>' +
      '<nav class="soi-app-quick" aria-label="Explore">' + QUICK.map(function (q) { return '<a href="' + q[1] + '"><span><svg viewBox="0 0 24 24" aria-hidden="true">' + q[2] + '</svg></span>' + q[0] + '</a>'; }).join('') + '</nav>' +
      '<div id="soi-app-cont"></div>' +
      '<div class="soi-app-hrow"><h2>Latest issue</h2><a href="/archive/">All issues</a></div><div id="soi-app-latest"></div>' +
      '<div class="soi-app-hrow"><h2>Your day with SOI</h2></div><div class="soi-h-path" id="soi-h-day"></div>' +
      '<div class="soi-app-list" id="soi-app-arts" hidden></div>' +
      '<section class="soi-you soi-x-you" id="soi-you"><div class="soi-x-yhead"><h2>Your reading</h2></div><div class="soi-x-seg" role="tablist"><button type="button" role="tab" data-p="prog" aria-selected="true">Progress</button><button type="button" role="tab" data-p="sug" aria-selected="false">For you</button><button type="button" role="tab" data-p="mix" aria-selected="false">Topics</button></div><div class="soi-you-grid" data-show="prog">' +
      '<div class="soi-you-card soi-you-prog"><h3>Your progress</h3><div class="soi-you-body"></div></div>' +
      '<div class="soi-you-card soi-you-sug"><h3>Suggested for you</h3><div class="soi-you-body"></div></div>' +
      '<div class="soi-you-card soi-you-mix"><h3>What you read</h3><div class="soi-you-body"></div></div></div></section>' +
      '<div class="soi-app-hrow"><h2>Quote of the day</h2><a href="/quotes/">All quotes →</a></div>' +
      '<div class="soi-q2-spot soi-qotd-spot" id="soi-qotd-home"><div class="soi-q2-spot-in"><blockquote><p>&nbsp;</p></blockquote></div></div>' +
      '<div class="soi-app-hrow"><h2>How to use SOI</h2><a href="/index.html?welcome=1">Welcome tour</a></div>' +
      '<div class="soi-app-guides">' + GUIDES.map(function (g, k) { return '<button type="button" class="soi-app-guide is-video" data-soi-video="' + g[0] + '"><span class="soi-app-gph"><img src="/assets/photos/video/' + g[0] + '.webp" alt="" loading="lazy"><em>' + (k + 1) + ' of 4 · ' + g[2] + '</em></span><span class="soi-app-guide-play" aria-hidden="true">' + PLAY + '</span><b>' + esc(g[1]) + '</b><small><span class="soi-app-gw">Watched ✓</span><span class="soi-app-gn">Tap to watch</span></small></button>'; }).join('') + '</div>';
    if (window.soi && window.soi.videos) window.soi.videos.paint();
    var p = S.store.progress();
    A.manifest(false).then(function (list) { draw(list); return A.manifest(true); }).then(draw).catch(function () {});
    function draw(list) {
      var i = list[list.length - 1]; if (!i) return;
      var pdf = i.pdf ? (/^https?:/.test(i.pdf) ? i.pdf : CFG.remote + i.pdf) : '';
      haveMap().then(function (have) {
        var on = offline(i.slug, have);
        var rdn = Object.keys(S.store.read()[i.slug] || {}).length, mins = (i.arts || []).reduce(function (t, a) { return t + (+a[3] || 0); }, 0);
        var PH = ['quote-4', 'guide2', 'topic-patience', 'quote-1', 'guide1', 'topic-peace', 'quote-2', 'hero', 'quote-6', 'topic-gratitude'];
        var same = list.filter(function (x) { return x.year === i.year && x.slug !== i.slug; }).reverse();
        document.getElementById('soi-app-latest').innerHTML =
          /* D1: a featured photo card */
          '<div class="soi-h-d1 soi-app-issue" data-slug="' + i.slug + '"><a class="soi-h-d1img" href="/issues/' + i.slug + '/" style="background-image:url(' + (window.soiNP ? window.soiNP('issue' + i.slug, 'land') : '/assets/covers/' + i.slug + '.webp') + ')" aria-label="Open ' + esc(i.period) + '"></a><span class="soi-h-d1cv" style="background-image:url(/assets/covers/' + i.slug + '.webp)"></span>' +
          '<button type="button" class="soi-h-heart soi-app-b-save" aria-pressed="' + on + '" aria-label="Save on this phone">' + SAVE + '</button>' +
          '<div class="soi-h-d1t"><small>' + (i.number ? 'New · Issue ' + i.number : 'New') + '</small><b>' + esc(i.period) + '</b><span>' + (i.articles || '') + ' articles · ' + (mins ? mins + ' min to read' : 'read &amp; listen') + '</span></div>' +
          '<a class="soi-h-d1go" href="/issues/' + i.slug + '/" aria-label="Open the issue">' + PLAY + '</a></div>' +
          /* D2: your progress in it */
          '<div class="soi-h-d2"><div class="soi-h-d2p"><span class="soi-h-d2b"><i style="width:' + Math.round(rdn / Math.max(1, i.articles) * 100) + '%"></i></span><span>' + rdn + ' of ' + i.articles + ' read</span></div>' +
          '<div class="soi-h-d2a"><a class="soi-app-btn soi-app-b-read" href="/issues/' + i.slug + '/' + (p && p.slug === i.slug ? '?resume=1#soi-' + p.id : '') + '">' + (rdn || (p && p.slug === i.slug) ? 'Continue reading' : 'Read &amp; Listen') + '</a>' +
          (pdf ? '<a class="soi-app-btn is-line" href="' + esc(pdf) + '">PDF</a>' : '') + '</div></div>' +
          /* D3: swipe the new articles */
          '<div class="soi-app-hrow"><h2>New in Issue ' + (i.number || '') + '</h2><a href="/issues/' + i.slug + '/">Open issue</a></div>' +
          '<div class="soi-h-d3">' + (i.arts || []).map(function (a, k) {
            return '<a class="soi-h-d3c" href="/issues/' + i.slug + '/#soi-' + a[0] + '" style="background-image:url(' + (window.soiNP ? window.soiNP('art' + a[0] + k, 'por', true) : '/assets/photos/' + PH[k % PH.length] + '.webp') + ')"><small>' + esc(a[2] || 'Article') + '</small><b>' + esc(a[1]) + '</b><span>' + (a[4] ? 'Listen · ' : 'Read · ') + a[3] + ' min</span></a>';
          }).join('') + '</div>' +
          (same.length ? '<div class="soi-app-hrow"><h2>Earlier in ' + i.year + '</h2><a href="/archive/">All issues</a></div><div class="soi-h-d4">' + same.map(function (x) {
            return '<a href="/issues/' + x.slug + '/" style="background-image:url(/assets/covers/' + x.slug + '.webp)"><b>' + esc(x.period.replace(/\s*\d{4}$/, '')) + '</b></a>';
          }).join('') + '</div>' : '');
      });
      document.getElementById('soi-app-arts').innerHTML = (i.arts || []).slice(0, 4).map(function (a, k) {
        return '<a href="/issues/' + i.slug + '/#soi-' + a[0] + '"><span class="soi-app-n">' + (k + 1) + '</span><span class="soi-app-at"><small>' + esc(a[2] || 'Article') + '</small><b>' + esc(a[1]) + '</b></span><span class="soi-app-min">' + a[3] + ' min</span></a>';
      }).join('') + '<a class="soi-app-more" href="/issues/' + i.slug + '/">All ' + i.articles + ' articles →</a>';
      var dk = new Date().toISOString().slice(0, 10), rd = S.store.read(), readToday = Object.keys(rd).some(function (sl) { return Object.keys(rd[sl]).some(function (id) { return new Date(rd[sl][id]).toISOString().slice(0, 10) === dk; }); });
      var a0 = (i.arts || [])[0] || [], lis = p && p.slug ? { h: '/issues/' + p.slug + '/?resume=1#soi-' + p.id, t: p.title, m: 'Continue listening' } : { h: '/issues/' + i.slug + '/#soi-' + a0[0], t: a0[1] || 'The first article', m: (a0[3] || 3) + ' min · listen or read' };
      var steps = [[S.LS.get('soiQuoteDay', '') === dk ? 'done' : '', 'Quote of the day', 'Reflect on one thought', '/quotes/', '1 min'],
        [readToday ? 'done' : (p ? 'now' : ''), 'Listen', lis.t, lis.h, lis.m],
        [S.LS.get('soiQuizDay', '') === dk ? 'done' : '', 'Quiz', 'Ten questions on this issue', '/issues/' + i.slug + '/#soi-quiz', '+ gems']];
      document.getElementById('soi-h-day').innerHTML = steps.map(function (st) {
        return '<a class="soi-h-step" data-x="' + st[0] + '" href="' + st[3] + '"><span class="soi-x-dot">' + (st[0] === 'done' ? '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M5 12l5 5 9-10"/></svg>' : '') + '</span><span class="soi-h-sc"><small>' + st[1] + '</small><b>' + esc(st[2]) + '</b><i>' + esc(st[4]) + '</i></span></a>';
      }).join('');
      var c = document.getElementById('soi-app-cont');
      if (p) {
        var left = p.min ? Math.max(1, Math.round(p.min * (1 - (p.frac || 0)))) : 0, it = list.filter(function (x) { return x.slug === p.slug; })[0] || { slug: p.slug, period: '' };
        c.innerHTML = '<a class="soi-app-cont" href="/issues/' + p.slug + '/?resume=1#soi-' + p.id + '"><span class="soi-app-cont-row">' + cover(it) +
          '<span class="soi-app-cont-t"><small>Continue where you left</small><b>' + esc(p.title) + '</b><i>' + esc([p.label, left ? left + ' min left' : '', p.t ? 'paused at ' + S.mmss(p.t) : ''].filter(Boolean).join(' · ')) + '</i></span>' +
          '<span class="soi-app-cont-play" aria-hidden="true">' + PLAY + '</span></span><span class="soi-app-bar"><i style="width:' + Math.round((p.frac || 0) * 100) + '%"></i></span></a>';
      }
    }
    document.getElementById('soi-app-latest').addEventListener('click', function (e) {
      var b = e.target.closest('.soi-app-b-save'); if (!b) return;
      var slug = b.closest('.soi-app-issue').dataset.slug;
      if (b.getAttribute('aria-pressed') === 'true') { S.toast('Already on this phone'); return; }
      b.disabled = true; S.toast('Saving for offline…');
      A.download(slug).then(function () { b.setAttribute('aria-pressed', 'true'); b.innerHTML = SAVE + (b.classList.contains('soi-h-heart') ? '' : 'Saved'); S.toast('Saved for offline'); }, function () { S.toast('No internet – try again later'); }).then(function () { b.disabled = false; });
    });
    document.querySelector('.soi-x-seg').addEventListener('click', function (e) {     /* Your reading: one panel at a time */
      var b = e.target.closest('button'); if (!b) return;
      Array.prototype.forEach.call(this.children, function (x) { x.setAttribute('aria-selected', x === b ? 'true' : 'false'); });
      document.querySelector('#soi-you .soi-you-grid').setAttribute('data-show', b.getAttribute('data-p'));
    });
    if (S.startHome) S.startHome();
  }

  /* ================= Search ================= */
  function search() {
    if (window.soiSearch) { window.soiSearch(); root.innerHTML = ''; return; }
    var POP = ['The purpose of life', 'Patience', 'Peace and reconciliation', 'Your Questions Answered', 'The Word of God'];
    root.innerHTML =
      '<label class="soi-app-searchbox"><a href="/index.html" aria-label="Back"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 12H5M11 6l-6 6 6 6"/></svg></a>' +
      '<input id="soi-app-q" type="search" enterkeyhint="search" autocomplete="off" aria-label="Search" placeholder="What would you like to read?"></label>' +
      '<button type="button" class="soi-app-quran"><span>51:56</span><b>Search by Quran reference</b><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M8 4l10 8-10 8z"/></svg></button>' +
      '<div id="soi-app-idle"><div id="soi-app-recent"></div><p class="soi-app-cap">Popular on SOI</p><div class="soi-app-pop">' +
      POP.map(function (q, k) { return '<button type="button" data-q="' + esc(q) + '"><span class="soi-ph soi-ph-wait soi-ph-' + (k % 4) + '"></span><b>' + esc(q) + '</b><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M17 17L7 7M7 15V7h8"/></svg></button>'; }).join('') +
      '</div></div><div id="soi-app-results" aria-live="polite"></div>';
    var input = document.getElementById('soi-app-q'), idle = document.getElementById('soi-app-idle'), out = document.getElementById('soi-app-results'), pf = null, seq = 0, timer = 0;
    function recent() {
      var r = S.LS.get('soiRecent', []);
      document.getElementById('soi-app-recent').innerHTML = r.length ? '<p class="soi-app-cap">Recent</p><div class="soi-app-chips">' + r.map(function (q) { return '<button type="button" data-q="' + esc(q) + '">' + esc(q) + '</button>'; }).join('') + '</div>' : '';
    }
    function keep(q) { var r = S.LS.get('soiRecent', []).filter(function (x) { return x.toLowerCase() !== q.toLowerCase(); }); r.unshift(q); S.LS.set('soiRecent', r.slice(0, 6)); }
    function engine() { if (!pf) pf = import('/pagefind/pagefind.js').then(function (m) { return (m.options ? m.options({ baseUrl: '/' }) : Promise.resolve()).then(function () { return m; }); }); return pf; }
    function run(q, remember) {
      q = q.trim().replace(/(\d{1,3})\s*:\s*(\d{1,3})/g, '$1:$2'); var my = ++seq;
      if (!q) { idle.hidden = false; out.innerHTML = ''; return; }
      idle.hidden = true; if (!out.innerHTML) out.innerHTML = '<p class="soi-app-cap">Searching…</p>';
      engine().then(function (m) { return m.search(q); }).then(function (r) {
        return Promise.all(r.results.slice(0, 25).map(function (x) { return x.data(); })).then(function (d) { return { n: r.results.length, d: d }; });
      }).then(function (r) {
        if (my !== seq) return;
        if (remember && r.n) { keep(q); recent(); }
        out.innerHTML = '<p class="soi-app-cap">' + (r.n ? r.n + (r.n === 1 ? ' article' : ' articles') : 'Nothing found for “' + esc(q) + '”') + '</p>' + r.d.map(function (x) {
          return '<a class="soi-app-res" href="' + esc(x.url) + '"><b>' + esc(x.meta.title) + '</b><small>' + esc(x.meta.issue || '') + '</small><span>' + x.excerpt + '</span></a>';
        }).join('');
      }).catch(function () { if (my === seq) out.innerHTML = '<p class="soi-app-cap">Search could not start. Please try again.</p>'; });
    }
    input.addEventListener('input', function () { clearTimeout(timer); timer = setTimeout(function () { run(input.value, false); }, 220); });
    input.addEventListener('keydown', function (e) { if (e.key === 'Enter') { clearTimeout(timer); run(input.value, true); input.blur(); } });
    out.addEventListener('click', function (e) { if (e.target.closest('a') && input.value.trim()) keep(input.value.trim()); });
    root.addEventListener('click', function (e) {
      var b = e.target.closest('button[data-q]'); if (b) { input.value = b.dataset.q; run(input.value, true); return; }
      if (e.target.closest('.soi-app-quran')) { input.value = ''; input.placeholder = 'Chapter:verse, for example 51:56'; input.setAttribute('inputmode', 'text'); input.focus(); run(''); }
    });
    recent();
    var q0 = new URLSearchParams(location.search);
    if (q0.get('q')) { input.value = q0.get('q'); run(input.value, true); } else if (q0.get('focus')) input.focus();
  }

  /* ================= Saved ================= */
  function saved() {
    var seg = (location.hash || '#issues').slice(1); if (['issues', 'articles', 'quotes'].indexOf(seg) < 0) seg = 'issues';
    root.innerHTML = '<h1 class="soi-app-h1">Saved</h1><div class="soi-app-seg" role="tablist">' + ['Issues', 'Articles', 'Quotes'].map(function (l) {
      return '<button type="button" role="tab" data-seg="' + l.toLowerCase() + '">' + l + '</button>'; }).join('') + '</div><div id="soi-app-pane"></div>';
    var pane = document.getElementById('soi-app-pane'), all = [], busy = false;
    function mb(n) { return Math.max(1, Math.round(n / 1048576)) + ' MB'; }
    function pick(s) {
      seg = s; history.replaceState(null, '', '#' + s);
      [].forEach.call(root.querySelectorAll('.soi-app-seg button'), function (b) { b.setAttribute('aria-selected', b.dataset.seg === s ? 'true' : 'false'); });
      if (s === 'issues') issues(); else if (s === 'articles') articles(); else quotes();
    }
    function issues() {
      haveMap().then(function (have) {
        if (seg !== 'issues') return;
        var mine = all.filter(function (i) { return offline(i.slug, have) || readCount(i); }).reverse();
        var down = mine.filter(function (i) { return offline(i.slug, have); }).length;
        var missing = all.filter(function (i) { return !offline(i.slug, have); }), size = missing.reduce(function (a, i) { return a + (i.bytes || 0); }, 0);
        pane.innerHTML = '<div class="soi-app-savedhead"><span>' + mine.length + ' issues · ' + down + ' downloaded for offline</span>' +
          (missing.length ? '<button type="button" id="soi-app-all">Save all (' + mb(size) + ')</button>' : '<span>All ' + all.length + ' issues are on this phone</span>') + '</div>' +
          '<div class="soi-app-grid">' + mine.map(function (i) {
            var n = readCount(i), tot = i.articles || 1, pct = Math.min(100, Math.round(n / tot * 100)), off = offline(i.slug, have), packed = CFG.bundled.indexOf(i.slug) >= 0;
            return '<div class="soi-app-si"><a href="/issues/' + i.slug + '/">' + cover(i) + '<span class="soi-app-badge' + (off ? '' : ' is-online') + '">' + (off ? 'Offline' : 'Online') + '</span></a>' +
              '<b>' + esc(short(i.period)) + '</b><span class="soi-app-bar"><i style="width:' + pct + '%"></i></span>' +
              '<small>' + (n >= tot ? 'Finished' : n ? n + ' of ' + tot + ' read' : 'Not started') + '</small>' +
              (off && !packed ? '<button type="button" class="soi-app-rm" data-slug="' + i.slug + '" aria-label="Remove ' + esc(i.period) + ' from this phone">Remove</button>' :
                !off ? '<button type="button" class="soi-app-get" data-slug="' + i.slug + '" aria-label="Save ' + esc(i.period) + ' for offline">Save offline</button>' : '') + '</div>';
          }).join('') + '</div>';
      });
    }
    function articles() {
      var l = S.store.articles();
      pane.innerHTML = l.length ? '<div class="soi-app-cards">' + l.map(function (a) {
        return '<a href="/issues/' + a.slug + '/#soi-' + a.id + '">' + cover({ slug: a.slug, period: '' }) + '<span><b>' + esc(a.title) + '</b><small>' + esc([a.label, a.min ? a.min + ' min' : '', a.audio ? 'audio' : ''].filter(Boolean).join(' · ')) + '</small></span></a>';
      }).join('') + '</div>' : '<p class="soi-app-empty">No articles saved yet. Open any article and press <b>Save</b> under its title.</p>';
    }
    function quotes() {
      var l = S.store.quotes();
      pane.innerHTML = l.length ? '<div class="soi-app-quotes">' + l.map(function (q, k) {
        return '<a class="' + (k % 2 ? 'is-light' : '') + '" href="/issues/' + q.s + '/#soi-' + q.a + '"><p>“' + esc(q.t) + '”</p><small>' + esc(q.at) + ' · Issue ' + q.n + '</small></a>';
      }).join('') + '</div>' : '<p class="soi-app-empty">No quotes saved yet. Press <b>Save</b> on any quote in the <a href="/quotes/">quotes library</a>.</p>';
    }
    root.addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) return;
      if (b.dataset.seg) { pick(b.dataset.seg); return; }
      if (b.classList.contains('soi-app-rm')) { A.store.del(b.dataset.slug).then(issues); return; }
      if (b.classList.contains('soi-app-get')) { b.disabled = true; b.textContent = 'Saving…'; A.download(b.dataset.slug).then(issues, function () { b.disabled = false; b.textContent = 'Try again'; S.toast('No internet'); }); return; }
      if (b.id === 'soi-app-all' && !busy) {
        busy = true; b.disabled = true;
        if (navigator.storage && navigator.storage.persist) navigator.storage.persist().catch(function () {});
        haveMap().then(function (have) {
          var todo = all.filter(function (i) { return !offline(i.slug, have); }).reverse(), total = todo.length, done = 0, failed = 0;
          function next() { var it = todo.shift(); if (!it) return Promise.resolve(); return A.download(it.slug, it.v).then(function () { done++; }, function () { failed++; }).then(function () { b.textContent = 'Saving… ' + (done + failed) + ' of ' + total; return next(); }); }
          return Promise.all([next(), next(), next()]).then(function () { busy = false; issues(); if (failed) S.toast(failed + ' could not be saved – check your connection'); else S.toast('All issues saved for offline'); });
        });
      }
    });
    A.manifest(false).then(function (l) { all = l; pick(seg); return A.manifest(true); }).then(function (l) { all = l; if (seg === 'issues' && !busy) issues(); }).catch(function () { pick(seg); });
  }

  /* ================= Profile (sample data) ================= */
  function profile() {
    var signed = false; try { signed = !!localStorage.getItem('soi-signed-in'); } catch (e) {}
    var P = function (d) { return '<svg viewBox="0 0 24 24" aria-hidden="true">' + d + '</svg>'; };
    var tiles = [['Saved', '/saved.html', '<path d="M6 3h12v18l-6-4-6 4z"/>'], ['Downloads', '/saved.html#issues', '<path d="M12 3v12M7 10l5 5 5-5M5 21h14"/>'],
      ['Quotes', '/quotes/', '<path d="M5 6.5A1.5 1.5 0 0 1 6.5 5h2A1.5 1.5 0 0 1 10 6.5V11c0 3.4-1.5 5.8-4.6 7.2M14 6.5A1.5 1.5 0 0 1 15.5 5h2A1.5 1.5 0 0 1 19 6.5V11c0 3.4-1.5 5.8-4.6 7.2"/>'], ['Gems', '/gems.html', '<path d="M6.5 3.5h11l4 5.5L12 20.5 2.5 9z"/><path d="M2.5 9h19"/>']];
    var groups = [['Reading', [['Reading theme & text size', '', '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2"/>'], ['Notifications for new issues', '', '<path d="M6 16V11a6 6 0 0112 0v5l2 2H4zM10 21h4"/>'], ['Downloads & storage', '/saved.html#issues', '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 10h18"/>']]],
      ['Spirit of Islam', [['About Spirit of Islam', '/about/', '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.5h.01"/>'], ['How to use SOI', '', '<path d="M9 9a3 3 0 115 2c-1 .7-2 1.3-2 3M12 18h.01"/><circle cx="12" cy="12" r="9"/>'], ['Rate the app', '', '<path d="m12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/>'], ['Design & development · Md Abullais', '#designer', '<path d="m4 20 4-1L19 8l-3-3L5 16zM14 7l3 3"/>']]]];
    if (signed) groups.push(['Account', [['Log out', '', '<path d="M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10"/>']]]);
    var ph = window.soiNP ? window.soiNP('profile', 'land') : '/assets/photos/n/n12.webp';
    root.innerHTML = '<section class="soi-pf-hero" style="background-image:url(' + ph + ')"><div class="soi-pf-hin">' +
      '<span class="soi-app-avatar" aria-hidden="true">' + SAMPLE.name.charAt(0) + '</span><h1>' + (signed ? 'Hi ' + esc(SAMPLE.name) : 'Your profile') + '</h1>' +
      '<p>' + (signed ? 'Reading since ' + SAMPLE.since : 'Sign in to keep your progress, saved articles and gems on every device.') + '</p>' +
      (signed ? '' : '<a class="soi-pf-signin" href="/profile.html?signin=1">Sign in</a>') + '</div></section>' +
      '<div class="soi-pf-body">' +
      '<a class="soi-app-rank soi-pf-rank" href="/gems.html"><span class="soi-pf-gem">' + P('<path d="M6.5 3.5h11l4 5.5L12 20.5 2.5 9z"/><path d="M2.5 9h19M9 3.5 7.5 9 12 20.5 16.5 9 15 3.5"/>') + '</span><span><b>' + SAMPLE.gems.toLocaleString() + ' gems</b><small>Rank #' + SAMPLE.rankWeek + ' this week</small></span><em>Leaderboard ›</em></a>' +
      '<div class="soi-pf-tiles">' + tiles.map(function (t) { return '<a href="' + t[1] + '"><span>' + P(t[2]) + '</span>' + t[0] + '</a>'; }).join('') + '</div>' +
      '<div class="soi-pf-card soi-app-dash"><div class="soi-pf-h"><h2>My reading</h2>' + sample('Sample') + '</div><div class="soi-pf-stats">' +
      '<div class="is-main"><b>' + SAMPLE.streak + '</b><span>day streak</span></div><div><b>' + SAMPLE.finished + '</b><span>articles finished</span></div>' +
      '<div><b>' + SAMPLE.listened + '</b><span>listened</span></div><div><b>' + SAMPLE.quiz + '</b><span>quiz average</span></div></div>' +
      '<p class="soi-pf-cap">Last 14 days</p><div class="soi-app-cal" role="img" aria-label="Reading streak calendar: 13 of the last 14 days">' + SAMPLE.days.map(function (d) { return '<span' + (d ? ' class="is-on"' : '') + '></span>'; }).join('') + '</div>' +
      '<p class="soi-pf-note">These are example figures. They become yours once sign-in is switched on.</p></div>' +
      groups.map(function (g) { return '<h3 class="soi-pf-gh">' + g[0] + '</h3><div class="soi-pf-card soi-pf-list">' + g[1].map(function (r) { return '<a href="' + (r[1] || '#') + '"' + (r[1] ? '' : ' data-soon') + (r[0] === 'Log out' ? ' class="is-out"' : '') + '><span>' + P(r[2]) + '</span><b>' + esc(r[0]) + '</b><i aria-hidden="true">›</i></a>'; }).join('') + '</div>'; }).join('') +
      '<p class="soi-pf-ver">Spirit of Islam app</p></div>';
    root.addEventListener('click', function (e) { if (e.target.closest('[data-soon]')) soon(e); });
  }

  /* ================= Gems & leaderboard (sample data) ================= */
  function gems() {
    var seg = 'This week';
    root.innerHTML = '<div class="soi-app-gtop"><a href="/profile.html" aria-label="Back"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 12H5M11 6l-6 6 6 6"/></svg></a>' +
      '<button type="button" id="soi-app-gshare" aria-label="Share my progress"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3v13M7 8l5-5 5 5M5 14v6h14v-6"/></svg></button></div>' +
      '<div class="soi-app-ghead"><p class="soi-app-gtitle">SOI Gems</p><p class="soi-app-gname">' + SAMPLE.name.toUpperCase() + '</p><p>Reading since ' + SAMPLE.since + '</p><p>' + sample('Sample data – real points come with sign-in') + '</p></div>' +
      '<div class="soi-app-gtotal"><span class="soi-app-gicon">' + GEM + '</span><span><b>Total gems</b><small>Rank #' + SAMPLE.rankWeek + ' this week · #' + SAMPLE.rankAll + ' all time</small></span><strong>' + SAMPLE.gems.toLocaleString() + '</strong></div>' +
      '<div class="soi-app-gseg" role="tablist">' + Object.keys(SAMPLE.boards).map(function (l) { return '<button type="button" role="tab" data-b="' + l + '">' + l + '</button>'; }).join('') + '</div><div id="soi-app-board"></div>' +
      '<div class="soi-app-earn"><h2>How to earn gems <span>PROPOSED</span></h2>' + SAMPLE.earn.map(function (e) { return '<div><span>' + esc(e[0]) + '</span><strong>' + e[1] + '</strong></div>'; }).join('') + '</div>' +
      '<a class="soi-app-keep" href="/index.html">Keep reading</a>';
    function board() {
      [].forEach.call(root.querySelectorAll('.soi-app-gseg button'), function (b) { b.setAttribute('aria-selected', b.dataset.b === seg ? 'true' : 'false'); });
      document.getElementById('soi-app-board').innerHTML = SAMPLE.boards[seg].map(function (r) {
        return '<div class="' + (r[1].indexOf('you') > -1 ? 'is-you' : '') + '"><span class="soi-app-brank">' + r[0] + '</span><span class="soi-app-bini" aria-hidden="true">' + (r[1] ? r[1].charAt(0) : '·') + '</span><span class="soi-app-bname">' + esc(r[1]) + '</span><span class="soi-app-bgems">' + r[2] + '</span></div>';
      }).join('');
    }
    root.addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (!b) return;
      if (b.dataset.b) { seg = b.dataset.b; board(); } else if (b.id === 'soi-app-gshare') soon();
    });
    board();
  }

  ({ home: home, search: search, saved: saved, profile: profile, gems: gems }[screen] || function () {})();
};
