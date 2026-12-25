import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/product.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/product_grid.dart';
import '../widgets/motion.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'category_screen.dart';

/// «دليل العطور»: اختر لمين (رجالي / نسائي / للجنسين) ونوع الرائحة.
class ScentFinderScreen extends StatefulWidget {
  const ScentFinderScreen({super.key});

  @override
  State<ScentFinderScreen> createState() => _ScentFinderScreenState();
}

class _Opt {
  final String label;
  final String icon; // صورة الرائحة (assets/v3) — فاضية للجنس
  final List<String> terms; // كلمات البحث في المتجر
  final int? category;
  final String desc; // وصف قصير فوق النتائج
  const _Opt(this.label, this.icon, {this.terms = const [], this.category, this.desc = ''});
}

class _ScentFinderScreenState extends State<ScentFinderScreen> {
  static const _men = 636667848, _women = 2011162313, _unisex = 886820816;
  static const _perfumeCats = [_men, _women, _unisex];

  static const _genders = <_Opt>[
    _Opt('الكل', '', desc: 'كل العطور'),
    _Opt('رجالي', '', category: _men, desc: 'عطور رجالية'),
    _Opt('نسائي', '', category: _women, desc: 'عطور نسائية'),
    _Opt('للجنسين', '', category: _unisex, desc: 'عطور للجنسين'),
  ];

  static const _scents = <_Opt>[
    _Opt('كل الروائح', ''),
    _Opt('عودي', 'scent_oud', terms: ['عود', 'oud'], desc: 'بلمسة عودية'),
    _Opt('زهري', 'scent_floral', terms: ['ورد', 'زهر', 'ياسمين', 'rose'], desc: 'بلمسة زهرية'),
    _Opt('حلو وفانيلا', 'scent_sweet', terms: ['فانيلا', 'vanilla', 'حلو', 'كراميل'], desc: 'بلمسة حلوة وفانيلا'),
    _Opt('مسك', 'scent_musk', terms: ['مسك', 'musk'], desc: 'بلمسة مسك'),
    _Opt('فريش', 'scent_fresh', terms: ['فريش', 'منعش', 'حمضي', 'ليمون', 'بحري', 'fresh'], desc: 'بلمسة فريش ومنعشة'),
    _Opt('خشبي', 'scent_woody', terms: ['خشب', 'صندل', 'عنبر', 'amber', 'wood'], desc: 'بلمسة خشبية وعنبرية'),
  ];

  int _g = 0, _s = 0;

  // أرقام منتجات كل قسم عطور (تُحمّل مرة وحدة)
  static final _catIds = <int, Future<Set<int>>>{};

  static Future<Set<int>> _idsOf(int cat) => _catIds[cat] ??= () async {
        final ids = <int>{};
        for (var p = 1; p <= 12; p++) {
          final l = await StoreApi.byCategory(cat, page: p);
          if (l.isEmpty) break;
          final before = ids.length;
          ids.addAll(l.map((e) => e.id));
          if (ids.length == before) break;
        }
        if (ids.isEmpty) _catIds.remove(cat); // نعيد المحاولة المرة الجاية
        return ids;
      }();

  /// كل الأقسام معًا بالتناوب (لما ما يختار رائحة)
  Future<List<Product>> _mixed(List<int> cats, int page) async {
    final lists = await Future.wait(cats.map((c) => StoreApi.byCategory(c, page: page).catchError((_) => <Product>[])));
    final out = <Product>[];
    final n = lists.fold<int>(0, (m, l) => l.length > m ? l.length : m);
    for (var i = 0; i < n; i++) {
      for (final l in lists) {
        if (i < l.length) out.add(l[i]);
      }
    }
    return out;
  }

