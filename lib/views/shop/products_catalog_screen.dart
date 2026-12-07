import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../providers/products_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/cached_network_image_wrapper.dart';
import 'product_detail_screen.dart';
import 'cart_screen.dart';

class ProductsCatalogScreen extends StatelessWidget {
  const ProductsCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final productsProvider = context.watch<ProductsProvider>();
    final cartProvider = context.watch<CartProvider>();
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    final searchField = TextField(
      onChanged: (val) => productsProvider.setSearchQuery(val),
      decoration: InputDecoration(
        hintText: 'Buscar suplemento, accesorio o ropa...',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: productsProvider.searchQuery.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () => productsProvider.setSearchQuery(''),
              )
            : null,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
      ),
    );

    final categoriesRow = SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: isHorizontal ? 0 : 16),
        itemCount: productsProvider.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = productsProvider.categories[index];
          final isSelected = category == productsProvider.selectedCategory;
          return ChoiceChip(
            label: Text(category),
            selected: isSelected,
            selectedColor: AppColors.primary,
            labelStyle: TextStyle(
              color: isSelected ? Colors.white : null,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 12,
            ),
            onSelected: (_) => productsProvider.selectCategory(category),
          );
        },
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pro Shop Oficial'),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: cartProvider.totalItemsCount > 0,
              label: Text('${cartProvider.totalItemsCount}'),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // En modo horizontal combinamos buscador y categorías en una sola barra compacta
          if (isHorizontal)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Row(
                children: [
                  SizedBox(width: 240, child: searchField),
                  const SizedBox(width: 14),
                  Expanded(child: categoriesRow),
                ],
              ),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: searchField,
            ),
            categoriesRow,
            const SizedBox(height: 8),
          ],

          // Grid adaptativo (2 columnas en vertical, 3-4 columnas en horizontal)
          Expanded(
            child: productsProvider.products.isEmpty
                ? const Center(
                    child: Text('No se encontraron productos que coincidan.'),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final crossAxisCount = isHorizontal
                          ? (constraints.maxWidth / 200).floor().clamp(3, 4)
                          : 2;
                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: crossAxisCount,
                          childAspectRatio: isHorizontal ? 0.80 : 0.72,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                        ),
                        itemCount: productsProvider.products.length,
                        itemBuilder: (context, index) {
                          final product = productsProvider.products[index];
                          return GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(product: product),
                                ),
                              );
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Stack(
                                      children: [
                                        Positioned.fill(
                                          child: CachedImageWrapper(
                                            imageUrl: product.imageUrl,
                                            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                                          ),
                                        ),
                                        if (product.isFeatured)
                                          Positioned(
                                            top: 8,
                                            left: 8,
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary,
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              child: const Text(
                                                'TOP',
                                                style: TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product.category.toUpperCase(),
                                          style: const TextStyle(
                                            color: Colors.grey,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          product.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 6),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '\$${product.price.toStringAsFixed(2)}',
                                              style: const TextStyle(
                                                color: AppColors.secondary,
                                                fontWeight: FontWeight.w900,
                                                fontSize: 15,
                                              ),
                                            ),
                                            InkWell(
                                              onTap: () {
                                                cartProvider.addItem(product);
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(
                                                    content: Text('${product.name} agregado al carrito'),
                                                    duration: const Duration(seconds: 1),
                                                    backgroundColor: AppColors.secondary,
                                                  ),
                                                );
                                              },
                                              child: Container(
                                                padding: const EdgeInsets.all(6),
                                                decoration: const BoxDecoration(
                                                  color: AppColors.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                                child: const Icon(Icons.add, size: 17, color: Colors.white),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
