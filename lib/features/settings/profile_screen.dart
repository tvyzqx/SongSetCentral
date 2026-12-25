import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:songsetcentral/core/accessibility/accessibility_settings.dart';
import 'package:songsetcentral/core/accessibility/accessibility_settings_provider.dart';
import 'package:songsetcentral/core/ai/ai_config.dart';
import 'package:songsetcentral/core/ai/ai_providers.dart';
import 'package:songsetcentral/core/locale/locale_settings.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/theme/sheet_color_settings.dart';
import 'package:songsetcentral/core/theme/theme_settings.dart';
import 'package:songsetcentral/core/backup/db_backup_codec.dart';
import 'package:songsetcentral/core/cache/attachment_cache.dart';
import 'package:songsetcentral/core/profile/profile_settings.dart';
import 'package:songsetcentral/core/profile/profile_settings_provider.dart';
import 'package:songsetcentral/core/security/app_lock_provider.dart';
import 'package:songsetcentral/core/security/app_lock_settings.dart';
import 'package:songsetcentral/core/security/biometric_auth.dart';
import 'package:songsetcentral/core/security/lock_controller.dart';
import 'package:songsetcentral/core/sync/webdav_config.dart';
import 'package:songsetcentral/core/sync/webdav_sync_provider.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/db/db_backup.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/library_backup.dart';
import 'package:songsetcentral/features/songs/data/library_backup_io.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// Profile + settings hub. Demonstrates theme/locale wiring (Phase 8 expands it).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final themeMode = ref.watch(themeSettingsProvider).value ?? ThemeMode.dark;
    final locale = ref.watch(localeSettingsProvider).value;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ListView(
        padding: AppTokens.pagePadding,
        children: [
          const _ProfileHeaderCard(),
          const SizedBox(height: AppTokens.space16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsAppearance,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppTokens.space12),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(l10n.settingsThemeSystem),
                      icon: const Icon(LucideIcons.smartphone, size: 16),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(l10n.settingsThemeLight),
                      icon: const Icon(LucideIcons.sun, size: 16),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(l10n.settingsThemeDark),
                      icon: const Icon(LucideIcons.moon, size: 16),
                    ),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (s) =>
                      ref.read(themeSettingsProvider.notifier).setMode(s.first),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          const _SheetColorsCard(),
          const SizedBox(height: AppTokens.space16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsLanguage,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: AppTokens.space12),
                Wrap(
                  spacing: AppTokens.space8,
                  children: [
                    _LangChip(
                      label: 'System',
                      selected: locale == null,
                      onTap: () => ref
                          .read(localeSettingsProvider.notifier)
                          .setLocale(null),
                    ),
                    _LangChip(
                      label: 'Deutsch',
                      selected: locale?.languageCode == 'de',
                      onTap: () => ref
                          .read(localeSettingsProvider.notifier)
                          .setLocale(const Locale('de')),
                    ),
                    _LangChip(
                      label: 'English',
                      selected: locale?.languageCode == 'en',
                      onTap: () => ref
                          .read(localeSettingsProvider.notifier)
                          .setLocale(const Locale('en')),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          const _AccessibilityCard(),
          const SizedBox(height: AppTokens.space16),
          const _SecurityCard(),
          const SizedBox(height: AppTokens.space16),
          const _AiSettingsCard(),
          const SizedBox(height: AppTokens.space16),
          const _BackupCard(),
          const SizedBox(height: AppTokens.space16),
          const _WebDavCard(),
          const SizedBox(height: AppTokens.space16),
          const _OfflineCacheCard(),
          const SizedBox(height: AppTokens.space16),
          const _HelpCard(),
          const SizedBox(height: AppTokens.space16),
          const _LicensesCard(),
          const SizedBox(height: AppTokens.space16),
          const _DiagnosticsCard(),
        ],
      ),
    );
  }
}

