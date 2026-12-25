import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../core/favorites.dart';
import '../widgets/common.dart';
import '../widgets/product_card.dart';
import 'category_screen.dart';

/// المفضلة.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const BronzHeader(title: 'المفضلة'),
            Expanded(
              child: ListenableBuilder(
                listenable: Favorites.instance,
                builder: (context, _) {
                  final favs = Favorites.instance.items;
                  if (favs.isEmpty) {
                    return const EmptyView(icon: Ph.heart, message: 'اضغط القلب على أي منتج يعجبك ويظهر هنا');
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: favs.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      mainAxisExtent: 272,
                    ),
                    itemBuilder: (_, i) => ProductCard(product: favs[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
