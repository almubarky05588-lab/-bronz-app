import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/catalog.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/product_grid.dart';
import '../widgets/v3.dart';
import 'search_screen.dart';

/// رأس الصفحات الداخلية (تصميم v2): رجوع · العنوان · بحث.
class BronzHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool search;
  const BronzHeader({super.key, required this.title, this.subtitle, this.search = true});

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          if (canPop)
            RoundIcon(icon: PhosphorIcons.caretRight(), onTap: () => Navigator.of(context).maybePop())
          else
            const SizedBox(width: 44),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
                if (subtitle != null)
                  Text(subtitle!, style: const TextStyle(fontSize: 12, color: BronzColors.muted)),
              ],
            ),
          ),
          if (search)
            RoundIcon(
              icon: PhosphorIcons.magnifyingGlass(),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SearchScreen(autofocus: true)),
              ),
            )
          else
            const SizedBox(width: 44),
        ],
      ),
    );
  }
}

class CategoryScreen extends StatefulWidget {
  final StoreCategory category;
  const CategoryScreen({super.key, required this.category});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  late int _selected = widget.category.id;

  /// واجهة تصويرية للأقسام الرئيسية — بقية الأقسام رأس عادي.
  static String? _heroOf(int id) => switch (id) {
        2011162313 => 'h_women',
        636667848 => 'h_men',
        952945814 => 'h_makeup',
        1860677013 => 'h_care',
        781738507 => 'h_oud',
        _ => null,
      };

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final hero = _heroOf(c.id);
    final chips = c.children.isEmpty
        ? null
        : SizedBox(
            height: 54,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              children: [
                _chip('الكل', c.id),
                for (final s in c.children) _chip(s.name, s.id),
              ],
            ),
          );
    if (hero == null) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              BronzHeader(title: c.name),
              if (chips != null) chips,
              Expanded(
                child: ProductGrid(key: ValueKey(_selected), loader: (p) => StoreApi.byCategory(_selected, page: p)),
              ),
            ],
          ),
        ),
      );
    }
    final top = MediaQuery.paddingOf(context).top;
    final heroH = MediaQuery.sizeOf(context).width * 506 / 762 + (top - 47).clamp(0, 30);
    final light = hero == 'h_care';
    return Scaffold(
      body: HeroPage(
        heroHeight: heroH,
        lightHero: light,
        floating: [
          PositionedDirectional(
            top: top + 7,
            start: 16,
            child: FloatCircle(icon: Ph.caretRight, onTap: () => Navigator.of(context).maybePop()),
          ),
          PositionedDirectional(
            top: top + 7,
            end: 16,
            child: FloatCircle(
              icon: Ph.magnifyingGlass,
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const SearchScreen(autofocus: true))),
            ),
          ),
        ],
        child: ProductGrid(
          key: ValueKey(_selected),
          loader: (p) => StoreApi.byCategory(_selected, page: p),
          header: Column(
            children: [
              SizedBox(
                height: heroH,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset('assets/v3/$hero.jpg', fit: BoxFit.cover, alignment: Alignment.bottomCenter),
                    Positioned(
                      top: top + 10,
                      left: 70,
                      right: 70,
                      child: Text(
                        c.name,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          color: light ? BronzColors.ink : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (chips != null) chips,
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(String label, int id) {
    final on = _selected == id;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: GestureDetector(
        onTap: () {
          if (on) return;
          HapticFeedback.selectionClick();
          setState(() => _selected = id);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? BronzColors.ink : Colors.white,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: on ? FontWeight.w700 : FontWeight.w500,
              color: on ? Colors.white : BronzColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// قائمة منتجات عامة بعنوان (العروض، وصل حديثًا…)
class ProductListScreen extends StatelessWidget {
  final String title;
  final PageLoader loader;
  const ProductListScreen({super.key, required this.title, required this.loader});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            BronzHeader(title: title),
            Expanded(child: ProductGrid(loader: loader)),
          ],
        ),
      ),
    );
  }
}
