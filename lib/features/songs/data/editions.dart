import 'dart:convert';

/// The same song in a group, given from the person's own one: on which server
/// and which record, and whether both are kept together.
class Edition {
  const Edition({required this.server, required this.song, this.together = true});

  /// The address of the server; each device has an id of its own for it.
  final String server;
  final String song;
  final bool together;

  (String, String) get key => (server, song);

  Map<String, Object?> toJson() =>
      {'server': server, 'song': song, if (!together) 'apart': true};

  static List<Edition> of(Object? json) => [
        if (json is List)
          for (final e in json)
            if (e is Map && e['server'] is String && e['song'] is String)
              Edition(
                server: e['server'] as String,
                song: e['song'] as String,
                together: e['apart'] != true,
              ),
      ];

  static List<Edition> parse(String? text) {
    if (text == null || text.isEmpty) return const [];
    try {
      return of(jsonDecode(text));
    } catch (_) {
      return const [];
    }
  }

  static String? write(List<Edition> list) =>
      list.isEmpty ? null : jsonEncode([for (final e in list) e.toJson()]);
}

/// What two devices made of the same list: what either added stays, what
/// either took out since [base] goes. Of one both have, [theirs] counts unless
/// only this device changed it.
List<Object?> joinEditions(Object? mine, Object? theirs, Object? base) {
  Map<(String, String), Edition> byKey(Object? v) =>
      {for (final e in Edition.of(v)) e.key: e};
  final (a, b, before) = (byKey(mine), byKey(theirs), byKey(base));
  return [
    for (final key in {...b.keys, ...a.keys})
      if (!before.containsKey(key) || a.containsKey(key) && b.containsKey(key))
        switch ((a[key], b[key], before[key])) {
          (final m?, final t?, final o?) when t.together == o.together =>
            m.toJson(),
          (_, final t?, _) => t.toJson(),
          (final m, _, _) => m!.toJson(),
        },
  ];
}
