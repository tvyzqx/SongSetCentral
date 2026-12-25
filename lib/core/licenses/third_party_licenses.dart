/// Registers third-party licence texts that aren't auto-collected by Flutter's
/// package machinery — currently the bundled **Verovio** notation toolkit (LGPLv3)
/// and its embedded SMuFL music fonts (SIL OFL). Surfaced via `showLicensePage`.
///
/// Verovio is shipped unmodified and loaded at runtime (see
/// `assets/verovio/NOTICE.txt`); the LGPL only obliges us to provide its licence +
/// attribution, which this does.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

bool _registered = false;

/// Adds the Verovio licence bundle to [LicenseRegistry]. Idempotent; call once
/// during startup (before `runApp`).
void registerThirdPartyLicenses() {
  if (_registered) return;
  _registered = true;
  LicenseRegistry.addLicense(() async* {
    final notice = await _load('assets/verovio/NOTICE.txt');
    final gpl = await _load('assets/verovio/COPYING.txt');
    final lgpl = await _load('assets/verovio/LGPL-3.0.txt');
    final paragraphs = [?notice, ?lgpl, ?gpl];
    if (paragraphs.isEmpty) return;
    yield LicenseEntryWithLineBreaks(
      const ['Verovio', 'Verovio music fonts (SIL OFL)'],
      paragraphs.join('\n\n${'─' * 40}\n\n'),
    );
  });

  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Lexend', 'OFL-Lexend.txt'),
      ('Plus Jakarta Sans', 'OFL-PlusJakartaSans.txt'),
      ('Tinos', 'OFL-Tinos.txt'),
    ]) {
      final license = await _load('assets/fonts/$file');
      if (license != null) yield LicenseEntryWithLineBreaks([name], license);
    }
  });

  LicenseRegistry.addLicense(() async* {
    final notice = await _load('assets/hyphen/NOTICE.txt');
    if (notice != null) {
      yield LicenseEntryWithLineBreaks(
        const ['tex-hyphen (Deutsch, English)', 'CMU Pronouncing Dictionary'],
        notice,
      );
    }
  });

  // Bundled SoundFont for per-part playback — only present once an .sf2 +
  // LICENSE.txt are dropped into assets/soundfonts (see its README).
  LicenseRegistry.addLicense(() async* {
    final license = await _load('assets/soundfonts/LICENSE.txt');
    if (license != null) {
      yield LicenseEntryWithLineBreaks(const ['SoundFont'], license);
    }
  });
}

Future<String?> _load(String asset) async {
  try {
    return await rootBundle.loadString(asset);
  } catch (_) {
    return null;
  }
}
