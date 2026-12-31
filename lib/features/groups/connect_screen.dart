import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'package:songsetcentral/core/widgets/wrapping_choice.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/permissions/permission_service.dart';
import 'package:songsetcentral/core/styles/tokens.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/core/sync/session_store.dart';
import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/core/theme.dart';
import 'package:songsetcentral/core/widgets/glass_card.dart';
import 'package:songsetcentral/core/widgets/studio.dart';
import 'package:songsetcentral/features/groups/legal_links.dart';
import 'package:songsetcentral/features/groups/sync_texts.dart';
import 'package:songsetcentral/l10n/l10n.dart';

/// The route the web app was opened with, read before the router changes the
/// address.
final String webOpenedWith = kIsWeb ? Uri.base.fragment : '';

/// Connects to a server: an invitation link or an address, then an account
/// there, then joining.
class ConnectScreen extends ConsumerStatefulWidget {
  const ConnectScreen({super.key, this.link, this.server});

  /// An invitation link the app was opened with, or an invitation token of
  /// the web app's own server.
  final String? link;

  /// Signing in again on a server that is there already.
  final String? server;

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  final _input = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _first = TextEditingController();
  final _last = TextEditingController();

  String? _url;
  String? _token;
  ServerInfo? _info;
  ServerLegal? _legal;

  /// Read and agreed to the operator's terms, for a new account.
  bool _agreed = false;
  InvitePreview? _invite;
  bool _newHere = true;
  bool _busy = false;
  String? _error;

  /// The address a mail with a link was sent to, while the account waits for
  /// it.
  String? _waitsFor;

  /// The server took the sign-in; what fails now fails on this device.
  bool _accepted = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(ConnectScreen old) {
    super.didUpdateWidget(old);
    // Another invitation was opened while this page was still there.
    if (widget.link != old.link && widget.link != null && !_busy) {
      _info = null;
      _legal = null;
      _invite = null;
      _error = null;
      _start();
    }
  }

