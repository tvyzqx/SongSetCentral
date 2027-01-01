/// A title or file name without what does not tell songs apart: numbers in
/// front, brackets, "Noten", "SATB", signs and accents.
String titleKey(String title) {
  var t = title.toLowerCase();
  t = t.replaceAll(RegExp(r'\.(musicxml|mxl|xml|cho|chopro|chordpro|crd|pro|txt|gp\w?)$'), '');
  t = t.replaceAll(RegExp(r'[\(\[].*?[\)\]]'), ' ');
  t = t.replaceAll(RegExp(r'^\s*\d+\s*[-._)]\s*'), '');
  t = t
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss')
      .replaceAll(RegExp('[éèêë]'), 'e')
      .replaceAll(RegExp('[áàâã]'), 'a')
      .replaceAll(RegExp('[íìîï]'), 'i')
      .replaceAll(RegExp('[óòôõ]'), 'o')
      .replaceAll(RegExp('[úùû]'), 'u')
      .replaceAll('ñ', 'n')
      .replaceAll('ç', 'c')
      .replaceAll('œ', 'oe')
      .replaceAll(RegExp("['’`´]"), '');
  final words = [
    for (final w in t.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
      if (w.isNotEmpty && !_noise.contains(w)) w,
  ];
  return words.join(' ');
}

const _noise = {
  'noten', 'akkorde', 'text', 'chords', 'lyrics', 'score', 'sheet', 'lead',
  'leadsheet', 'melodie', 'melody', 'satb', 'partitur', 'the', 'chordpro',
  'acordes', 'letra', 'partitura', 'accords', 'paroles', 'partition', //
  'accordi', 'testo', 'spartito',
};
