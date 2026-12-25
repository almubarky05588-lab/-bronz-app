import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// اختيارات العميل للإشعارات (من شاشة الإعدادات).
/// تُحفظ على الجهاز وتُرسل كوسوم في OneSignal: n_orders · n_offers · n_stock (1 مفعّل · 0 مقفل).
class NotifyPrefs {
  NotifyPrefs._();

  static final orders = ValueNotifier<bool>(true);
  static final offers = ValueNotifier<bool>(true);
  static final stock = ValueNotifier<bool>(true);

  static final _all = {'n_orders': orders, 'n_offers': offers, 'n_stock': stock};

  static Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _all.forEach((k, v) => v.value = p.getBool(k) ?? true);
    } catch (_) {}
  }

  static Future<void> set(ValueNotifier<bool> pref, bool on) async {
    pref.value = on;
    final key = _all.entries.firstWhere((e) => identical(e.value, pref)).key;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(key, on);
    } catch (_) {}
    try {
      OneSignal.User.addTags({key: on ? '1' : '0'});
    } catch (_) {}
  }
}
