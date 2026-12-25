import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/catalog.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../screens/category_screen.dart';
import 'common.dart';
import 'motion.dart';

/// قطع التصميم المعتمد (v3): البنرات التصويرية، المربعات، شريط المزايا، والواجهات.

const _a = 'assets/v3';

void openCategory(BuildContext context, StoreCategory c) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryScreen(category: c)));

/// أقسام فرعية ما هي ضمن القائمة الرئيسية في catalog.dart
const sunscreen = StoreCategory(1525414967, 'واقي شمس', Ph.sealCheck);
const cleansers = StoreCategory(1059175989, 'غسول', Ph.sealCheck);
const moisturizers = StoreCategory(151969078, 'مرطبات', Ph.sealCheck);

StoreCategory _sub(int id, String name) => findCategory(id) ?? StoreCategory(id, name, Ph.tag);

/// بنر تصويري لقسم: الصورة + العنوان.
class StagedBanner extends StatelessWidget {
  final String image;
  final String title;
  final String sub;
  final bool dark; // نص أسود فوق الخلفيات الفاتحة
  final VoidCallback? onTap;
  const StagedBanner({
    super.key,
    required this.image,
    required this.title,
    required this.sub,
    this.dark = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = dark ? BronzColors.ink : Colors.white;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: 1143 / 399,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(BronzRadius.card),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('$_a/$image.jpg', fit: BoxFit.cover, alignment: Alignment.centerLeft),
                PositionedDirectional(
                  start: 18,
                  top: 18,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(color: color, fontSize: 19, fontWeight: FontWeight.w700, height: 1.4)),
                      Text(sub, style: TextStyle(color: color, fontSize: 13.5, height: 1.5)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// البنر المعتمد لكل قسم رئيسي (يُستخدم في الرئيسية والأقسام).
StagedBanner? stagedBannerFor(BuildContext context, int? categoryId) {
  void go(StoreCategory c) => openCategory(context, c);
  return switch (categoryId) {
    2011162313 => StagedBanner(image: 'b_women', title: 'للنساء', sub: 'عطور أصلية', onTap: () => go(womenPerfumes)),
    636667848 => StagedBanner(image: 'b_men', title: 'للرجال', sub: 'عطور أصلية', onTap: () => go(menPerfumes)),
    952945814 => StagedBanner(image: 'b_makeup', title: 'المكياج', sub: 'كل الماركات', onTap: () => go(cosmetics)),
    1860677013 =>
      StagedBanner(image: 'b_care', title: 'العناية بالبشرة', sub: 'روتينك كامل', dark: true, onTap: () => go(care)),
    _ => null,
  };
}

class SquareItem {
  final String image;
  final String label;
  final VoidCallback onTap;
  const SquareItem(this.image, this.label, this.onTap);
}

/// صف مربعات: صورة فوق واسم على شريط أبيض تحتها.
class SquareRow extends StatelessWidget {
  final List<SquareItem> items;
  final double imageHeight;
  final int? selected;
  const SquareRow({super.key, required this.items, this.imageHeight = 98, this.selected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Pressable(
                onTap: items[i].onTap,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.tile)),
                  foregroundDecoration: selected == i
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(BronzRadius.tile),
                          border: Border.all(color: BronzColors.ink, width: 2),
                        )
                      : null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Image.asset('$_a/${items[i].image}.jpg', height: imageHeight, fit: BoxFit.cover),
                      SizedBox(
                        height: 38,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                items[i].label,
                                style: TextStyle(fontSize: items.length > 3 ? 12 : 13.5, fontWeight: FontWeight.w500),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// مربعات الأقسام الفرعية تحت كل بنر.
List<SquareItem> squaresFor(BuildContext context, int categoryId, {bool all = false}) {
  SquareItem it(String img, String label, StoreCategory c) => SquareItem(img, label, () => openCategory(context, c));
  return switch (categoryId) {
    2011162313 => [
        it('s_women', 'نسائية', womenPerfumes),
        it('s_men', 'رجالية', menPerfumes),
        it('s_oud', 'العود والبخور', oud),
      ],
    952945814 => [
        it('s_found', 'كريم أساس', _sub(666982592, 'كريم أساس')),
        it('s_masc', 'ماسكرا', _sub(1723150419, 'الماسكرا')),
        it('s_lip', 'الشفاه', _sub(1935632650, 'أحمر الشفاه')),
        if (all) it('s_nail', 'الأظافر', _sub(971641143, 'طلاء الأظافر')),
      ],
    1860677013 => [
        it('s_serum', 'سيروم', _sub(2020370844, 'السيروم')),
        it('s_sun', 'واقي شمس', sunscreen),
        it('s_wash', 'غسول', cleansers),
        if (all) it('s_moist', 'مرطب', moisturizers),
      ],
    _ => const [],
  };
}

/// شريط المزايا الأسود.
class PerksBar extends StatelessWidget {
  const PerksBar({super.key});

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500);
    return Container(
      height: 42,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: BronzColors.ink, borderRadius: BorderRadius.circular(14)),
      child: const FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          children: [
            Text('أصلي 100%', style: style),
            SizedBox(width: 26),
            Text('شحن مجاني فوق 300', style: style),
            SizedBox(width: 26),
            Text('كاش باك 5%', style: style),
          ],
        ),
      ),
    );
  }
}

/// بنر بوكس العيّنات — المنتجات الخمسة نفسها.
class SamplesBanner extends StatelessWidget {
  const SamplesBanner({super.key});

