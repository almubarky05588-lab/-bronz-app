import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/product.dart';
import '../core/theme.dart';
import 'product_card.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onMore;
  const SectionHeader({super.key, required this.title, this.onMore});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ),
          if (onMore != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onMore,
              child: Row(
                children: [
                  const Text('عرض الكل', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500)),
                  const SizedBox(width: 10),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(color: BronzColors.ink, shape: BoxShape.circle),
                    child: const Icon(Ph.arrowLeft, size: 16, color: Colors.white),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// صف منتجات — أفقي أو شبكة عمودين — يختفي كاملًا (مع عنوانه) إذا لم يكن فيه منتجات.
class ProductRail extends StatefulWidget {
  final String title;
  final Future<List<Product>> Function() loader;
  final VoidCallback? onMore;
  final bool grid;
  final int? limit;
  const ProductRail({
    super.key,
    required this.title,
    required this.loader,
    this.onMore,
    this.grid = false,
    this.limit,
  });

  @override
  State<ProductRail> createState() => _ProductRailState();
}

class _ProductRailState extends State<ProductRail> {
  late Future<List<Product>> _future = widget.loader();

  static const _gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    mainAxisExtent: 272,
  );

  Widget _placeholder() => Container(
        width: 158,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(BronzRadius.tile)),
      );

  Widget _retry() => Center(
        child: TextButton(
          onPressed: () => setState(() => _future = widget.loader()),
          child: const Text('تعذّر التحميل — إعادة المحاولة'),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: _future,
      builder: (context, s) {
        final loading = s.connectionState != ConnectionState.done;
        var list = s.data ?? const <Product>[];
        if (widget.limit != null && list.length > widget.limit!) list = list.sublist(0, widget.limit!);
        if (!loading && !s.hasError && list.isEmpty) return const SizedBox.shrink();

        final Widget body;
        if (widget.grid) {
          body = s.hasError && !loading
              ? SizedBox(height: 120, child: _retry())
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: _gridDelegate,
                  itemCount: loading ? 4 : list.length,
                  itemBuilder: (_, i) => loading ? _placeholder() : ProductCard(product: list[i]),
                );
        } else {
          body = SizedBox(
            height: 268,
            child: loading
                ? ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: 3,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, __) => _placeholder(),
                  )
                : s.hasError
                    ? _retry()
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => ProductCard(product: list[i], width: 158),
                      ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [SectionHeader(title: widget.title, onMore: widget.onMore), body],
        );
      },
    );
  }
}
