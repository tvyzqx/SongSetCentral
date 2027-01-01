// Verovio on the web (lib/core/notation/verovio_view_web.dart). A file of its
// own, not an inline script: the server's Content Security Policy allows
// scripts only from the app's own address.
(function () {
  var SCALE = 40;
  var tk = null;
  var queue = {};
  var marks = {};
  var inks = {};
  var inkState = {};
  var plays = {};
  var told = {};
  window.sccWebReady = false;

  function host(divId) { return document.getElementById(divId); }

  function find(root, id) {
    return root.querySelector('[id="' + id + '"]') ||
      root.querySelector('[id^="' + id + '"], [data-harm="' + id + '"]');
  }

  var looks = {};
  var jumps = {};
  var opts = {};

  window.sccWebRender = function (divId, xml, options) {
    queue[divId] = xml;
    opts[divId] = JSON.parse(options || '{}');
    if (window.sccWebReady) drain(divId, 0);
  };

  // Flutter adds the element of a view a little later than it creates the
  // view: wait for it instead of drawing nothing.
  function drain(divId, tries) {
    var xml = queue[divId];
    if (xml === undefined) return;
    var el = host(divId);
    if (!el || !el.clientWidth) {
      if (tries < 300) setTimeout(function () { drain(divId, tries + 1); }, 33);
      return;
    }
    delete queue[divId];
    draw(el, xml, opts[divId]);
    window.sccNotes.mark(el, looks[divId]);
    if (marks[divId]) window.sccWebHighlight(divId, marks[divId]);
    ink(divId);
    if (plays[divId]) window.sccNotes.play(el, el, plays[divId], el.clientHeight);
    if (jumps[divId]) { var to = jumps[divId]; delete jumps[divId]; window.sccWebScrollTo(divId, to); }
  }

  // Pen marks (ink.js); [state] is [strokes as JSON, tool].
  window.sccWebInk = function (divId, json, tool, under) {
    inkState[divId] = [json, tool, under];
    ink(divId);
  };

  function ink(divId) {
    var el = host(divId);
    if (!el || !inkState[divId] || !window.sccInk || !el.querySelector('.measure')) return;
    if (!inks[divId]) {
      inks[divId] = window.sccInk(el, el, function (json) { window.sccWebOnInk(divId, json); });
    }
    inks[divId].set(inkState[divId][0], inkState[divId][1], !!(opts[divId] || {}).dark, inkState[divId][2]);
  }

  window.sccWebDispose = function (divId) {
    delete inks[divId];
    delete inkState[divId];
    delete looks[divId];
    delete opts[divId];
    delete plays[divId];
  };

  window.sccWebMarks = function (divId, json) {
    looks[divId] = json;
    var el = host(divId);
    if (el) window.sccNotes.mark(el, json);
  };

  window.sccWebPrint = function (divId, xml, ratio, names) {
    window.sccNotes.print(tk, xml, ratio, function (pages) { window.sccWebOnPages(divId, JSON.stringify(pages)); }, names);
  };

  window.sccWebTurn = function (divId, by) {
    var el = host(divId);
    if (el) window.sccNotes.turn(el, el, by, el.clientHeight);
  };

  window.sccWebPlay = function (divId, json) {
    plays[divId] = json;
    var el = host(divId);
    if (el && queue[divId] === undefined && window.sccNotes) window.sccNotes.play(el, el, json, el.clientHeight);
  };

  function draw(el, xml, opt) {
    try {
      opt.width = el.clientWidth;
      el.style.background = opt.dark ? '#000' : '#fff';
      el.style.touchAction = opt.stage ? 'pan-y' : '';
      el.style.overflowX = opt.stage ? 'hidden' : '';
      window.sccNotes.touch(el, function () { return el; },
        function () { return !!(opts[el.id] || {}).stage; },
        function (what) { window.sccWebOnTap(el.id, what); });
      window.sccNotes.draw(tk, el, xml, opt);
      if (window.sccWebOnDrawn) window.sccWebOnDrawn(el.id, opt.step || 0);
    } catch (e) {
      console.error('Verovio', e);
      if (window.sccWebOnDrawn) window.sccWebOnDrawn(el.id, -1);
    }
  }

  window.sccWebHighlight = function (divId, id) {
    marks[divId] = id;
    var el = host(divId);
    if (!el) return;
    var old = el.querySelectorAll('.scc-sel');
    for (var i = 0; i < old.length; i++) old[i].classList.remove('scc-sel');
    if (!id) return;
    var hit = find(el, id);
    if (hit) hit.classList.add('scc-sel');
  };

  window.sccWebScrollTo = function (divId, id) {
    var el = host(divId);
    // Not drawn yet: jump there afterwards.
    if (!el || queue[divId] !== undefined) { jumps[divId] = id; return; }
    if (id.indexOf('bar:') === 0) { window.sccNotes.toBar(el, el, id); return; }
    var hit = find(el, id);
    if (hit) hit.scrollIntoView({ block: 'center', behavior: 'smooth' });
  };

  // Where the stage is; scrolling does not bubble, so it is caught on its way
  // down.
  document.addEventListener('scroll', function (ev) {
    var el = ev.target;
    if (!el.hasAttribute || !el.hasAttribute('data-scc') || !(opts[el.id] || {}).stage || !window.sccWebOnTap) return;
    clearTimeout(told[el.id]);
    told[el.id] = setTimeout(function () { window.sccWebOnTap(el.id, window.sccNotes.place(el, el)); }, 160);
  }, true);

  // One listener for all notes of all views.
  document.addEventListener('click', function (ev) {
    var view = ev.target.closest && ev.target.closest('[data-scc]');
    if (!view || !window.sccWebOnTap) return;
    if ((opts[view.id] || {}).bars) {
      var bar = window.sccNotes.barAt(view, ev.clientX, ev.clientY);
      if (bar >= 0) window.sccWebOnTap(view.id, 'measure:' + bar);
      return;
    }
    if ((opts[view.id] || {}).stage) {
      if (window.sccNotes.held()) return;
      var r = view.getBoundingClientRect();
      window.sccWebOnTap(view.id, 'tap:' + (ev.clientX - r.left) / r.width);
      return;
    }
    var id = window.sccNotes.hit(ev.target);
    if (!id && (opts[view.id] || {}).places) {
      var near = window.sccNotes.barAt(view, ev.clientX, ev.clientY);
      if (near >= 0) id = 'measure:' + near;
    }
    if (id) window.sccWebOnTap(view.id, id);
  });

  var base = document.currentScript.src;
  var font = document.createElement('script');
  font.src = new URL('font.js', base).href;
  var shared = document.createElement('script');
  shared.src = new URL('notes.js', base).href;
  font.onload = font.onerror = function () { document.head.appendChild(shared); };
  shared.onload = function () {
    var style = document.createElement('style');
    style.textContent = window.sccNotes.css;
    document.head.appendChild(style);
    begin();
  };
  document.head.appendChild(font);

  var pen = document.createElement('script');
  pen.src = new URL('ink.js', document.currentScript.src).href;
  pen.onload = function () { for (var id in inkState) ink(id); };
  document.head.appendChild(pen);

  // Both scripts have to be there, whichever comes first.
  var loaded = false;
  function begin() {
    if (!loaded || !window.sccNotes) return;
    if (verovio.module.calledRun) start();
    else verovio.module.onRuntimeInitialized = start;
  }
  function start() {
    if (tk) return;
    tk = new verovio.toolkit();
    tk.setOptions({ scale: SCALE, adjustPageHeight: true, breaks: 'auto', header: 'none', footer: 'none' });
    window.sccNotes.ready(function () {
      window.sccWebReady = true;
      for (var id in queue) drain(id, 0);
    });
  }

  var toolkit = document.createElement('script');
  toolkit.src = new URL('verovio-toolkit-wasm.js', document.currentScript.src).href;
  toolkit.onload = function () {
    loaded = true;
    begin();
  };
  document.head.appendChild(toolkit);
})();
