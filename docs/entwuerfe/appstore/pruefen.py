"""Zählt die Zeichen der Store-Texte gegen die Grenzen von Apple."""
import pathlib, re, sys
GRENZEN = {"Name": 30, "Untertitel": 30, "Werbetext": 170, "Schlüsselwörter": 100, "Beschreibung": 4000}
schlecht = 0
for datei in sorted(pathlib.Path(__file__).parent.glob("??.md")):
    teile = dict(re.findall(r"^## ([^\n]+)\n(.*?)(?=^## |\Z)", datei.read_text(), re.M | re.S))
    for name, grenze in GRENZEN.items():
        n = len(teile[name].strip()); schlecht += n > grenze
        print(f"{datei.stem} {name}: {n}/{grenze}{'  ZU LANG' if n > grenze else ''}")
sys.exit(schlecht > 0)
