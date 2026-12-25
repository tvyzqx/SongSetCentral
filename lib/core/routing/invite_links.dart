import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/server_api.dart';

/// Invitation links the app was opened with (`songsetcentral://invite/…`).
/// The web app gets them through its own address instead, see the router.
final inviteLinksProvider = StreamProvider<String>((ref) {
  if (kIsWeb) return const Stream.empty();
  return AppLinks()
      .uriLinkStream
      .map((uri) => uri.toString())
      .where((link) => parseInviteLink(link) != null);
});
