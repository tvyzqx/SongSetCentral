import 'dart:typed_data';

/// Why a request to a server failed.
enum SyncProblem {
  /// Not reachable, or no answer.
  offline,

  /// The session ended or the account is gone.
  signedOut,

  /// The server needs a newer app.
  appOutdated,

  /// The address answers, but is no Songvelope server.
  notAServer,

  /// Not allowed.
  forbidden,

  /// Does not exist, or is not visible to the person.
  notFound,

  /// Someone else changed the same thing.
  conflict,

  /// Written at the same moment as someone else: send it again.
  stale,

  /// The server refused the data; [ServerException.code] says why.
  invalid,

  /// Something else.
  other,
}

class ServerException implements Exception {
  const ServerException(this.problem, {this.status = 0, this.codes = const {}});

  final SyncProblem problem;
  final int status;

  /// Field → code of the server's answer, e.g. `edit_policy: locked`.
  final Map<String, String> codes;

  /// The first code, for messages.
  String? get code => codes.values.firstOrNull;

  bool has(String code) => codes.containsValue(code);

  @override
  String toString() => 'ServerException(${problem.name}, $status, $codes)';
}

/// What a server says about itself before signing in.
class ServerInfo {
  const ServerInfo({
    required this.inviteOnly,
    required this.minAppVersion,
    this.serverVersion,
    this.needsSetup = false,
    this.confirmsEmail = false,
    this.imprint,
    this.privacy,
    this.terms,
  });

  final bool inviteOnly;
  final String minAppVersion;
  final String? serverVersion;

  /// Nobody has set the server up yet (docs: installation).
  final bool needsSetup;

  /// A new account opens a link in a mail first; the terms are on the page
  /// behind it, so the app does not ask for them.
  final bool confirmsEmail;

  /// The operator's legal notice, privacy policy and terms of use, if the
  /// server names them.
  final Uri? imprint;
  final Uri? privacy;
  final Uri? terms;

  /// Whether the server is [version] or newer. Every published server says its
  /// number; one without is run from the source and new.
  bool atLeast(String version) {
    List<int>? parts(String v) => switch (
            RegExp(r'^v?(\d+)\.(\d+)\.(\d+)').firstMatch(v.trim())) {
          final m? => [for (var i = 1; i <= 3; i++) int.parse(m.group(i)!)],
          _ => null,
        };
    final given = serverVersion?.trim() ?? '';
    final (have, want) = (parts(given), parts(version)!);
    if (have == null) return true;
    for (var i = 0; i < 3; i++) {
      if (have[i] != want[i]) return have[i] > want[i];
    }
    return true;
  }
}

enum LegalKind { imprint, privacy, terms }

/// One text of whoever runs a server: the text itself, or only the address of
/// their own page.
class LegalDocument {
  const LegalDocument({
    required this.kind,
    this.url,
    this.version = '',
    this.texts = const {},
    this.updated,
  });

  final LegalKind kind;
  final Uri? url;

  /// Names the wording; '' = an older server, nothing to agree to.
  final String version;

  /// By language.
  final Map<String, String> texts;
  final DateTime? updated;

  /// What the operator wrote in [lang], else in English, else in any.
  String? text(String lang) => texts[textLang(lang)];

  /// The language of [text]; null without any.
  String? textLang(String lang) => texts.containsKey(lang)
      ? lang
      : texts.containsKey('en')
          ? 'en'
          : texts.keys.firstOrNull;
}

/// What the operator of a server says. Never the words of the app's provider.
class ServerLegal {
  const ServerLegal(this.documents);

  /// All an older server tells: addresses.
  ServerLegal.addresses(ServerInfo info)
      : documents = [
          if (info.imprint case final url?)
            LegalDocument(kind: LegalKind.imprint, url: url),
          if (info.privacy case final url?)
            LegalDocument(kind: LegalKind.privacy, url: url),
          if (info.terms case final url?)
            LegalDocument(kind: LegalKind.terms, url: url),
        ];

  factory ServerLegal.fromJson(Map<String, dynamic> json) => ServerLegal([
        for (final kind in LegalKind.values)
          if (json[kind.name] case final Map<String, dynamic> d)
            LegalDocument(
              kind: kind,
              url: webLink(d['url']),
              version: '${d['version'] ?? ''}',
              texts: {
                if (d['texts'] case final Map<String, dynamic> texts)
                  for (final t in texts.entries)
                    if (t.value case final String text) t.key: text,
              },
              updated: DateTime.tryParse('${d['updated'] ?? ''}'),
            ),
      ]);