/// Lets the user recolour the song sheet's chord symbols and section headings
/// from a curated palette. Persists via [sheetColorSettingsProvider] and applies
/// instantly everywhere [ChordProView] renders (library, detail, stage).
class _SheetColorsCard extends ConsumerWidget {
  const _SheetColorsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = ref.watch(sheetColorSettingsProvider);
    final notifier = ref.read(sheetColorSettingsProvider.notifier);
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsSheetColors,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: AppTokens.space12),
          _SwatchRow(
            label: l10n.settingsSheetColorsChords,
            selected: colors.chord,
            onPick: notifier.setChord,
          ),
          const SizedBox(height: AppTokens.space12),
          _SwatchRow(
            label: l10n.settingsSheetColorsHeadings,
            selected: colors.heading,
            onPick: notifier.setHeading,
          ),
        ],
      ),
    );
  }
}

/// A labelled row of selectable colour swatches plus a "default" (clear) chip.
class _SwatchRow extends StatelessWidget {
  const _SwatchRow({
    required this.label,
    required this.selected,
    required this.onPick,
  });

  final String label;
  final Color? selected;
  final ValueChanged<Color?> onPick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelLarge),
        const SizedBox(height: AppTokens.space8),
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // "Default" / clear chip.
            ChoiceChip(
              label: Text(context.l10n.settingsColorDefault),
              selected: selected == null,
              onSelected: (_) => onPick(null),
            ),
            for (final color in kSheetAccentSwatches)
              GestureDetector(
                onTap: () => onPick(color),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected?.toARGB32() == color.toARGB32()
                          ? theme.colorScheme.onSurface
                          : Colors.transparent,
                      width: 3,
                    ),
                  ),
                  child: selected?.toARGB32() == color.toARGB32()
                      ? const Icon(LucideIcons.check,
                          size: 16, color: Colors.black)
                      : null,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Accessibility controls (Phase 10): a high-readability font, app-wide text
/// scale, high-contrast colors and reduced motion. All persist via
/// [accessibilityProvider] and take effect immediately app-wide.
class _AccessibilityCard extends ConsumerWidget {
  const _AccessibilityCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings =
        ref.watch(accessibilityProvider).value ?? const AccessibilitySettings();
    final notifier = ref.read(accessibilityProvider.notifier);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.settingsAccessibility,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              if (!settings.isDefault)
                TextButton(
                  onPressed: notifier.reset,
                  child: Text(l10n.settingsReset),
                ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.settingsTextSize,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              Text(
                textScaleLabel(settings.textScale),
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: context.palette.muted),
              ),
            ],
          ),
          Slider(
            value: settings.textScale,
            min: kTextScaleMin,
            max: kTextScaleMax,
            divisions: ((kTextScaleMax - kTextScaleMin) / 0.05).round(),
            label: textScaleLabel(settings.textScale),
            semanticFormatterCallback: (v) => textScaleLabel(v),
            onChanged: (v) => notifier.setTextScale(v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsReadableFont),
            subtitle: Text(
              l10n.settingsReadableFontHint,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            value: settings.readableFont,
            onChanged: (v) => notifier.setReadableFont(v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsHighContrast),
            value: settings.highContrast,
            onChanged: (v) => notifier.setHighContrast(v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsReduceMotion),
            value: settings.reduceMotion,
            onChanged: (v) => notifier.setReduceMotion(v),
          ),
        ],
      ),
    );
  }
}

/// Security (Phase 8): a biometric / device-credential app lock. Enabling first
/// prompts for authentication (so the user can't lock themselves out) and, when
/// on, exposes how long the app may stay backgrounded before it re-locks.
class _SecurityCard extends ConsumerWidget {
  const _SecurityCard();

