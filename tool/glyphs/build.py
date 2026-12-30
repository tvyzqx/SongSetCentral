"""Turns the outlines of the music font in Verovio (Leipzig, SIL OFL 1.1) into
lib/features/practice/widgets/music_glyphs.dart. Input: outlines.js writes
{"E050": "M…"}; here every path becomes absolute M, L, C and Z only, so that the
app needs no parser for the rest. python3 build.py glyphs.json"""
import json, re, sys, os

NAMES = {'E050': 'trebleClef', 'E062': 'bassClef', 'E260': 'flat', 'E261': 'natural',
         'E262': 'sharp', 'E263': 'doubleSharp', 'E264': 'doubleFlat', 'E240': 'flagUp',
         'E241': 'flagDown', 'E242': 'flag16Up', 'E243': 'flag16Down', 'E0A2': 'whole',
         'E0A3': 'half', 'E0A4': 'black'}
NEED = dict(M=2, L=2, H=1, V=1, C=6, S=4, Q=4, T=2, Z=0)


def absolute(d):
    t = re.findall(r'[A-Za-z]|-?\d*\.?\d+', d)
    x = y = sx = sy = 0
    ctrl = None
    out, i, cmd = [], 0, ''
    while i < len(t):
        if t[i].isalpha():
            cmd = t[i]
            i += 1
        up, n = cmd.upper(), NEED[cmd.upper()]
        v = [float(a) for a in t[i:i + n]]
        i += n
        rel = cmd.islower()
        if up == 'H':
            v = [v[0] + (x if rel else 0), y]
            up, rel = 'L', False
        elif up == 'V':
            v = [x, v[0] + (y if rel else 0)]
            up, rel = 'L', False
        if rel:
            v = [a + (x if k % 2 == 0 else y) for k, a in enumerate(v)]
        if up == 'Z':
            out.append('Z')
            x, y, ctrl = sx, sy, None
            continue
        if up == 'S':
            c = (2 * x - ctrl[0], 2 * y - ctrl[1]) if ctrl else (x, y)
            v = [*c, *v]
            up = 'C'
        assert up in 'MLC', up
        ctrl = (v[2], v[3]) if up == 'C' else None
        x, y = v[-2:]
        if up == 'M':
            sx, sy = x, y
            cmd = 'l' if cmd == 'm' else 'L' if cmd == 'M' else cmd
        out.append(up + ' '.join(f'{a:g}' for a in v))
    return ''.join(out)


src = json.load(open(sys.argv[1]))
missing = set(NAMES) - set(src)
assert not missing, missing
o = ['''/// Outlines of music signs from the font Leipzig, as Verovio has it
/// (SIL Open Font License 1.1, see assets/verovio/NOTICE.txt). Made by
/// tool/glyphs/build.py. 250 units are the space between two lines, up is
/// positive, and 0 is the line the sign belongs to.
library;

enum MusicGlyph {''']
for k, n in NAMES.items():
    d = absolute(src[k])
    lines = [d[i:i + 70] for i in range(0, len(d), 70)]
    o.append(f'  {n}(\n' + '\n'.join(f"    '{l}'" for l in lines) + '\n  ),')
o[-1] = o[-1][:-1] + ';'
o.append('\n  const MusicGlyph(this.outline);\n\n  final String outline;\n}\n')
open(os.path.join(os.path.dirname(os.path.abspath(__file__)),
     '../../lib/features/practice/widgets/music_glyphs.dart'), 'w').write('\n'.join(o))
