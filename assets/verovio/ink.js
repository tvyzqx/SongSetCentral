// Pen marks on the engraved notes, for the app (index.html) and the web
// (web-shim.js). A stroke belongs to a bar, not to a place on the page: when
// the lines break elsewhere, on another device or after turning it, the
// stroke goes with its bar.
//
//   {a: bar, x: where in the bar (0..1), t: tool, p: [x, y, x, y, …]}
//
// The points are relative to that place on the top line of the bar's first
// staff, in spaces between its lines, so they fit every size. The app keeps the strokes; here they are only drawn and made.
(function () {
  var COLORS = { red: '#B62435', blue: '#1F5FA8', black: '#2A1D12', marker: '#F0B93B' };
  var NS = 'http://www.w3.org/2000/svg';

  // scroller: what scrolls; content: what holds the notes and is as high as
  // they are; onChange: gets all strokes after one was made or erased.
  window.sccInk = function (scroller, content, onChange) {
    var strokes = [];
    // Marks of other layers: shown below, never changed here.
    var under = [];
    var tool = '';
    var dark = false;
    var penSeen = false;
    var layer = null;
    var current = null;
    var scrollFrom = null;

    function bars() {
      var list = [];
      var nodes = content.querySelectorAll('.measure');
      for (var i = 0; i < nodes.length; i++) {
        var staff = nodes[i].querySelector('.staff');
        var lines = staff ? staff.querySelectorAll(':scope > path') : [];
        var r = (lines[0] || nodes[i]).getBoundingClientRect();
        var space = lines.length > 1
          ? (lines[lines.length - 1].getBoundingClientRect().top - r.top) / (lines.length - 1) : 0;
        list.push({ left: r.left, top: r.top, width: r.width, space: space || 7 });
      }
      return list;
    }

    function origin() { return layer.getBoundingClientRect(); }

    function path(points, dx, dy, k) {
      var d = '';
      for (var i = 0; i < points.length; i += 2) {
        d += (i ? 'L' : 'M') + (points[i] * k + dx).toFixed(1) + ' ' + (points[i + 1] * k + dy).toFixed(1);
      }
      // A dot is a line, too.
      if (points.length === 2) d += 'l0.1 0';
      return d;
    }

    function line(t, d, k) {
      var el = document.createElementNS(NS, 'path');
      el.setAttribute('d', d);
      el.setAttribute('fill', 'none');
      // Dark brown cannot be seen on the black of the stage.
      el.setAttribute('stroke', dark && t === 'black' ? '#F3E9DC' : COLORS[t] || COLORS.red);
      el.setAttribute('stroke-width', (t === 'marker' ? 1.7 : 0.33) * k);
      if (t === 'marker') el.setAttribute('stroke-opacity', 0.4);
      el.setAttribute('stroke-linecap', 'round');
      el.setAttribute('stroke-linejoin', 'round');
      layer.appendChild(el);
      return el;
    }

    // Where a stroke lies now; null when its bar is not there any more.
    function place(s, list, o) {
      var b = list[s.a];
      return b ? { x: b.left - o.left + s.x * b.width, y: b.top - o.top, k: b.space } : null;
    }

    function redraw() {
      if (!layer || !layer.isConnected) {
        layer = document.createElementNS(NS, 'svg');
        layer.setAttribute('data-ink', '1');
        layer.style.cssText = 'position:absolute;left:0;top:0;width:100%;';
        content.style.position = 'relative';
        content.appendChild(layer);
        layer.addEventListener('pointerdown', down);
        layer.addEventListener('pointermove', move);
        layer.addEventListener('pointerup', up);
        layer.addEventListener('pointercancel', cancel);
      }
      layer.style.height = '0';
      layer.style.height = content.scrollHeight + 'px';
      layer.style.pointerEvents = tool ? 'auto' : 'none';
      layer.style.touchAction = tool ? 'none' : 'auto';
      layer.style.cursor = tool ? 'crosshair' : '';
      while (layer.firstChild) layer.removeChild(layer.firstChild);
      var list = bars();
      var o = origin();
      under.concat(strokes).forEach(function (s) {
        var at = place(s, list, o);
        if (at) line(s.t, path(s.p, at.x, at.y, at.k), at.k);
      });
    }

    function at(ev) {
      var o = origin();
      return [ev.clientX - o.left, ev.clientY - o.top];
    }

    function down(ev) {
      if (!tool || ev.button > 0) return;
      ev.preventDefault();
      ev.stopPropagation();
      if (ev.pointerType === 'pen') penSeen = true;
      try { layer.setPointerCapture(ev.pointerId); } catch (_) { /* gone already */ }
      // With a pen in use, fingers move the page.
      if (penSeen && ev.pointerType === 'touch') {
        scrollFrom = { id: ev.pointerId, y: ev.clientY };
        return;
      }
      var p = at(ev);
      if (tool === 'eraser') {
        current = { id: ev.pointerId, erased: false };
        erase(p);
      } else {
        var some = bars()[0];
        current = { id: ev.pointerId, p: p, el: line(tool, path(p, 0, 0, 1), some ? some.space : 7) };
      }
    }

    function move(ev) {
      if (scrollFrom && ev.pointerId === scrollFrom.id) {
        scroller.scrollTop += scrollFrom.y - ev.clientY;
        scrollFrom.y = ev.clientY;
        return;
      }
      if (!current || ev.pointerId !== current.id) return;
      ev.preventDefault();
      var p = at(ev);
      if (!current.p) return erase(p);
      var n = current.p.length;
      if (Math.hypot(p[0] - current.p[n - 2], p[1] - current.p[n - 1]) < 1.5) return;
      current.p.push(p[0], p[1]);
      current.el.setAttribute('d', path(current.p, 0, 0, 1));
    }

    function up(ev) {
      if (scrollFrom && ev.pointerId === scrollFrom.id) { scrollFrom = null; return; }
      if (!current || ev.pointerId !== current.id) return;
      var done = current;
      current = null;
      if (done.p) {
        var s = anchored(done.p);
        if (!s) return redraw();
        strokes.push(s);
      } else if (!done.erased) {
        return;
      }
      redraw();
      onChange(JSON.stringify(strokes));
    }

    function cancel(ev) {
      if (scrollFrom && ev.pointerId === scrollFrom.id) scrollFrom = null;
      if (current && ev.pointerId === current.id) { current = null; redraw(); }
    }

    // The bar nearest to the middle of the stroke.
    function anchored(p) {
      var o = origin();
      var x0 = Infinity, x1 = -Infinity, y0 = Infinity, y1 = -Infinity, i;
      for (i = 0; i < p.length; i += 2) {
        x0 = Math.min(x0, p[i]); x1 = Math.max(x1, p[i]);
        y0 = Math.min(y0, p[i + 1]); y1 = Math.max(y1, p[i + 1]);
      }
      var x = (x0 + x1) / 2, y = (y0 + y1) / 2;
      var best = -1, least = Infinity;
      var list = bars();
      for (i = 0; i < list.length; i++) {
        var b = list[i];
        var l = b.left - o.left, t = b.top - o.top;
        var d = Math.max(l - x, 0, x - l - b.width) + Math.abs(y - t);
        if (d < least) { least = d; best = i; }
      }
      if (best < 0) return null;
      var m = list[best];
      var ax = m.width ? (x - (m.left - o.left)) / m.width : 0;
      var ox = m.left - o.left + ax * m.width, oy = m.top - o.top;
      var q = [];
      for (i = 0; i < p.length; i += 2) {
        q.push(Math.round((p[i] - ox) / m.space * 100) / 100, Math.round((p[i + 1] - oy) / m.space * 100) / 100);
      }
      return { a: best, x: Math.round(ax * 1000) / 1000, t: tool, p: q };
    }

    function erase(p) {
      var list = bars(), o = origin();
      var left = strokes.filter(function (s) {
        var w = place(s, list, o);
        if (!w) return true;
        for (var i = 0; i < s.p.length; i += 2) {
          if (Math.hypot(s.p[i] * w.k + w.x - p[0], s.p[i + 1] * w.k + w.y - p[1]) < 12) return false;
        }
        return true;
      });
      if (left.length === strokes.length) return;
      strokes = left;
      current.erased = true;
      redraw();
    }

    new ResizeObserver(function () { if (layer) redraw(); }).observe(content);

    return {
      // json: the strokes; t: the tool, '' = only show; below: strokes of other
      // layers.
      set: function (json, t, onBlack, below) {
        dark = !!onBlack;
        strokes = JSON.parse(json);
        under = JSON.parse(below || '[]');
        tool = t;
        redraw();
      },
      redraw: redraw,
    };
  };
})();
