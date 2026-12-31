import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:songsetcentral/core/styles/tokens.dart';

final _address = RegExp(
    r'''https?://[^\s<>"')\]]*[^\s<>"')\].,;:!?]|[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}''');
final _heading = RegExp(r'^#+\s+(.*)$');
final _entry = RegExp(r'^\s*[-*•]\s+(.*)$');

enum LegalLine { heading, entry, paragraph }

/// The text an operator wrote, as the server itself reads it (lib/legal.js):
/// "# " begins a heading, "- " an entry of a list, an empty line a paragraph.
List<(LegalLine, String)> legalLines(String text) {
  final out = <(LegalLine, String)>[];
  final open = <String>[];
  void flush() {
    if (open.isNotEmpty) out.add((LegalLine.paragraph, open.join('\n')));
    open.clear();
  }

  for (final line in text.split(RegExp(r'\r?\n'))) {
    if (_heading.firstMatch(line) case final m?) {
      flush();
      out.add((LegalLine.heading, m[1]!));
    } else if (_entry.firstMatch(line) case final m?) {
      flush();
      out.add((LegalLine.entry, m[1]!));
    } else if (line.trim().isEmpty) {
      flush();
    } else {
      open.add(line.trim());
    }
  }
  flush();
  return out;
}

class LegalText extends StatelessWidget {
  const LegalText(this.text, {super.key});

  final String text;

  /// The addresses in [text] can be tapped.
  Widget _linked(BuildContext context, String text, TextStyle? style) {
    final spans = <InlineSpan>[];
    var at = 0;
    for (final m in _address.allMatches(text)) {
      if (m.start > at) spans.add(TextSpan(text: text.substring(at, m.start)));
      final shown = m[0]!;
      final uri = shown.startsWith('http')
          ? Uri.tryParse(shown)
          : Uri(scheme: 'mailto', path: shown);
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: Semantics(
          link: true,
          child: InkWell(
            onTap: uri == null
                ? null
                : () => launchUrl(uri, mode: LaunchMode.externalApplication),
            child: Text(
              shown,
              // The span around it is scaled already.
              textScaler: TextScaler.noScaling,
              style: style?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ));
      at = m.end;
    }
    if (at < text.length) spans.add(TextSpan(text: text.substring(at)));
    return Text.rich(TextSpan(children: spans), style: style);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (kind, text) in legalLines(text))
          switch (kind) {
            LegalLine.heading => Padding(
                padding: const EdgeInsets.only(
                    top: AppTokens.space16, bottom: AppTokens.space8),
                child: Semantics(
                  header: true,
                  child: Text(text,
                      style: theme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ),
            LegalLine.entry => Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const ExcludeSemantics(child: Text('•  ')),
                    Expanded(child: _linked(context, text, theme.bodyMedium)),
                  ],
                ),
              ),
            LegalLine.paragraph => Padding(
                padding: const EdgeInsets.only(bottom: AppTokens.space12),
                child: _linked(context, text, theme.bodyMedium),
              ),
          },
      ],
    );
  }
}
