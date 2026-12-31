import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'package:songsetcentral/core/ai/ai_client.dart';
import 'package:songsetcentral/core/ai/ai_config.dart';

/// Thin pass-through client: builds Anthropic Messages-API-shaped requests and
/// posts them to the configured proxy, which injects the API key and forwards
/// to `/v1/messages`. The proxy owns the secret; the app owns the prompts.
///
/// Vision (photo) and document (PDF) import are supported because the Messages
/// API accepts image and PDF content blocks. Raw audio analysis is **not**
/// expressible over `/v1/messages`, so it is reported as unsupported here and
/// belongs on a task-oriented proxy endpoint instead.
class AnthropicProxyClient implements AiClient {
  AnthropicProxyClient(this.config, {http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final AiConfig config;
  final http.Client _http;

  /// Generous timeout — vision/PDF transcription with thinking is not fast.
  static const _timeout = Duration(seconds: 120);

  @override
  bool get isConfigured => config.isConfigured;

  @override
  Set<AiCapability> get capabilities => const {
        AiCapability.imageImport,
        AiCapability.pdfImport,
      };

  @override
  bool supports(AiCapability capability) => capabilities.contains(capability);

  @override
  Future<String> imageToChordPro({
    required Uint8List bytes,
    required String mediaType,
    String? hint,
  }) async {
    final body = buildChordProRequest(
      model: config.model,
      source: imageSourceBlock(base64Encode(bytes), mediaType),
      hint: hint,
    );
    return _send(body);
  }

  @override
  Future<String> pdfToChordPro({
    required Uint8List bytes,
    String? hint,
  }) async {
    final body = buildChordProRequest(
      model: config.model,
      source: documentSourceBlock(base64Encode(bytes)),
      hint: hint,
    );
    return _send(body);
  }

  @override
  Future<AudioAnalysis> audioToChords({
    required Uint8List bytes,
    required String mediaType,
    String? hint,
  }) {
    throw AiException(
      'Audio analysis is not available over the Anthropic pass-through proxy. '
      'Configure a task-oriented proxy endpoint for audio import.',
    );
  }

  /// Releases the underlying HTTP client.
  void close() => _http.close();

  Future<String> _send(Map<String, dynamic> body) async {
    http.Response res;
    try {
      res = await _http
          .post(
            config.messagesUri(),
            headers: {
              'content-type': 'application/json',
              if (config.token.isNotEmpty)
                'authorization': 'Bearer ${config.token}',
            },
            body: jsonEncode(body),
          )
          .timeout(_timeout);
    } catch (e) {
      throw AiException('Could not reach the AI proxy: $e');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw AiException(
        _errorMessage(res.body),
        statusCode: res.statusCode,
      );
    }

    final Map<String, dynamic> json;
    try {
      json = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw AiException('The AI proxy returned an unreadable response.');
    }
    final text = extractText(json);
    if (text.trim().isEmpty) {
      throw AiException('The AI proxy returned no transcription.');
    }
    return stripCodeFences(text);
  }
}

/// Builds the Anthropic Messages request that asks for a ChordPro
/// transcription of the supplied [source] content block (image or document).
Map<String, dynamic> buildChordProRequest({
  required String model,
  required Map<String, dynamic> source,
  String? hint,
  int maxTokens = 8000,
}) {
  final instruction = StringBuffer(
    'Transcribe the chord sheet in this file into ChordPro format. '
    'Place chords inline in square brackets directly before the syllable they '
    'fall on, e.g. "[G]Amazing [G7]grace". Use directives for any metadata you '
    'can read: {title:}, {artist:}, {key:}, {capo:}, {tempo:}. Mark sections with '
    '{start_of_chorus}/{end_of_chorus}, {start_of_verse}/{end_of_verse}, and '
    '{start_of_tab}/{end_of_tab} for tablature. Preserve the original lyrics '
    'and line breaks. Respond with ONLY the ChordPro document and nothing '
    'else — no commentary, no code fences.',
  );
  if (hint != null && hint.trim().isNotEmpty) {
    instruction.write('\n\nContext hint: ${hint.trim()}');
  }

  return {
    'model': model,
    'max_tokens': maxTokens,
    'thinking': {'type': 'adaptive'},
    'system':
        'You are an expert music copyist. You convert photographed and scanned '
            'chord/lyric sheets into clean, accurate ChordPro. You never invent '
            'chords or lyrics you cannot read.',
    'messages': [
      {
        'role': 'user',
        'content': [
          source,
          {'type': 'text', 'text': instruction.toString()},
        ],
      },
    ],
  };
}

/// An Anthropic image content block from base64 [data].
Map<String, dynamic> imageSourceBlock(String data, String mediaType) => {
      'type': 'image',
      'source': {
        'type': 'base64',
        'media_type': mediaType,
        'data': data,
      },
    };

/// An Anthropic PDF document content block from base64 [data].
Map<String, dynamic> documentSourceBlock(String data) => {
      'type': 'document',
      'source': {
        'type': 'base64',
        'media_type': 'application/pdf',
        'data': data,
      },
    };

/// Joins every `text` content block of a Messages API response (skips
/// `thinking` and any non-text blocks).
String extractText(Map<String, dynamic> response) {
  final content = response['content'];
  if (content is! List) return '';
  final buf = StringBuffer();
  for (final block in content) {
    if (block is Map && block['type'] == 'text' && block['text'] is String) {
      buf.write(block['text'] as String);
    }
  }
  return buf.toString();
}

/// Strips a leading/trailing Markdown code fence (```/```chordpro) if the
/// model wrapped its answer despite being asked not to.
String stripCodeFences(String text) {
  var t = text.trim();
  if (!t.startsWith('```')) return t;
  final firstBreak = t.indexOf('\n');
  if (firstBreak == -1) return t;
  t = t.substring(firstBreak + 1);
  final fence = t.lastIndexOf('```');
  if (fence != -1) t = t.substring(0, fence);
  return t.trim();
}

/// Extracts a human-readable message from an Anthropic-style error body.
String _errorMessage(String body) {
  try {
    final json = jsonDecode(body);
    if (json is Map && json['error'] is Map) {
      final msg = (json['error'] as Map)['message'];
      if (msg is String && msg.isNotEmpty) return msg;
    }
  } catch (_) {
    // fall through
  }
  return 'The AI proxy returned an error.';
}
