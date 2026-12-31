import 'dart:math' as math;
import 'dart:typed_data';

/// Pixels of a picture, four bytes each: red, green, blue and one unused.
typedef Pixels = ({Uint8List rgba, int width, int height});

/// The corners of the sheet of paper in a photo, clockwise from the top left,
/// as parts of its width and height. Null when no sheet stands out, for
/// instance white paper on a white table. A picture 300 to 400 pixels wide is
/// enough.
List<math.Point<double>>? findSheet(Pixels p) {
  final w = p.width, h = p.height;
  if (w < 16 || h < 16) return null;
  final light = _light(p);
  List<math.Point<double>>? best;
  var bestScore = 0.0;
  // Paper is brighter than what it lies on, but by how much depends on the
  // light: the level at which it has the best four sides counts.
  for (var level = 50; level <= 235; level += 8) {
    final part = _largest(light, w, h, level);
    if (part == null || part.size < w * h * 0.15) continue;
    final hull = _hull(part.edge);
    if (hull.length < 4) continue;
    final quad = _fourSides(hull);
    if (quad == null) continue;
    final area = _area(quad);
    // Everything is no sheet that lies on something.
    if (area > w * h * 0.97) continue;
    final hullArea = _area(hull);
    final straight = hullArea / area, full = part.size / hullArea;
    if (straight < 0.93 || full < 0.6) continue;
    final score = straight * straight * full * _step(light, w, h, quad);
    if (score > bestScore) {
      bestScore = score;
      best = quad;
    }
  }
  // Less than this is a fold or a shadow, not the edge of a sheet.
  if (best == null || bestScore < 0.08) return null;
  // A little inside, so that no rim of the table stays.
  final middle = (best[0] + best[1] + best[2] + best[3]) * 0.25;
  return _fromTopLeft([
    for (final c in best.map((c) => c + (middle - c) * 0.012))
      math.Point((c.x / w).clamp(0.0, 1.0), (c.y / h).clamp(0.0, 1.0)),
  ]);
}

/// How much darker it gets when one leaves [quad], 0..1: the least of its four
/// sides counts most. Beyond a side at the rim of the photo nothing is known.
double _step(Uint8List light, int w, int h, List<math.Point<double>> quad) {
  final middle = (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25;
  var least = 1.0, sum = 0.0;
  for (var i = 0; i < 4; i++) {
    final a = quad[i], b = quad[(i + 1) % 4];
    final length = a.distanceTo(b);
    if (length < 1) return 0;
    var out = math.Point((b.y - a.y) / length, (a.x - b.x) / length);
    if ((middle.x - a.x) * out.x + (middle.y - a.y) * out.y > 0) out *= -1.0;
    final steps = <double>[];
    for (var t = 0.05; t < 0.96; t += 0.05) {
      final p = a + (b - a) * t;
      double at(double by) {
        final x = (p.x + out.x * by).round(), y = (p.y + out.y * by).round();
        return x < 0 || y < 0 || x >= w || y >= h ? -1 : light[y * w + x] + 1;
      }

      final inside = at(-4), outside = at(4);
      steps.add(inside < 0 || outside < 0
          ? 0.1
          : ((inside - outside) / inside).clamp(0.0, 1.0));
    }
    steps.sort();
    final step = steps[steps.length ~/ 2];
    least = math.min(least, step);
    sum += step;
  }
  return (least * 3 + sum / 4) / 4;
}

/// Brightness, a little smoothed, so that single dark pixels do not count.
Uint8List _light(Pixels p) {
  final w = p.width, h = p.height, d = p.rgba;
  int at(int x, int y) {
    final i = (y.clamp(0, h - 1) * w + x.clamp(0, w - 1)) * 4;
    return (d[i] * 3 + d[i + 1] * 6 + d[i + 2]) ~/ 10;
  }

  final out = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      out[y * w + x] = (at(x, y) * 2 +
              at(x - 1, y) +
              at(x + 1, y) +
              at(x, y - 1) +
              at(x, y + 1)) ~/
          6;
    }
  }
  return out;
}

