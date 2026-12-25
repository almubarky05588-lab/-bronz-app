import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/catalog.dart';
import '../core/product.dart';
import '../core/store_api.dart';
import '../widgets/common.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'category_screen.dart';
import 'search_screen.dart';

/// تبويب العروض: الخصومات الفعلية، ثم المنتجات الاقتصادية، ثم العيّنات.
class OffersScreen extends StatefulWidget {
  const OffersScreen({super.key});

  @override
  State<OffersScreen> createState() => _OffersScreenState();
}

class _OffersScreenState extends State<OffersScreen> {
  late final Future<List<Product>> _offers = StoreApi.take((p) => StoreApi.offers(page: p), 20);

  /// منتجات متوفّرة من أقسام محددة تحت سعر معيّن، بالتناوب بين الأقسام.
  static Future<List<Product>> _under(double max, List<int> cats, int count) async {
    final lists = await Future.wait([
      for (final c in cats)
        for (var p = 1; p <= 2; p++) StoreApi.byCategory(c, page: p).catchError((_) => const <Product>[]),
    ]);
    final out = <Product>[];
    final seen = <int>{};
    final longest = lists.fold<int>(0, (m, l) => l.length > m ? l.length : m);
    for (var i = 0; i < longest && out.length < count; i++) {
      for (final l in lists) {
        if (i >= l.length || out.length >= count) continue;
        final p = l[i];
        if (p.available && p.price > 0 && p.price < max && seen.add(p.id)) out.add(p);
      }
    }
    return out;
  }

  void _more(String title, double max, List<int> cats) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ProductListScreen(
          title: title,
          loader: (p) => p > 1 ? Future.value(const <Product>[]) : _under(max, cats, 60),
        ),
      ));

  @override
  Widget build(BuildContext context) {
    final budget = [cosmetics.id, care.id];
    final perfumes = [womenPerfumes.id, menPerfumes.id];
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
                  const Expanded(child: Text('العروض', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
                  RoundIcon(
                    icon: Ph.magnifyingGlass,
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(builder: (_) => const SearchScreen(autofocus: true))),
                  ),
                ],
              ),
            ),
            FutureBuilder<List<Product>>(
              future: _offers,
              builder: (context, s) {
                final max = (s.data ?? const <Product>[])
                    .fold<int>(0, (m, p) => (p.discountPercent ?? 0) > m ? p.discountPercent! : m);
                return StagedBanner(
                  image: 'b_offers',
                  title: max > 0 ? 'خصم يوصل $max%' : 'أقوى العروض',
                  sub: 'على منتجات مختارة',
                );
              },
            ),
            const SizedBox(height: 14),
            ProductRail(title: 'الخصومات', grid: true, limit: 20, loader: () => _offers),
            const SizedBox(height: 14),
            ProductRail(
              title: 'أقل من 50 ر.س',
              grid: true,
              limit: 6,
              loader: () => _under(50, budget, 6),
              onMore: () => _more('أقل من 50 ر.س', 50, budget),
            ),
            const SizedBox(height: 14),
            ProductRail(
              title: 'عطور أقل من 250 ر.س',
              loader: () => _under(250, perfumes, 10),
              onMore: () => _more('عطور أقل من 250 ر.س', 250, perfumes),
            ),
            const SizedBox(height: 14),
            const SamplesBanner(),
          ],
        ),
      ),
    );
  }
}