  String _graceLabel(BuildContext context, int seconds) {
    final l10n = context.l10n;
    if (seconds <= 0) return l10n.securityLockGraceImmediate;
    return l10n.securityLockGraceMinutes((seconds / 60).round());
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, bool value) async {
    final notifier = ref.read(appLockProvider.notifier);
    if (!value) {
      await notifier.setEnabled(false);
      ref.read(lockControllerProvider.notifier).unlock();
      return;
    }
    // Prove identity before turning the lock on.
    final ok =
        await ref.read(biometricAuthProvider).authenticate(context.l10n.securityLockReason);
    if (ok) await notifier.setEnabled(true);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final settings = ref.watch(appLockProvider).value ?? const AppLockSettings();
    final available = ref.watch(biometricAvailableProvider).value ?? true;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsSecurity,
            style:
                theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.settingsAppLock),
            subtitle: Text(
              available
                  ? l10n.settingsAppLockHint
                  : l10n.settingsAppLockUnavailable,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            value: settings.enabled,
            onChanged:
                available ? (v) => _toggle(context, ref, v) : null,
          ),
          if (settings.enabled) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              l10n.securityLockTimeout,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppTokens.space8),
            Wrap(
              spacing: AppTokens.space8,
              children: [
                for (final option in kLockGraceOptions)
                  ChoiceChip(
                    label: Text(_graceLabel(context, option)),
                    selected: settings.graceSeconds == option,
                    onSelected: (_) => ref
                        .read(appLockProvider.notifier)
                        .setGraceSeconds(option),
                    selectedColor:
                        theme.colorScheme.primary.withValues(alpha: 0.2),
                    side: BorderSide(color: context.palette.border),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Offline cache (Phase 8): shows how much disk the downloaded remote
/// attachments occupy and lets the user clear it. Individual downloads/evictions
/// happen per-attachment in the song attachments tab.
/// WebDAV single-user sync (Phase 8): the user supplies their own Nextcloud /
/// ownCloud / Synology / NAS endpoint; the whole-database backup is pushed to /
/// pulled from it. Password is held in secure storage.
class _WebDavCard extends ConsumerStatefulWidget {
  const _WebDavCard();

  @override
  ConsumerState<_WebDavCard> createState() => _WebDavCardState();
}

class _WebDavCardState extends ConsumerState<_WebDavCard> {
  final _url = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _dir = TextEditingController();
  bool _populated = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadPassword();
  }

  Future<void> _loadPassword() async {
    final pw = await ref.read(webDavPasswordProvider).read();
    if (mounted && pw != null && _pass.text.isEmpty) _pass.text = pw;
  }

  @override
  void dispose() {
    _url.dispose();
    _user.dispose();
    _pass.dispose();
    _dir.dispose();
    super.dispose();
  }

  WebDavConfig _configFromFields() => WebDavConfig(
        url: normalizeWebDavUrl(_url.text),
        username: _user.text.trim(),
        remoteDir: normalizeRemoteDir(_dir.text),
      );

  Future<void> _withBusy(Future<void> Function() body) async {
    setState(() => _busy = true);
    try {
      await body();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(webDavConfigProvider.notifier).save(
          url: _url.text,
          username: _user.text,
          remoteDir: _dir.text,
        );
    await ref.read(webDavPasswordProvider).write(_pass.text);
    messenger.showSnackBar(SnackBar(content: Text(l10n.settingsWebDavSaved)));
  }

  Future<void> _test() => _withBusy(() async {
        final l10n = context.l10n;
        final messenger = ScaffoldMessenger.of(context);
        final ok = await ref
            .read(webDavSyncServiceProvider)
            .testConnection(_configFromFields(), _pass.text);
        messenger.showSnackBar(SnackBar(
            content: Text(
                ok ? l10n.settingsWebDavTestOk : l10n.settingsWebDavTestFail)));
      });

  Future<void> _push() => _withBusy(() async {
        final l10n = context.l10n;
        final messenger = ScaffoldMessenger.of(context);
        await _save();
        final ok = await ref
            .read(webDavSyncServiceProvider)
            .push(_configFromFields(), _pass.text);
        messenger.showSnackBar(SnackBar(
            content: Text(
                ok ? l10n.settingsWebDavPushOk : l10n.settingsWebDavPushFail)));
      });

  Future<void> _pull() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settingsWebDavPullConfirmTitle),
        content: Text(l10n.settingsWebDavPullConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.settingsWebDavPull),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _withBusy(() async {
      final messenger = ScaffoldMessenger.of(context);
      await _save();
      final result = await ref
          .read(webDavSyncServiceProvider)
          .pull(_configFromFields(), _pass.text);
      final msg = switch (result) {
        WebDavPullResult.restored => l10n.settingsWebDavPullOk,
        WebDavPullResult.incompatible => l10n.settingsWebDavPullIncompatible,
        WebDavPullResult.notFound => l10n.settingsWebDavPullNotFound,
        WebDavPullResult.failed => l10n.settingsWebDavPullFail,
      };
      messenger.showSnackBar(SnackBar(content: Text(msg)));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final configAsync = ref.watch(webDavConfigProvider);
    // Populate the fields once from the saved config.
    final config = configAsync.value;
    if (!_populated && config != null) {
      _url.text = config.url;
      _user.text = config.username;
      _dir.text = config.remoteDir;
      _populated = true;
    }

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.cloud, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: AppTokens.space8),
              Text(l10n.settingsWebDavTitle,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(l10n.settingsWebDavHint,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: context.palette.muted)),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(labelText: l10n.settingsWebDavUrl),
          ),
          const SizedBox(height: AppTokens.space8),
          TextField(
            controller: _user,
            decoration: InputDecoration(labelText: l10n.settingsWebDavUser),
          ),
          const SizedBox(height: AppTokens.space8),
          TextField(
            controller: _pass,
            obscureText: true,
            decoration: InputDecoration(labelText: l10n.settingsWebDavPassword),
          ),
          const SizedBox(height: AppTokens.space8),
          TextField(
            controller: _dir,
            decoration: InputDecoration(labelText: l10n.settingsWebDavFolder),
          ),
          const SizedBox(height: AppTokens.space12),
          if (_busy)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppTokens.space8),
              child: LinearProgressIndicator(),
            )
          else
            Wrap(
              spacing: AppTokens.space8,
              runSpacing: AppTokens.space8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _save,
                  icon: const Icon(LucideIcons.save, size: 16),
                  label: Text(l10n.settingsWebDavSave),
                ),
                OutlinedButton.icon(
                  onPressed: _test,
                  icon: const Icon(LucideIcons.plug, size: 16),
                  label: Text(l10n.settingsWebDavTest),
                ),
                OutlinedButton.icon(
                  onPressed: _push,
                  icon: const Icon(LucideIcons.upload, size: 16),
                  label: Text(l10n.settingsWebDavPush),
                ),
                OutlinedButton.icon(
                  onPressed: _pull,
                  icon: const Icon(LucideIcons.download, size: 16),
                  label: Text(l10n.settingsWebDavPull),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _OfflineCacheCard extends ConsumerStatefulWidget {
  const _OfflineCacheCard();

  @override
  ConsumerState<_OfflineCacheCard> createState() => _OfflineCacheCardState();
}

class _OfflineCacheCardState extends ConsumerState<_OfflineCacheCard> {
  late Future<int> _size;

  @override
  void initState() {
    super.initState();
    _size = ref.read(attachmentCacheServiceProvider).totalSize();
  }

  void _refresh() => setState(() {
        _size = ref.read(attachmentCacheServiceProvider).totalSize();
      });

  Future<void> _clear() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(attachmentCacheServiceProvider).clearAll();
    _refresh();
    messenger.showSnackBar(SnackBar(content: Text(l10n.settingsCacheCleared)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: FutureBuilder<int>(
        future: _size,
        builder: (context, snap) {
          final bytes = snap.data ?? 0;
          return ListTile(
            leading: const Icon(LucideIcons.hardDrive),
            title: Text(l10n.settingsOfflineCache),
            subtitle: Text(
              l10n.settingsOfflineCacheHint(formatCacheSize(bytes)),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            trailing: TextButton(
              onPressed: bytes > 0 ? _clear : null,
              child: Text(l10n.settingsClearCache),
            ),
          );
        },
      ),
    );
  }
}

/// Help / general (Phase 8): replays the first-run onboarding by clearing the
/// completion flag — `app.dart`'s gate then shows the intro flow again.
class _HelpCard extends ConsumerWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(LucideIcons.sparkles),
        title: Text(l10n.settingsReplayIntro),
        subtitle: Text(
          l10n.settingsReplayIntroHint,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: context.palette.muted),
        ),
        trailing: const Icon(LucideIcons.chevronRight, size: 18),
        onTap: () =>
            ref.read(profileSettingsProvider.notifier).resetOnboarding(),
      ),
    );
  }
}

