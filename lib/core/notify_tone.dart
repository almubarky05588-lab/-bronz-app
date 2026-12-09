import 'dart:io';

import 'package:flutter/services.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// نغمة الإشعارات: الافتراضية أو «نغمة برونز».
///
/// iOS يشغّل نغمة الإشعار من ملف داخل Library/Sounds في التطبيق،
/// فننسخ الملف هناك، ونحفظ اختيار العميل كوسم في OneSignal (tone)
/// عشان اللوحة ترسل لكل عميل بالنغمة اللي اختارها.
class NotifyTone {
  NotifyTone._();
  static const fileName = 'bronz_tone.wav';
  static const _asset = 'assets/sounds/$fileName';
  static const _key = 'notify_tone';

  static const def = 'default';
  static const bronz = 'bronz';

  static String _current = bronz; // نغمة برونز هي الافتراضية للتطبيق
  static String get current => _current;

  static Future<void> init() async {
    try {
      final p = await SharedPreferences.getInstance();
      _current = p.getString(_key) ?? bronz;
    } catch (_) {}
    await _installSound();
    _syncTag();
  }

  static Future<void> set(String tone) async {
    _current = tone == def ? def : bronz;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, _current);
    } catch (_) {}
    _syncTag();
  }

  static void _syncTag() {
    try {
      OneSignal.User.addTags({'tone': _current});
    } catch (_) {}
  }

  static Future<void> _installSound() async {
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
