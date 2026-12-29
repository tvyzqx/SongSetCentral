import 'dart:io';

import 'package:flutter/services.dart';

import 'pick_file.dart';

const _channel = MethodChannel('app.tvelope.songsetcentral/files');

/// The file at the address the system opened the app with; null when it is no
/// file. iOS gives a copy in the app's inbox, Android an address only its own
/// code can read.
Future<ChosenFile?> openedFile(Uri uri) async {
  switch (uri.scheme) {
    case 'file':
      final file = File.fromUri(uri);
      return ChosenFile(
        name: uri.pathSegments.lastWhere((s) => s.isNotEmpty,
            orElse: () => ''),
        read: () async {
          final bytes = await file.readAsBytes();
          // Read once; the copy would stay forever.
          if (file.parent.path.endsWith('/Inbox')) {
            await file.delete().catchError((Object _) => file);
          }
          return bytes;
        },
      );
    case 'content':
      final name = await _channel.invokeMethod<String>('name', '$uri');
      return ChosenFile(
        name: name ?? '',
        read: () async =>
            (await _channel.invokeMethod<Uint8List>('read', '$uri'))!,
      );
  }
  return null;
}