/// Open-source licences (Flutter's `showLicensePage` + the Verovio/font notices
/// registered with [LicenseRegistry] at startup). Required by the LGPLv3 Verovio
/// toolkit's attribution clause (§5A).
class _LicensesCard extends StatelessWidget {
  const _LicensesCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(LucideIcons.scale),
        title: Text(l10n.settingsOpenSourceLicenses),
        subtitle: Text(
          l10n.settingsOpenSourceLicensesHint,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: context.palette.muted),
        ),
        trailing: const Icon(LucideIcons.chevronRight, size: 18),
        onTap: () => showLicensePage(
          context: context,
          applicationName: l10n.appTitle,
        ),
      ),
    );
  }
}

/// Developer/support diagnostics. Opens the in-app structured log viewer
/// (`talker_flutter`) so issues can be inspected on-device without a debugger.
class _DiagnosticsCard extends ConsumerWidget {
  const _DiagnosticsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return GlassCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: const Icon(LucideIcons.scrollText),
        title: Text(l10n.settingsViewLogs),
        subtitle: Text(
          l10n.settingsDiagnostics,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: context.palette.muted),
        ),
        trailing: const Icon(LucideIcons.chevronRight, size: 18),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TalkerScreen(talker: ref.read(talkerProvider)),
          ),
        ),
      ),
    );
  }
}

