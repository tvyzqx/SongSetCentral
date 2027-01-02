import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:talker_flutter/talker_flutter.dart';

import 'package:songsetcentral/core/music/music_settings.dart';
import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/core/accessibility/accessibility_settings.dart';
import 'package:songsetcentral/core/accessibility/accessibility_settings_provider.dart';
import 'package:songsetcentral/core/ai/ai_config.dart';
import 'package:songsetcentral/core/ai/ai_providers.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/files/share_file.dart';
import 'package:songsetcentral/core/locale/locale_settings.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/providers.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/theme/theme_settings.dart';
import 'package:songsetcentral/core/cache/attachment_cache.dart';
import 'package:songsetcentral/core/profile/profile_settings.dart';
import 'package:songsetcentral/core/profile/profile_settings_provider.dart';
import 'package:songsetcentral/core/security/app_lock_provider.dart';
import 'package:songsetcentral/core/security/app_lock_settings.dart';
import 'package:songsetcentral/core/security/biometric_auth.dart';
import 'package:songsetcentral/core/security/lock_controller.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/sync/webdav_config.dart';
import 'package:songsetcentral/core/sync/webdav_sync_provider.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/db/full_backup.dart';
import 'package:songsetcentral/db/app_database.dart';
import 'package:songsetcentral/features/chords/chord_sheet.dart';
import 'package:songsetcentral/features/groups/group_dialogs.dart'
    show openAccountPage;
import 'package:songsetcentral/features/groups/data/groups_area.dart';
import 'package:songsetcentral/features/groups/legal_links.dart';
import 'package:songsetcentral/features/legal/app_legal_card.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/features/groups/my_voice_card.dart';
import 'package:songsetcentral/features/settings/backup_screen.dart';
import 'package:songsetcentral/features/settings/music_card.dart';
import 'package:songsetcentral/features/settings/sing_card.dart';
import 'package:songsetcentral/features/settings/reminders_card.dart';
import 'package:songsetcentral/features/settings/stage_card.dart';
import 'package:songsetcentral/features/songs/data/attachment_cache_service.dart';
import 'package:songsetcentral/features/songs/data/library_backup.dart';
import 'package:songsetcentral/features/songs/data/library_backup_io.dart';
import 'package:songsetcentral/features/songs/data/songs_providers.dart';
import 'package:songsetcentral/features/settings/library_card.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The pages of the settings; the names are used in their addresses.
enum SettingsSection {
  appearance,
  music,
  stage,
  reminders,
  library,
  security,
  ai,
  backup,
  about,
}

/// The settings: the person's name and the way to each section. Only what the
/// app can do is listed.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    Widget entry(IconData icon, String title, String hint, String path) =>
        StudioRow(
          icon: icon,
          title: title,
          subtitle: hint,
          chevron: true,
          onTap: () => context.push(path),
        );
    Widget section(SettingsSection s, IconData icon, String hint) => entry(
        icon, settingsTitle(context, s), hint, '/home/settings/${s.name}');
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.all(AppTokens.space12),
            child: _ProfileHeaderCard(),
          ),
          const Divider(),
          section(SettingsSection.appearance, LucideIcons.monitor,
              l10n.settingsAppearanceHint),
          section(SettingsSection.music, LucideIcons.music,
              l10n.settingsMusicHint),
          section(SettingsSection.stage, LucideIcons.maximize,
              l10n.settingsStageHint),
          entry(LucideIcons.footprints, l10n.keysTitle, l10n.settingsKeysHint,
              '/home/keys'),
          entry(LucideIcons.keyboard, l10n.keysOverview,
              l10n.keysOverviewHint, '/home/shortcuts'),
          section(SettingsSection.reminders, LucideIcons.bell,
              l10n.settingsRemindersHint),
          if (ref.watch(groupsAreaProvider))
            entry(LucideIcons.cloud, l10n.settingsServers,
                l10n.settingsServersHint, '/collaborate')
          else
            entry(LucideIcons.cloud, l10n.serverConnect,
                l10n.serverConnectHint, '/collaborate/connect'),
          section(
              SettingsSection.library, LucideIcons.library, l10n.libraryHint),
          section(SettingsSection.backup, LucideIcons.archive,
              l10n.settingsBackupHint),
          entry(LucideIcons.trash2, l10n.trashTitle, l10n.trashOwnHint,
              '/home/settings/trash'),
          section(SettingsSection.security, LucideIcons.lock,
              l10n.settingsSecurityHint),
          section(
              SettingsSection.ai, LucideIcons.sparkles, l10n.settingsAiUse),
          entry(LucideIcons.fileScan, l10n.aiSongsTitle, l10n.aiSongsHint,
              '/home/settings/ai-songs'),
          entry(LucideIcons.helpCircle, l10n.helpTitle, l10n.helpStart,
              '/home/help'),
          section(
              SettingsSection.about, LucideIcons.info, l10n.settingsAboutHint),
        ],
      ),
    );
  }
}

