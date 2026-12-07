import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../models/product_model.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/cached_network_image_wrapper.dart';
import '../../widgets/custom_button.dart';
import 'cart_screen.dart';

class ProductDetailScreen extends StatelessWidget {
  final ProductModel product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final cartProvider = context.watch<CartProvider>();
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    final detailsContent = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                product.category.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primaryLight,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
            ),
            Row(
              children: [
                const Icon(Icons.star, color: AppColors.accent, size: 18),
                const SizedBox(width: 4),
                Text(
                  '${product.rating} (128 reseñas)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          product.name,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        Text(
          '\$${product.price.toStringAsFixed(2)} MXN',
          style: const TextStyle(
            color: AppColors.secondary,
            fontSize: 25,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 14),
        const Divider(color: Colors.white12),
        const SizedBox(height: 12),
        const Text(
          'DESCRIPCIÓN DEL PRODUCTO',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.description,
          style: const TextStyle(fontSize: 14, height: 1.55),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Icon(Icons.check_circle_outline, color: AppColors.secondary, size: 18),
            const SizedBox(width: 8),
            Text(
              'En stock disponible: ${product.stock} unidades',
              style: const TextStyle(color: Colors.grey, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Row(
          children: [
            Icon(Icons.local_shipping_outlined, color: AppColors.secondary, size: 18),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Envío exprés disponible a domicilio o retiro en sede',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    );

    final addToCartBar = Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        border: const Border(top: BorderSide(color: Colors.white12)),
      ),
      child: SafeArea(
        top: false,
        child: CustomButton(
          text: 'AGREGAR AL CARRITO',
          icon: Icons.add_shopping_cart,
          onPressed: () {
            cartProvider.addItem(product);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${product.name} agregado al carrito'),
                action: SnackBarAction(
                  label: 'IR AL CARRITO',
                  textColor: Colors.white,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const CartScreen()),
                    );
                  },
                ),
                backgroundColor: AppColors.secondary,
              ),
            );
          },
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: cartProvider.totalItemsCount > 0,
              label: Text('${cartProvider.totalItemsCount}'),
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
      body: isHorizontal
          ? Row(
              children: [
                // Mitad Izquierda: Imagen en gran formato
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: CachedImageWrapper(
                        imageUrl: product.imageUrl,
                        width: double.infinity,
                        height: double.infinity,
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
                // Mitad Derecha: Detalles + Botón de compra
                Expanded(
                  flex: 6,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: detailsContent,
                        ),
                      ),
                      addToCartBar,
                    ],
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 270,
                          width: double.infinity,
                          child: CachedImageWrapper(
                            imageUrl: product.imageUrl,
                            width: double.infinity,
                            height: 270,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: detailsContent,
                        ),
                      ],
                    ),
                  ),
                ),
                addToCartBar,
              ],
            ),
    );
  }
}
