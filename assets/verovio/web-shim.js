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
  window.sccWebReady = false;

  function host(divId) { return document.getElementById(divId); }

  function find(root, id) {
    var safe = window.CSS && CSS.escape ? CSS.escape(id) : id;
    return root.querySelector('#' + safe) || root.querySelector('[id^="' + id + '"]');
  }

  window.sccWebRender = function (divId, xml) {
    queue[divId] = xml;
    if (tk) drain(divId, 0);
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
    draw(el, xml);
    if (marks[divId]) window.sccWebHighlight(divId, marks[divId]);
    ink(divId);
  }

  // Pen marks (ink.js); [state] is [strokes as JSON, tool].
  window.sccWebInk = function (divId, json, tool) {
    inkState[divId] = [json, tool];
    ink(divId);
  };

  function ink(divId) {
    var el = host(divId);
    if (!el || !inkState[divId] || !window.sccInk || !el.querySelector('.measure')) return;
    if (!inks[divId]) {
      inks[divId] = window.sccInk(el, el, function (json) { window.sccWebOnInk(divId, json); });
    }
    inks[divId].set(inkState[divId][0], inkState[divId][1]);
  }

  window.sccWebDispose = function (divId) {
    delete inks[divId];
    delete inkState[divId];
  };

  function draw(el, xml) {
    try {
      // Lines as long as the view is wide, so notes are readable on a phone.
      tk.setOptions({ pageWidth: Math.max(800, Math.round(el.clientWidth * 100 / SCALE)) });
      tk.loadData(xml);
      var html = '';
      for (var page = 1; page <= tk.getPageCount(); page++) html += tk.renderToSVG(page);
      el.innerHTML = html;
      var svgs = el.querySelectorAll(':scope > svg');
      for (var i = 0; i < svgs.length; i++) {
        svgs[i].style.width = '100%';
        svgs[i].style.height = 'auto';
        svgs[i].style.display = 'block';
      }
    } catch (e) {
      console.error('Verovio', e);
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
    var hit = el && find(el, id);
    if (hit) hit.scrollIntoView({ block: 'center', behavior: 'smooth' });
  };

  // One listener for all notes of all views.
  document.addEventListener('click', function (ev) {
    var note = ev.target.closest && ev.target.closest('.note, .rest');
    var view = note && note.closest('[data-scc]');
    if (view && note.id && window.sccWebOnTap) window.sccWebOnTap(view.id, note.id);
  });

  var pen = document.createElement('script');
  pen.src = new URL('ink.js', document.currentScript.src).href;
  pen.onload = function () { for (var id in inkState) ink(id); };
  document.head.appendChild(pen);

  var toolkit = document.createElement('script');
  toolkit.src = new URL('verovio-toolkit-wasm.js', document.currentScript.src).href;
  toolkit.onload = function () {
    function start() {
      if (tk) return;
      tk = new verovio.toolkit();
      tk.setOptions({ scale: SCALE, adjustPageHeight: true, breaks: 'auto', header: 'none', footer: 'none' });
      window.sccWebReady = true;
      for (var id in queue) drain(id, 0);
    }
    if (verovio.module.calledRun) start();
    else verovio.module.onRuntimeInitialized = start;
  };
  document.head.appendChild(toolkit);
})();
