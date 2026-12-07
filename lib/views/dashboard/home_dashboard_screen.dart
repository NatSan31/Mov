import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sensor_provider.dart';
import '../../providers/products_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/cached_network_image_wrapper.dart';
import '../../widgets/ui_innovation/fitness_pulse_radar.dart';
import '../../widgets/ui_innovation/glass_membership_card.dart';
import '../notifications/notification_topics_screen.dart';
import '../admin/add_product_screen.dart';
import '../shop/product_detail_screen.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final productsProvider = context.watch<ProductsProvider>();
    final user = authProvider.currentUser;
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    final membershipWidget = user != null
        ? GlassMembershipCard(user: user)
        : Container(
            height: 180,
            decoration: BoxDecoration(
              color: AppColors.darkCard,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Center(child: Text('Cargando información del atleta...')),
          );

    final radarWidget = Consumer<SensorProvider>(
      builder: (context, sensor, _) {
        return FitnessPulseRadar(
          intensity: sensor.motionIntensity,
          steps: sensor.stepsSimulated,
        );
      },
    );

    final shakeBanner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.15),
            AppColors.secondary.withOpacity(0.15),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          const Icon(Icons.screen_rotation, color: AppColors.secondary, size: 26),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '¡Agita tu dispositivo para ganar!',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                SizedBox(height: 2),
                Text(
                  'El acelerómetro detectará el movimiento y desbloqueará un cupón exclusivo.',
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              context.read<SensorProvider>().triggerShakeReward();
            },
            child: const Text('PROBAR', style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AddProductScreen()),
            );
          },
          child: Row(
            children: [
              CachedImageWrapper(
                imageUrl: user?.photoUrl ?? '',
                width: 38,
                height: 38,
                borderRadius: BorderRadius.circular(19),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'HOLA DE NUEVO',
                      style: TextStyle(fontSize: 10, color: Colors.grey, letterSpacing: 1),
                    ),
                    Text(
                      user?.displayName ?? 'Atleta FitPulse',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Canales y Notificaciones',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationTopicsScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.send_to_mobile, color: AppColors.secondary),
            tooltip: 'Enviar Alerta de Prueba',
            onPressed: () {
              context.read<NotificationProvider>().triggerMockNotification(
                    '¡Flash Sale en FitPulse Pro Shop!',
                    'Agita tu teléfono con el acelerómetro para desbloquear 15% OFF en Whey Isolate.',
                  );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          productsProvider.loadProducts();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: isHorizontal ? 24 : 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Diseño adaptativo: 2 columnas lado a lado en modo horizontal, apilado en vertical
              if (isHorizontal)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 5,
                      child: Column(
                        children: [
                          membershipWidget,
                          const SizedBox(height: 16),
                          shakeBanner,
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      flex: 5,
                      child: radarWidget,
                    ),
                  ],
                )
              else ...[
                membershipWidget,
                const SizedBox(height: 20),
                radarWidget,
                const SizedBox(height: 24),
                shakeBanner,
              ],

              const SizedBox(height: 24),

              // Catálogo Rápido de Suplementos Destacados
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'DESTACADOS DE PRO SHOP',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      color: Colors.grey,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      context.read<NavigationProvider>().setIndex(1);
                    },
                    child: const Text('Ver Todo', style: TextStyle(color: AppColors.primaryLight)),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              SizedBox(
                height: isHorizontal ? 195 : 220,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: productsProvider.products.take(6).length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final product = productsProvider.products[index];
                    return GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)),
                        );
                      },
                      child: Container(
                        width: isHorizontal ? 185 : 160,
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: CachedImageWrapper(
                                imageUrl: product.imageUrl,
                                width: double.infinity,
                                borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    product.name,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '\$${product.price.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          color: AppColors.secondary,
                                          fontWeight: FontWeight.w900,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const Icon(Icons.star, color: AppColors.accent, size: 14),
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
                ),
              ),

              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}
