import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:songsetcentral/core/files/opened_file_web.dart'
    if (dart.library.io) 'package:songsetcentral/core/files/opened_file_io.dart';
import 'package:songsetcentral/core/files/pick_file.dart';
import 'package:songsetcentral/core/logging/app_logger.dart';
import 'package:songsetcentral/core/routing/app_router.dart';
import 'package:songsetcentral/core/sync/server_api.dart';
import 'package:songsetcentral/features/songs/data/song_importer.dart';

/// What the system opens the app with: invitation links and files. The web app
/// gets its links through its own address instead, see the router.
final openedAddressesProvider = Provider<Stream<Uri>>(
    (ref) => kIsWeb ? const Stream.empty() : AppLinks().uriLinkStream);

/// Files the app was opened with that nobody has imported yet.
class OpenedFiles extends Notifier<List<ChosenFile>> {
  @override
  List<ChosenFile> build() => const [];

  void add(ChosenFile file) => state = [...state, file];

  /// Hands them over, once.
  List<ChosenFile> take() {
    final files = state;
    if (files.isNotEmpty) state = const [];
    return files;
  }
}

final openedFilesProvider =
    NotifierProvider<OpenedFiles, List<ChosenFile>>(OpenedFiles.new);

/// Leads from the system to the right page. One listener for everything: the
/// address the app was started with is given out only once. And no
/// StreamProvider: it would keep silent about the same file opened again.
final openedWithProvider = Provider<void>((ref) {
  final sub = ref.watch(openedAddressesProvider).listen((uri) async {
    final router = ref.read(appRouterProvider);
    if (parseInviteLink('$uri') != null) {
      router.go(Uri(
        path: '/collaborate/connect',
        queryParameters: {'link': '$uri'},
      ).toString());
      return;
    }
    try {
      final file = await openedFile(uri);
      if (file == null || !ref.mounted) return;
      // Several pictures come one by one; the page with the first stays.
      final photos = ref.read(photoFilesProvider.notifier);
      if (photos.open && isPhoto(file.name)) {
        photos.add([file]);
        return;
      }
      ref.read(openedFilesProvider.notifier).add(file);
      router.go('/songs/import');
    } catch (e, st) {
      talker.handle(e, st, 'Opening a file failed');
    }
  });
  ref.onDispose(sub.cancel);
});