  void _start() {
    final link = widget.link;
    final server = widget.server ?? webServerUrl;
    if (link != null) {
      final parsed = parseInviteLink(link);
      if (parsed != null) {
        WidgetsBinding.instance.addPostFrameCallback(
            (_) => _open(parsed.server, parsed.token));
      } else if (webServerUrl != null) {
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _open(webServerUrl!, link));
      } else {
        _input.text = link;
      }
    } else if (server != null) {
      _newHere = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _open(server, null));
    }
  }

  @override
  void dispose() {
    for (final c in [_input, _email, _password, _first, _last]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<ServerApi> _api([ServerSession? session]) =>
      ref.read(apiFactoryProvider)(_url!, session);

  Future<void> _guard(Future<void> Function() action) async {
    // The keyboard's own button works while the page is busy.
    if (_busy) return;
    setState(() {
      _busy = true;
      _accepted = false;
      _error = null;
      _waitsFor = null;
    });
    try {
      await action();
    } on ServerException catch (e) {
      if (mounted && e.has('email_not_verified')) {
        // The account is there; the next step is signing in.
        _waitsFor = _email.text.trim();
        _newHere = false;
      } else if (mounted) {
        _error = _explain(e);
      }
    } catch (e, st) {
      // Never silently: the page would just stand there.
      final code = errorCode(e);
      talker.error('Connecting failed ($code)', null, st);
      if (mounted) {
        _error = _accepted
            ? context.l10n.accountNotKept(code)
            : context.l10n.accountFailed(code);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _explain(ServerException e) {
    final l10n = context.l10n;
    if (e.problem == SyncProblem.offline) return l10n.zentraleOffline;
    if (e.has('invitation_required')) return l10n.accountInviteNeeded;
    if (e.codes['email'] == 'validation_not_unique') return l10n.accountExists;
    if (e.problem == SyncProblem.invalid) {
      return _newHere ? l10n.accountInvalid : l10n.accountWrong;
    }
    return problemText(context, e);
  }

  Future<void> _continue() async {
    final text = _input.text.trim();
    final link = parseInviteLink(text);
    if (link != null) return _open(link.server, link.token);
    final url = normalizeServerUrl(text);
    if (url == null) {
      setState(() => _error = context.l10n.zentraleBadAddress);
      return;
    }
    await _open(url, null);
  }

  Future<void> _open(String url, String? token) => _guard(() async {
        _url = url;
        _token = token;
        final api = await _api();
        try {
          final info = await api.info();
          final legal = await legalOf(api, info);
          final invite = token == null ? null : await api.invitePreview(token);
          if (!mounted) return;
          setState(() {
            _info = info;
            _legal = legal;
            _agreed = false;
            _invite = invite;
            if (token == null && info.inviteOnly) _newHere = false;
          });
          // Signed in already: only join.
          final known =
              await ref.read(serverRepositoryProvider).serverByUrl(url);
          if (known != null && (invite?.valid ?? false)) {
            ServerSession? session;
            try {
              session = await ref.read(sessionStoreProvider).read(known.id);
            } catch (e) {
              // Not readable is like not signed in.
              talker.warning('Session not readable (${errorCode(e)})');
            }
            if (session != null) await _finish(session);
          }
        } finally {
          api.close();
        }
      });

  /// What a new account here has to agree to; null without any terms, or when
  /// the page behind the link in the mail asks for it.
  LegalDocument? get _terms => _newHere && !_info!.confirmsEmail
      ? (_legal?[LegalKind.terms])
      : null;

  Future<void> _submit() => _guard(() async {
        final terms = _terms;
        if (terms != null && !_agreed) {
          _error = context.l10n.termsNeeded;
          return;
        }
        final api = await _api();
        try {
          final session = _newHere
              ? await api.signUp(
                  email: _email.text,
                  password: _password.text,
                  firstName: _first.text,
                  lastName: _last.text,
                  invite: _token,
                )
              : await api.signIn(_email.text, _password.text);
          if (terms != null && terms.version.isNotEmpty) {
            try {
              await api.acceptTerms(terms.version);
            } on ServerException catch (e) {
              // The account is there; the page of the groups asks again.
              talker.warning('Terms not accepted (${e.problem.name})');
            }
          }
          await _finish(session);
        } finally {
          api.close();
        }
      });

  Future<void> _finish(ServerSession session) async {
    // Read first: the sign-in is kept even if the page is left meanwhile.
    final servers = ref.read(serverRepositoryProvider);
    final sync = ref.read(syncControllerProvider.notifier);
    if (_token != null && (_invite?.valid ?? false)) {
      final api = await _api(session);
      try {
        await api.redeemInvite(_token!);
      } finally {
        api.close();
      }
    }
    _accepted = true;
    final id =
        await servers.signedIn(_url!, session, name: _invite?.organization);
    try {
      await sync.sync(id);
    } catch (e, st) {
      // Signed in all the same; the group page tells how the sync went.
      talker.handle(e, st, 'First sync failed');
    }
    if (mounted) context.go('/collaborate');
  }

  Future<void> _scan() async {
    final ok = await ref.read(permissionServiceProvider).ensureCamera();
    if (!mounted) return;
    if (!ok) {
      setState(() => _error = context.l10n.permissionCameraDenied);
      return;
    }
    final code = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(builder: (_) => const _ScanScreen()),
    );
    if (code == null || !mounted) return;
    _input.text = code;
    await _continue();
  }

  Future<void> _forgot() => _guard(() async {
        final messenger = ScaffoldMessenger.of(context);
        final sent = context.l10n.accountForgotSent;
        final api = await _api();
        try {
          await api.requestPasswordReset(_email.text);
          messenger.showSnackBar(SnackBar(content: Text(sent)));
        } finally {
          api.close();
        }
      });

  bool get _canScan =>
      !kIsWeb &&
      const {TargetPlatform.iOS, TargetPlatform.android, TargetPlatform.macOS}
          .contains(defaultTargetPlatform);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      // The web app has its server already: there it is only signing in.
      appBar: AppBar(
          title: Text(
              webServerUrl == null ? l10n.zentraleAdd : l10n.accountSignIn)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ListView(
            shrinkWrap: true,
            padding: AppTokens.pagePadding,
            children: [
              const Center(child: BrandTile()),
              const SizedBox(height: AppTokens.space24),
              if (_info == null) ..._addressStep(context) else ..._accountStep(context),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppTokens.space16),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: TextStyle(
                          color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(top: AppTokens.space24),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (_legal case final legal?) ...[
                const SizedBox(height: AppTokens.space16),
                LegalLinks(server: _url!, legal: legal),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _addressStep(BuildContext context) {
    final l10n = context.l10n;
    return [
      GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _input,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.zentraleLinkOrAddress,
                hintText: l10n.zentraleLinkHint,
              ),
              onSubmitted: (_) => _continue(),
            ),
            const SizedBox(height: AppTokens.space16),
            FilledButton(
              onPressed: _busy ? null : _continue,
              child: Text(l10n.zentraleNext),
            ),
            if (_canScan) ...[
              const SizedBox(height: AppTokens.space8),
              OutlinedButton.icon(
                onPressed: _busy ? null : _scan,
                icon: const Icon(LucideIcons.qrCode, size: 18),
                label: Text(l10n.zentraleScan),
              ),
            ],
          ],
        ),
      ),
    ];
  }

  List<Widget> _accountStep(BuildContext context) {
    final l10n = context.l10n;
    final invite = _invite;
    if (_info!.needsSetup) {
      return [GlassCard(child: Text(l10n.zentraleNeedsSetup))];
    }
    if (invite != null && !invite.valid) {
      return [GlassCard(child: Text(l10n.inviteInvalid))];
    }
    final mayRegister = invite != null || !_info!.inviteOnly;
    final target = [invite?.organization, ?invite?.group].nonNulls.join(' · ');
    return [
      if (_waitsFor case final email?) ...[
        Semantics(
          liveRegion: true,
          child: GlassCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(LucideIcons.mail),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.confirmMailTitle,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: AppTokens.space4),
                      Text(l10n.confirmMailText(email)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTokens.space16),
      ],
      if (invite != null) ...[
        Text(
          invite.founds ? l10n.inviteFounds(target) : l10n.inviteJoins(target),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppTokens.space16),
      ],
      if (mayRegister) ...[
        WrappingChoice<bool>(
          segments: [
            ButtonSegment(value: true, label: Text(l10n.accountNew)),
            ButtonSegment(value: false, label: Text(l10n.accountHave)),
          ],
          selected: {_newHere},
          onSelectionChanged: (s) => setState(() {
            _newHere = s.first;
            _error = null;
            _waitsFor = null;
          }),
        ),
        const SizedBox(height: AppTokens.space16),
      ],
      GlassCard(
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.accountOn(Uri.parse(_url!).authority),
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: context.palette.muted),
              ),
              const SizedBox(height: AppTokens.space12),
              if (_newHere) ...[
                TextField(
                  controller: _first,
                  autofillHints: const [AutofillHints.givenName],
                  textInputAction: TextInputAction.next,
                  decoration:
                      InputDecoration(labelText: l10n.accountFirstName),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: _last,
                  autofillHints: const [AutofillHints.familyName],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.accountLastName),
                ),
                const SizedBox(height: AppTokens.space12),
              ],
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(labelText: l10n.accountEmail),
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                controller: _password,
                obscureText: true,
                autofillHints: [
                  _newHere ? AutofillHints.newPassword : AutofillHints.password,
                ],
                decoration: InputDecoration(
                  labelText: l10n.accountPassword,
                  helperText: _newHere ? l10n.accountPasswordHint : null,
                ),
                onSubmitted: (_) => _submit(),
              ),
              if (_terms case final terms?) ...[
                const SizedBox(height: AppTokens.space12),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(l10n.termsAgree),
                  value: _agreed,
                  onChanged: (v) => setState(() {
                    _agreed = v!;
                    _error = null;
                  }),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: () => ServerLegalScreen.open(context,
                        server: _url!, document: terms),
                    child: Text(l10n.termsRead),
                  ),
                ),
              ],
              if (_newHere && _info!.confirmsEmail) ...[
                const SizedBox(height: AppTokens.space12),
                Text(
                  l10n.confirmMailHint,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: context.palette.muted),
                ),
              ],
              const SizedBox(height: AppTokens.space16),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child:
                    Text(_newHere ? l10n.accountSignUp : l10n.accountSignIn),
              ),
              if (!_newHere)
                TextButton(
                  onPressed: _busy ? null : _forgot,
                  child: Text(l10n.accountForgot),
                ),
            ],
          ),
        ),
      ),
    ];
  }
}

class _ScanScreen extends StatefulWidget {
  const _ScanScreen();

  @override
  State<_ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<_ScanScreen> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.zentraleScan)),
      body: MobileScanner(
        onDetect: (capture) {
          if (_done) return;
          for (final b in capture.barcodes) {
            final text = b.rawValue;
            if (text == null || parseInviteLink(text) == null) continue;
            _done = true;
            Navigator.of(context).pop(text);
            return;
          }
        },
      ),
    );
  }
}