/// The largest connected part brighter than [level], with the first and last
/// pixel of each of its rows.
({int size, List<math.Point<double>> edge})? _largest(
    Uint8List light, int w, int h, int level) {
  final seen = Uint8List(w * h);
  final stack = <int>[];
  ({int size, List<int> first, List<int> last})? best;
  for (var start = 0; start < light.length; start++) {
    if (seen[start] != 0 || light[start] <= level) continue;
    final first = List.filled(h, w), last = List.filled(h, -1);
    var size = 0;
    seen[start] = 1;
    stack.add(start);
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      final x = i % w, y = i ~/ w;
      size++;
      if (x < first[y]) first[y] = x;
      if (x > last[y]) last[y] = x;
      void go(int n) {
        if (seen[n] == 0 && light[n] > level) {
          seen[n] = 1;
          stack.add(n);
        }
      }

      if (x > 0) go(i - 1);
      if (x < w - 1) go(i + 1);
      if (y > 0) go(i - w);
      if (y < h - 1) go(i + w);
    }
    if (best == null || size > best.size) {
      best = (size: size, first: first, last: last);
    }
  }
  if (best == null) return null;
  return (
    size: best.size,
    edge: [
      for (var y = 0; y < h; y++)
        if (best.last[y] >= 0) ...[
          // The corners of the pixels, not their middles.
          for (final dy in const [0, 1]) ...[
            math.Point(best.first[y].toDouble(), (y + dy).toDouble()),
            math.Point(best.last[y] + 1.0, (y + dy).toDouble()),
          ],
        ],
    ],
  );
}

double _cross(math.Point<double> a, math.Point<double> b, math.Point<double> c) =>
    (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x);

/// The hull around [points], clockwise on the screen.
List<math.Point<double>> _hull(List<math.Point<double>> points) {
  final sorted = [...points]
    ..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
  List<math.Point<double>> half(Iterable<math.Point<double>> all) {
    final out = <math.Point<double>>[];
    for (final p in all) {
      while (out.length > 1 && _cross(out[out.length - 2], out.last, p) <= 0) {
        out.removeLast();
      }
      out.add(p);
    }
    return out..removeLast();
  }

  return [...half(sorted), ...half(sorted.reversed)];
}