String settingsTitle(BuildContext context, SettingsSection section) {
  final l10n = context.l10n;
  return switch (section) {
    SettingsSection.appearance => l10n.settingsAppearance,
    SettingsSection.music => l10n.settingsMusic,
    SettingsSection.stage => l10n.settingsStage,
    SettingsSection.reminders => l10n.settingsReminders,
    SettingsSection.library => l10n.privateLibraryTitle,
    SettingsSection.security => l10n.settingsSecurity,
    SettingsSection.ai => l10n.settingsAi,
    SettingsSection.backup => l10n.settingsBackup,
    SettingsSection.about => l10n.settingsAbout,
  };
}

/// One page of the settings.
class SettingsSectionScreen extends StatelessWidget {
  const SettingsSectionScreen({super.key, required this.section});

  final SettingsSection section;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(settingsTitle(context, section))),
        body: ListView(
          padding: AppTokens.pagePadding,
          children: [
            for (final card in switch (section) {
              SettingsSection.appearance => const [
                  _AppearanceCards(),
                  _AccessibilityCard(),
                ],
              SettingsSection.music => const [
                  MyVoiceCard(groupId: personalSongs),
                  MusicCard(),
                  ChordInstrumentCard(),
                  SingCard(),
                ],
              SettingsSection.stage => const [StageCard()],
              SettingsSection.reminders => const [RemindersCard()],
              SettingsSection.library => const [LibraryCard()],
              SettingsSection.security => const [
                  _SecurityCard(),
                  _AccountsCard(),
                ],
              SettingsSection.ai => const [_AiSettingsCard()],
              SettingsSection.backup => const [
                  _BackupCard(),
                  _WebDavCard(),
                  _OfflineCacheCard(),
                ],
              SettingsSection.about => const [
                  _VersionCard(),
                  AppLegalCard(),
                  LegalLinksCard(),
                  _HelpCard(),
                  _LicensesCard(),
                  _DiagnosticsCard(),
                ],
            }) ...[
              card,
              const SizedBox(height: AppTokens.space16),
            ],
          ],
        ),
      );
}

class _VersionCard extends ConsumerWidget {
  const _VersionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) => GlassCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: const BrandTile(size: 40),
          title: Text(context.l10n.appTitle),
          subtitle: Text(ref.watch(appVersionProvider).value ?? ''),
        ),
      );
}

