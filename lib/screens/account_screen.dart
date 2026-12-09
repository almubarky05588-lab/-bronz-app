import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
import '../core/favorites.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../core/notify_tone.dart';
import '../core/order_watch.dart';
import '../widgets/common.dart';
import 'wallet_screen.dart';
import '../widgets/motion.dart';
import '../widgets/product_card.dart';
import 'login_screen.dart';
import 'orders_screen.dart';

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

  Future<void> _logout() async {
    // الواجهة تتحوّل لزائر فورًا، ومسح الجلسة يكمل في الخلفية (ما ينتظر المتجر)
    setState(() => _who = Future.value(null));
    showBronzToast(context, 'تم تسجيل الخروج', icon: PhosphorIcons.signOut());
    try {
      await StoreApi.logout();
    } catch (_) {}
  }

  /// حذف الحساب: تأكيد ← طلب حذف رسمي لخدمة العملاء ← تسجيل خروج من الجهاز.
  Future<void> _deleteAccount() async {
    if (!await StoreApi.isLoggedIn()) {
      if (mounted) showBronzToast(context, 'سجّل دخولك أول عشان تحذف حسابك', icon: Icons.info_outline_rounded);
      return;
    }
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الحساب'),
        content: const Text(
          'بيتم حذف حسابك وبياناتك (الاسم، رقم الجوال، العناوين) من متجر برونز نهائيًا خلال 48 ساعة، '
          'وبيتم تسجيل خروجك من التطبيق الحين. الطلبات السابقة تبقى محفوظة نظاميًا للفواتير فقط.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف حسابي', style: TextStyle(color: Color(0xFFB3261E), fontWeight: FontWeight.w800)),
          ),
        ],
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
    showBronzToast(context, 'وصلنا طلب حذف حسابك', icon: PhosphorIcons.checkCircle());
    _refresh();
  }

  Future<void> _open(String url) async {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok && mounted) showBronzToast(context, 'تعذّر فتح الرابط', icon: Icons.info_outline_rounded);
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
      );

  BoxDecoration get _card => BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BronzColors.line),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حسابي')),
      body: ListView(
        // المحتوى يمرّ تحت الشريط العائم بدون قصّ — والمسافة السفلية تخلّي آخره فوق الشريط
        padding: EdgeInsets.fromLTRB(16, 8, 16, 110 + MediaQuery.paddingOf(context).bottom),
        children: [
          FadeSlideIn(
            child: FutureBuilder<String?>(
              future: _who,
              builder: (context, s) {
                final loading = s.connectionState != ConnectionState.done;
                final String? name = s.data;
                final logged = !loading && name != null;
                final first = name ?? '';
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF111111), Color(0xFF3A2E22)],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(color: Color(0x22FFFFFF), shape: BoxShape.circle),
                        child: Icon(PhosphorIcons.user(), color: Colors.white, size: 26),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              logged
                                  ? (first.isEmpty ? 'أهلًا بك' : 'أهلًا $first')
                                  : 'أهلًا بك في برونز',
                              style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              logged ? 'حسابك مسجّل — طلباتك صارت أسرع' : 'سجّل دخولك برقم جوالك',
                              style: const TextStyle(color: BronzColors.goldSoft, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                      if (!loading)
                        Pressable(
                          onTap: logged ? _logout : _login,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                            decoration: BoxDecoration(
                              color: logged ? const Color(0x22FFFFFF) : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              logged ? 'خروج' : 'دخول',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: logged ? Colors.white : BronzColors.ink,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // ─── طلباتي ───
          FadeSlideIn(
            order: 1,
            child: _MenuCard(
              icon: Icons.receipt_long_outlined,
              title: 'طلباتي',
              subtitle: 'حالة طلباتك والفواتير وتتبّع الشحن',
              dot: OrderWatch.unseen,
              onTap: () {
                OrderWatch.unseen.value = false;
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
              },
            ),
          ),
          const SizedBox(height: 10),

          // ─── محفظتي ───
          FadeSlideIn(
            order: 1,
            child: _MenuCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'محفظتي',
              subtitle: 'رصيدك في برونز وحركاته',
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen())),
            ),
          ),
          const SizedBox(height: 10),

          // ─── نغمة الإشعارات ───
          FadeSlideIn(
            order: 1,
            child: StatefulBuilder(
              builder: (context, refresh) => _MenuCard(
                icon: Icons.notifications_active_outlined,
                title: 'نغمة الإشعارات',
                subtitle: NotifyTone.current == NotifyTone.bronz ? 'نغمة برونز' : 'النغمة الافتراضية للجوال',
                onTap: () async {
                  await _pickTone(context);
                  refresh(() {});
                },
              ),
            ),
          ),
          const SizedBox(height: 26),

          // ─── المفضلة ───
          FadeSlideIn(
            order: 2,
            child: ListenableBuilder(
              listenable: Favorites.instance,
              builder: (context, _) {
                final favs = Favorites.instance.items;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Text('المفضلة', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                        const SizedBox(width: 8),
                        if (favs.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: BronzColors.soft, borderRadius: BorderRadius.circular(10)),
                            child: Text('${favs.length}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (favs.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                        decoration: _card,
                        child: Column(
                          children: [
                            Icon(PhosphorIcons.heart(), size: 34, color: BronzColors.gold),
                            const SizedBox(height: 10),
                            const Text('ما أضفت شي للمفضلة بعد', style: TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            const Text('اضغط القلب على أي منتج يعجبك ويظهر هنا',
                                style: TextStyle(color: BronzColors.muted, fontSize: 13)),
                          ],
                        ),
                      )
                    else
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: favs.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.58,
                        ),
                        itemBuilder: (_, i) => ProductCard(product: favs[i]),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 26),

          // ─── تواصل معنا (واتساب فقط) ───
          FadeSlideIn(
            order: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _section('تواصل معنا'),
                Container(
                  decoration: _card,
                  child: _ContactRow(
                    icon: Icons.chat_rounded,
                    tint: const Color(0xFF25D366),
                    title: 'واتساب',
                    sub: StoreConfig.phoneDisplay,
                    onTap: () => _open('https://wa.me/${StoreConfig.whatsapp}'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          // ─── ليش برونز ───
          FadeSlideIn(
            order: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _section('ليش برونز؟'),
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: _card,
                  child: Column(
                    children: [
                      _Perk(PhosphorIcons.sealCheck(), 'أصلي 100%', 'كل منتجاتنا أصلية بضمان متجر برونز'),
                      const Divider(height: 1, indent: 60, color: BronzColors.line),
                      _Perk(PhosphorIcons.truck(), 'شحن سريع', 'نوصّل لجميع مدن المملكة'),
                      const Divider(height: 1, indent: 60, color: BronzColors.line),
                      _Perk(PhosphorIcons.lock(), 'دفع آمن', 'مدى، فيزا، ماستركارد وغيرها'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),

          // ─── الخصوصية والحساب (مطلوب من آبل) ───
          FadeSlideIn(
            order: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _section('الخصوصية والحساب'),
                Container(
                  decoration: _card,
                  child: Column(
                    children: [
                      _ContactRow(
                        icon: Icons.privacy_tip_outlined,
                        tint: BronzColors.ink,
                        title: 'سياسة الخصوصية',
                        sub: 'كيف نتعامل مع بياناتك',
                        onTap: () => _open(StoreConfig.privacyUrl),
                      ),
                      const Divider(height: 1, indent: 60, color: BronzColors.line),
                      _ContactRow(
                        icon: Icons.person_remove_outlined,
                        tint: const Color(0xFFB3261E),
                        title: 'حذف الحساب',
                        sub: 'حذف حسابك وبياناتك نهائيًا',
                        onTap: _deleteAccount,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Center(child: BronzLogo(width: 90)),
          const SizedBox(height: 4),
          const Center(
            child: Text('خيارك الأفضل للعطور ومستحضرات التجميل', style: TextStyle(color: BronzColors.muted, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final String title;
  final String sub;
  final VoidCallback onTap;
  const _ContactRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(sub,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: BronzColors.muted, fontSize: 12.5)),
                ],
              ),
            ),
            Icon(PhosphorIcons.caretLeft(), size: 15, color: BronzColors.muted),
          ],
        ),
      ),
    );
  }
}

class _Perk extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  const _Perk(this.icon, this.title, this.sub);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: BronzColors.soft, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: BronzColors.ink),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(sub, style: const TextStyle(color: BronzColors.muted, fontSize: 12.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


/// بطاقة من قائمة «حسابي».
class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final ValueListenable<bool>? dot;
  const _MenuCard({required this.icon, required this.title, required this.subtitle, required this.onTap, this.dot});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: BronzColors.line),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 21,
              backgroundColor: BronzColors.ink,
              child: Icon(icon, color: BronzColors.gold, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: const TextStyle(color: BronzColors.muted, fontSize: 12.5)),
                ],
              ),
            ),
            if (dot != null)
              ValueListenableBuilder<bool>(
                valueListenable: dot!,
                builder: (_, on, __) => on
                    ? Container(
                        width: 10,
                        height: 10,
                        margin: const EdgeInsetsDirectional.only(end: 10),
                        decoration: const BoxDecoration(color: Color(0xFFE5484D), shape: BoxShape.circle),
                      )
                    : const SizedBox.shrink(),
              ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: BronzColors.muted),
          ],
        ),
      ),
    );
  }
}

/// اختيار نغمة الإشعارات (مع تجربة الصوت).
Future<void> _pickTone(BuildContext context) async {
  final player = AudioPlayer();
  try {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          Widget option(String tone, String title, String sub) {
            final on = NotifyTone.current == tone;
            return Pressable(
              scale: 0.98,
              onTap: () async {
                await NotifyTone.set(tone);
                set(() {});
                if (tone == NotifyTone.bronz) {
                  try {
                    await player.stop();
                    await player.play(AssetSource('sounds/${NotifyTone.fileName}'));
                  } catch (_) {}
                }
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: on ? const Color(0xFFFBF4E6) : const Color(0xFFF7F5F0),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: on ? BronzColors.gold : Colors.transparent, width: 1.6),
                ),
                child: Row(
                  children: [
                    Icon(on ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                        color: on ? BronzColors.gold : BronzColors.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text(sub, style: const TextStyle(color: BronzColors.muted, fontSize: 12.5)),
                        ],
                      ),
                    ),
                    if (tone == NotifyTone.bronz) const Icon(Icons.play_circle_outline_rounded, color: BronzColors.ink),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('نغمة الإشعارات',
                      textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  option(NotifyTone.bronz, 'نغمة برونز', 'نغمة خاصة لإشعارات برونز — اضغط لتجربتها'),
                  option(NotifyTone.def, 'النغمة الافتراضية', 'نفس نغمة إشعارات جوالك'),
                ],
              ),
            ),
          );
        },
      ),
    );
  } finally {
    player.dispose();
  }
}