  static void open(BuildContext context) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ProductListScreen(title: 'العيّنات', loader: (p) => StoreApi.byIds(sampleProductIds, page: p)),
      ));

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Pressable(
        scale: 0.98,
        onTap: () => open(context),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.card)),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('جرّب 5 عطور قبل ما تختار', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          SizedBox(height: 2),
                          Text('بوكس العيّنات، 5 × 5 مل', style: TextStyle(fontSize: 13, color: BronzColors.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(color: BronzColors.ink, borderRadius: BorderRadius.circular(12)),
                      child: const Text('109 ر.س',
                          style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500)),
                    ),
                  ],
                ),
              ),
              Image.asset('$_a/samples.jpg', fit: BoxFit.fitWidth, width: double.infinity),
            ],
          ),
        ),
      ),
    );
  }
}

/// بنر «أرسله كهدية».
class GiftBanner extends StatelessWidget {
  final VoidCallback onTap;
  final String title;
  final String sub;
  final String? button;
  final double height;
  const GiftBanner({
    super.key,
    required this.onTap,
    this.title = 'أرسله كهدية',
    this.sub = 'تغليف فاخر من 70 ر.س',
    this.button,
    this.height = 170,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Pressable(
        scale: 0.98,
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(BronzRadius.card),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('$_a/gift.jpg', fit: BoxFit.cover),
                PositionedDirectional(
                  start: 18,
                  top: 0,
                  bottom: 0,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.4)),
                      const SizedBox(height: 2),
                      Text(sub, style: const TextStyle(fontSize: 13)),
                      if (button != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(color: BronzColors.ink, borderRadius: BorderRadius.circular(12)),
                          child: Text(button!,
                              style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w500)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// كرت أبيض عام.
class WhitePanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  const WhitePanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Widget build(BuildContext context) => Container(
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.card)),
        child: child,
      );
}

/// سطر في قائمة (أيقونة + عنوان + وصف + سهم أو أداة).
class MenuRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? sub;
  final Widget? trailing;
  final Color color;
  final bool last;
  final VoidCallback? onTap;
  const MenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.sub,
    this.trailing,
    this.color = BronzColors.ink,
    this.last = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: sub == null ? 56 : 66),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: BronzColors.line)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: color)),
                  if (sub != null) Text(sub!, style: const TextStyle(fontSize: 12, color: BronzColors.muted, height: 1.5)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ?? const Icon(Ph.caretLeft, size: 18, color: BronzColors.muted),
          ],
        ),
      ),
    );
  }
}

/// صفحة بواجهة تصويرية تحت شريط الحالة: النص أبيض فوق الصورة، وأسود بعد ما يمر المحتوى عليها.
class HeroPage extends StatefulWidget {
  final double heroHeight;
  final Widget child;
  final List<Widget> floating;
  final bool lightHero; // صورة فاتحة: نص الشريط أسود دائمًا
  const HeroPage({
    super.key,
    required this.heroHeight,
    required this.child,
    this.floating = const [],
    this.lightHero = false,
  });

  @override
  State<HeroPage> createState() => _HeroPageState();
}

class _HeroPageState extends State<HeroPage> {
  bool _past = false;

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final past = n.metrics.pixels > widget.heroHeight - 70;
    if (past != _past) setState(() => _past = past);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: _past || widget.lightHero ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: Stack(
          children: [
            Positioned.fill(child: widget.child),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: top,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _past ? 1 : 0,
                  duration: const Duration(milliseconds: 180),
                  child: const ColoredBox(color: BronzColors.bg),
                ),
              ),
            ),
            ...widget.floating,
          ],
        ),
      ),
    );
  }
}

/// زر دائري أبيض عائم فوق الواجهات.
class FloatCircle extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const FloatCircle({super.key, required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, 2))],
        ),
        child: RoundIcon(icon: icon, onTap: onTap),
      );
}

/// العناوين اللي تجي من اللوحة فيها إيموجي — التطبيق يعرضها بدونه.
String cleanTitle(String s) =>
    s.replaceAll(RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B50}\u{FE0F}]', unicode: true), '').trim();
