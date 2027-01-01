import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/sync/sync_controller.dart';
import 'package:songsetcentral/features/groups/legal_links.dart'
    show webServerUrl;

/// Whether a server is connected. The web app belongs to one, so there it always
/// is. The area "Groups" is there either way: without a server it has the
/// groups on this device.
final groupsAreaProvider = Provider<bool>((ref) =>
    webServerUrl != null ||
    (ref.watch(serversProvider).value?.isNotEmpty ?? false));
