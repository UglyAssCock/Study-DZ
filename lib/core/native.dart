import 'dart:io';

import 'package:flutter/services.dart';

/// Size and shape of an opened PDF.
class PdfInfo {
  const PdfInfo(this.pages, this.aspect);
  final int pages;

  /// Width divided by height of the first page.
  final double aspect;
}

/// Where a copy for printing really ended up.
class SavedCopy {
  const SavedCopy(this.uri, this.place);
  final String uri;
  final String place;
}

/// Thin wrapper around the Android code in MainActivity.kt.
class Native {
  static const channel = MethodChannel('dz.studydz.app/pdf');

  static Future<Directory> filesDir() async {
    try {
      final path = await channel.invokeMethod<String>('filesDir');
      if (path != null && path.isNotEmpty) return Directory(path);
    } catch (_) {}
    return Directory('${Directory.systemTemp.path}/study_dz')..createSync(recursive: true);
  }

  static Future<PdfInfo> openPdf(String path) async {
    final m = await channel.invokeMapMethod<String, dynamic>('openPdf', {'path': path});
    final w = (m?['width'] as num?)?.toDouble() ?? 1, h = (m?['height'] as num?)?.toDouble() ?? 1.414;
    return PdfInfo((m?['pages'] as num?)?.toInt() ?? 0, (w / h).clamp(0.3, 3.0));
  }

  static Future<Uint8List?> renderPage(String path, int page, int width) =>
      channel.invokeMethod<Uint8List>('renderPage', {'path': path, 'page': page, 'width': width});

  static Future<void> closePdf() => _quiet('closePdf');

  /// Copies a file to the phone's Download folder. Throws a [PlatformException] when it did not work.
  static Future<SavedCopy> saveToDownloads(String path, String name, String mime) async {
    final m = await channel
        .invokeMapMethod<String, dynamic>('saveToDownloads', {'path': path, 'name': name, 'mime': mime});
    return SavedCopy(m!['uri'] as String, m['place'] as String);
  }

  static Future<bool> openSaved(String uri, String mime) => _ok('openSaved', {'uri': uri, 'mime': mime});
  static Future<bool> shareSaved(String uri, String mime) => _ok('shareSaved', {'uri': uri, 'mime': mime});
  static Future<bool> openUrl(String url) => _ok('openUrl', {'url': url});
  static Future<bool> rateApp() => _ok('rateApp');
  static Future<bool> notificationSettings() => _ok('notificationSettings');

  /// The phone is connected to something. True when Android cannot tell.
  static Future<bool> online() async {
    try {
      return await channel.invokeMethod<bool>('online') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> _ok(String method, [Map<String, Object?>? args]) async {
    try {
      return await channel.invokeMethod<bool>(method, args) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _quiet(String method) async {
    try {
      await channel.invokeMethod<void>(method);
    } catch (_) {}
  }
}