/// Light or dark, and the language.
class _AppearanceCards extends ConsumerWidget {
  const _AppearanceCards();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final themeMode = ref.watch(themeSettingsProvider).value ?? ThemeMode.light;
    final locale = ref.watch(localeSettingsProvider).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                WrappingChoice<ThemeMode>(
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
                    for (final MapEntry(key: code, value: name)
                        in languageNames.entries)
                      _LangChip(
                        label: name,
                        selected: locale?.languageCode == code,
                        onTap: () => ref
                            .read(localeSettingsProvider.notifier)
                            .setLocale(Locale(code)),
                      ),
                  ],
                ),
              ],
            ),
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
/// The accounts on servers, each with the way to delete it.
class _AccountsCard extends ConsumerWidget {
  const _AccountsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final servers = [
      for (final s in ref.watch(serversProvider).value ?? const <Server>[])
        if (!signedOut(s)) s,
    ];
    if (servers.isEmpty) return const SizedBox.shrink();
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final s in servers) ...[
            ListTile(
              leading: const Icon(LucideIcons.userCog),
              title: Text(l10n.accountInBrowser),
              subtitle: Text(
                  [s.name, ?s.userEmail].where((t) => t.isNotEmpty).join(' · ')),
              trailing: const Icon(LucideIcons.externalLink, size: 18),
              onTap: () => openAccountPage(context, ref, s),
            ),
            ListTile(
              leading: const Icon(LucideIcons.userX),
              title: Text(l10n.accountDelete),
              subtitle: Text(
                  [s.name, ?s.userEmail].where((t) => t.isNotEmpty).join(' · ')),
              trailing: const Icon(LucideIcons.chevronRight, size: 18),
              onTap: () => context.push('/collaborate/account/${s.id}'),
            ),
          ],
        ],
      ),
    );
  }
}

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
              Expanded(
                child: Text(l10n.settingsWebDavTitle,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700)),
              ),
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
            _replayIntro(ref),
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
              color: AppColors.primary,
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
class _BackupCard extends ConsumerStatefulWidget {
  const _BackupCard();

  @override
  ConsumerState<_BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends ConsumerState<_BackupCard> {
  bool _busy = false;

  Future<void> _export() async {
    setState(() => _busy = true);
    try {
      final bytes = await ref.read(fullBackupProvider).export();
      final day = DateTime.now().toIso8601String().substring(0, 10);
      await shareBytes(
        bytes,
        name: 'songvelope-$day.zip',
        mimeType: 'application/zip',
        subject: 'Songvelope',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open() async {
    final file = await pickFile(extensions: const ['zip', 'json']);
    if (file == null || !mounted) return;
    // Song texts only, as an early version of the app exported them.
    if (file.extension == 'json') {
      final l10n = context.l10n;
      final messenger = ScaffoldMessenger.of(context);
      try {
        final songs = decodeLibraryBackup(utf8.decode(file.bytes)).songs;
        final n = await ref.read(songRepositoryProvider).restoreSongs(songs);
        messenger.showSnackBar(
            SnackBar(content: Text(l10n.settingsBackupRestored(n))));
        return;
      } catch (_) {
        // Something else: the next page says what.
      }
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => BackupScreen(file: file)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final songs = ref.watch(songsStreamProvider).value ?? const [];
    final muted = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: context.palette.muted);
    Widget entry(IconData icon, String title, String hint, VoidCallback? run) =>
        ListTile(
          leading: Icon(icon),
          title: Text(title),
          subtitle: Text(hint, style: muted),
          enabled: run != null,
          onTap: run,
        );
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          entry(LucideIcons.databaseBackup, l10n.backupAll,
              _busy ? l10n.backupMaking : l10n.backupAllHint,
              _busy ? null : _export),
          if (_busy) const LinearProgressIndicator(),
          const Divider(height: 1),
          entry(LucideIcons.upload, l10n.backupOpen, l10n.backupOpenHint,
              _open),
          const Divider(height: 1),
          entry(LucideIcons.download, l10n.backupSongsOnly,
              l10n.backupSongsOnlyHint,
              songs.isEmpty ? null : () => shareLibraryBackup(songs)),
        ],
      ),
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
          _StatusPill(active: active),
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
        ? context.palette.success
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
    );
  }
}

/// The tour asks how notes are named; it begins with what is used now.
Future<void> _replayIntro(WidgetRef ref) async {
  await ref
      .read(musicSettingsProvider.notifier)
      .setNames(ref.read(musicSettingsProvider).names);
  await ref.read(profileSettingsProvider.notifier).resetOnboarding();
}
