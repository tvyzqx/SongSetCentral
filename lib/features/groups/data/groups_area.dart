import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/features/groups/legal_links.dart'
    show webServerUrl;

/// Whether a server is connected and the app has the area "Groups". The web
/// app belongs to a server, so it always does.
final groupsAreaProvider = Provider<bool>((ref) =>
    webServerUrl != null ||
    (ref.watch(serversProvider).value?.isNotEmpty ?? false));
