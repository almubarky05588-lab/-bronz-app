import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_version.dart';
import '../core/config.dart';
import '../core/notify_prefs.dart';
import '../core/order_alerts.dart';
import '../core/push.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'category_screen.dart';
import 'login_screen.dart';

/// الإعدادات: البيانات · الإشعارات · عن التطبيق · الخروج وحذف الحساب.
/// ترجع true لو تغيّرت حالة الدخول.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _logged;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final v = await StoreApi.isLoggedIn();
    if (mounted) setState(() => _logged = v);
  }

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) showBronzToast(context, 'تعذّر فتح الرابط', icon: Ph.info);
  }

  Future<void> _login() async {
    if (await LoginScreen.open(context)) {
      _changed = true;
      _check();
    }
  }

  Future<void> _profile() async {
    if (_logged != true) return _login();
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen()));
  }

  Future<void> _logout() async {
    setState(() {
      _logged = false;
      _changed = true;
    });
    showBronzToast(context, 'تم تسجيل الخروج', icon: Ph.signOut);
    try {
      await StoreApi.logout();
    } catch (_) {}
  }

  /// حذف الحساب: تأكيد ← طلب حذف رسمي لخدمة العملاء ← تسجيل خروج من الجهاز.
  Future<void> _delete() async {
    if (_logged != true) {
      showBronzToast(context, 'سجّل دخولك أول عشان تحذف حسابك', icon: Ph.info);
      return;
    }
    final ok = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('تحذف حسابك؟', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'بنحذف اسمك ورقم جوالك وعناوينك نهائيًا خلال 48 ساعة، ويتسجل خروجك من التطبيق الحين. '
                  'الطلبات السابقة تبقى محفوظة نظاميًا للفواتير فقط.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, height: 1.8, color: BronzColors.muted),
                ),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: BronzColors.sale),
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حذف حسابي'),
              ),
              const SizedBox(height: 10),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: BronzColors.soft, foregroundColor: BronzColors.ink),
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final name = (await StoreApi.customerName()) ?? '';
    final msg = Uri.encodeComponent('طلب حذف حساب من تطبيق برونز\nالاسم: $name\nأرجو حذف حسابي وبياناتي نهائيًا.');
    await launchUrl(Uri.parse('https://wa.me/${StoreConfig.whatsapp}?text=$msg'), mode: LaunchMode.externalApplication);
    try {
      await StoreApi.logout();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _logged = false;
      _changed = true;
    });
    showBronzToast(context, 'وصلنا طلب حذف حسابك', icon: Ph.checkCircle);
  }

  Widget _toggle(ValueNotifier<bool> pref) => ValueListenableBuilder<bool>(
        valueListenable: pref,
        builder: (_, on, __) => Switch.adaptive(
          value: on,
          activeTrackColor: BronzColors.ink,
          activeColor: Colors.white,
          onChanged: (v) async {
            await NotifyPrefs.set(pref, v);
            if (identical(pref, NotifyPrefs.orders)) v ? OrderAlerts.register() : OrderAlerts.unregister();
            if (v) await Push.askPermission();
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    const pad = EdgeInsets.symmetric(horizontal: 16, vertical: 4);
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const BronzHeader(title: 'الإعدادات', search: false),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
                  children: [
                    const SectionHeader(title: 'الحساب'),
                    WhitePanel(
                      padding: pad,
                      child: MenuRow(
                        icon: Ph.identificationCard,
                        title: _logged == false ? 'تسجيل الدخول' : 'بياناتي',
                        sub: _logged == false ? 'برقم جوالك' : 'الاسم ورقم الجوال',
                        last: true,
                        onTap: _profile,
                      ),
                    ),
                    const SizedBox(height: 14),
                    const SectionHeader(title: 'الإشعارات'),
                    WhitePanel(
                      padding: pad,
                      child: Column(
                        children: [
                          MenuRow(
                            icon: Ph.truck,
                            title: 'حالة الطلب',
                            sub: 'من التجهيز إلى التوصيل',
                            trailing: _toggle(NotifyPrefs.orders),
                          ),
                          MenuRow(
                            icon: Ph.tag,
                            title: 'العروض والخصومات',
                            sub: 'أول ما ينزل عرض جديد',
                            trailing: _toggle(NotifyPrefs.offers),
                          ),
                          MenuRow(
                            icon: Ph.bellRinging,
                            title: 'رجوع المنتج للمخزون',
                            sub: 'للمنتجات اللي طلبت تنبيهها',
                            trailing: _toggle(NotifyPrefs.stock),
                            last: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    const SectionHeader(title: 'عن التطبيق'),
                    WhitePanel(
                      padding: pad,
                      child: Column(
                        children: [
                          MenuRow(
                            icon: Ph.shieldCheck,
                            title: 'سياسة الخصوصية',
                            onTap: () => _open(StoreConfig.privacyUrl),
                          ),
                          MenuRow(
                            icon: Ph.star,
                            title: 'قيّم التطبيق',
                            onTap: () => _open(StoreConfig.reviewUrl),
                          ),
                          const MenuRow(
                            icon: Ph.info,
                            title: 'الإصدار',
                            trailing: Text(appVersion, style: TextStyle(fontSize: 13.5, color: BronzColors.muted)),
                            last: true,
                          ),
                        ],
                      ),
                    ),
                    if (_logged == true) ...[
                      const SizedBox(height: 14),
                      WhitePanel(
                        padding: pad,
                        child: Column(
                          children: [
                            MenuRow(icon: Ph.signOut, title: 'تسجيل الخروج', onTap: _logout),
                            MenuRow(
                              icon: Ph.trash,
                              title: 'حذف الحساب',
                              color: BronzColors.sale,
                              last: true,
                              onTap: _delete,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// بياناتي: الاسم ورقم الجوال كما هي مسجّلة في المتجر.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, {bool last = false}) => Container(
          constraints: const BoxConstraints(minHeight: 54),
          decoration: BoxDecoration(border: last ? null : const Border(bottom: BorderSide(color: BronzColors.line))),
          child: Row(
            children: [
              Text(label, style: const TextStyle(fontSize: 13.5, color: BronzColors.muted)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  value.isEmpty ? 'غير مسجّل' : value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const BronzHeader(title: 'بياناتي', search: false),
            Expanded(
              child: FutureBuilder<Map<String, String>>(
                future: StoreApi.customerInfo(),
                builder: (context, s) {
                  if (s.connectionState != ConnectionState.done) {
                    return const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(strokeWidth: 2.4, color: BronzColors.ink),
                      ),
                    );
                  }
                  final u = s.data ?? const <String, String>{};
                  return ListView(
                    padding: const EdgeInsets.only(top: 6),
                    children: [
                      WhitePanel(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: Column(
                          children: [
                            row('الاسم', u['name'] ?? ''),
                            row('رقم الجوال', u['phone'] ?? '', last: (u['email'] ?? '').isEmpty),
                            if ((u['email'] ?? '').isNotEmpty) row('البريد', u['email']!, last: true),
                          ],
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(24, 14, 24, 0),
                        child: Text(
                          'لتعديل بياناتك كلّمنا واتساب من صفحة حسابي.',
                          style: TextStyle(fontSize: 12.5, color: BronzColors.muted),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