double _area(List<math.Point<double>> p) {
  var sum = 0.0;
  for (var i = 0; i < p.length; i++) {
    final a = p[i], b = p[(i + 1) % p.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return sum.abs() / 2;
}

/// Takes away sides of [hull] until four are left, always the one whose
/// neighbours meet with the least area added.
List<math.Point<double>>? _fourSides(List<math.Point<double>> hull) {
  final p = [...hull];
  while (p.length > 4) {
    var at = -1;
    var least = double.infinity;
    late math.Point<double> corner;
    for (var i = 0; i < p.length; i++) {
      final a = p[(i - 1 + p.length) % p.length], b = p[i];
      final c = p[(i + 1) % p.length], d = p[(i + 2) % p.length];
      final abx = b.x - a.x, aby = b.y - a.y;
      final dcx = c.x - d.x, dcy = c.y - d.y;
      final det = abx * dcy - aby * dcx;
      if (det.abs() < 1e-9) continue;
      final t = ((d.x - a.x) * dcy - (d.y - a.y) * dcx) / det;
      final u = ((d.x - a.x) * aby - (d.y - a.y) * abx) / det;
      // They must meet beyond the side, not on the other side of the sheet.
      if (t < 1 || u < 1) continue;
      final meet = math.Point(a.x + abx * t, a.y + aby * t);
      final added = _cross(b, meet, c).abs() / 2;
      if (added < least) {
        least = added;
        at = i;
        corner = meet;
      }
    }
    if (at < 0) return null;
    p[at] = corner;
    p.removeAt((at + 1) % p.length);
  }
  return p;
}

List<math.Point<double>> _fromTopLeft(List<math.Point<double>> quad) {
  var first = 0;
  for (var i = 1; i < 4; i++) {
    if (quad[i].x + quad[i].y < quad[first].x + quad[first].y) first = i;
  }
  return [for (var i = 0; i < 4; i++) quad[(first + i) % 4]];
}

/// Makes the paper evenly white: shadows and the colour of the lamp go, print
/// and coloured marks stay. Changes the pixels of [p] and returns them.
Uint8List evenLight(Pixels p) {
  final w = p.width, h = p.height, d = p.rgba;
  // How bright the paper is, for each field of a grid.
  final field = math.max(8, math.max(w, h) ~/ 48);
  final cols = (w / field).ceil(), rows = (h / field).ceil();
  final step = math.max(1, field ~/ 16);
  final paper = [for (var c = 0; c < 3; c++) Float32List(cols * rows)];
  final counts = [for (var c = 0; c < 3; c++) Uint32List(256)];
  for (var r = 0; r < rows; r++) {
    for (var q = 0; q < cols; q++) {
      var n = 0;
      for (final c in counts) {
        c.fillRange(0, 256, 0);
      }
      for (var y = r * field; y < math.min(h, (r + 1) * field); y += step) {
        for (var x = q * field; x < math.min(w, (q + 1) * field); x += step) {
          final i = (y * w + x) * 4;
          counts[0][d[i]]++;
          counts[1][d[i + 1]]++;
          counts[2][d[i + 2]]++;
          n++;
        }
      }
      for (var c = 0; c < 3; c++) {
        // Brighter than most of the field: the paper between the notes.
        var left = n ~/ 8, v = 255;
        while (v > 0 && (left -= counts[c][v]) >= 0) {
          v--;
        }
        paper[c][r * cols + q] = v.toDouble();
      }
    }
  }
  for (var c = 0; c < 3; c++) {
    paper[c] = _smooth(_fill(paper[c], cols, rows), cols, rows);
  }

  // Between the middles of the fields.
  final left = Int32List(w), part = Float32List(w);
  for (var x = 0; x < w; x++) {
    final f = ((x + 0.5) / field - 0.5).clamp(0.0, cols - 1.0);
    left[x] = math.min(f.floor(), math.max(0, cols - 2));
    part[x] = f - left[x];
  }
  final right = cols > 1 ? 1 : 0;
  for (var y = 0; y < h; y++) {
    final f = ((y + 0.5) / field - 0.5).clamp(0.0, rows - 1.0);
    final top = math.min(f.floor(), math.max(0, rows - 2));
    final below = rows > 1 ? cols : 0;
    final v = f - top;
    for (var c = 0; c < 3; c++) {
      final g = paper[c];
      for (var x = 0; x < w; x++) {
        final k = top * cols + left[x], u = part[x];
        final here = (g[k] * (1 - u) + g[k + right] * u) * (1 - v) +
            (g[k + below] * (1 - u) + g[k + below + right] * u) * v;
        final i = (y * w + x) * 4 + c;
        // A little below the paper is white, a little above black is black.
        final to = (d[i] / here - 0.12) / (0.9 - 0.12) * 255;
        d[i] = to <= 0
            ? 0
            : to >= 255
                ? 255
                : to.toInt();
      }
    }
  }
  return d;
}

/// A field without paper, in a picture or a thick bar, takes the light from
/// around it.
Float32List _fill(Float32List g, int cols, int rows) {
  final out = Float32List(g.length);
  for (var r = 0; r < rows; r++) {
    for (var q = 0; q < cols; q++) {
      var most = 0.0;
      for (var y = math.max(0, r - 3); y <= math.min(rows - 1, r + 3); y++) {
        for (var x = math.max(0, q - 3); x <= math.min(cols - 1, q + 3); x++) {
          most = math.max(most, g[y * cols + x]);
        }
      }
      final v = g[r * cols + q];
      out[r * cols + q] = math.max(24, v < most * 0.45 ? most * 0.8 : v);
    }
  }
  return out;
}

Float32List _smooth(Float32List g, int cols, int rows) {
  final out = Float32List(g.length);
  for (var r = 0; r < rows; r++) {
    for (var q = 0; q < cols; q++) {
      var sum = 0.0, n = 0;
      for (var y = math.max(0, r - 1); y <= math.min(rows - 1, r + 1); y++) {
        for (var x = math.max(0, q - 1); x <= math.min(cols - 1, q + 1); x++) {
          sum += g[y * cols + x];
          n++;
        }
      }
      out[r * cols + q] = sum / n;
    }
  }
  return out;
}
