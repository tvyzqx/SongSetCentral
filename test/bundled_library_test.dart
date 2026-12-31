// The notation library is bundled unmodified (LGPL). It holds binary data as
// text, so a search and replace over the whole project can break it unseen.
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Verovio is the file as it was published', () {
    final bytes =
        File('assets/verovio/verovio-toolkit-wasm.js').readAsBytesSync();
    expect(sha256.convert(bytes).toString(),
        '6c95fa887e6bd4fbbcdebf98fa255aebbb85f1845f0617159b3a5ca50ca6b0d6',
        reason: 'after an update of Verovio: enter the new sum');
  });
}
