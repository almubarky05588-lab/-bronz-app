import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// نغمة برونز لكل الإشعارات.
///
/// iOS يشغّل نغمة الإشعار من ملف داخل Library/Sounds في التطبيق،
/// فننسخ الملف هناك عند التشغيل، واللوحة ترسل كل الإشعارات بهذي النغمة.
class NotifyTone {
  NotifyTone._();
  static const fileName = 'bronz_tone.wav';
  static const _asset = 'assets/sounds/$fileName';

  static Future<void> init() async {
    if (!Platform.isIOS) return;
    try {
      final lib = await getLibraryDirectory();
      final dir = Directory('${lib.path}/Sounds');
      final f = File('${dir.path}/$fileName');
      final data = await rootBundle.load(_asset);
      if (await f.exists() && await f.length() == data.lengthInBytes) return;
      await dir.create(recursive: true);
      await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
    } catch (_) {}
  }
}
