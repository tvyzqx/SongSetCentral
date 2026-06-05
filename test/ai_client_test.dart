import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:songsetcentral/core/ai/ai_client.dart';
import 'package:songsetcentral/core/ai/ai_config.dart';
import 'package:songsetcentral/core/ai/anthropic_proxy_client.dart';

void main() {
  group('AiConfig', () {
    test('is not configured without an endpoint', () {
      const c = AiConfig(endpoint: '', token: '', modelOverride: '');
      expect(c.isConfigured, isFalse);
    });

    test('is configured with an endpoint', () {
      const c =
          AiConfig(endpoint: 'https://proxy.example', token: '', modelOverride: '');
      expect(c.isConfigured, isTrue);
    });

    test('defaults to the latest model and honours overrides', () {
      const a = AiConfig(endpoint: 'x', token: '', modelOverride: '');
      expect(a.model, AiConfig.defaultModel);
      const b =
          AiConfig(endpoint: 'x', token: '', modelOverride: 'claude-sonnet-4-6');
      expect(b.model, 'claude-sonnet-4-6');
    });

    test('messagesUri appends the messages route, tolerating slashes', () {
      const a = AiConfig(
          endpoint: 'https://proxy.example/', token: '', modelOverride: '');
      expect(a.messagesUri().toString(), 'https://proxy.example/v1/messages');
      const b = AiConfig(
          endpoint: 'https://proxy.example/v1/messages',
          token: '',
          modelOverride: '');
      expect(b.messagesUri().toString(), 'https://proxy.example/v1/messages');
    });
  });

  group('buildChordProRequest', () {
    test('puts the source block before the instruction text', () {
      final body = buildChordProRequest(
        model: 'claude-opus-4-8',
        source: imageSourceBlock('AAAA', 'image/png'),
      );
      expect(body['model'], 'claude-opus-4-8');
      final content = (body['messages'] as List).first['content'] as List;
      expect(content.first['type'], 'image');
      expect(content.last['type'], 'text');
      expect(content.last['text'], contains('ChordPro'));
    });

    test('image source carries base64 + media type', () {
      final block = imageSourceBlock('ZZZ', 'image/jpeg');
      expect(block['type'], 'image');
      expect(block['source']['media_type'], 'image/jpeg');
      expect(block['source']['data'], 'ZZZ');
    });

    test('pdf document source declares application/pdf', () {
      final block = documentSourceBlock('PDF64');
      expect(block['type'], 'document');
      expect(block['source']['media_type'], 'application/pdf');
    });

    test('appends a context hint when supplied', () {
      final body = buildChordProRequest(
        model: 'm',
        source: documentSourceBlock('x'),
        hint: 'In German',
      );
      final text =
          ((body['messages'] as List).first['content'] as List).last['text'];
      expect(text, contains('In German'));
    });
  });

  group('extractText', () {
    test('joins text blocks and skips thinking', () {
      final out = extractText({
        'content': [
          {'type': 'thinking', 'thinking': 'hmm'},
          {'type': 'text', 'text': '{title: A}\n'},
          {'type': 'text', 'text': '[G]hi'},
        ],
      });
      expect(out, '{title: A}\n[G]hi');
    });

    test('returns empty for a malformed body', () {
      expect(extractText({'content': 'nope'}), '');
      expect(extractText({}), '');
    });
  });

  group('stripCodeFences', () {
    test('removes a ```chordpro fenced wrapper', () {
      const wrapped = '```chordpro\n{title: A}\n[G]hi\n```';
      expect(stripCodeFences(wrapped), '{title: A}\n[G]hi');
    });

    test('leaves unfenced text untouched', () {
      expect(stripCodeFences('{title: A}\n[G]hi'), '{title: A}\n[G]hi');
    });
  });

  group('DisabledAiClient', () {
    test('reports not configured and no capabilities', () {
      const c = DisabledAiClient();
      expect(c.isConfigured, isFalse);
      expect(c.capabilities, isEmpty);
      expect(c.supports(AiCapability.imageImport), isFalse);
    });

    test('throws on any import call', () {
      const c = DisabledAiClient();
      expect(
        () => c.pdfToChordPro(bytes: Uint8List(0)),
        throwsA(isA<AiException>()),
      );
    });
  });
}
