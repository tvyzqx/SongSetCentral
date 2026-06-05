import 'dart:typed_data';

/// What a concrete [AiClient] can do. Lets the UI surface only the actions a
/// given backend supports (e.g. a thin Anthropic pass-through can do vision /
/// document import but not raw audio analysis).
enum AiCapability {
  /// Photo / scanned sheet image → ChordPro (OCR).
  imageImport,

  /// PDF document → ChordPro.
  pdfImport,

  /// Audio recording → chords / structure / key / bpm.
  audioImport,
}

/// Raised when an AI request fails (network, proxy error, unparseable result).
class AiException implements Exception {
  AiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      'AiException(${statusCode == null ? '' : '$statusCode: '}$message)';
}

/// Structured result of analysing an audio recording. Chords are returned as a
/// ChordPro body so they flow through the same pipeline as every other import.
class AudioAnalysis {
  const AudioAnalysis({
    required this.chordPro,
    this.songKey,
    this.bpm,
    this.structure,
  });

  final String chordPro;
  final String? songKey;
  final int? bpm;

  /// Optional high-level section list (e.g. `['intro', 'verse', 'chorus']`).
  final List<String>? structure;
}

/// Abstraction over the server-proxied AI backend. The concrete
/// implementation is swappable: a thin Anthropic Messages pass-through ships
/// as the default, and task-oriented proxy endpoints can back the same
/// interface later without touching callers.
///
/// When [isConfigured] is false the feature must be presented as disabled —
/// callers should not invoke the import methods.
abstract class AiClient {
  bool get isConfigured;

  /// The subset of [AiCapability] this backend actually implements.
  Set<AiCapability> get capabilities;

  bool supports(AiCapability capability) => capabilities.contains(capability);

  /// Transcribes a photo / scan of a chord sheet into a ChordPro document.
  /// [mediaType] is an image MIME type (e.g. `image/jpeg`, `image/png`).
  /// [hint] optionally nudges the model (e.g. a known title or language).
  Future<String> imageToChordPro({
    required Uint8List bytes,
    required String mediaType,
    String? hint,
  });

  /// Transcribes a PDF chord sheet into a ChordPro document.
  Future<String> pdfToChordPro({
    required Uint8List bytes,
    String? hint,
  });

  /// Analyses an audio recording into chords / structure / key / bpm.
  Future<AudioAnalysis> audioToChords({
    required Uint8List bytes,
    required String mediaType,
    String? hint,
  });
}

/// Null-object client used when no proxy is configured. Every capability is
/// absent and every call throws, so the UI gates on [isConfigured] first.
class DisabledAiClient implements AiClient {
  const DisabledAiClient();

  @override
  bool get isConfigured => false;

  @override
  Set<AiCapability> get capabilities => const {};

  @override
  bool supports(AiCapability capability) => false;

  Never _disabled() =>
      throw AiException('AI features are not configured on this device.');

  @override
  Future<String> imageToChordPro({
    required Uint8List bytes,
    required String mediaType,
    String? hint,
  }) =>
      _disabled();

  @override
  Future<String> pdfToChordPro({required Uint8List bytes, String? hint}) =>
      _disabled();

  @override
  Future<AudioAnalysis> audioToChords({
    required Uint8List bytes,
    required String mediaType,
    String? hint,
  }) =>
      _disabled();
}
