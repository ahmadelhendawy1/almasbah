/// Mushaf page storage: pages are downloaded once from the project's GitHub
/// `mushaf/` folder and kept on the phone for offline reading.
library;

import 'dart:io';

import 'package:flutter/foundation.dart';

import 'native_bridge.dart';

class MushafService {
  static const int pageCount = 604;
  static const String baseUrl =
      'https://raw.githubusercontent.com/ahmadelhendawy1/almasbah/main/mushaf/';

  static String? _dir;

  static Future<String> dir() async {
    if (_dir != null) return _dir!;
    final base = await NativeBridge.filesDir();
    // v3: blue-frame edition cropped to the border. Remove older editions once.
    for (final name in ['mushaf', 'mushaf_blue']) {
      final old = Directory('$base/$name');
      if (await old.exists()) {
        try {
          await old.delete(recursive: true);
        } catch (_) {}
      }
    }
    final d = Directory('$base/mushaf_v3');
    if (!await d.exists()) await d.create(recursive: true);
    _dir = d.path;
    return _dir!;
  }

  static Future<File> fileOf(int page) async => File('${await dir()}/$page.jpg');

  static Future<bool> has(int page) async {
    final f = await fileOf(page);
    return await f.exists() && await f.length() > 5000;
  }

  static Future<int> downloadedCount() async {
    final d = Directory(await dir());
    if (!await d.exists()) return 0;
    var n = 0;
    await for (final e in d.list()) {
      if (e is File && e.path.endsWith('.jpg')) n++;
    }
    return n;
  }

  static final Map<int, Future<File?>> _inFlight = {};

  /// Returns the local file for a page, downloading it if needed (null on failure).
  static Future<File?> ensure(int page, {HttpClient? client}) {
    return _inFlight.putIfAbsent(page, () async {
      try {
        final f = await fileOf(page);
        if (await f.exists() && await f.length() > 5000) return f;
        final c = client ?? (HttpClient()..connectionTimeout = const Duration(seconds: 20));
        try {
          final req = await c.getUrl(Uri.parse('$baseUrl$page.jpg'));
          final res = await req.close();
          if (res.statusCode != 200) return null;
          final tmp = File('${f.path}.part');
          final sink = tmp.openWrite();
          await res.pipe(sink);
          if (await tmp.length() < 5000) {
            await tmp.delete();
            return null;
          }
          await tmp.rename(f.path);
          return f;
        } finally {
          if (client == null) c.close();
        }
      } catch (e) {
        debugPrint('mushaf page $page: $e');
        return null;
      } finally {
        _inFlight.remove(page);
      }
    });
  }

  /// Downloads every missing page. [onProgress] gets (done, total).
  /// Returns number of pages that failed. Stops early if [isCancelled] returns true.
  static Future<int> downloadAll({
    required void Function(int done, int total) onProgress,
    bool Function()? isCancelled,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    var done = 0;
    var failed = 0;
    final pages = List.generate(pageCount, (i) => i + 1);
    try {
      const parallel = 6;
      for (var i = 0; i < pages.length; i += parallel) {
        if (isCancelled?.call() == true) break;
        final batch = pages.skip(i).take(parallel);
        final results = await Future.wait(batch.map((p) => ensure(p, client: client)));
        failed += results.where((r) => r == null).length;
        done += results.length;
        onProgress(done, pageCount);
      }
    } finally {
      client.close();
    }
    return failed;
  }
}
