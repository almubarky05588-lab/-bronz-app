import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../widgets/v3.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/cart.dart';
import '../core/catalog.dart';
import '../core/demo.dart';
import '../core/push.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import 'account_screen.dart';
import 'cart_screen.dart';
import 'categories_screen.dart';
import 'category_screen.dart';
import 'gift_sheet.dart';
import 'home_screen.dart';
import 'login_screen.dart';
import 'offers_screen.dart';
import 'product_screen.dart';
import 'scent_finder_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    if (kScreenshots) {
      _tour();
    }
  }

  /// جولة تصوير المتجر — يقودها سكربت التصوير (ci/screenshots.sh) بملف خطوة
  /// داخل مجلد tmp للتطبيق: 1 الأقسام · 2 صفحة قسم · 3 صفحة منتج · 4 حسابي.
  /// كذا كل لقطة تنأخذ بعد ما تجهز شاشتها، مهما تأخر المحاكي.
  Future<void> _tour() async {
    final file = File('${Directory.systemTemp.path}/bronz_step');
    var done = 0;
    while (mounted && done < 14) {
      await Future.delayed(const Duration(seconds: 1));
      int step;
      try {
        step = int.tryParse((await file.readAsString()).trim()) ?? 0;
      } catch (_) {
        continue;
      }
      while (done < step && mounted) {
        done++;
        await _tourStep(done);
      }
    }
  }

  Future<void> _tourStep(int step) async {
    final nav = navigatorKey.currentState;
    if (nav == null || allCategories.isEmpty) return;
    final c = allCategories.first;
    T? find<T extends Widget>(bool Function(T) ok) {
      T? r;
      void v(Element e) {
        final w = e.widget;
        if (w is T && ok(w)) r = w;
        e.visitChildren(v);
      }
      WidgetsBinding.instance.rootElement!.visitChildren(v);
      return r;
    }
    switch (step) {
      case 1:
        final l = (await StoreApi.byCategory(womenPerfumes.id)).where((x) => x.available).take(1);
        for (final p in l) {
          Cart.instance.add(p);
        }
        setState(() => _index = 3);
      case 2:
      case 4:
        if (mounted) GiftSheet.show(context);
      case 3:
        find<FloatCircle>((w) => w.icon == Ph.x)!.onTap(); // زر الإغلاق
      case 5: // سحب من المقبض للأسفل
        final g = GestureBinding.instance;
        final x = MediaQuery.sizeOf(context).width / 2;
        final y = MediaQuery.sizeOf(context).height * .1 + 24;
        g.handlePointerEvent(PointerDownEvent(pointer: 9, position: Offset(x, y)));
        for (var i = 1; i <= 20; i++) {
          await Future.delayed(const Duration(milliseconds: 16));
          g.handlePointerEvent(PointerMoveEvent(pointer: 9, position: Offset(x, y + i * 25), delta: const Offset(0, 25)));
        }
        g.handlePointerEvent(PointerUpEvent(pointer: 9, position: Offset(x, y + 500)));
    }
  }

  void _go(int i) {
    if (i == _index) {
      if (i == 0 && homeScroll.hasClients) {
        homeScroll.animateTo(0, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
      }
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      extendBody: true, // المحتوى يمرّ تحت الشريط العائم
      body: Builder(builder: (context) {
        // ارتفاع الشريط يوصل للشاشات كمسافة سفلية (extendBody) — السلة وحدها تنتهي فوقه لأن لها شريط دفع
        final barHeight = MediaQuery.paddingOf(context).bottom;
        return IndexedStack(
          index: _index,
          children: [
            const HomeScreen(),
            const CategoriesScreen(), // تمر تحت الشريط وتضيف مسافتها بنفسها
            const OffersScreen(),
            Padding(
              padding: EdgeInsets.only(bottom: barHeight - 18),
              child: MediaQuery.removePadding(context: context, removeBottom: true, child: const CartScreen()),
            ),
            const AccountScreen(), // تمر تحت الشريط وتضيف مسافتها بنفسها
          ],
        );
      }),
      bottomNavigationBar: ListenableBuilder(
        listenable: Cart.instance,
        builder: (context, _) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, -4))],
          ),
          padding: EdgeInsets.fromLTRB(12, 9, 12, bottomInset > 0 ? bottomInset - 6 : 8),
          child: Row(
            children: [
              _NavItem(label: 'الرئيسية', icon: Ph.house, activeIcon: Ph.houseFill, selected: _index == 0, onTap: () => _go(0)),
              _NavItem(label: 'الأقسام', icon: Ph.squaresFour, activeIcon: Ph.squaresFourFill, selected: _index == 1, onTap: () => _go(1)),
              _NavItem(label: 'العروض', icon: Ph.sealPercentFill, activeIcon: Ph.sealPercentFill, pill: true, selected: _index == 2, onTap: () => _go(2)),
              _NavItem(label: 'السلة', icon: Ph.handbag, activeIcon: Ph.handbagFill, badge: Cart.instance.count, selected: _index == 3, onTap: () => _go(3)),
              _NavItem(label: 'حسابي', icon: Ph.user, activeIcon: Ph.userFill, selected: _index == 4, onTap: () => _go(4)),
            ],
          ),
        ),
      ),
    );
  }
}

/// عنصر في الشريط السفلي: أيقونة وتحتها الاسم — «العروض» داخل حبّة سوداء.
class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final bool pill;
  final int badge;
  final VoidCallback onTap;
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
    this.pill = false,
    this.badge = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 48,
                    height: 32,
                    decoration: pill
                        ? BoxDecoration(color: BronzColors.ink, borderRadius: BorderRadius.circular(16))
                        : null,
                    alignment: Alignment.center,
                    child: Icon(
                      selected ? activeIcon : icon,
                      size: pill ? 22 : 26,
                      color: pill ? Colors.white : (selected ? BronzColors.ink : BronzColors.muted),
                    ),
                  ),
                  if (badge > 0)
                    PositionedDirectional(
                      top: -3,
                      start: 3,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 18),
                        height: 18,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: BronzColors.sale,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Text('$badge',
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700, height: 1)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: selected ? BronzColors.ink : BronzColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
