import 'dart:async';
import 'dart:math';

import 'server_api.dart';
import 'sync_engine.dart';

/// The line to one server on which it says what changes. It ends by itself
/// when the connection is lost; the next successful sync opens a new one, and
/// [onLost] asks for that at once.
///
/// Changes are collected for a moment: saving often touches several records,
/// and all devices of a rehearsal in one Wi-Fi hear of it at the same time.
/// They wait differently long, so they do not all ask at once.
class LiveLine {
  LiveLine({
    required this.userId,
    required Future<ServerApi> Function() open,
    required this.onOpen,
    required this.onChanges,
    required this.onLost,
    this.onStage,
    Duration? pause,
    this.steady = const Duration(seconds: 30),
  }) : _pause = pause ??
            Duration(milliseconds: 300 + Random().nextInt(1200)) {
    _start(open);
  }

  /// Whose rights it was opened with.
  final String userId;

  /// The line is open: what happened since the last sync is missing.
  final void Function() onOpen;

  /// Gets the changes; false when it has no time yet.
  final Future<bool> Function(List<LiveChange> changes) onChanges;
  final Duration _pause;

  /// A line that was cut sooner is not opened again at once: something in
  /// between does not let it through, and trying would never end.
  final Duration steady;
  final Stopwatch _age = Stopwatch();

  /// The line was working and got cut: what happened since then is missing.
  final void Function() onLost;

  /// A leader moved on; told at once.
  final void Function(Record session)? onStage;

  ServerApi? _api;
  LiveFeed? _feed;
  Timer? _timer;
  List<LiveChange> _changes = [];
  bool _open = true;

  bool get isOpen => _open;

  /// The server knows what to tell.
  bool get isReady => _open && _feed != null;

  Future<void> _start(Future<ServerApi> Function() open) async {
    try {
      final api = _api = await open();
      if (!_open) return api.close();
      final feed = await api.live(const [...syncedContent, ...syncedStructure]);
      if (!_open) {
        await feed.close();
        return;
      }
      _feed = feed;
      _age.start();
      feed.changes.listen((c) {
        _changes.add(c);
        _timer ??= Timer(_pause, _tell);
      }, onDone: _lost);
      feed.stage.listen((r) => onStage?.call(r));
      onOpen();
      if (onStage case final tell?) {
        // Who leads already. Earlier servers do not know it.
        final now = await api
            .list('stage_sessions', sort: '-updated')
            .catchError((Object _) => const <Record>[]);
        now.forEach(tell);
      }
    } catch (_) {
      // Whatever it is: the sync every minute works without the line.
      close();
    }
  }

  Future<void> _tell() async {
    final changes = _changes;
    _changes = [];
    var done = true;
    try {
      done = await onChanges(changes);
    } finally {
      _timer = null;
    }
    if (!_open) return;
    if (!done) _changes = [...changes, ..._changes];
    if (_changes.isNotEmpty) _timer = Timer(_pause, _tell);
  }

  /// Servers and proxies in between end quiet lines every few minutes.
  Future<void> _lost() async {
    if (!_open) return;
    close();
    await Future<void>.delayed(_pause);
    if (_age.elapsed >= steady) onLost();
  }

  void close() {
    if (!_open) return;
    _open = false;
    _timer?.cancel();
    _feed?.close();
    _api?.close();
  }
}
