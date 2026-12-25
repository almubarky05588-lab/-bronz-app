import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/cart.dart';
import '../core/product.dart';
import '../core/stock_alerts.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'cart_screen.dart';

class ProductScreen extends StatefulWidget {
  final Product product;
  const ProductScreen({super.key, required this.product});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late Product _p = widget.product;
  bool _loadingDetails = true;
  int _image = 0;
  int _qty = 1;
  bool _justAdded = false;
  bool _watching = false;
  bool _watchBusy = false;

  @override
  void initState() {
    super.initState();
    _loadDetails();
    StockAlerts.isWatching(_p.id).then((v) {
      if (mounted && v) setState(() => _watching = true);
    });
  }

  /// «أبلغني عند التوفّر»
  Future<void> _notifyMe() async {
    if (_watching || _watchBusy) return;
    setState(() => _watchBusy = true);
    final err = await StockAlerts.watch(_p.id, _p.name);
    if (!mounted) return;
    setState(() {
      _watchBusy = false;
      if (err == null) _watching = true;
    });
    showBronzToast(
      context,
      err ?? 'تم! بنرسل لك إشعار أول ما يتوفّر',
      icon: err == null ? PhosphorIcons.bellSimple(PhosphorIconsStyle.fill) : PhosphorIcons.bellSimple(),
    );
  }

