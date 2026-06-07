/// Pure navigation state for stepping through a setlist's running order in
/// Stage Mode. Holds the ordered song ids and the current index; every
/// transition is clamped so the runner never points outside the list. Kept
/// dependency-free so it can be unit-tested without Flutter/drift.
library;

class SetlistRunner {
  const SetlistRunner({required this.songIds, required this.index});

  /// Ordered song ids in running order.
  final List<String> songIds;

  /// Index of the song currently on stage (0-based).
  final int index;

  /// Builds a runner over [songIds], starting at [startIndex] (clamped into
  /// range). An empty list yields a runner with [index] 0 and no current song.
  factory SetlistRunner.from(List<String> songIds, {int startIndex = 0}) {
    if (songIds.isEmpty) return SetlistRunner(songIds: songIds, index: 0);
    return SetlistRunner(
      songIds: songIds,
      index: startIndex.clamp(0, songIds.length - 1),
    );
  }

  bool get isEmpty => songIds.isEmpty;

  int get total => songIds.length;

  /// 1-based position for display ("2 / 5"); 0 when empty.
  int get position => isEmpty ? 0 : index + 1;

  /// The song id currently on stage, or null when the list is empty.
  String? get currentSongId =>
      (index >= 0 && index < songIds.length) ? songIds[index] : null;

  bool get hasNext => index < songIds.length - 1;

  bool get hasPrev => index > 0;

  /// Advances to the next song (no-op at the end).
  SetlistRunner next() => hasNext ? copyWith(index: index + 1) : this;

  /// Steps back to the previous song (no-op at the start).
  SetlistRunner prev() => hasPrev ? copyWith(index: index - 1) : this;

  /// Jumps to [i], clamped into range.
  SetlistRunner jumpTo(int i) {
    if (isEmpty) return this;
    return copyWith(index: i.clamp(0, songIds.length - 1));
  }

  SetlistRunner copyWith({List<String>? songIds, int? index}) => SetlistRunner(
        songIds: songIds ?? this.songIds,
        index: index ?? this.index,
      );
}