  final List<LegalDocument> documents;

  LegalDocument? operator [](LegalKind kind) =>
      documents.where((d) => d.kind == kind).firstOrNull;
}

/// The first version that takes reports of content.
const String contentReportsVersion = '0.1.17';

/// The person's private library on a server, and whether they may have one.
class PrivateLibrary {
  const PrivateLibrary({
    required this.mode,
    required this.allowed,
    this.organization,
    this.group,
    this.until,
    this.usedBytes = 0,
    this.limitBytes = 0,
  });

  /// What the operator chose: off|on|organizations.
  final String mode;
  final bool allowed;

  /// Remote ids; null = there is none.
  final String? organization;
  final String? group;

  /// Nobody allows it any more: until then it can be read.
  final DateTime? until;
  final int usedBytes;
  final int limitBytes;

  bool get active => organization != null;
}

/// The first version with the account page and with limits for invitations.
const String accountPageVersion = '0.1.6';

/// A link a server names: only complete web addresses, nothing else is opened.
Uri? webLink(Object? value) {
  final uri = value is String ? Uri.tryParse(value) : null;
  return uri != null &&
          (uri.scheme == 'https' || uri.scheme == 'http') &&
          uri.host.isNotEmpty &&
          uri.userInfo.isEmpty
      ? uri
      : null;
}

class ServerSession {
  const ServerSession({
    required this.token,
    required this.userId,
    required this.name,
    required this.email,
  });

  final String token;
  final String userId;
  final String name;
  final String email;

  Map<String, Object?> toJson() =>
      {'token': token, 'userId': userId, 'name': name, 'email': email};

  static ServerSession? fromJson(Object? json) => json is Map &&
          json['token'] is String &&
          json['userId'] is String
      ? ServerSession(
          token: json['token'] as String,
          userId: json['userId'] as String,
          name: '${json['name'] ?? ''}',
          email: '${json['email'] ?? ''}',
        )
      : null;
}

/// An invitation as shown before joining.
class InvitePreview {
  const InvitePreview({
    required this.organization,
    required this.group,
    required this.founds,
    required this.valid,
    required this.state,
  });

  final String organization;
  final String? group;

  /// The invitation creates the organization.
  final bool founds;
  final bool valid;

  /// valid|expired|revoked|used
  final String state;
}

class CreatedInvite {
  const CreatedInvite({required this.url, required this.expires});

  final String url;
  final DateTime? expires;
}

