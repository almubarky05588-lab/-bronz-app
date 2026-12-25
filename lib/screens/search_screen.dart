import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/store_api.dart';
import '../core/theme.dart';
import '../widgets/common.dart';
import '../widgets/product_grid.dart';
import '../widgets/product_rail.dart';
import 'scent_finder_screen.dart';

class SearchScreen extends StatefulWidget {
  final bool autofocus;
  const SearchScreen({super.key, this.autofocus = false});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String _query = '';

  static const _suggestions = ['جيرلان', 'كارولينا هيريرا', 'بربري', 'عود', 'أحمر شفاه', 'مسك'];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _search(String v) => setState(() => _query = v.trim());

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: Row(
                children: [
                  RoundIcon(icon: Ph.caretRight, onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: TextField(
                        controller: _ctrl,
                        autofocus: widget.autofocus,
                        textInputAction: TextInputAction.search,
                        style: const TextStyle(fontSize: 15),
                        decoration: InputDecoration(
                          hintText: 'ابحث عن عطر، ماركة أو منتج',
                          hintStyle: const TextStyle(color: BronzColors.muted, fontSize: 13.5),
                          prefixIcon: const Icon(Ph.magnifyingGlass, size: 20, color: BronzColors.ink),
                          suffixIcon: _query.isEmpty
                              ? null
                              : GestureDetector(
                                  onTap: () {
                                    _ctrl.clear();
                                    _search('');
                                  },
                                  child: const Icon(Ph.x, size: 18, color: BronzColors.muted),
                                ),
                          contentPadding: EdgeInsets.zero,
                        ),
                        onSubmitted: _search,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _query.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.only(bottom: 32),
                      children: [
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 2, 16, 12),
                          child: Text('عمليات بحث شائعة', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 10,
                            children: [
                              for (final s in _suggestions)
                                GestureDetector(
                                  onTap: () {
                                    _ctrl.text = s;
                                    _search(s);
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                                    decoration:
                                        BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                                    child: Text(s, style: const TextStyle(fontSize: 13.5)),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const ScentFinderCard(margin: EdgeInsets.symmetric(horizontal: 16)),
                        const SizedBox(height: 14),
                        const ProductRail(title: 'الأكثر مبيعًا', loader: StoreApi.bestSellers),
                      ],
                    )
                  : ProductGrid(key: ValueKey(_query), loader: (p) => StoreApi.search(_query, page: p)),
            ),
          ],
        ),
      ),
    );
  }
}

// للتوافق: شاشة فاضية تُعرض إن لم توجد نتائج
class SearchEmpty extends StatelessWidget {
  const SearchEmpty({super.key});
  @override
  Widget build(BuildContext context) =>
      EmptyView(icon: PhosphorIcons.magnifyingGlass(), message: 'اكتب اسم العطر أو الماركة');
}
