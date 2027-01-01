#!/usr/bin/env python3
"""Baut assets/learn/{de,en,es,fr,it}.json aus den Karten in diesem Ordner (python3 tool/learn/build.py).

Deutsch und Englisch stehen in den Karten selbst, Spanisch, Französisch und Italienisch in es_fr_it.txt, eine
Zeile je Text. Fehlt dort eine Zeile oder ist eine zu viel, bricht der Bau ab. Tonnamen und Akkorde stehen in
geschweiften Klammern und international ({Bb}); die App schreibt sie so, wie es eingestellt ist.
Wer einen deutschen Text ändert, ändert auch die Zeile dort: Das prüft niemand automatisch.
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
        myth=None if myth is None else dict(wrong=myth[0][i], right=myth[1][i]),
        care=pick(c['care'], i), sound=c['sound'], pic=c['pic'],
        legend=None if c['legend'] is None else [x[i] for x in c['legend']])
    return {k: v for k, v in out.items() if v not in (None, [])}


def translations():
    """Was es_fr_it.txt sagt: Name des Textes -> [es, fr, it]."""
    out = {}
    with open(f'{here}/es_fr_it.txt', encoding='utf-8') as f:
        for line in f:
            key, *texts = line.rstrip('\n').split('|')
            assert len(texts) == 3 and all(texts) and key not in out, line
            # Geschützte Leerzeichen, sonst beginnt eine Zeile mit dem Satzzeichen.
            fr = re.sub(r'« | »| (?=[:;!?%])', lambda m: m[0].replace(' ', '\u00a0'), texts[1])
            out[key] = [texts[0].replace(' %', '\u00a0%'), fr, texts[2]]
    return out


def add(more):
    """Hängt die Übersetzungen an die deutschen und englischen Texte an."""
    def join(name, pair):
        return [*pair, *more.pop(name)]
    for c in CARDS:
        i = c['id']
        for k in ('title', 'gist', 'text', 'mistake', 'sign'):
            c[k] = join(f'{i}.{k}', c[k])
        c['steps'] = [join(f'{i}.step{n}', s) for n, s in enumerate(c['steps'], 1)]
        if c['myth'] is not None:
            m = c['myth']
            c['myth'] = [join(f'{i}.wrong', m[:2]), join(f'{i}.right', m[2:])]
        if c['care'] is not None:
            c['care'] = join(f'{i}.care', c['care'])
        if c['legend'] is not None:
            c['legend'] = [join(f'{i}.legend{n}', x) for n, x in enumerate(c['legend'], 1)]
    for p in PROBLEMS:
        for k in ('title', 'first'):
            p[k] = join(f"{p['id']}.{k}", p[k])
    assert not more, list(more)


ids = [c['id'] for c in CARDS]
assert len(set(ids)) == len(ids)
for p in PROBLEMS:
    assert all(c in ids for c in p['cards']), p['id']
assert {c['area'] for c in CARDS} == set(AREAS)
add(translations())
CARDS.sort(key=lambda c: (AREAS.index(c['area']), c['level'], ids.index(c['id'])))
notes = []
os.makedirs(f'{here}/../../assets/learn', exist_ok=True)
for i, lang in enumerate(['de', 'en', 'es', 'fr', 'it']):
    data = dict(
        cards=[one(c, i) for c in CARDS],
        problems=[dict(id=p['id'], area=p['area'], title=p['title'][i], first=p['first'][i], cards=p['cards'])
                  for p in PROBLEMS])
    text = json.dumps(data, ensure_ascii=False, indent=1)
    names = re.findall(r'\{([^{}\n]*)\}', text)
    assert '—' not in text and all(re.fullmatch(r'[A-G][#b]?(m|7|m7)?\d?', n) for n in names), lang
    # Dieselben Töne in jeder Sprache, nur die Reihenfolge darf sich ändern.
    notes.append([sorted(re.findall(r'\{[A-G][^{}\n]{0,4}\}', json.dumps(x, ensure_ascii=False))) for x in data['cards']])
    assert lang == 'en' or notes[-1] == notes[0], lang
    with open(f'{here}/../../assets/learn/{lang}.json', 'w', encoding='utf-8') as f:
        f.write(text + '\n')
print(len(CARDS), 'cards,', len(PROBLEMS), 'problems')
