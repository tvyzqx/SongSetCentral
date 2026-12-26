import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:songsetcentral/l10n/l10n.dart';

/// The search of the library; Ctrl+K puts the cursor there.
final songSearchFocusProvider = Provider<FocusNode>((ref) {
  final node = FocusNode(debugLabel: 'song search');
  ref.onDispose(node.dispose);
  return node;
});

/// ⌘ on Apple devices, Ctrl elsewhere.
bool get usesCommandKey => switch (defaultTargetPlatform) {
      TargetPlatform.macOS || TargetPlatform.iOS => true,
      _ => false,
    };

/// Keys that work on every page. They come last: what has the focus, a text
/// field or the stage, gets every key first.
///
/// Those of a page press its button of that name, so a page needs nothing for
/// them, and a button that is not there or switched off does nothing.
///
/// Escape closes the uppermost sheet, menu or dialog. Flutter does that only
/// while the focus is inside; with a screen reader in the browser it is not.
class AppShortcuts extends ConsumerStatefulWidget {
  const AppShortcuts({super.key, required this.router, required this.child});

  final GoRouter router;
  final Widget child;

  static const areas = [
    '/home', '/songs', '/setlists', '/practice', '/collaborate', //
  ];

  @override
  ConsumerState<AppShortcuts> createState() => _AppShortcutsState();
}

class _AppShortcutsState extends ConsumerState<AppShortcuts> {
  static const _digits = [
    PhysicalKeyboardKey.digit1, PhysicalKeyboardKey.digit2, //
    PhysicalKeyboardKey.digit3, PhysicalKeyboardKey.digit4,
    PhysicalKeyboardKey.digit5, //
  ];

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addLateKeyEventHandler(_onKey);
  }

  @override
  void dispose() {
    FocusManager.instance.removeLateKeyEventHandler(_onKey);
    super.dispose();
  }

  /// What is on the screen: no areas and pages below others.
  Iterable<Element> _visible(Element from) sync* {
    final children = <Element>[];
    from.debugVisitOnstageChildren(children.add);
    for (final c in children) {
      yield c;
      yield* _visible(c);
    }
  }

  static Route<dynamic>? _top(NavigatorState navigator) {
    Route<dynamic>? top;
    navigator.popUntil((r) {
      top = r;
      return true;
    });
    return top;
  }

  /// Presses the button called [label]; whether there is one.
  bool _press(String label) {
    for (final e in _visible(context as Element)) {
      final run = switch (e.widget) {
        IconButton(:final tooltip, :final onPressed) when tooltip == label =>
          onPressed,
        ButtonStyleButton(child: Text(:final data), :final onPressed)
            when data == label =>
          onPressed,
        _ => null,
      };
      if (run != null) {
        run();
        return true;
      }
    }
    return false;
  }

  KeyEventResult _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return KeyEventResult.ignored;
    return _run(event) ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  bool _run(KeyDownEvent event) {
    final l10n = context.l10n;
    final keys = HardwareKeyboard.instance;
    final key = event.logicalKey;
    // The innermost navigator with something above its page.
    NavigatorState? above;
    for (final e in _visible(context as Element)) {
      if (e case StatefulElement(state: final NavigatorState n)
          when _top(n) is PopupRoute) {
        above = n;
      }
    }
    if (above != null) {
      if (key != LogicalKeyboardKey.escape) return false;
      if ((_top(above)! as PopupRoute).barrierDismissible) above.maybePop();
      return true;
    }
    if (key == LogicalKeyboardKey.f1) return _overview();
    final command = usesCommandKey
        ? keys.isMetaPressed && !keys.isControlPressed
        : keys.isControlPressed && !keys.isMetaPressed;
    if (keys.isAltPressed && !keys.isControlPressed && !keys.isMetaPressed) {
      final i = _digits.indexOf(event.physicalKey);
      if (i < 0) return false;
      widget.router.go(AppShortcuts.areas[i]);
      return true;
    }
    if (!command || keys.isAltPressed) return false;
    return switch (key) {
      LogicalKeyboardKey.slash => _overview(),
      LogicalKeyboardKey.keyK => _search(),
      // Never the browser's own "save page".
      LogicalKeyboardKey.keyS => _press(l10n.songSave) || true,
      LogicalKeyboardKey.keyE => _press(l10n.songEdit) || true,
      LogicalKeyboardKey.enter => _press(l10n.stageMode),
      LogicalKeyboardKey.period =>
        _press(l10n.playbackStop) || _press(l10n.playbackPlay),
      _ => false,
    };
  }

  bool _overview() {
    if (widget.router.state.matchedLocation != '/home/shortcuts') {
      widget.router.push('/home/shortcuts');
    }
    return true;
  }

  bool _search() {
    widget.router.go('/songs');
    final node = ref.read(songSearchFocusProvider);
    // The page may have to be built first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) => node.requestFocus());
      WidgetsBinding.instance.scheduleFrame();
    });
    WidgetsBinding.instance.scheduleFrame();
    return true;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
