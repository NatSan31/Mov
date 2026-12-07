import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/global_notification_listener.dart';
import '../dashboard/home_dashboard_screen.dart';
import '../shop/products_catalog_screen.dart';
import '../subscriptions/subscription_plans_screen.dart';
import '../map/gym_locations_screen.dart';
import '../profile/profile_screen.dart';
import '../shop/cart_screen.dart';

class MainNavigationScreen extends StatelessWidget {
  const MainNavigationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final navProvider = context.watch<NavigationProvider>();
    final cartProvider = context.watch<CartProvider>();

    final screens = const [
      HomeDashboardScreen(),
      ProductsCatalogScreen(),
      SubscriptionPlansScreen(),
      GymLocationsScreen(),
      ProfileScreen(),
    ];

    return GlobalAppOverlayListener(
      child: ResponsiveLayout(
        // VERSIÓN VERTICAL (PORTRAIT): BottomNavigationBar inferior
        mobile: Scaffold(
          body: screens[navProvider.currentIndex],
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: navProvider.currentIndex,
            onTap: (index) => navProvider.setIndex(index),
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: 'Inicio',
              ),
              BottomNavigationBarItem(
                icon: Badge(
                  isLabelVisible: cartProvider.totalItemsCount > 0,
                  label: Text('${cartProvider.totalItemsCount}'),
                  backgroundColor: AppColors.primary,
                  child: const Icon(Icons.shopping_bag_outlined),
                ),
                activeIcon: const Icon(Icons.shopping_bag),
                label: 'Tienda',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.card_membership_outlined),
                activeIcon: Icon(Icons.card_membership),
                label: 'Planes',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.map_outlined),
                activeIcon: Icon(Icons.map),
                label: 'Sedes',
              ),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: 'Perfil',
              ),
            ],
          ),
        ),

        // VERSIÓN HORIZONTAL (LANDSCAPE) / TABLET / ESCRITORIO: Barra lateral adaptable sin overflow
        desktop: Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isCompactHeight = constraints.maxHeight < 460;
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: constraints.maxHeight),
                        child: IntrinsicHeight(
                          child: NavigationRail(
                            minWidth: isCompactHeight ? 68 : 80,
                            selectedIndex: navProvider.currentIndex,
                            onDestinationSelected: (index) => navProvider.setIndex(index),
                            labelType: NavigationRailLabelType.all,
                            selectedIconTheme: const IconThemeData(color: AppColors.primary),
                            selectedLabelTextStyle: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                            unselectedLabelTextStyle: const TextStyle(
                              color: Colors.grey,
                              fontSize: 10,
                            ),
                            leading: Padding(
                              padding: EdgeInsets.symmetric(vertical: isCompactHeight ? 8 : 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.bolt, color: AppColors.primary, size: 28),
                                  if (!isCompactHeight) ...[
                                    const SizedBox(height: 4),
                                    const Text(
                                      'FITPULSE',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            trailing: Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Padding(
                                  padding: EdgeInsets.only(bottom: isCompactHeight ? 8 : 16),
                                  child: IconButton(
                                    icon: Badge(
                                      isLabelVisible: cartProvider.totalItemsCount > 0,
                                      label: Text('${cartProvider.totalItemsCount}'),
                                      backgroundColor: AppColors.primary,
                                      child: const Icon(Icons.shopping_cart_outlined),
                                    ),
                                    tooltip: 'Ver Carrito',
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => const CartScreen()),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                            destinations: const [
                              NavigationRailDestination(
                                icon: Icon(Icons.dashboard_outlined, size: 22),
                                selectedIcon: Icon(Icons.dashboard, size: 22),
                                label: Text('Inicio'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.shopping_bag_outlined, size: 22),
                                selectedIcon: Icon(Icons.shopping_bag, size: 22),
                                label: Text('Tienda'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.card_membership_outlined, size: 22),
                                selectedIcon: Icon(Icons.card_membership, size: 22),
                                label: Text('Planes'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.map_outlined, size: 22),
                                selectedIcon: Icon(Icons.map, size: 22),
                                label: Text('Sedes'),
                              ),
                              NavigationRailDestination(
                                icon: Icon(Icons.person_outline, size: 22),
                                selectedIcon: Icon(Icons.person, size: 22),
                                label: Text('Perfil'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const VerticalDivider(thickness: 1, width: 1, color: Colors.white12),
                Expanded(
                  child: screens[navProvider.currentIndex],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
