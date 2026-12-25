/// Session settings that shape how a [PracticeExercise] is generated: the
/// practice mode (stay in range vs. develop past it), the sweep direction and
/// order, breathing pauses, reference tone and an optional clef override.
/// Instrument-agnostic pure model — JSON-persisted per practice profile.
library;

/// Üben (stay strictly within the stored range) vs. Entwickeln (push
/// [ExerciseRunConfig.developSemitones] past both extremes to grow it).
enum PracticeMode { train, develop }

/// Which extreme(s) the sweep visits from the middle of the range.
enum SweepDirection { up, down, both }

/// For [SweepDirection.both]: which extreme is visited first.
enum SweepOrder { upFirst, downFirst }

/// Trainer clef override for single-staff voicings (voice, flute).
enum StaffClef { treble, bass }

class ExerciseRunConfig {
  const ExerciseRunConfig({
    this.mode = PracticeMode.train,
    this.direction = SweepDirection.both,
    this.order = SweepOrder.upFirst,
    this.developSemitones = 2,
    this.pauseMeasures = 0,
    this.referenceTone = true,
    this.clef,
  });

  final PracticeMode mode;
  final SweepDirection direction;
  final SweepOrder order;

  /// Semitones past BOTH extremes in [PracticeMode.develop] (1 or 2).
  final int developSemitones;

  /// Rest measures between pattern repetitions (0–2), for breathing.
  final int pauseMeasures;

  /// Play the starting note once before the exercise begins.
  final bool referenceTone;

  /// null = use the profile's voicing clef.
  final StaffClef? clef;

  /// Semitones the effective range extends past the stored one.
  int get extension => mode == PracticeMode.develop ? developSemitones : 0;

  ExerciseRunConfig copyWith({
    PracticeMode? mode,
    SweepDirection? direction,
    SweepOrder? order,
    int? developSemitones,
    int? pauseMeasures,
    bool? referenceTone,
    StaffClef? clef,
    bool clearClef = false,
  }) =>
      ExerciseRunConfig(
        mode: mode ?? this.mode,
        direction: direction ?? this.direction,
        order: order ?? this.order,
        developSemitones: developSemitones ?? this.developSemitones,
        pauseMeasures: pauseMeasures ?? this.pauseMeasures,
        referenceTone: referenceTone ?? this.referenceTone,
        clef: clearClef ? null : (clef ?? this.clef),
      );

  Map<String, Object?> toJson() => {
        'mode': mode.name,
        'direction': direction.name,
        'order': order.name,
        'developSemitones': developSemitones,
        'pauseMeasures': pauseMeasures,
        'referenceTone': referenceTone,
        if (clef != null) 'clef': clef!.name,
      };

  factory ExerciseRunConfig.fromJson(Map<String, Object?> json) =>
      ExerciseRunConfig(
        mode: PracticeMode.values.firstWhere(
          (m) => m.name == json['mode'],
          orElse: () => PracticeMode.train,
        ),
        direction: SweepDirection.values.firstWhere(
          (d) => d.name == json['direction'],
          orElse: () => SweepDirection.both,
        ),
        order: SweepOrder.values.firstWhere(
          (o) => o.name == json['order'],
          orElse: () => SweepOrder.upFirst,
        ),
        developSemitones:
            ((json['developSemitones'] as num?)?.toInt() ?? 2).clamp(1, 2),
        pauseMeasures:
            ((json['pauseMeasures'] as num?)?.toInt() ?? 0).clamp(0, 2),
        referenceTone: json['referenceTone'] as bool? ?? true,
        clef: switch (json['clef']) {
          'treble' => StaffClef.treble,
          'bass' => StaffClef.bass,
          _ => null,
        },
      );

  @override
  bool operator ==(Object other) =>
      other is ExerciseRunConfig &&
      other.mode == mode &&
      other.direction == direction &&
      other.order == order &&
      other.developSemitones == developSemitones &&
      other.pauseMeasures == pauseMeasures &&
      other.referenceTone == referenceTone &&
      other.clef == clef;

  @override
  int get hashCode => Object.hash(mode, direction, order, developSemitones,
      pauseMeasures, referenceTone, clef);
}
