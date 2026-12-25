import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/order_watch.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'affiliate_screen.dart';
import 'favorites_screen.dart';
import 'login_screen.dart';
import 'orders_screen.dart';
import 'settings_screen.dart';
import 'wallet_screen.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  late Future<String?> _who = _load();

  /// null = زائر، نص = اسم العميل المسجّل
  Future<String?> _load() async {
    if (!await StoreApi.isLoggedIn()) return null;
    return (await StoreApi.customerName()) ?? '';
  }

  void _refresh() => setState(() => _who = _load());

  Future<void> _login() async {
    final ok = await LoginScreen.open(context);
    if (ok && mounted) {
      showBronzToast(context, 'تم تسجيل الدخول');
      _refresh();
    }
  }

  void _push(Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  Future<void> _settings() async {
    final changed =
        await Navigator.of(context).push<Object?>(MaterialPageRoute(builder: (_) => const SettingsScreen()));
    if (changed == true && mounted) _refresh();
  }

  void _orders([int? stage]) {
    OrderWatch.unseen.value = false;
    _push(OrdersScreen(stage: stage));
  }

  Future<void> _whatsapp() async {
    final ok = await launchUrl(Uri.parse('https://wa.me/${StoreConfig.whatsapp}'), mode: LaunchMode.externalApplication);
    if (!ok && mounted) showBronzToast(context, 'تعذّر فتح الرابط', icon: Ph.info);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(0, 8, 0, 20 + MediaQuery.paddingOf(context).bottom),
          children: [
            // ─── الترحيب
            FutureBuilder<String?>(
              future: _who,
              builder: (context, s) {
                final loading = s.connectionState != ConnectionState.done;
                final name = s.data;
                final logged = !loading && name != null;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(color: BronzColors.ink, shape: BoxShape.circle),
                        child: const Icon(Ph.user, color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              logged ? (name.isEmpty ? 'أهلًا بك' : 'أهلًا $name') : 'أهلًا بك في برونز',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              logged ? 'طلباتك صارت أسرع' : 'سجّل دخولك برقم جوالك',
                              style: const TextStyle(color: BronzColors.muted, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      if (!loading && !logged)
                        Pressable(
                          onTap: _login,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(color: BronzColors.ink, borderRadius: BorderRadius.circular(14)),
                            child: const Text('دخول',
                                style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w600)),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            // ─── المحفظة
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Pressable(
                scale: 0.98,
                onTap: () => _push(const WalletScreen()),
                child: Container(
                  height: 150,
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  decoration: BoxDecoration(
                    color: BronzColors.ink,
                    borderRadius: BorderRadius.circular(BronzRadius.card),
                    image: const DecorationImage(image: AssetImage('assets/v3/satin.jpg'), fit: BoxFit.cover),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('محفظتي',
                                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w700)),
                            SizedBox(height: 4),
                            Text('يرجع لك 5% من كل طلب', style: TextStyle(color: BronzColors.goldSoft, fontSize: 12.5)),
                            SizedBox(height: 10),
                            Row(
                              children: [
                                Text('شوف رصيدك وحركاته',
                                    style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                                SizedBox(width: 6),
                                Icon(Ph.arrowLeft, size: 15, color: Colors.white),
                              ],
                            ),
                          ],
                        ),
                      ),
                      BronzLogo(width: 100, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // ─── طلباتي
            SectionHeader(title: 'طلباتي', onMore: _orders),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(child: _OrderTile(icon: Ph.package, label: 'قيد التجهيز', onTap: () => _orders(1))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ValueListenableBuilder<bool>(
                      valueListenable: OrderWatch.unseen,
                      builder: (_, on, __) => _OrderTile(
                          icon: Ph.truck, label: 'جاري التوصيل', dark: true, dot: on, onTap: () => _orders(2)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: _OrderTile(icon: Ph.checkCircleFill, label: 'تم التوصيل', onTap: () => _orders(3))),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // ─── القائمة
            WhitePanel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Column(
                children: [
                  MenuRow(
                    icon: Ph.heart,
                    title: 'المفضلة',
                    sub: 'كل اللي عجبك في مكان واحد',
                    onTap: () => _push(const FavoritesScreen()),
                  ),
                  MenuRow(
                    icon: Ph.percent,
                    title: 'التسويق بالعمولة',
                    sub: 'كوبون باسمك وعمولة على كل طلب',
                    onTap: () => _push(const AffiliateScreen()),
                  ),
                  MenuRow(icon: Ph.whatsappLogo, title: 'تواصل معنا', sub: 'واتساب خدمة العملاء', onTap: _whatsapp),
                  MenuRow(
                    icon: Ph.gearSix,
                    title: 'الإعدادات',
                    sub: 'الإشعارات والخصوصية والحساب',
                    last: true,
                    onTap: _settings,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool dark;
  final bool dot;
  final VoidCallback onTap;
  const _OrderTile({required this.icon, required this.label, required this.onTap, this.dark = false, this.dot = false});

  @override
  Widget build(BuildContext context) {
    final color = dark ? Colors.white : BronzColors.ink;
    return Pressable(
        onTap: onTap,
        child: Container(
          height: 88,
          decoration: BoxDecoration(
            color: dark ? BronzColors.ink : Colors.white,
            borderRadius: BorderRadius.circular(BronzRadius.tile),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Badge(isLabelVisible: dot, backgroundColor: BronzColors.sale, child: Icon(icon, size: 27, color: color)),
              const SizedBox(height: 6),
              Text(label, style: TextStyle(color: color, fontSize: 12.5)),
            ],
          ),
        ),
    );
  }
}
