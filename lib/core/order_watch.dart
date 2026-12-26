import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../screens/orders_screen.dart';
import '../widgets/common.dart';
import 'notify_prefs.dart';
import 'order.dart';
import 'order_alerts.dart';
import 'push.dart';
import 'store_api.dart';

/// متابعة حالة الطلبات داخل التطبيق:
/// كل ما يفتح العميل التطبيق (أو يرجع له) نقارن حالات طلباته بآخر مرة،
/// ولو تغيّرت حالة طلب يطلع له تنبيه، وتظهر نقطة على «طلباتي» لين يفتحها.
class OrderWatch {
  OrderWatch._();
  static const _key = 'order_status_seen_v1';
  static final unseen = ValueNotifier<bool>(false);
  static bool _busy = false;

  static Future<void> check() async {
    if (_busy) return;
    _busy = true;
    try {
      if (!await StoreApi.isLoggedIn()) return;
      final orders = await OrdersApi.list();
      if (orders.isEmpty) return;
      OrderAlerts.register(); // إشعارات الحالة والتطبيق مقفل
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_key);
      final first = raw == null; // أول مرة: نحفظ بدون تنبيه
      final seen = <String, String>{};
      try {
        if (raw != null) seen.addAll(Map<String, String>.from(jsonDecode(raw) as Map));
      } catch (_) {}

      StoreOrder? changed;
      var count = 0;
      for (final o in orders.take(15)) {
        final id = '${o.id}';
        final st = o.statusSlug.isNotEmpty ? '${o.statusSlug}|${o.statusName}' : o.statusName;
        if (!first && seen.containsKey(id) && seen[id] != st && o.statusName.isNotEmpty) {
          changed ??= o;
          count++;
        }
        seen[id] = st;
      }
      await p.setString(_key, jsonEncode(seen));

      if (changed != null) {
        unseen.value = true;
        if (!NotifyPrefs.orders.value) return; // العميل قفل تنبيه حالة الطلب
        final ctx = navigatorKey.currentContext;
        if (ctx != null && ctx.mounted) {
          final msg = count > 1
              ? 'تحدّثت حالة $count من طلباتك'
              : 'طلبك #${changed.number} صار: ${changed.statusName}';
          showBronzToast(
            ctx,
            msg,
            icon: Ph.truck,
            actionLabel: 'عرض',
            onAction: () => navigatorKey.currentState?.push(
              MaterialPageRoute(builder: (_) => const OrdersScreen()),
            ),
          );
        }
      }
    } catch (_) {
      // التنبيه إضافة — أي خطأ ما يأثر على التطبيق
    } finally {
      _busy = false;
    }
  }
}