/// A file to upload.
class UploadFile {
  const UploadFile({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

typedef Record = Map<String, Object?>;

/// Something changed on the server just now. Only that it did: the content is
/// received by the sync, which knows how to merge.
typedef LiveChange = ({String collection, String id, int revision});

/// An open line on which the server says what changes.
class LiveFeed {
  const LiveFeed({
    required this.changes,
    required this.close,
    this.stage = const Stream.empty(),
  });

  /// Done when the line is cut, for whatever reason; without an error.
  final Stream<LiveChange> changes;

  /// Where the leaders of the person's groups are (`stage_sessions`). These
  /// are whole: they are shown at once and never stored.
  final Stream<Record> stage;
  final Future<void> Function() close;
}

/// Everything the app needs from a server. The only implementation talks to
/// PocketBase; the rest of the app does not know that.
abstract class ServerApi {
  String get url;
  ServerSession? get session;

  Future<ServerInfo> info();
  Future<ServerSession> signIn(String email, String password);
  Future<ServerSession> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? invite,
  });

  /// What the operator says; null = an older server, which only names
  /// addresses in [info].
  Future<ServerLegal?> legal();

  /// The wording of the terms in force ('' = none) and whether the person
  /// agreed to it; null = an older server.
  Future<({String version, bool accepted})?> termsState();

  /// Agrees to the wording the person has read. Refused with `outdated` when
  /// there is a new one.
  Future<void> acceptTerms(String version);

  /// Tells the operator that a song or post should not be there. [reason]:
  /// copyright|personal|illegal|other.
  Future<void> reportContent({
    required String collection,
    required String record,
    required String reason,
    required String comment,
  });

  /// Checks the session and renews it.
  Future<ServerSession> refresh();
  Future<void> requestPasswordReset(String email);

  /// Deletes the account of the session for good. Refused with
  /// `invalid_password`, or `last_admin` while the person is the only admin
  /// of an organization.
  Future<void> deleteAccount(String password);

  Future<InvitePreview> invitePreview(String token);
  Future<void> redeemInvite(String token);
  Future<CreatedInvite> createInvite({
    required String organization,
    String? group,

    /// How long it is valid (1 to 90) and for how many people (1 to 1000);
    /// null = as the server does it, 7 days and any number.
    int? days,
    int? maxUses,
  });

  /// One page of [collection], ordered by [sort], without a total.
  Future<List<Record>> list(
    String collection, {
    String? filter,
    Map<String, Object?> params = const {},
    String sort = 'revision',
    int perPage = 200,
    int page = 1,
  });
  /// Null = the server does not know private libraries.
  Future<PrivateLibrary?> privateLibrary();

  /// Starts it, or gives the one that is there.
  Future<PrivateLibrary> startPrivateLibrary();

  /// Deletes it on the server for good.
  Future<void> deletePrivateLibrary();

  Future<Record> view(String collection, String id);
  /// [onProgress] tells how much of the file is on its way, 0..1; in the
  /// browser it cannot be known.
  Future<Record> create(String collection, Record body,
      {UploadFile? file, void Function(double part)? onProgress});
  Future<Record> update(String collection, String id, Record body);
  Future<void> delete(String collection, String id);

  /// Opens a [LiveFeed] for [collections], as far as the person may see them.
  Future<LiveFeed> live(List<String> collections);

  /// Downloads a protected file.
  Future<Uint8List> download(String collection, String id, String fileName,
      {void Function(double part)? onProgress});

  /// A request to one of the server's own addresses (`/api/ssc/…`).
  Future<Record> call(String method, String path, [Record? body]);

  void close();
}

/// The address as it is stored: with scheme, without path and trailing slash.
/// Without a scheme it is https, except for addresses in the own network,
/// where http is usual. Null when it is no address, or plain http across the
/// internet, where passwords would be readable on the way.
String? normalizeServerUrl(String input) {
  var text = input.trim();
  if (text.isEmpty || text.contains(RegExp(r'\s'))) return null;
  final hadScheme = RegExp('^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(text);
  if (!hadScheme) text = 'https://$text';
  var uri = Uri.tryParse(text);
  if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) return null;
  if (!hadScheme && isPrivateHost(uri.host)) uri = uri.replace(scheme: 'http');
  if (uri.scheme != 'https' &&
      !(uri.scheme == 'http' && isPrivateHost(uri.host))) {
    return null;
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host.toLowerCase(),
    port: uri.hasPort ? uri.port : null,
  ).toString();
}

/// Whether [host] is this machine or in a home or office network.
bool isPrivateHost(String host) {
  final h = host.toLowerCase();
  if (h == 'localhost' || h == '::1' || h.endsWith('.local') ||
      h.endsWith('.lan') || h.endsWith('.home.arpa') || h.endsWith('.fritz.box')) {
    return true;
  }
  final m = RegExp(r'^(\d+)\.(\d+)\.(\d+)\.(\d+)$').firstMatch(h);
  if (m == null) {
    return h.startsWith('fd') && h.contains(':') || !h.contains('.') && !h.contains(':');
  }
  final a = int.parse(m.group(1)!);
  final b = int.parse(m.group(2)!);
  return a == 10 ||
      a == 127 ||
      a == 192 && b == 168 ||
      a == 172 && b >= 16 && b <= 31 ||
      a == 169 && b == 254 ||
      // Carrier-grade NAT, used by VPNs such as Tailscale.
      a == 100 && b >= 64 && b <= 127;
}

/// An invitation link of any server: `https://server/invite/TOKEN` or
/// `songsetcentral://invite/TOKEN?server=…`.
({String server, String token})? parseInviteLink(String text) {
  final uri = Uri.tryParse(text.trim());
  if (uri == null) return null;
  final String? server;
  final String token;
  if (uri.scheme == 'songsetcentral') {
    // The host is "invite", the token the first path segment.
    if (uri.host != 'invite' || uri.pathSegments.isEmpty) return null;
    token = uri.pathSegments.first;
    server = normalizeServerUrl(uri.queryParameters['server'] ?? '');
  } else {
    final at = uri.pathSegments.indexOf('invite');
    if (at < 0 || at + 1 >= uri.pathSegments.length) return null;
    token = uri.pathSegments[at + 1];
    server = normalizeServerUrl(uri.replace(path: '', query: '').toString());
  }
  if (server == null || !RegExp(r'^[A-Za-z0-9]{16,64}$').hasMatch(token)) {
    return null;
  }
  return (server: server, token: token);
}
