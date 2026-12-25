// What the app (index.html) and the web (web-shim.js) have in common about the
// engraved notes: drawing, colouring places to look at, taps, turning pages.
(function () {
  var SCALE = 40;

  function all(root, sel) { return Array.prototype.slice.call(root.querySelectorAll(sel)); }

  // Do syllables of one line touch? Checked in what was drawn, because fonts
  // differ from device to device.
  function crowded(el) {
    var rows = {};
    all(el, '.syl').forEach(function (s) {
      // Only the letters: the hyphens to the next syllable are in there, too.
      var t = s.querySelector('text');
      var r = t && t.getBoundingClientRect();
      if (!r || !r.width) return;
      var key = Math.round(r.bottom / 3);
      (rows[key] = rows[key] || []).push(r);
    });
    for (var k in rows) {
      var list = rows[k].sort(function (a, b) { return a.left - b.left; });
      for (var i = 1; i < list.length; i++) {
        if (list[i].left < list[i - 1].right + 1.5) return true;
      }
    }
    return false;
  }

  window.sccNotes = {
    // tk: the toolkit; el: gets the drawing; opt: {zoom, dark, width}.
    draw: function (tk, el, xml, opt) {
      var scale = SCALE * (opt.zoom || 1);
      var steps = [
        { spacingLinear: 0.25, spacingNonLinear: 0.6, lyricWordSpace: 1.2 },
        { spacingLinear: 0.33, spacingNonLinear: 0.6, lyricWordSpace: 1.8 },
        { spacingLinear: 0.45, spacingNonLinear: 0.65, lyricWordSpace: 2.4 },
        { spacingLinear: 0.6, spacingNonLinear: 0.7, lyricWordSpace: 3 }
      ];
      for (var i = 0; i < steps.length; i++) {
        var o = steps[i];
        // Lines as long as the view is wide, so notes are readable on a phone.
        o.pageWidth = Math.max(700, Math.round(opt.width * 100 / scale));
        o.scale = scale;
        tk.setOptions(o);
        tk.loadData(xml);
        var html = '';
        for (var page = 1; page <= tk.getPageCount(); page++) html += tk.renderToSVG(page);
        el.innerHTML = html;
        all(el, ':scope > svg').forEach(function (s) {
          s.style.width = '100%';
          s.style.height = 'auto';
          s.style.display = 'block';
          s.style.filter = opt.dark ? 'invert(1)' : '';
        });
        if (!crowded(el)) break;
      }
      all(el, '.measure').forEach(function (m, n) {
        all(m, '.harm').forEach(function (h) {
          var a = tk.getElementAttr(h.id);
          h.setAttribute('data-harm', 'harm:' + n + ':' + (a.tstamp || 1));
        });
        all(m, '.verse').forEach(function (v) {
          v.setAttribute('data-verse', tk.getElementAttr(v.id).n || '1');
        });
      });
    },

    // Pages for printing as PNG (base64). done gets the list; the drawing on the
    // screen stays as it is.
    print: function (tk, xml, ratio, done) {
      tk.setOptions({ scale: 100, pageWidth: 1900, pageHeight: Math.round(1900 * ratio),
        adjustPageHeight: false, spacingLinear: 0.3, spacingNonLinear: 0.6, lyricWordSpace: 1.8,
        pageMarginLeft: 20, pageMarginRight: 20, pageMarginTop: 10, pageMarginBottom: 10, unit: 8.5 });
      tk.loadData(xml);
      var svgs = [];
      for (var p = 1; p <= tk.getPageCount(); p++) svgs.push(tk.renderToSVG(p));
      tk.setOptions({ adjustPageHeight: true, pageHeight: 2970, unit: 9,
        pageMarginLeft: 50, pageMarginRight: 50, pageMarginTop: 50, pageMarginBottom: 50 });
      var out = [];
      (function next(i) {
        if (i === svgs.length) return done(out);
        var img = new Image();
        img.onload = function () {
          var c = document.createElement('canvas');
          c.width = 1785;
          c.height = Math.round(1785 * ratio);
          var g = c.getContext('2d');
          g.fillStyle = '#fff';
          g.fillRect(0, 0, c.width, c.height);
          g.drawImage(img, 0, 0, c.width, c.height);
          out.push(c.toDataURL('image/png').split(',')[1]);
          next(i + 1);
        };
        img.onerror = function () { done([]); };
        // A picture cannot use the fonts of the page: put them in.
        var svg = svgs[i].replace(/(<svg[^>]*>)/, '$1<style>' + (window.sccFont || '') + '</style>');
        img.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg);
      })(0);
    },

    // What was tapped: a chord, a syllable with its verse, a note; '' = none.
    hit: function (target) {
      if (!target.closest) return '';
      var h = target.closest('.harm');
      if (h) return h.getAttribute('data-harm') || '';
      var n = target.closest('.note, .rest, .chord');
      if (!n) return '';
      if (n.classList.contains('chord')) n = n.querySelector('.note') || n;
      var v = target.closest('.verse');
      return n.id ? n.id + (v ? '|v' + v.getAttribute('data-verse') : '') : '';
    },

    // json: {notes: [[id, verse]], chords: ['harm:bar:tstamp']}
    mark: function (el, json) {
      all(el, '.scc-look').forEach(function (e) { e.classList.remove('scc-look'); });
      if (!json) return;
      var m = JSON.parse(json);
      (m.notes || []).forEach(function (n) {
        var note = el.querySelector('[id^="' + n[0] + '"]');
        if (!note) return;
        var own = all(note, '.verse').filter(function (v) { return v.getAttribute('data-verse') === String(n[1]); });
        // In a chord the text hangs on the chord.
        if (!own.length && note.closest('.chord')) {
          own = all(note.closest('.chord'), '.verse').filter(function (v) { return v.getAttribute('data-verse') === String(n[1]); });
        }
        (own.length ? own : [note]).forEach(function (e) { e.classList.add('scc-look'); });
      });
      (m.chords || []).forEach(function (c) {
        all(el, '[data-harm="' + c + '"]').forEach(function (e) { e.classList.add('scc-look'); });
      });
    },

    // Turns by whole systems, so that none is cut in two. by: 1, -1 or a part
    // of it (half a page).
    turn: function (scroller, el, by, height) {
      var top = scroller.scrollTop;
      var systems = all(el, '.system').map(function (s) {
        var r = s.getBoundingClientRect();
        var t = r.top - el.getBoundingClientRect().top + (scroller === el ? top : 0);
        return { top: t, bottom: t + r.height };
      });
      if (!systems.length) return;
      var max = scroller.scrollHeight - height;
      var to;
      if (by > 0) {
        var line = top + height * by;
        var next = systems.filter(function (s) { return s.bottom > line - 4 && s.top > top + 12; })[0];
        if (next) {
          to = next.top - 8;
          // The last page starts with a whole system, too: room below it.
          if (to > max) {
            var room = el.querySelector('.scc-room');
            if (!room) {
              room = document.createElement('div');
              room.className = 'scc-room';
              el.appendChild(room);
            }
            room.style.height = Math.ceil(room.offsetHeight + to - max) + 'px';
            max = scroller.scrollHeight - height;
          }
        } else if (systems.some(function (s) { return s.bottom > top + height + 4; })) {
          // A system higher than the screen.
          to = top + height * by;
        } else {
          return;
        }
      } else {
        var from = top + height * by;
        var first = systems.filter(function (s) { return s.top >= from - 4; })[0];
        to = first ? first.top - 8 : 0;
        if (to >= top - 8) to = top + height * by;
      }
      scroller.scrollTo({ top: Math.max(0, Math.min(max, to)), behavior: 'smooth' });
    },

    // Before the first drawing: the widths decide where syllables go.
    ready: function (then) {
      if (!document.fonts || !document.fonts.load) return then();
      var go = function () { var f = then; then = function () {}; f(); };
      Promise.all([document.fonts.load("16px Times"), document.fonts.load("bold 16px Times"), document.fonts.load("italic 16px Times")]).then(go, go);
      setTimeout(go, 1500);
    },

    css: (window.sccFont || '') + '.scc-sel, .scc-sel * { fill:#B62435 !important; stroke:#B62435 !important; }' +
      ' .scc-look, .scc-look * { fill:#1F5FA8 !important; stroke:#1F5FA8; stroke-width:0; text-decoration: underline wavy #1F5FA8 !important; font-weight: bold; }' +
      ' .note, .rest, .harm { cursor: pointer; }'
  };
})();