  Widget _notifyButton() {
    return FilledButton(
      onPressed: _watching || _watchBusy ? null : _notifyMe,
      style: FilledButton.styleFrom(
        backgroundColor: BronzColors.ink,
        disabledBackgroundColor: BronzColors.soft,
        disabledForegroundColor: BronzColors.ink,
      ),
      child: _watchBusy
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_watching) ...[const Icon(Ph.bellRinging, size: 20), const SizedBox(width: 8)],
                Text(_watching ? 'بنبلغك أول ما يتوفّر' : 'نفدت · أبلغني عند التوفّر'),
              ],
            ),
    );
  }

  Future<void> _loadDetails() async {
    try {
      final d = await StoreApi.details(_p.id);
      if (!mounted) return;
      setState(() => _p = d.mergedWith(_p));
    } catch (_) {
      // نكتفي ببيانات القائمة
    }
    if (mounted) setState(() => _loadingDetails = false);
  }

  void _openCart() {
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CartScreen()));
  }

  Future<void> _add() async {
    Cart.instance.add(_p, qty: _qty);
    showBronzToast(context, 'أُضيف إلى السلة', actionLabel: 'السلة', onAction: _openCart);
    setState(() => _justAdded = true);
    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted) setState(() => _justAdded = false);
  }

  /// منتجات مقترحة: نفس الماركة، ولو ما فيه نكمّل من الأحدث.
  Future<List<Product>> _related() async {
    var l = <Product>[];
    if (_p.brand.isNotEmpty) {
      l = await StoreApi.search(_p.brand).catchError((_) => <Product>[]);
    }
    if (l.where((e) => e.id != _p.id).length < 3) l = [...l, ...await StoreApi.latest()];
    final seen = <int>{_p.id};
    return [for (final e in l) if (e.available && seen.add(e.id)) e].take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    final desc = stripHtml(_p.description);
    final off = _p.discountPercent;
    final ready = _p.name.isNotEmpty;
    final top = MediaQuery.of(context).padding.top;
    final images = _p.images.isEmpty ? [_p.image] : _p.images;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          // ─── معرض الصور بعرض الشاشة
          Container(
            height: top + 390,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  top: top + 44,
                  bottom: 26,
                  child: PageView.builder(
                    itemCount: images.length,
                    onPageChanged: (i) => setState(() => _image = i),
                    itemBuilder: (_, i) => NetImage(images[i], padding: 20),
                  ),
                ),
                PositionedDirectional(
                  top: top + 7,
                  start: 16,
                  child: FloatCircle(icon: Ph.caretRight, onTap: () => Navigator.of(context).maybePop()),
                ),
                PositionedDirectional(
                  top: top + 7,
                  end: 16,
                  child: Row(
                    children: [
                      ListenableBuilder(
                        listenable: Cart.instance,
                        builder: (context, _) => Badge(
                          backgroundColor: BronzColors.sale,
                          textColor: Colors.white,
                          isLabelVisible: Cart.instance.count > 0,
                          label: Text('${Cart.instance.count}'),
                          child: FloatCircle(icon: Ph.handbag, onTap: _openCart),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FavButton(product: _p, size: 44),
                    ],
                  ),
                ),
                if (images.length > 1)
                  Positioned(
                    bottom: 14,
                    left: 0,
                    right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < images.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: i == _image ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: i == _image ? BronzColors.ink : const Color(0x33000000),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // ─── الاسم والسعر والكمية
          WhitePanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_p.brand.isNotEmpty) ...[
                  Text(_p.brand.toUpperCase(), style: const TextStyle(color: BronzColors.muted, fontSize: 12.5)),
                  const SizedBox(height: 4),
                ],
                if (ready)
                  Text(_p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.6))
                else
                  Container(
                    height: 22,
                    decoration: BoxDecoration(color: BronzColors.soft, borderRadius: BorderRadius.circular(6)),
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(
                            _p.price > 0 ? formatPrice(_p.price) : '',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                              color: off != null ? BronzColors.sale : BronzColors.ink,
                            ),
                          ),
                          if (_p.oldPrice != null)
                            Text(
                              formatPrice(_p.oldPrice!),
                              style: const TextStyle(
                                fontSize: 13.5,
                                color: BronzColors.muted,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                          if (off != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration:
                                  BoxDecoration(color: BronzColors.sale, borderRadius: BorderRadius.circular(10)),
                              child: Text('-$off%',
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    ),
                    if (_p.available) QtyStepper(value: _qty, onChanged: (v) => setState(() => _qty = v)),
                  ],
                ),
                if (_p.price >= 99) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(color: BronzColors.soft, borderRadius: BorderRadius.circular(14)),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '4 دفعات بقيمة ${formatPrice(_p.price / 4)} بدون فوائد',
                            style: const TextStyle(fontSize: 12.5),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text('tamara', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          const PerksBar(),
          const SizedBox(height: 14),
          const SectionHeader(title: 'عن المنتج'),
          WhitePanel(
            child: desc.isNotEmpty
                ? _Description(text: desc)
                : _loadingDetails
                    ? Column(
                        children: List.generate(
                          4,
                          (i) => Container(
                            height: 12,
                            margin: const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(color: BronzColors.soft, borderRadius: BorderRadius.circular(6)),
                          ),
                        ),
                      )
                    : const Text('لا يوجد وصف لهذا المنتج', style: TextStyle(color: BronzColors.muted)),
          ),
          const SizedBox(height: 14),
          if (!_loadingDetails) ProductRail(title: 'يعجبك أيضًا', loader: _related),
        ],
      ),
      // ─── شريط الشراء الثابت
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, -4))],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: _p.available ? [
                Expanded(
                  child: FilledButton(
                    onPressed: _p.available && _p.price > 0 ? _add : null,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _justAdded
                          ? Row(
                              key: const ValueKey('added'),
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(PhosphorIcons.check(PhosphorIconsStyle.bold), size: 18, color: Colors.white),
                                const SizedBox(width: 6),
                                const Text('تمت الإضافة'),
                              ],
                            )
                          : Text(
                              _p.available
                                  ? (_p.price > 0 ? 'أضف للسلة · ${formatPrice(_p.price * _qty)}' : 'أضف للسلة')
                                  : 'نفدت الكمية',
                              key: const ValueKey('add'),
                            ),
                    ),
                  ),
                ),
              ] : [Expanded(child: _notifyButton())],
            ),
          ),
        ),
      ),
    );
  }
}

/// الوصف — يُختصر لو طويل، مع زر «اقرأ المزيد».
class _Description extends StatefulWidget {
  final String text;
  const _Description({required this.text});

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final long = widget.text.length > 420;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.text,
          maxLines: long && !_open ? 9 : null,
          overflow: long && !_open ? TextOverflow.ellipsis : null,
          style: const TextStyle(fontSize: 13.5, height: 1.9, color: Color(0xFF3A3A3A)),
        ),
        if (long)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => setState(() => _open = !_open),
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_open ? 'أقل' : 'اقرأ المزيد',
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
            ),
          ),
      ],
    );
  }
}
