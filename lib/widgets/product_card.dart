import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/cart.dart';
import '../core/favorites.dart';
import '../core/product.dart';
import '../core/remote_config.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../screens/cart_screen.dart';
import '../screens/product_screen.dart';
import 'common.dart';
import 'motion.dart';

/// موعد نهاية عرض المنتج: تاريخه الخاص في سلة إن كان قادمًا،
/// وإلا موعد نهاية حملة العروض من لوحة برونز (للمنتجات المخفّضة فقط).
DateTime? offerEnd(Product p) {
  final now = DateTime.now();
  if (p.saleEnd != null && p.saleEnd!.isAfter(now)) return p.saleEnd;
  final campaign = RemoteConfig.instance.config.value?.saleEnd;
  if ((p.discountPercent ?? 0) > 0 && campaign != null && campaign.isAfter(now)) return campaign;
  return null;
}

class ProductCard extends StatelessWidget {
  final Product product;
  final double? width;
  const ProductCard({super.key, required this.product, this.width});

  @override
  Widget build(BuildContext context) {
    final p = product;
    final off = p.discountPercent;
    final end = offerEnd(p);
    return SizedBox(
      width: width,
      child: Pressable(
        scale: 0.97,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => ProductScreen(product: p)),
        ),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.tile)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    NetImage(p.image, padding: 14),
                    if (!p.available)
                      const PositionedDirectional(top: 10, start: 8, child: _Pill('نفدت', BronzColors.faint))
                    else if (off != null)
                      PositionedDirectional(top: 10, start: 8, child: _Pill('-$off%', BronzColors.sale)),
                    if (p.available && end != null)
                      PositionedDirectional(bottom: 2, start: 8, child: _Countdown(end: end)),
                    PositionedDirectional(top: 8, end: 8, child: FavButton(product: p, size: 30)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 9),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.brand.isNotEmpty) SizedBox(
                      height: 17,
                      child: Text(
                        p.brand.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: BronzColors.muted, height: 1.4),
                      ),
                    ),
                    SizedBox(
                      height: 42,
                      child: Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, height: 1.6, fontWeight: FontWeight.w500),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 40,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (p.oldPrice != null)
                                  Text(
                                    formatPrice(p.oldPrice!).replaceAll(' ر.س', ''),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      height: 1.2,
                                      color: BronzColors.muted,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    formatPrice(p.price),
                                    style: TextStyle(
                                      fontSize: 15,
                                      height: 1.5,
                                      fontWeight: FontWeight.w700,
                                      color: off != null ? BronzColors.sale : BronzColors.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _QuickAdd(product: p),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// عدّاد «ينتهي بعد: 12:05:56» يتحدّث كل ثانية.
class _Countdown extends StatefulWidget {
  final DateTime end;
  const _Countdown({required this.end});

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  /// أكثر من يوم: «باقي 15 يوم · 03:05:56» — أقل من يوم: «ينتهي بعد: 03:05:56»
  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final clock = '${two(d.inHours % 24)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
    if (d.inDays >= 1) return 'باقي ${d.inDays} يوم · $clock';
    return 'ينتهي بعد: $clock';
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.end.difference(DateTime.now());
    if (left.isNegative) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 128),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: BronzColors.sale, borderRadius: BorderRadius.circular(8)),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            _fmt(left),
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color color;
  const _Pill(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
      child: Text(
        text,
        textDirection: TextDirection.ltr,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// زر المفضلة (قلب) — ينبض عند الضغط.
class FavButton extends StatelessWidget {
  final Product product;
  final double size;
  const FavButton({super.key, required this.product, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Favorites.instance,
      builder: (context, _) {
        final on = Favorites.instance.contains(product.id);
        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            Favorites.instance.toggle(product);
          },
          child: Container(
            width: size,
            height: size,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 1))],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (c, a) => ScaleTransition(
                scale: Tween(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.elasticOut)),
                child: c,
              ),
              child: Icon(
                on ? PhosphorIcons.heart(PhosphorIconsStyle.fill) : PhosphorIcons.heart(),
                key: ValueKey(on),
                size: size * 0.5,
                color: BronzColors.ink,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _QuickAdd extends StatelessWidget {
  final Product product;
  const _QuickAdd({required this.product});

  @override
  Widget build(BuildContext context) {
    final enabled = product.available;
    return Pressable(
      scale: 0.85,
      onTap: !enabled
          ? null
          : () {
              Cart.instance.add(product);
              showBronzToast(
                context,
                'أُضيف إلى السلة',
                actionLabel: 'السلة',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const CartScreen()),
                ),
              );
            },
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? BronzColors.ink : const Color(0xFFD6D6D3),
          shape: BoxShape.circle,
        ),
        // علامة + مرسومة بخطين (متمركزة تمامًا — أيقونة الخط كانت مزاحة لليسار)
        child: const _PlusMark(size: 13, thickness: 1.8, color: Colors.white),
      ),
    );
  }
}

/// علامة + متمركزة بدقة (خطان متعامدان) بدل أيقونة الخط.
class _PlusMark extends StatelessWidget {
  final double size;
  final double thickness;
  final Color color;
  const _PlusMark({required this.size, required this.thickness, required this.color});

  @override
  Widget build(BuildContext context) {
    final bar = BorderRadius.circular(thickness);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(width: size, height: thickness, decoration: BoxDecoration(color: color, borderRadius: bar)),
          Container(width: thickness, height: size, decoration: BoxDecoration(color: color, borderRadius: bar)),
        ],
      ),
    );
  }
}