  /// بحث بكلمات الرائحة، ثم تصفية حسب الجنس (أو أقسام العطور كلها).
  Future<List<Product>> _byScent(_Opt scent, int? cat) async {
    final results = await Future.wait([
      for (final t in scent.terms)
        for (var p = 1; p <= 2; p++) StoreApi.search(t, page: p).catchError((_) => <Product>[]),
    ]);
    final cats = cat != null ? [cat] : _perfumeCats;
    final allowed = <int>{};
    for (final s in await Future.wait(cats.map(_idsOf))) {
      allowed.addAll(s);
    }
    final seen = <int>{};
    final out = <Product>[];
    for (final l in results) {
      for (final p in l) {
        if (allowed.isNotEmpty && !allowed.contains(p.id)) continue;
        if (seen.add(p.id)) out.add(p);
      }
    }
    // المتوفّر أول
    out.sort((a, b) => (b.available ? 1 : 0) - (a.available ? 1 : 0));
    return out;
  }

  Future<List<Product>> _load(int page) {
    final g = _genders[_g], s = _scents[_s];
    if (s.terms.isEmpty) {
      return g.category != null ? StoreApi.byCategory(g.category!, page: page) : _mixed(_perfumeCats, page);
    }
    // نتائج الرائحة تجي كلها بالصفحة الأولى
    return page > 1 ? Future.value(const <Product>[]) : _byScent(s, g.category);
  }

  /// مربعات «لمين العطر؟» — الضغط على المختار يرجّع الكل.
  Widget _genderTiles() {
    void pick(int i) => setState(() => _g = _g == i ? 0 : i);
    return SquareRow(
      imageHeight: 104,
      selected: _g == 0 ? null : const {2: 0, 1: 1, 3: 2}[_g],
      items: [
        SquareItem('s_women', 'نسائي', () => pick(2)),
        SquareItem('s_men', 'رجالي', () => pick(1)),
        SquareItem('s_unisex', 'للجنسين', () => pick(3)),
      ],
    );
  }

  /// صور الروائح — الضغط على المختارة يرجّع كل الروائح.
  Widget _scentTiles() {
    Widget tile(int i) {
      final on = i == _s;
      return Expanded(
        child: Pressable(
          onTap: () => setState(() => _s = on ? 0 : i),
          child: Container(
            height: 104,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(BronzRadius.tile)),
            foregroundDecoration: on
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(BronzRadius.tile),
                    border: Border.all(color: BronzColors.ink, width: 3),
                  )
                : null,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset('assets/v3/${_scents[i].icon}.jpg', fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xB3000000)],
                      stops: [0.35, 1],
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: 10,
                  bottom: 7,
                  child: Text(
                    _scents[i].label,
                    style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget row(int from) => Row(
          children: [
            tile(from),
            const SizedBox(width: 10),
            tile(from + 1),
            const SizedBox(width: 10),
            tile(from + 2),
          ],
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(children: [row(1), const SizedBox(height: 10), row(4)]),
    );
  }

  String get _desc {
    final g = _genders[_g].desc, s = _scents[_s].desc;
    return s.isEmpty ? g : '$g $s';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const BronzHeader(title: 'دليل العطور'),
            Expanded(
              child: ProductGrid(
                key: ValueKey('$_g-$_s'),
                loader: _load,
                header: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SectionHeader(title: 'العطر لمين؟'),
                    _genderTiles(),
                    const SizedBox(height: 14),
                    const SectionHeader(title: 'وش الرائحة اللي تحبها؟'),
                    _scentTiles(),
                    const SizedBox(height: 14),
                    SectionHeader(title: _desc),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// بطاقة الدخول لدليل العطور (في الأقسام والبحث): صور الروائح + العنوان.
class ScentFinderCard extends StatelessWidget {
  final EdgeInsetsGeometry margin;
  const ScentFinderCard({super.key, this.margin = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: Pressable(
        scale: 0.98,
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ScentFinderScreen())),
        child: Container(
          height: 104,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.card)),
          child: Row(
            children: [
              const Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: 18, end: 8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('محتار وش تختار؟', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700)),
                      SizedBox(height: 3),
                      Text('اختر الرائحة ونطلع لك عطرك', style: TextStyle(fontSize: 12.5, color: BronzColors.muted)),
                    ],
                  ),
                ),
              ),
              for (final n in const ['scent_oud', 'scent_floral', 'scent_fresh']) ...[
                Image.asset('assets/v3/$n.jpg', width: 45, height: 104, fit: BoxFit.cover),
                if (n != 'scent_fresh') const SizedBox(width: 2),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
