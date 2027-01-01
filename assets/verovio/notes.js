// What the app (index.html) and the web (web-shim.js) have in common about the
// engraved notes: drawing, colouring places to look at, taps, turning pages.
(function () {
  var SCALE = 40;
  // A chord is held: 1; when it was let go: the time.
  var held = 0;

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

  // Chord names the German way: B is H, B flat is B. Only what is drawn; the
  // notes themselves stay as they are.
  function german(root) {
    all(root, '.harm').forEach(function (h) {
      var bits = all(h, 'tspan').filter(function (t) { return !t.querySelector('tspan'); });
      bits.forEach(function (t, i) {
        var next = bits[i + 1];
        // The flat is a sign of the music font of its own.
        var flat = !!next && /^\s*[\uEA64\uE260\u266D]\s*$/.test(next.textContent);
        var name = i === 0 ? /(^\s*|\/)B/g : /(\/)B/g;
        t.textContent = t.textContent.replace(name, function (hit, before, at, whole) {
          var after = whole.slice(at + hit.length);
          if (/^[b\u266D]/.test(after)) return before + 'B\u0000';
          if (flat && !after.trim()) { next.textContent = ''; return before + 'B'; }
          return before + 'H';
        }).replace(/\u0000[b\u266D]/g, '');
      });
    });
  }

  // Do Re Mi: the letter at the beginning and behind a line becomes a syllable.
  function solfege(root, french) {
    var names = { C: 'Do', D: french ? 'R\u00E9' : 'Re', E: 'Mi', F: 'Fa', G: 'Sol', A: 'La', B: 'Si' };
    all(root, '.harm').forEach(function (h) {
      all(h, 'tspan').filter(function (t) { return !t.querySelector('tspan'); }).forEach(function (t, i) {
        t.textContent = t.textContent.replace(i === 0 ? /(^\s*|\/)([A-G])/g : /(\/)([A-G])/g,
          function (hit, before, letter) { return before + names[letter]; });
      });
    });
  }

  function rename(root, names) {
    if (names === 'german') german(root);
    else if (names) solfege(root, names === 'solfege-fr');
  }

  window.sccNotes = {
    // tk: the toolkit; el: gets the drawing; opt: {zoom, dark, width, step}.
    // opt.step: where to begin with the room for syllables; then what was needed.
    draw: function (tk, el, xml, opt) {
      var scale = SCALE * (opt.zoom || 1);
      var steps = [
        { spacingLinear: 0.25, spacingNonLinear: 0.6, lyricWordSpace: 1.2 },
        { spacingLinear: 0.33, spacingNonLinear: 0.6, lyricWordSpace: 1.8 },
        { spacingLinear: 0.45, spacingNonLinear: 0.65, lyricWordSpace: 2.4 },
        { spacingLinear: 0.6, spacingNonLinear: 0.7, lyricWordSpace: 3 }
      ];
      for (var i = Math.min(opt.step || 0, steps.length - 1); i < steps.length; i++) {
        var o = steps[i];
        opt.step = i;
        // Lines as long as the view is wide, so notes are readable on a phone.
        o.pageWidth = Math.max(opt.stage ? 420 : 700, Math.round(opt.width * 100 / scale));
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
        rename(el, opt.names);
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
    print: function (tk, xml, ratio, done, names) {
      tk.setOptions({ scale: 100, pageWidth: 1900, pageHeight: Math.round(1900 * ratio),
        adjustPageHeight: false, spacingLinear: 0.3, spacingNonLinear: 0.6, lyricWordSpace: 1.8,
        pageMarginLeft: 20, pageMarginRight: 20, pageMarginTop: 10, pageMarginBottom: 10, unit: 8.5 });
      tk.loadData(xml);
      var svgs = [];
      for (var p = 1; p <= tk.getPageCount(); p++) svgs.push(tk.renderToSVG(p));
      if (names) svgs = svgs.map(function (svg) {
        var doc = new DOMParser().parseFromString(svg, 'image/svg+xml');
        rename(doc.documentElement, names);
        return new XMLSerializer().serializeToString(doc.documentElement);
      });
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

    // Fingers on the stage: two make the notes larger ('pinch:<by>'), one to
    // the side goes to another song ('swipe:1' = on, 'swipe:-1' = back).
    // A chord that is held says 'hold:harm:<bar>:<place>', and is no tap then.
    // area: gets the touches; el: has the drawing; on(): whether this is a stage.
    touch: function (area, el, on, tell) {
      if (area.sccTouch) return;
      area.sccTouch = true;
      var span = 0, by = 1, from = null, hold = null;
      function wide(t) { return Math.hypot(t[0].clientX - t[1].clientX, t[0].clientY - t[1].clientY); }
      function look(part) {
        all(el(), ':scope > svg').forEach(function (s) { s.style.width = part * 100 + '%'; });
      }
      function letGo() {
        clearTimeout(hold);
        hold = null;
        if (held === 1) held = Date.now();
      }
      function press(x, y) {
        letGo();
        held = 0;
        hold = setTimeout(function () {
          var id = window.sccNotes.chordNear(el(), x, y);
          if (!id) return;
          held = 1;
          from = null;
          tell('hold:' + id);
        }, 500);
      }
      // A mouse is held the same way.
      area.addEventListener('mousedown', function (ev) {
        if (on() && ev.button === 0) press(ev.clientX, ev.clientY);
      });
      area.addEventListener('mouseup', letGo);
      area.addEventListener('mousemove', function (ev) {
        if (hold && held !== 1 && ev.movementX * ev.movementX + ev.movementY * ev.movementY > 16) letGo();
      });
      area.addEventListener('touchstart', function (ev) {
        if (!on()) return;
        if (ev.touches.length === 1 && !span) press(ev.touches[0].clientX, ev.touches[0].clientY);
        else letGo();
        if (ev.touches.length === 2) {
          span = wide(ev.touches);
          by = 1;
          from = null;
        } else {
          from = ev.touches.length === 1 && !span
            ? { x: ev.touches[0].clientX, y: ev.touches[0].clientY, at: Date.now() } : null;
        }
      }, { passive: true });
      area.addEventListener('touchmove', function (ev) {
        if (from && Math.hypot(ev.touches[0].clientX - from.x, ev.touches[0].clientY - from.y) > 12) letGo();
        if (!span || ev.touches.length < 2) return;
        if (ev.cancelable) ev.preventDefault();
        by = Math.max(0.3, Math.min(4, wide(ev.touches) / span));
        look(by);
      }, { passive: false });
      function end(ev) {
        letGo();
        if (span) {
          if (ev.touches.length > 1) return;
          span = 0;
          // Drawn anew in the new size; until then as before.
          look(1);
          if (Math.abs(by - 1) > 0.02) tell('pinch:' + by.toFixed(3));
          return;
        }
        if (!from || ev.type !== 'touchend' || !ev.changedTouches.length) { from = null; return; }
        var x = ev.changedTouches[0].clientX - from.x, y = ev.changedTouches[0].clientY - from.y;
        if (Math.abs(x) > 60 && Math.abs(x) > 2 * Math.abs(y) && Date.now() - from.at < 1000) {
          tell('swipe:' + (x < 0 ? 1 : -1));
        }
        from = null;
      }
      area.addEventListener('touchend', end);
      area.addEventListener('touchcancel', end);
    },

    // Whether the click that comes now ends a hold.
    held: function () {
      return held === 1 || Date.now() - held < 500;
    },

    // The chord at a place, or close to it: letters are smaller than fingers.
    chordNear: function (el, x, y) {
      var best = '', least = 28;
      all(el, '[data-harm]').forEach(function (h) {
        var r = h.getBoundingClientRect();
        var far = Math.hypot(Math.max(r.left - x, 0, x - r.right), Math.max(r.top - y, 0, y - r.bottom));
        if (far < least) { least = far; best = h.getAttribute('data-harm'); }
      });
      return best;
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

    // Where every bar lies, relative to el's content.
    bars: function (scroller, el) {
      var o = el.getBoundingClientRect(), down = scroller === el ? scroller.scrollTop : 0;
      return all(el, '.measure').map(function (m) {
        var r = m.getBoundingClientRect(), s = m.closest('.system'), q = (s || m).getBoundingClientRect();
        return { left: r.left - o.left, width: r.width, top: q.top - o.top + down, height: q.height };
      });
    },

    // The first bar that is seen, and how far down the notes are (0..1), as
    // 'bar:n:part'.
    place: function (scroller, el) {
      var top = scroller.scrollTop + 4, list = this.bars(scroller, el);
      for (var i = 0; i < list.length; i++) {
        if (list[i].top + list[i].height * 0.6 > top) {
          return 'bar:' + i + ':' + (scroller.scrollTop / Math.max(1, scroller.scrollHeight)).toFixed(4);
        }
      }
      return 'bar:0:0';
    },

    // Puts the line with bar n at the top; id: 'bar:n'.
    toBar: function (scroller, el, id) {
      var b = this.bars(scroller, el)[parseInt(id.split(':')[1], 10)];
      if (b) scroller.scrollTo({ top: Math.max(0, b.top - 8), behavior: 'smooth' });
    },

    // The bar at a point of the window, or -1.
    barAt: function (el, x, y) {
      var best = -1, least = Infinity;
      all(el, '.measure').forEach(function (m, i) {
        var r = m.getBoundingClientRect(), q = (m.closest('.system') || m).getBoundingClientRect();
        var d = Math.max(r.left - x, 0, x - r.right) + 3 * Math.max(q.top - y, 0, y - q.bottom);
        if (d < least) { least = d; best = i; }
      });
      return least < 60 ? best : -1;
    },

    // json: {bar, from, to}: shades the bar that sounds and the bars that are
    // repeated, and keeps the line that sounds in view.
    play: function (scroller, el, json, height) {
      all(el, '.scc-play').forEach(function (e) { e.remove(); });
      var p = json ? JSON.parse(json) : {};
      if (p.bar == null && p.from == null) { el.sccLine = null; return; }
      var list = this.bars(scroller, el);
      el.style.position = 'relative';
      function shade(b, look) {
        var d = document.createElement('div');
        d.className = 'scc-play';
        d.style.cssText = 'position:absolute;pointer-events:none;border-radius:4px;left:' + b.left + 'px;top:' + b.top +
          'px;width:' + b.width + 'px;height:' + b.height + 'px;' + look;
        el.appendChild(d);
      }
      if (p.from != null) {
        for (var i = p.from; i <= p.to && i < list.length; i++) {
          shade(list[i], 'background:rgba(31,95,168,.12);border-bottom:3px solid #1F5FA8;border-radius:0;');
        }
      }
      var now = p.bar == null ? null : list[p.bar];
      if (!now) return;
      shade(now, 'background:rgba(240,185,59,.35);');
      if (el.sccLine === now.top) return;
      el.sccLine = now.top;
      var top = scroller.scrollTop;
      if (now.top < top || now.top + now.height > top + height * 0.8) {
        scroller.scrollTo({ top: Math.max(0, now.top - 16), behavior: 'smooth' });
      }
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
      ' .note, .rest, .harm { cursor: pointer; }' +
      // Held, it would be marked as text to copy.
      ' .harm { -webkit-user-select: none; user-select: none; -webkit-touch-callout: none; }'
  };
})();
