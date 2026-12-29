#!/usr/bin/env python3
"""Baut assets/learn/{de,en}.json aus den Karten in diesem Ordner (python3 tool/learn/build.py).

Beide Sprachen stehen nebeneinander, damit keine Karte in einer fehlt. Tonnamen und Akkorde stehen in
geschweiften Klammern und international ({Bb}); die App schreibt sie so, wie es eingestellt ist.
"""
import json
import os
import re
import sys

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
from kit import CARDS, PROBLEMS  # noqa: E402
import singing, theory, instruments  # noqa: E402,F401

AREAS = ['voice', 'theory', 'practice', 'guitar', 'piano', 'flute', 'bass', 'drums', 'ukulele']


def pick(value, i):
    return None if value is None else value[i]


def one(c, i):
    myth = c['myth']
    out = dict(
        id=c['id'], area=c['area'], level=c['level'], title=c['title'][i], gist=c['gist'][i], text=c['text'][i],
        steps=[s[i] for s in c['steps']], mistake=c['mistake'][i], sign=c['sign'][i], go=c['go'],
        myth=None if myth is None else dict(wrong=myth[i], right=myth[2 + i]),
        care=pick(c['care'], i), sound=c['sound'], pic=c['pic'],
        legend=None if c['legend'] is None else [x[i] for x in c['legend']])
    return {k: v for k, v in out.items() if v not in (None, [])}


ids = [c['id'] for c in CARDS]
assert len(set(ids)) == len(ids)
for p in PROBLEMS:
    assert all(c in ids for c in p['cards']), p['id']
assert {c['area'] for c in CARDS} == set(AREAS)
CARDS.sort(key=lambda c: (AREAS.index(c['area']), c['level'], ids.index(c['id'])))
os.makedirs(f'{here}/../../assets/learn', exist_ok=True)
for i, lang in enumerate(['de', 'en']):
    data = dict(
        cards=[one(c, i) for c in CARDS],
        problems=[dict(id=p['id'], area=p['area'], title=p['title'][i], first=p['first'][i], cards=p['cards'])
                  for p in PROBLEMS])
    text = json.dumps(data, ensure_ascii=False, indent=1)
    names = re.findall(r'\{([^{}\n]*)\}', text)
    assert '—' not in text and all(re.fullmatch(r'[A-G][#b]?(m|7|m7)?\d?', n) for n in names), lang
    with open(f'{here}/../../assets/learn/{lang}.json', 'w', encoding='utf-8') as f:
        f.write(text + '\n')
print(len(CARDS), 'cards,', len(PROBLEMS), 'problems')