/// Profile header (Phase 8): the user's display name with an inline editor.
class _ProfileHeaderCard extends ConsumerWidget {
  const _ProfileHeaderCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final profile = ref.watch(profileSettingsProvider).value;
    final name = profile?.displayName;
    final initial = (name != null && name.isNotEmpty)
        ? name.substring(0, 1).toUpperCase()
        : null;

    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              gradient: AppTokens.brandGradient,
              shape: BoxShape.circle,
            ),
            child: initial != null
                ? Text(
                    initial,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  )
                : const Icon(LucideIcons.userCircle, color: Colors.white),
          ),
          const SizedBox(width: AppTokens.space16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name ?? l10n.profileNoName,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  l10n.profileLocalAccount,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(LucideIcons.pencil, size: 18),
            tooltip: l10n.profileEditName,
            onPressed: () => _editName(context, ref, name),
          ),
        ],
      ),
    );
  }

  Future<void> _editName(
      BuildContext context, WidgetRef ref, String? current) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: current);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.profileEditName),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: kDisplayNameMaxLength,
          decoration: InputDecoration(
            labelText: l10n.onboardingNameLabel,
            counterText: '',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: Text(l10n.songSave),
          ),
        ],
      ),
    );
    if (name != null) {
      await ref.read(profileSettingsProvider.notifier).setDisplayName(name);
    }
  }
}

