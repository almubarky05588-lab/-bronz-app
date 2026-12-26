import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/cart.dart';
import '../core/catalog.dart';
import '../core/product.dart';
import '../core/push.dart';
import '../core/remote_config.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/category_cover.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'categories_screen.dart';
import 'category_screen.dart';
import 'favorites_screen.dart';
import 'gift_sheet.dart';
import 'search_screen.dart';

/// تمرير الرئيسية — الضغط على تبويب «الرئيسية» وأنت فيها يرجّعك لأعلى.
final homeScroll = ScrollController();

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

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

  static HomeBlock _bannerTo(int id) =>
      HomeBlock(type: 'banner', items: [IconItem(link: LinkTarget('category', '$id'))]);

  static HomeBlock _products(StoreCategory c, String title) =>
      HomeBlock(type: 'products', source: 'category', id: c.id, title: title);

  /// الترتيب الافتراضي لو ما وصلت إعدادات اللوحة بعد (ترتيب التصميم المعتمد).
  static final _defaultBlocks = <HomeBlock>[
    const HomeBlock(type: 'features'),
    _products(womenPerfumes, 'أفضل العطور النسائية'),
    _bannerTo(womenPerfumes.id),
    _products(menPerfumes, 'أفضل العطور الرجالية'),
    _bannerTo(menPerfumes.id),
    _products(cosmetics, 'أفضل منتجات المكياج'),
    _bannerTo(cosmetics.id),
    _products(care, 'أفضل منتجات العناية'),
    _bannerTo(care.id),
    const HomeBlock(type: 'products', source: 'latest'),
  ];

  /// قطع اللوحة بنفس ترتيبها، بشكل التصميم الجديد:
  /// - البنرات اللي قبل أول قائمة منتجات تحلّ محلها الواجهة التصويرية.
  /// - بنر أي قسم رئيسي (نسائي/رجالي/مكياج/عناية) يطلع بالبنر التصويري المعتمد.
  List<Widget> _blocks(BuildContext context, AppConfig? cfg) {
    final blocks = (cfg == null || cfg.blocks.isEmpty) ? _defaultBlocks : cfg.blocks;
    final out = <Widget>[];
    var seenProducts = false, samples = false, offers = false;
    void add(Widget w) => out.add(Padding(
          key: ValueKey('home-${out.length}'),
          padding: const EdgeInsets.only(bottom: 14),
          child: w,
        ));

    for (final b in blocks) {
      if (b.hidden) continue;
      switch (b.type) {
        case 'features':
          add(const PerksBar());
        case 'circles':
          final w = _iconsBlock(context, b);
          if (w != null) add(w);
        case 'banner':
          if (!seenProducts) continue;
          final id = b.items.isEmpty ? null : b.items.first.link.categoryId;
          final staged = b.items.isNotEmpty && b.items.first.link.to == 'category' ? stagedBannerFor(context, id) : null;
          if (staged != null) {
            add(staged);
            final squares = squaresFor(context, id!);
            if (squares.isNotEmpty) add(SquareRow(items: squares));
            if (id == menPerfumes.id && !offers) {
              offers = true;
              add(_offersGrid(context));
            }
          } else {
            final w = _bannerBlock(b);
            if (w != null) add(w);
          }
        case 'products':
          seenProducts = true;
          if (b.title.contains('جرّب') || b.title.contains('عيّنات') || b.title.contains('عينات')) {
            samples = true;
            add(const SamplesBanner());
          } else {
            final w = _productsBlock(context, b);
            if (w != null) add(w);
          }
      }
    }
    if (!offers) add(_offersGrid(context));
    if (!samples) add(const SamplesBanner());
    add(_brands(context, cfg?.brands ?? const []));
    add(GiftBanner(button: 'جهّز هديتك', onTap: () => _gift(context)));
    return out;
  }

  Widget _offersGrid(BuildContext context) => ProductRail(
        key: const ValueKey('rail-home-offers'),
        title: 'أقوى العروض',
        grid: true,
        limit: 4,
        loader: () => StoreApi.offers(),
        onMore: () => _openList(context, 'أقوى العروض', StoreApi.offers),
      );

  void _gift(BuildContext context) {
    if (Cart.instance.goods.isEmpty) {
      showBronzToast(context, 'أضف منتجك للسلة أول، وبعدها غلّفه كهدية', icon: Ph.gift);
      return;
    }
    GiftSheet.show(context);
  }

  // ───────── الماركات ─────────

  static const _brandTiles = [
    ('GUERLAIN', 'جيرلان', 'q_br_guerlain'),
    ('MAC', 'ماك', 'q_br_mac'),
    ('CHANEL', 'شانيل', 'q_br_chanel'),
    ('ANUA', 'أنوا', 'q_br_anua'),
    ('HERMÈS', 'هيرمس', 'q_br_hermes'),
    ('MONTALE', 'مونتال', 'q_br_montale'),
  ];

  static String _plain(String s) => s.toUpperCase().replaceAll('È', 'E').replaceAll('É', 'E').trim();

  void _openBrand(BuildContext context, List<BrandInfo> brands, String en, String ar) {
    for (final b in brands) {
      if (_plain(b.en) == _plain(en)) {
        openBrand(context, b);
        return;
      }
    }
    _openList(context, en, ({int page = 1}) => StoreApi.search(ar, page: page));
  }

  Widget _brands(BuildContext context, List<BrandInfo> brands) {
    Widget tile((String, String, String) t) => Expanded(
          child: Pressable(
            onTap: () => _openBrand(context, brands, t.$1, t.$2),
            child: Container(
              height: 128,
              padding: const EdgeInsets.fromLTRB(6, 11, 6, 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.tile)),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(t.$1,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 4),
                  Expanded(child: Image.asset('assets/v3/${t.$3}.jpg', fit: BoxFit.contain)),
                ],
              ),
            ),
          ),
        );
    Widget row(int from) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              tile(_brandTiles[from]),
              const SizedBox(width: 10),
              tile(_brandTiles[from + 1]),
              const SizedBox(width: 10),
              tile(_brandTiles[from + 2]),
            ],
          ),
        );
    return Column(
      children: [
        SectionHeader(
          title: 'تسوّق حسب الماركة',
          onMore: brands.isEmpty
              ? null
              : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BrandsScreen(brands: brands))),
        ),
        row(0),
        const SizedBox(height: 10),
        row(3),
      ],
    );
  }

  // ───────── بانر اللوحة (صورة + رابط) ─────────

  Widget? _bannerBlock(HomeBlock b) {
    if (b.items.isEmpty || b.items.first.image.isEmpty) return null;
    final it = b.items.first;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Pressable(
        scale: 0.98,
        onTap: () {
          final d = it.link.data(title: _iconLabel(it));
          if (d != null) Push.open(d);
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(BronzRadius.card),
          child: CachedNetworkImage(
            imageUrl: it.image,
            width: double.infinity,
            fit: BoxFit.fitWidth,
            fadeInDuration: const Duration(milliseconds: 200),
            placeholder: (_, __) => const AspectRatio(aspectRatio: 728 / 250, child: ColoredBox(color: Colors.white)),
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
        title = b.title.isEmpty ? 'أقوى العروض' : cleanTitle(b.title);
        source = StoreApi.offers;
      case 'best':
        title = b.title.isEmpty ? 'الأكثر مبيعًا' : cleanTitle(b.title);
        source = StoreApi.bestSellers;
      case 'rated':
        title = b.title.isEmpty ? 'الأعلى تقييمًا' : cleanTitle(b.title);
        source = StoreApi.topRated;
      case 'custom':
        // قائمة مختارة من لوحة برونز (روابط منتجات فقط)
        if (b.links.isEmpty) return null;
        title = b.title.isEmpty ? 'منتجات مختارة' : cleanTitle(b.title);
        source = ({int page = 1}) async {
          if (page > 1) return const <Product>[];
          return StoreApi.byLinks(b.links);
        };
        return _rail(title, source, _customMore(context, title, source, b), b);
      case 'category':
        if (b.id == null) return null;
        final c = findCategory(b.id!) ?? StoreCategory(b.id!, b.title, Ph.tag);
        title = b.title.isEmpty ? c.name : cleanTitle(b.title);
        source = ({int page = 1}) => StoreApi.byCategory(c.id, page: page);
        return _rail(title, source, () => openCategory(context, c), b);
      default:
        title = b.title.isEmpty ? 'وصل حديثًا' : cleanTitle(b.title);
        source = StoreApi.latest;
    }
    return _rail(title, source, () => _openList(context, title, source), b);
  }

  /// «عرض الكل» للقوائم المختارة يدويًا: يفتح القسم كامل، مو المنتجات المختارة بس.
  /// لو ما فيه قسم يطابق العنوان والرئيسية تعرض القائمة كلها، ما يظهر الزر.
  VoidCallback? _customMore(
    BuildContext context,
    String title,
    Future<List<Product>> Function({int page}) picks,
    HomeBlock b,
  ) {
    final cats = categoriesForTitle(title);
    if (cats.length == 1) {
      final c = cats.first;
      return () => openCategory(context, StoreCategory(c.id, title, c.icon, c.children));
    }
    if (cats.length > 1) {
      return () => _openList(context, title, ({int page = 1}) async {
            final parts = await Future.wait(cats.map((c) => StoreApi.byCategory(c.id, page: page)));
            return [for (final p in parts) ...p];
          });
    }
    if (title.contains('مبيع')) {
      return () => _openList(context, title, ({int page = 1}) async {
            if (page > 1) return const <Product>[];
            final parts = await Future.wait([picks(), StoreApi.bestSellers()]);
            return [for (final p in parts) ...p];
          });
    }
    return b.links.length > b.limit ? () => _openList(context, title, picks) : null;
  }

  Widget _rail(String title, Future<List<Product>> Function({int page}) source, VoidCallback? onMore, HomeBlock b) =>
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

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final scale = size.width / 390;
    final imageH = 498.0 * scale + (top - 47).clamp(0, 30);
    return Scaffold(
      body: HeroPage(
        heroHeight: imageH - 40,
        child: ListView(
          controller: homeScroll,
          padding: EdgeInsets.only(bottom: 8 + MediaQuery.paddingOf(context).bottom),
          children: [
            _Hero(imageHeight: imageH, top: top),
            const SizedBox(height: 18),
            ValueListenableBuilder<AppConfig?>(
              valueListenable: RemoteConfig.instance.config,
              builder: (context, cfg, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _blocks(context, cfg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// الواجهة: تصوير الحملة + الشعار والبحث + 8 مربعات وصول سريع.
class _Hero extends StatelessWidget {
  final double imageHeight;
  final double top;
  const _Hero({required this.imageHeight, required this.top});

  @override
  Widget build(BuildContext context) {
    final quick = <(String, String, VoidCallback)>[
      ('q_women', 'نسائية', () => openCategory(context, womenPerfumes)),
      ('q_men', 'رجالية', () => openCategory(context, menPerfumes)),
      ('q_makeup', 'المكياج', () => openCategory(context, cosmetics)),
      ('q_care', 'العناية', () => openCategory(context, care)),
      ('q_oud', 'العود', () => openCategory(context, oud)),
      ('q_samples', 'العيّنات', () => SamplesBanner.open(context)),
      ('q_lips', 'الروج', () => openCategory(context, findCategory(1935632650)!)),
      ('q_offers', 'العروض', () => Push.open(const {'offers': '1'})),
    ];
    Widget tile((String, String, VoidCallback) q) => Expanded(
          child: Pressable(
            onTap: q.$3,
            child: Column(
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                    child: Image.asset('assets/v3/${q.$1}.jpg', fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 6),
                Text(q.$2, maxLines: 1, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        );
    Widget row(int from) => Row(
          children: [
            for (var i = from; i < from + 4; i++) ...[
              if (i > from) const SizedBox(width: 14),
              tile(quick[i]),
            ],
          ],
        );
    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: imageHeight,
          child: Image.asset('assets/v3/hero.jpg', fit: BoxFit.cover, alignment: Alignment.bottomCenter),
        ),
        Positioned(
          top: imageHeight - 110,
          left: 0,
          right: 0,
          height: 111,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00F5F5F5), BronzColors.bg],
                stops: [0, 0.92],
              ),
            ),
          ),
        ),
        Column(
          children: [
            SizedBox(
              height: imageHeight - 34,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, top + 4, 16, 0),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const BronzLogo(width: 108, color: Colors.white),
                        const Spacer(),
                        _HeadIcon(Ph.heart, () => _favorites(context)),
                        const SizedBox(width: 6),
                        _HeadIcon(
                          Ph.bell,
                          () => showBronzToast(context, 'لا توجد إشعارات جديدة', icon: Ph.bell),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Pressable(
                      scale: 0.98,
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const SearchScreen(autofocus: true))),
                      child: Container(
                        height: 46,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                        child: const Row(
                          children: [
                            Icon(Ph.magnifyingGlass, size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text('ابحث عن عطر، ماركة أو منتج',
                                  style: TextStyle(color: BronzColors.muted, fontSize: 13.5)),
                            ),
                            Icon(Ph.slidersHorizontal, size: 20),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'عطور تليق بليلتك',
                      style: TextStyle(color: Colors.white, fontSize: 22, height: 1.4, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(children: [row(0), const SizedBox(height: 12), row(4)]),
            ),
          ],
        ),
      ],
    );
  }

  void _favorites(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FavoritesScreen()));
}

class _HeadIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _HeadIcon(this.icon, this.onTap);

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(width: 40, height: 44, child: Icon(icon, size: 26, color: Colors.white)),
      );
}

class _Circle extends StatelessWidget {
  final String label;
  final int? categoryId;
  final IconData? icon;
  final String? text;
  final String image;
  final VoidCallback onTap;
  const _Circle({
    required this.label,
    required this.onTap,
    this.categoryId,
    this.icon,
    this.text,
    this.image = '',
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: image.isNotEmpty
                  ? NetImage(image, padding: 10, background: Colors.white)
                  : categoryId != null
                      ? CategoryCover(categoryId: categoryId!, padding: 10, background: Colors.white)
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
