import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/catalog.dart';
import '../core/push.dart';
import '../core/product.dart';
import '../core/remote_config.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/banner_carousel.dart';
import '../widgets/category_cover.dart';
import '../widgets/brand_icons.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/product_rail.dart';
import 'category_screen.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _open(BuildContext context, StoreCategory c) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryScreen(category: c)));
  }

  void _openList(BuildContext context, String title, Future<List<Product>> Function({int page}) source) =>
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ProductListScreen(title: title, loader: (p) => source(page: p)),
      ));

  static const _specialName = {
    'offers': 'العروض',
    'latest': 'وصل حديثًا',
    'best': 'الأكثر مبيعًا',
    'rated': 'الأعلى تقييمًا',
  };

  /// الترتيب الافتراضي لو ما وصلت إعدادات اللوحة بعد.
  static final _defaultBlocks = <HomeBlock>[
    const HomeBlock(type: 'banners'),
    const HomeBlock(type: 'features'),
    HomeBlock(type: 'circles', items: [
      const IconItem(link: LinkTarget('offers')),
      const IconItem(link: LinkTarget('latest')),
      for (final c in allCategories) IconItem(link: LinkTarget('category', '${c.id}')),
    ]),
    const HomeBlock(type: 'products', source: 'latest'),
    const HomeBlock(type: 'products', source: 'best', title: 'الأكثر مبيعًا ⭐'),
    const HomeBlock(type: 'products', source: 'offers', title: 'أقوى العروض 🔥', style: 'grid', limit: 6),
    for (final c in homeSections) HomeBlock(type: 'products', source: 'category', id: c.id),
  ];

  List<Widget> _blocks(BuildContext context, AppConfig? cfg) {
    final blocks = (cfg == null || cfg.blocks.isEmpty) ? _defaultBlocks : cfg.blocks;
    final out = <Widget>[];
    var order = 2;
    for (var i = 0; i < blocks.length; i++) {
      final b = blocks[i];
      if (b.hidden) continue;
      final Widget? w = switch (b.type) {
        'banners' => const Padding(padding: EdgeInsets.only(bottom: 18), child: BannerCarousel()),
        'features' => const Padding(padding: EdgeInsets.only(bottom: 18), child: _Features()),
        'circles' => _iconsBlock(context, b),
        'banner' => _bannerBlock(b),
        'products' => _productsBlock(context, b),
        _ => null,
      };
      if (w == null) continue;
      out.add(FadeSlideIn(key: ValueKey('blk-$i-${b.type}'), order: order++, child: w));
    }
    return out;
  }

  // ───────── بانر فوق القسم (صورة + رابط) ─────────

  Widget? _bannerBlock(HomeBlock b) {
    if (b.items.isEmpty || b.items.first.image.isEmpty) return null;
    final it = b.items.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Pressable(
        scale: 0.98,
        onTap: () {
          final d = it.link.data(title: _iconLabel(it));
          if (d != null) Push.open(d);
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: CachedNetworkImage(
            imageUrl: it.image,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            fadeInDuration: const Duration(milliseconds: 200),
            placeholder: (_, __) => const AspectRatio(aspectRatio: 728 / 250, child: ColoredBox(color: BronzColors.tile)),
            errorWidget: (_, __, ___) => const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }

  // ───────── قطعة الأيقونات ─────────

  String _iconLabel(IconItem it) {
    if (it.label.isNotEmpty) return it.label;
    if (it.link.to == 'category') {
      final id = it.link.categoryId;
      return (id == null ? null : findCategory(id)?.name) ?? '';
    }
    return _specialName[it.link.to] ?? '';
  }

  Widget _circle(IconItem it) {
    final label = _iconLabel(it);
    final to = it.link.to;
    return _Circle(
      label: label,
      image: it.image,
      categoryId: to == 'category' ? it.link.categoryId : null,
      icon: switch (to) {
        'best' => PhosphorIcons.sealCheck(PhosphorIconsStyle.fill),
        'rated' => PhosphorIcons.heart(PhosphorIconsStyle.fill),
        'product' => PhosphorIcons.handbag(PhosphorIconsStyle.fill),
        _ => PhosphorIcons.squaresFour(PhosphorIconsStyle.fill),
      },
      // العروض: % أسود عريض على أبيض · وصل حديثًا: نص بدل الأيقونة
      text: switch (to) {
        'offers' => '%',
        'latest' => 'وصل\nحديثًا',
        _ => null,
      },
      white: to == 'offers',
      onTap: () {
        final d = it.link.data(title: label);
        if (d != null) Push.open(d);
      },
    );
  }

  Widget? _iconsBlock(BuildContext context, HomeBlock b) {
    if (b.items.isEmpty) return null;
    final tiles = [for (final it in b.items) _circle(it)];
    final Widget body;
    if (b.rows >= 3) {
      body = GridView.count(
        crossAxisCount: 4,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        childAspectRatio: 86 / 112,
        children: tiles,
      );
    } else if (b.rows == 2) {
      body = SizedBox(
        height: 226,
        child: GridView.count(
          crossAxisCount: 2,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          mainAxisSpacing: 0,
          crossAxisSpacing: 2,
          childAspectRatio: 112 / 86,
          children: tiles,
        ),
      );
    } else {
      body = SizedBox(
        height: 112,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          children: tiles,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (b.title.isNotEmpty) SectionHeader(title: b.title),
          body,
        ],
      ),
    );
  }

  // ───────── قطعة المنتجات ─────────

  Widget? _productsBlock(BuildContext context, HomeBlock b) {
    final String title;
    final Future<List<Product>> Function({int page}) source;
    switch (b.source) {
      case 'offers':
        title = b.title.isEmpty ? 'أقوى العروض 🔥' : b.title;
        source = StoreApi.offers;
      case 'best':
        title = b.title.isEmpty ? 'الأكثر مبيعًا ⭐' : b.title;
        source = StoreApi.bestSellers;
      case 'rated':
        title = b.title.isEmpty ? 'الأعلى تقييمًا' : b.title;
        source = StoreApi.topRated;
      case 'custom':
        // قائمة مختارة من لوحة برونز (روابط منتجات فقط)
        if (b.links.isEmpty) return null;
        title = b.title.isEmpty ? 'منتجات مختارة' : b.title;
        source = ({int page = 1}) async {
          if (page > 1) return const <Product>[];
          return StoreApi.byLinks(b.links);
        };
      case 'category':
        if (b.id == null) return null;
        final c = findCategory(b.id!) ?? StoreCategory(b.id!, b.title, Icons.category_outlined);
        title = b.title.isEmpty ? c.name : b.title;
        source = ({int page = 1}) => StoreApi.byCategory(c.id, page: page);
        return _rail(title, source, () => _open(context, c), b);
      default:
        title = b.title.isEmpty ? 'وصل حديثًا' : b.title;
        source = StoreApi.latest;
    }
    return _rail(title, source, () => _openList(context, title, source), b);
  }

  Widget _rail(String title, Future<List<Product>> Function({int page}) source, VoidCallback onMore, HomeBlock b) =>
      ProductRail(
        key: ValueKey('rail-${b.source}-${b.id}-${b.style}-${b.limit}-${b.links.join('|').hashCode}'),
        title: title,
        grid: b.style == 'grid',
        limit: b.limit,
        loader: () => _withPinned(b, () => StoreApi.take((p) => source(page: p), b.limit)),
        onMore: onMore,
      );

  /// المنتجات المثبّتة من اللوحة تطلع أول القائمة، وبعدها القائمة التلقائية (بدون تكرار).
  static Future<List<Product>> _withPinned(HomeBlock b, Future<List<Product>> Function() auto) async {
    if (b.links.isEmpty || b.source == 'custom') return auto();
    final results = await Future.wait([
      StoreApi.byLinks(b.links).catchError((_) => const <Product>[]),
      auto(),
    ]);
    final out = <Product>[];
    final seen = <int>{};
    for (final p in [...results[0], ...results[1]]) {
      if (seen.add(p.id)) out.add(p);
    }
    return out.length > b.limit ? out.sublist(0, b.limit) : out;
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h >= 4 && h < 12) return 'صباح الخير';
    return 'مساء الخير';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 110), // مساحة للشريط العائم
          children: [
            // ─── الرأس: الشعار + التحية + الإشعارات ───
            FadeSlideIn(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const BronzLogo(width: 112),
                        const SizedBox(height: 2),
                        Text(
                          '${_greeting()}، وش عطرك اليوم؟',
                          style: const TextStyle(fontSize: 12.5, color: BronzColors.muted),
                        ),
                      ],
                    ),
                    const Spacer(),
                    RoundIcon(
                      svg: BrandIcons.bell,
                      onTap: () => showBronzToast(
                        context,
                        'لا توجد إشعارات جديدة',
                        icon: PhosphorIcons.bellSimple(PhosphorIconsStyle.fill),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ─── شريط البحث ───
            FadeSlideIn(
              order: 1,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Pressable(
                  scale: 0.98,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SearchScreen(autofocus: true)),
                  ),
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: BronzColors.soft,
                      borderRadius: BorderRadius.circular(BronzRadius.field),
                    ),
                    child: Row(
                      children: [
                        const BIcon(BrandIcons.search, size: 22),
                        const SizedBox(width: 10),
                        const Text('ابحث عن عطر، ماركة أو منتج',
                            style: TextStyle(color: BronzColors.faint, fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // ─── قطع الرئيسية (تُدار من لوحة برونز) ───
            ValueListenableBuilder<AppConfig?>(
              valueListenable: RemoteConfig.instance.config,
              builder: (context, cfg, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _blocks(context, cfg),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Features extends StatelessWidget {
  const _Features();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: BronzColors.ink,
      child: Marquee(
        height: 40,
        children: [
          _MarqueeItem(PhosphorIcons.sealCheck(), 'أصلي 100% بضمان برونز'),
          _MarqueeItem(PhosphorIcons.truck(), 'شحن سريع لكل مدن المملكة'),
          _MarqueeItem(PhosphorIcons.lock(), 'دفع آمن وموثوق'),
          _MarqueeItem(PhosphorIcons.sparkle(), 'أشهر الماركات العالمية'),
        ],
      ),
    );
  }
}

class _MarqueeItem extends StatelessWidget {
  final IconData icon;
  final String text;
  const _MarqueeItem(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(width: 18),
          const Text('•', style: TextStyle(color: BronzColors.goldSoft, fontSize: 12)),
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final String label;
  final int? categoryId;
  final IconData? icon;
  final String? text;
  final String image;
  final bool white;
  final VoidCallback onTap;
  const _Circle({
    required this.label,
    required this.onTap,
    this.categoryId,
    this.icon,
    this.text,
    this.image = '',
    this.white = false,
  });

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: SizedBox(
        width: 86,
        child: Column(
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: white ? Colors.white : BronzColors.tile,
                borderRadius: BorderRadius.circular(22),
                border: white ? Border.all(color: BronzColors.line, width: 1.2) : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: image.isNotEmpty
                  ? NetImage(image, padding: 10, background: BronzColors.tile)
                  : categoryId != null
                      ? CategoryCover(categoryId: categoryId!, padding: 10)
                      : text != null
                          ? Center(
                              child: Text(
                                text!,
                                textAlign: TextAlign.center,
                                textHeightBehavior: const TextHeightBehavior(
                                  applyHeightToFirstAscent: false,
                                  applyHeightToLastDescent: false,
                                ),
                                style: TextStyle(
                                  fontSize: text == '%' ? 36 : 14,
                                  height: 1.15,
                                  fontWeight: FontWeight.w900,
                                  color: BronzColors.ink,
                                ),
                              ),
                            )
                          : Center(child: Icon(icon, size: 26, color: BronzColors.ink)),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
