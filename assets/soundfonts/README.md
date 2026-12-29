# Instruments for playback

`general.sf2` holds the instruments the app plays notes with: a small selection
of **Fluid R3 GM** by Frank Wen (MIT licence, `LICENSE.txt`), made with
`tool/soundfont/sf2klein.py` from the Debian package `fluid-soundfont-gm`:

```
gcc -O2 -shared -fPIC -o /tmp/sf2klein.so tool/soundfont/sf2klein.c -lm
python3 tool/soundfont/sf2klein.py FluidR3_GM.sf2 assets/soundfonts/general.sf2
```

One channel, 22 kHz, every second to fourth sampled note for most instruments.
Which instruments are in it stands in `WANT` there **and** in `nearestProgram`
(`lib/core/audio/soundfont_render.dart`): instruments that are missing use the
most similar one.

Without the file, or when it cannot be loaded, the app uses its own simple tones
(`lib/core/audio/tone_synth.dart`).
