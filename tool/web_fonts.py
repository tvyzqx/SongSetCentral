#!/usr/bin/env python3
"""Fetches the fonts the browser version falls back to into web/fonts/.

Flutter loads glyphs its bundled fonts lack from fonts.gstatic.com. That would
tell Google who uses a server, so the app serves them itself
(web/flutter_bootstrap.js, fontFallbackBaseUrl). Chinese, Japanese and Korean
come in some hundred small parts (12 MB in all); the browser loads only those
with characters it has to show. Not included are rare scripts: the browser
version shows boxes for them, the native apps use the system's fonts.

Run it again after every Flutter update:  tool/web_fonts.py <flutter directory>
"""
import pathlib, re, shutil, sys, urllib.request

KEEP = r"Noto (Color Emoji|Music|Sans|Sans (Symbols|Symbols 2|Math|Hebrew|Arabic|Armenian|Georgian|Thai|Devanagari|SC|TC|HK|JP|KR))( \d+)?"
engine = pathlib.Path(sys.argv[1]) / "bin/cache/flutter_web_sdk/lib/_engine/engine"
fonts = re.findall(r"NotoFont\(\s*'([^']+)',\s*'([^']+)'", (engine / "font_fallback_data.dart").read_text())
paths = [p for name, p in fonts if re.fullmatch(KEEP, name)]
paths += re.findall(r"fontFallbackBaseUrl\}(roboto/[^']+)'", (engine / "canvaskit/fonts.dart").read_text())
out = pathlib.Path(__file__).resolve().parent.parent / "web/fonts"
shutil.rmtree(out, ignore_errors=True)
for path in paths:
    target = out / path
    target.parent.mkdir(parents=True, exist_ok=True)
    urllib.request.urlretrieve("https://fonts.gstatic.com/s/" + path, target)
(out / "LICENSE.txt").write_text(
    "Noto fonts: Copyright The Noto Project Authors (https://github.com/notofonts)\n"
    "Roboto: Copyright The Roboto Project Authors (https://github.com/googlefonts/roboto)\n"
    "Licensed under the SIL Open Font License, Version 1.1: https://openfontlicense.org\n")
print(len(paths), "files,", sum(f.stat().st_size for f in out.rglob("*") if f.is_file()) // 1024, "KB")
