import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/catalog.dart';
import '../core/remote_config.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/category_cover.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'category_screen.dart';
import 'scent_finder_screen.dart';
import 'search_screen.dart';

void openBrand(BuildContext context, BrandInfo b) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProductListScreen(title: b.title, loader: (p) => StoreApi.byIds(b.ids, page: p)),
    ));

/// الأقسام: بنرات تصويرية، تحتها مربعات الأقسام الفرعية، ثم الماركات وبقية الأقسام.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    Widget banner(StoreCategory c) => stagedBannerFor(context, c.id)!;
    final rest = [
      for (final c in allCategories)
        if (![menPerfumes.id, womenPerfumes.id, unisexPerfumes.id, oud.id, cosmetics.id, care.id].contains(c.id)) c,
      ...unisexPerfumes.children,
      findCategory(1590276103)!, // أدوات المكياج
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.only(bottom: 16 + MediaQuery.paddingOf(context).bottom),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Row(
                children: [
                  const Expanded(
                    child: Text('الأقسام', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                  ),
                  RoundIcon(
                    icon: Ph.magnifyingGlass,
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const SearchScreen(autofocus: true))),
                  ),
                ],
              ),
            ),
            banner(womenPerfumes),
            gap,
            banner(menPerfumes),
            gap,
            SquareRow(imageHeight: 120, items: [
              SquareItem('s_unisex', 'للجنسين', () => openCategory(context, unisexPerfumes)),
              SquareItem('s_oud', 'العود والبخور', () => openCategory(context, oud)),
            ]),
            gap,
            const ScentFinderCard(margin: EdgeInsets.symmetric(horizontal: 16)),
            gap,
            banner(cosmetics),
            gap,
            SquareRow(imageHeight: 78, items: squaresFor(context, cosmetics.id, all: true)),
            gap,
            banner(care),
            gap,
            SquareRow(imageHeight: 78, items: squaresFor(context, care.id, all: true)),
            gap,
            const SamplesBanner(),
            ValueListenableBuilder<AppConfig?>(
              valueListenable: RemoteConfig.instance.config,
              builder: (context, cfg, _) {
                final brands = cfg?.brands ?? const <BrandInfo>[];
                return brands.isEmpty ? const SizedBox.shrink() : _BrandsRow(brands: brands);
              },
            ),
            const SizedBox(height: 14),
            const SectionHeader(title: 'أقسام أخرى'),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                mainAxisExtent: 136,
              ),
              itemCount: rest.length,
              itemBuilder: (context, i) => _CategoryTile(category: rest[i]),
            ),
          ],
        ),
      ),
    );
  }
}

/// مربع أبيض لقسم: صورة منتج حقيقية من القسم والاسم تحتها.
class _CategoryTile extends StatelessWidget {
  final StoreCategory category;
  const _CategoryTile({required this.category});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: () => openCategory(context, category),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.tile)),
        child: Column(
          children: [
            Expanded(child: CategoryCover(categoryId: category.id, padding: 10, background: Colors.white)),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 9),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(category.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// صف «تسوّق حسب الماركة» — شعار مرفوع من اللوحة، أو اسم الماركة بخط أسود.
class _BrandsRow extends StatelessWidget {
  final List<BrandInfo> brands;
  const _BrandsRow({required this.brands});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 14),
        SectionHeader(
          title: 'تسوّق حسب الماركة',
          onMore: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BrandsScreen(brands: brands))),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 62,
          ),
          itemCount: brands.length > 12 ? 12 : brands.length,
          itemBuilder: (context, i) => BrandBadge(brand: brands[i]),
        ),
      ],
    );
  }
}

/// مربع الماركة: الشعار (من اللوحة) أو اسم الماركة.
class BrandBadge extends StatelessWidget {
  final BrandInfo brand;
  const BrandBadge({super.key, required this.brand});

  @override
  Widget build(BuildContext context) {
    final latin = brand.en.isNotEmpty;
    final name = Text(
      latin ? brand.en : brand.ar,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textDirection: latin ? TextDirection.ltr : TextDirection.rtl,
      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.3),
    );
    return Pressable(
      onTap: () => openBrand(context, brand),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: brand.logo.isEmpty
            ? name
            : CachedNetworkImage(
                imageUrl: brand.logo,
                fit: BoxFit.contain,
                fadeInDuration: const Duration(milliseconds: 150),
                errorWidget: (_, __, ___) => name,
              ),
      ),
    );
  }
}

/// كل الماركات في شبكة.
class BrandsScreen extends StatelessWidget {
  final List<BrandInfo> brands;
  const BrandsScreen({super.key, required this.brands});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const BronzHeader(title: 'الماركات'),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 70,
                ),
                itemCount: brands.length,
                itemBuilder: (context, i) => BrandBadge(brand: brands[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
