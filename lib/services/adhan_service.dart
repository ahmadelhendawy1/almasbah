/// Adhan catalog + downloads.
/// Recordings are NOT bundled in the open-source app: each one is downloaded
/// from the project's GitHub `adhans/` folder the first time it is chosen,
/// or the user picks any audio file from the phone.
library;

import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'native_bridge.dart';

class AdhanVoice {
  final String id;
  final String nameAr;
  final String origin;
  final String file;
  final bool fajr;
  const AdhanVoice(this.id, this.nameAr, this.origin, this.file, {this.fajr = false});
}

class AdhanService {
  static const String baseUrl =
      'https://raw.githubusercontent.com/ahmadelhendawy1/almasbah/main/adhans/';

  static const List<AdhanVoice> catalog = [
    AdhanVoice('abdulbasit', 'الشيخ عبد الباسط عبد الصمد', 'مصر', 'abdulbasit.mp3'),
    AdhanVoice('refaat', 'الشيخ محمد رفعت', 'مصر', 'refaat.mp3'),
    AdhanVoice('husary', 'الشيخ محمود خليل الحصري', 'مصر', 'husary.mp3'),
    AdhanVoice('menshawi', 'الشيخ محمد صديق المنشاوي', 'مصر', 'menshawi.mp3'),
    AdhanVoice('mustafa_ismail', 'الشيخ مصطفى إسماعيل', 'مصر', 'mustafa_ismail.mp3'),
    AdhanVoice('makkah_mulla', 'الشيخ علي أحمد ملا', 'الحرم المكي', 'makkah_mulla.mp3'),
    AdhanVoice('makkah_mulla_fajr', 'أذان الفجر - الشيخ علي أحمد ملا', 'الحرم المكي', 'makkah_mulla_fajr.mp3', fajr: true),
    AdhanVoice('makkah_hadrawi', 'الشيخ فاروق حضراوي', 'الحرم المكي', 'makkah_hadrawi.mp3'),
    AdhanVoice('alafasy', 'الشيخ مشاري راشد العفاسي', 'الكويت', 'alafasy.mp3'),
    AdhanVoice('alafasy_fajr', 'أذان الفجر - الشيخ مشاري العفاسي', 'الكويت', 'alafasy_fajr.mp3', fajr: true),
  ];

  static const String customId = 'custom';
  static const String customFajrId = 'custom_fajr';

  static String nameOf(String id) {
    if (id == customId || id == customFajrId) return 'ملف من هاتفي';
    for (final v in catalog) {
      if (v.id == id) return v.nameAr;
    }
    return '—';
  }

  static Future<Directory> _dir() async {
    final base = await NativeBridge.filesDir();
    final d = Directory('$base/adhans');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Local path for an adhan id (may not exist yet).
  static Future<String> pathOf(String id) async {
    final d = await _dir();
    if (id == customId) return '${d.path}/custom_adhan';
    if (id == customFajrId) return '${d.path}/custom_fajr_adhan';
    final v = catalog.firstWhere((e) => e.id == id, orElse: () => catalog.first);
    return '${d.path}/${v.file}';
  }

  static Future<bool> isAvailable(String id) async {
    if (id.isEmpty || id == 'none') return false;
    final f = File(await pathOf(id));
    return await f.exists() && await f.length() > 10000;
  }

  /// Downloads a catalog adhan. Returns null on success or an Arabic error.
  static Future<String?> download(String id,
      {void Function(double progress)? onProgress}) async {
    final v = catalog.firstWhere((e) => e.id == id);
    final target = File(await pathOf(id));
    final tmp = File('${target.path}.part');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse('$baseUrl${v.file}'));
      final res = await req.close();
      if (res.statusCode == 404) {
        return 'هذا الأذان لم يُرفع على المستودع بعد';
      }
      if (res.statusCode != 200) return 'تعذّر التحميل (${res.statusCode})';
      final total = res.contentLength;
      var got = 0;
      final sink = tmp.openWrite();
      await for (final chunk in res) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0 && onProgress != null) onProgress(got / total);
      }
      await sink.close();
      if (await tmp.length() < 10000) {
        await tmp.delete();
        return 'الملف غير صالح';
      }
      await tmp.rename(target.path);
      return null;
    } catch (e) {
      debugPrint('adhan download: $e');
      return 'تأكد من اتصالك بالإنترنت';
    } finally {
      client.close(force: true);
    }
  }

  /// Lets the user pick any audio file from the phone. Returns null on success.
  static Future<String?> pickCustom({bool fajr = false}) async {
    try {
      final res = await FilePicker.platform.pickFiles(type: FileType.audio);
      if (res == null || res.files.isEmpty || res.files.first.path == null) {
        return 'لم يتم اختيار ملف';
      }
      final target = await pathOf(fajr ? customFajrId : customId);
      await File(res.files.first.path!).copy(target);
      return null;
    } catch (e) {
      return 'تعذّر نسخ الملف';
    }
  }
}