/// Backup & restore of the song library (Phase 8). Export writes every song to
/// a JSON file via the share sheet; restore reads a backup file and adds its
/// songs as new rows (additive — never overwrites existing songs).
class _BackupCard extends ConsumerWidget {
  const _BackupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final songs = ref.watch(songsStreamProvider).value ?? const [];
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            leading: const Icon(LucideIcons.download),
            title: Text(l10n.settingsBackupExport),
            subtitle: Text(
              l10n.settingsBackupExportHint,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            enabled: songs.isNotEmpty,
            onTap: songs.isEmpty ? null : () => shareLibraryBackup(songs),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(LucideIcons.upload),
            title: Text(l10n.settingsBackupRestore),
            subtitle: Text(
              l10n.settingsBackupRestoreHint,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            onTap: () => _restore(context, ref),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(LucideIcons.databaseBackup),
            title: Text(l10n.settingsFullBackup),
            subtitle: Text(
              l10n.settingsFullBackupHint,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.muted),
            ),
            onTap: () => _fullBackup(ref),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(LucideIcons.database),
            title: Text(l10n.settingsFullRestore),
            subtitle: Text(
              l10n.settingsFullRestoreHint,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: context.palette.warning),
            ),
            onTap: () => _fullRestore(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _fullBackup(WidgetRef ref) async {
    final jsonStr = await ref.read(databaseBackupProvider).exportToJson();
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'songsetcentral-full-backup.json'));
    await file.writeAsString(jsonStr);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], subject: 'SongSetCentral backup'),
    );
  }

  Future<void> _fullRestore(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    final path = result?.files.singleOrNull?.path;
    if (path == null) return;

    final DbBackup backup;
    try {
      backup = decodeDbBackup(await File(path).readAsString());
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.settingsBackupInvalid)));
      return;
    }

    final service = ref.read(databaseBackupProvider);
    if (!service.isCompatible(backup)) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.settingsFullRestoreMismatch)),
      );
      return;
    }

    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.settingsFullRestoreConfirmTitle),
        content: Text(l10n.settingsFullRestoreConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.songCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.settingsFullRestoreConfirm),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final restored = await service.restore(backup);
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.settingsFullRestored(restored))),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    final path = result?.files.singleOrNull?.path;
    if (path == null) return;

    int restored;
    try {
      final text = await File(path).readAsString();
      final backup = decodeLibraryBackup(text);
      restored = await ref.read(songRepositoryProvider).restoreSongs(backup.songs);
    } on FormatException {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.settingsBackupInvalid)),
      );
      return;
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.settingsBackupInvalid)),
      );
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.settingsBackupRestored(restored))),
    );
  }
}

/// Lets the user point the app at their AI proxy. The Anthropic key lives only
/// on that proxy; here we store just the proxy URL, an optional app token, and
/// an optional model override — then invalidate the AI providers so the change
/// takes effect immediately.
class _AiSettingsCard extends ConsumerStatefulWidget {
  const _AiSettingsCard();

  @override
  ConsumerState<_AiSettingsCard> createState() => _AiSettingsCardState();
}

class _AiSettingsCardState extends ConsumerState<_AiSettingsCard> {
  late final TextEditingController _url;
  late final TextEditingController _token;
  late final TextEditingController _model;

  @override
  void initState() {
    super.initState();
    final config = ref.read(aiConfigProvider);
    _url = TextEditingController(text: config.endpoint);
    _token = TextEditingController(text: config.token);
    _model = TextEditingController(text: config.modelOverride);
  }

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    _model.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final prefs = ref.read(sharedPreferencesInstanceProvider);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    await prefs.setString(AiConfig.endpointKey, _url.text.trim());
    await prefs.setString(AiConfig.tokenKey, _token.text.trim());
    await prefs.setString(AiConfig.modelKey, _model.text.trim());
    ref.invalidate(aiConfigProvider);
    ref.invalidate(aiClientProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.settingsSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final active = ref.watch(aiConfigProvider).isConfigured;

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.settingsAi,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              _StatusPill(active: active),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          Text(
            l10n.settingsAiHint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.palette.muted,
                ),
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: _url,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.settingsAiUrl,
              hintText: 'https://my-proxy.example.com',
              prefixIcon: const Icon(LucideIcons.link, size: 18),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          TextField(
            controller: _token,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: l10n.settingsAiToken,
              prefixIcon: const Icon(LucideIcons.key, size: 18),
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          TextField(
            controller: _model,
            autocorrect: false,
            decoration: InputDecoration(
              labelText: l10n.settingsAiModel,
              hintText: AiConfig.defaultModel,
              prefixIcon: const Icon(LucideIcons.sparkles, size: 18),
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: _save,
              icon: const Icon(LucideIcons.check, size: 18),
              label: Text(l10n.settingsSave),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final color = active
        ? Theme.of(context).colorScheme.tertiary
        : context.palette.muted;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      ),
      child: Text(
        active ? l10n.settingsAiActive : l10n.settingsAiInactive,
        style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

class _LangChip extends StatelessWidget {
  const _LangChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
      side: BorderSide(color: context.palette.border),
    );
  }
}
