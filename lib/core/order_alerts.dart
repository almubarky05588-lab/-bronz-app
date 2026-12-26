import 'dart:convert';
import 'dart:io';

import 'package:onesignal_flutter/onesignal_flutter.dart';

import 'notify_prefs.dart';
import 'store_bridge.dart';

/// إشعار تغيّر حالة الطلب على الجوال (حتى والتطبيق مقفل):
/// نسجّل العميل عند «لوحة برونز» وهي تفحص طلباته كل 5 دقائق وترسل له كل تغيير.
/// التسجيل ينلغي عند تسجيل الخروج أو قفل «حالة الطلب» من الإعدادات.
class OrderAlerts {
  OrderAlerts._();
  static const _base = 'https://bronz-push.almubarky05588.workers.dev/orders';

  static Future<void> register() async {
    if (!NotifyPrefs.orders.value) return;
    await _send('watch');
  }

  static Future<void> unregister() => _send('unwatch');

  static Future<void> _send(String action) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final sub = OneSignal.User.pushSubscription.id ?? '';
      if (sub.isEmpty || (action == 'watch' && !OneSignal.Notifications.permission)) return;
      final token = '${await StoreBridge.instance.call('token', const {}, 6) ?? ''}';
      if (token.isEmpty || token == 'null') return;
      final req = await client.postUrl(Uri.parse('$_base/$action'));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonEncode({'token': token, 'sub': sub})));
      final res = await req.close().timeout(const Duration(seconds: 12));
      await res.drain<void>();
    } catch (_) {
      // إضافة فقط — أي خطأ ما يأثر على التطبيق
    } finally {
      client.close();
    }
  }
}
