import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/cart.dart';
import '../core/catalog.dart';
import '../core/product.dart';
import '../core/store_api.dart';
import '../core/theme.dart';
import '../core/util.dart';
import '../widgets/common.dart';
import '../widgets/product_rail.dart';
import '../widgets/v3.dart';
import 'checkout_screen.dart';
import 'gift_sheet.dart';

/// حد الشحن المجاني (ر.س).
const freeShippingFrom = 300.0;

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  /// اقتراحات خفيفة السعر تكمّل السلة.
  static Future<List<Product>> _extras() async {
    final l = await StoreApi.take((p) => StoreApi.byCategory(care.id, page: p), 40);
    return l.where((p) => p.available && p.price > 0 && p.price <= 80).take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    final cart = Cart.instance;
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: cart,
          builder: (context, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Row(
                  children: [
                    if (canPop) ...[
                      RoundIcon(icon: Ph.caretRight, onTap: () => Navigator.of(context).maybePop()),
                      const SizedBox(width: 12),
                    ],
                    const Text('السلة', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 10),
                    if (cart.count > 0)
                      Container(
                        constraints: const BoxConstraints(minWidth: 30),
                        height: 30,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                        child: Text('${cart.count}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                      )
                    else
                      const SizedBox(height: 44),
                  ],
                ),
              ),
              Expanded(
                child: cart.items.isEmpty
                    ? const EmptyView(icon: Ph.handbag, message: 'سلتك فاضية، أضف عطرك المفضل')
                    : ListView(
                        padding: const EdgeInsets.only(bottom: 20),
                        children: [
                          _ShippingBar(total: cart.goods.fold(0.0, (s, e) => s + e.price * e.qty)),
                          const SizedBox(height: 12),
                          for (final it in cart.items) ...[_CartRow(item: it), const SizedBox(height: 12)],
                          GiftBanner(
                            height: 125,
                            title: cart.hasGift ? 'الطلب بيوصل كهدية' : 'أرسله كهدية',
                            sub: cart.hasGift ? 'اضغط لتعديل البيانات' : 'تغليف من 70 ر.س',
                            onTap: () => GiftSheet.show(context),
                          ),
                          const SizedBox(height: 14),
                          const ProductRail(key: ValueKey('cart-extras'), title: 'كمّل سلتك', loader: _extras),
                        ],
                      ),
              ),
              if (cart.items.isNotEmpty) _CheckoutBar(total: cart.total),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShippingBar extends StatelessWidget {
  final double total;
  const _ShippingBar({required this.total});

  @override
  Widget build(BuildContext context) {
    final left = freeShippingFrom - total;
    final value = (total / freeShippingFrom).clamp(0.0, 1.0).toDouble();
    return WhitePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Ph.truck, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  left <= 0 ? 'مبروك، شحنك صار مجاني' : 'باقي لك ${formatPrice(left)} ويصير الشحن مجاني',
                  style: const TextStyle(fontSize: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              color: BronzColors.ink,
              backgroundColor: BronzColors.line,
            ),
          ),
        ],
      ),
    );
  }
}

class _CartRow extends StatelessWidget {
  final CartItem item;
  const _CartRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final cart = Cart.instance;
    final isGift = giftProductIds.contains(item.id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => cart.remove(item.id),
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 22),
          decoration: BoxDecoration(color: BronzColors.sale, borderRadius: BorderRadius.circular(BronzRadius.card)),
          child: const Icon(Ph.trash, color: Colors.white),
        ),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.card)),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 92,
                  height: 92,
                  child: NetImage(item.image, padding: 8, background: BronzColors.tile),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            cleanTitle(item.name),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, height: 1.55, fontWeight: FontWeight.w500),
                          ),
                        ),
                        GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => isGift ? cart.setGift(null, '') : cart.remove(item.id),
                          child: const Padding(
                            padding: EdgeInsetsDirectional.only(start: 10, bottom: 6),
                            child: Icon(Ph.trash, size: 20, color: BronzColors.muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatPrice(item.price * item.qty),
                            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                        if (isGift)
                          GestureDetector(
                            onTap: () => GiftSheet.show(context),
                            child: const Padding(
                              padding: EdgeInsets.all(5),
                              child: Icon(Ph.pencilSimple, size: 22),
                            ),
                          )
                        else
                          QtyStepper(value: item.qty, onChanged: (v) => cart.setQty(item.id, v)),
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

class _CheckoutBar extends StatelessWidget {
  final double total;
  const _CheckoutBar({required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 20, offset: Offset(0, -4))],
      ),
      padding: EdgeInsets.fromLTRB(16, 14, 16, 14 + (MediaQuery.paddingOf(context).bottom > 0 ? MediaQuery.paddingOf(context).bottom - 6 : 18)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('المجموع', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    Text(
                      'يرجع لمحفظتك ${formatPrice(total * 0.05)}',
                      style: const TextStyle(fontSize: 12, color: BronzColors.muted),
                    ),
                  ],
                ),
              ),
              Text(formatPrice(total), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CheckoutScreen())),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('إتمام الطلب'),
                SizedBox(width: 10),
                Icon(Ph.arrowLeft, size: 20, color: Colors.white),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
