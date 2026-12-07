import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../providers/auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../core/services/firebase_service.dart';
import '../../core/services/mercado_pago_service.dart';
import '../../core/services/pdf_receipt_service.dart';
import '../../models/order_model.dart';
import '../../widgets/cached_network_image_wrapper.dart';
import '../../widgets/mercado_pago_sandbox_dialog.dart';
import '../auth/login_screen.dart';
import '../notifications/notification_topics_screen.dart';
import '../orders/order_detail_screen.dart';
import '../orders/orders_history_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final user = authProvider.currentUser;
    final isEmailAccount = user?.canEditProfilePhoto ?? false;
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    final identityCard = Column(
      children: [
        Center(
          child: Stack(
            children: [
              GestureDetector(
                onTap: () {
                  if (user?.photoUrl != null && user!.photoUrl.isNotEmpty) {
                    _showLargePhotoDialog(context, user.photoUrl, user.displayName);
                  }
                },
                child: Tooltip(
                  message: 'Toca para previsualizar en grande',
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: user?.subscriptionTier == 'black_vip'
                            ? AppColors.accent
                            : AppColors.primary,
                        width: 3.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withOpacity(0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: authProvider.isLoading
                        ? const SizedBox(
                            width: 96,
                            height: 96,
                            child: Center(
                              child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3),
                            ),
                          )
                        : CachedImageWrapper(
                            imageUrl: user?.photoUrl ?? '',
                            width: isHorizontal ? 92 : 106,
                            height: isHorizontal ? 92 : 106,
                            borderRadius: BorderRadius.circular(53),
                          ),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: () {
                    if (!isEmailAccount) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Las cuentas vinculadas con Google o GitHub gestionan su foto desde su plataforma original.',
                          ),
                          backgroundColor: AppColors.warning,
                          duration: Duration(seconds: 4),
                        ),
                      );
                    } else {
                      _showPhotoPickerSheet(context, authProvider);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: isEmailAccount ? AppColors.primary : Colors.grey.shade700,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(
                      isEmailAccount ? Icons.camera_alt : Icons.lock,
                      color: Colors.white,
                      size: 17,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          user?.displayName ?? 'Atleta FitPulse',
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          user?.email ?? '',
          style: const TextStyle(color: Colors.grey, fontSize: 13),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: user?.authProvider == 'google.com'
                ? Colors.red.withOpacity(0.15)
                : user?.authProvider == 'github.com'
                    ? Colors.purple.withOpacity(0.15)
                    : AppColors.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: user?.authProvider == 'google.com'
                  ? Colors.redAccent
                  : user?.authProvider == 'github.com'
                      ? Colors.purpleAccent
                      : AppColors.primary,
              width: 1,
            ),
          ),
          child: Text(
            'Acceso: ${user?.authProvider.toUpperCase() ?? "EMAIL"}',
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );

    final settingsCard = Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.notifications_active_outlined, color: AppColors.primaryLight),
            title: const Text('Notificaciones y Alertas'),
            subtitle: const Text('Gestionar preferencias y avisos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationTopicsScreen()),
              );
            },
          ),
          const Divider(height: 1, indent: 56, color: Colors.white12),
          ListTile(
            leading: const Icon(Icons.palette_outlined, color: AppColors.secondary),
            title: const Text('Tema de la Aplicación'),
            subtitle: Text(themeProvider.isDarkMode ? 'Modo Oscuro Activo' : 'Modo Claro Activo'),
            trailing: Switch(
              value: themeProvider.isDarkMode,
              activeColor: AppColors.primary,
              onChanged: (_) => themeProvider.toggleTheme(),
            ),
          ),
          const Divider(height: 1, indent: 56, color: Colors.white12),
          ListTile(
            leading: const Icon(Icons.code, color: Colors.purpleAccent),
            title: const Text('Cuenta de GitHub'),
            subtitle: Text(
              authProvider.isGitHubLinked
                  ? 'Vinculada • Inicia sesión en un toque'
                  : 'Vincular para entrar también con GitHub',
            ),
            trailing: authProvider.isGitHubLinked
                ? const Icon(Icons.check_circle, color: AppColors.secondary, size: 20)
                : const Icon(Icons.link, color: Colors.purpleAccent),
            onTap: authProvider.isGitHubLinked
                ? null
                : () async {
                    final ok = await authProvider.linkGitHubFromProfile();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? (authProvider.successMessage ?? 'Cuenta de GitHub vinculada.')
                                : (authProvider.errorMessage ?? 'No se pudo vincular GitHub.'),
                          ),
                          backgroundColor: ok ? AppColors.secondary : AppColors.error,
                        ),
                      );
                    }
                  },
          ),
          const Divider(height: 1, indent: 56, color: Colors.white12),
          ListTile(
            leading: const Icon(Icons.verified_user_outlined, color: AppColors.accent),
            title: const Text('Verificación de Correo'),
            subtitle: Text(user?.emailVerified == true ? 'Cuenta Verificada Oficial' : 'Pendiente'),
            trailing: Icon(
              user?.emailVerified == true ? Icons.check_circle : Icons.warning,
              color: user?.emailVerified == true ? AppColors.secondary : AppColors.warning,
              size: 20,
            ),
          ),
          const Divider(height: 1, indent: 56, color: Colors.white12),
          ListTile(
            leading: const Icon(Icons.fitness_center_outlined, color: Colors.blueAccent),
            title: const Text('Membresía Activa'),
            subtitle: Text((user?.subscriptionTier ?? 'Smart Basic').toUpperCase()),
          ),
          const Divider(height: 1, indent: 56, color: Colors.white12),
          ListTile(
            leading: const Icon(Icons.handshake_outlined, color: Color(0xFF009EE3)),
            title: const Text('Mercado Pago Developers'),
            subtitle: const Text('Configurar Sandbox y ver transacciones'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showMercadoPagoSandboxDialog(context),
          ),
        ],
      ),
    );

    final ordersSection = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Text(
                'MIS COMPRAS & COMPROBANTES',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                  color: Colors.grey,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Sincronizar pagos de Mercado Pago',
                  icon: const Icon(Icons.sync, size: 18, color: Color(0xFF00A650)),
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  onPressed: () async {
                    final uid = user?.uid ?? '';
                    final imported = await MercadoPagoService().syncMercadoPagoPaymentsToUserProfile(uid);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            imported > 0
                                ? '✅ Se sincronizaron $imported pagos nuevos de Mercado Pago en tu perfil.'
                                : 'Tu historial ya está al día con Mercado Pago.',
                          ),
                          backgroundColor: const Color(0xFF00A650),
                        ),
                      );
                    }
                  },
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const OrdersHistoryScreen()),
                    );
                  },
                  icon: const Icon(Icons.open_in_new, size: 14, color: Color(0xFF009EE3)),
                  label: const Text(
                    'Ver todas',
                    style: TextStyle(color: Color(0xFF009EE3), fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        StreamBuilder<List<OrderModel>>(
          stream: FirebaseService().streamUserOrders(user?.uid ?? ''),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(12.0),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }

            final orders = snapshot.data ?? [];
            if (orders.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.receipt_long, color: Colors.grey),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Aún no has realizado compras. Adquiere productos o membresías para consultar detalles y descargar recibos PDF.',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF009EE3),
                        side: const BorderSide(color: Color(0xFF009EE3)),
                        minimumSize: const Size(double.infinity, 40),
                      ),
                      icon: const Icon(Icons.cloud_sync_outlined, size: 16),
                      label: const Text('ABRIR PANEL DE TRANSACCIONES MP', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const OrdersHistoryScreen()),
                        );
                      },
                    ),
                  ],
                ),
              );
            }

            final totalMxn = orders.fold<double>(0.0, (s, o) => s + o.effectiveAmountMxn);
            final previewOrders = orders.take(4).toList();

            return Column(
              children: [
                // Resumen rápido interactivo de compras
                InkWell(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const OrdersHistoryScreen()),
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF009EE3).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF009EE3).withOpacity(0.35)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.analytics_outlined, color: Color(0xFF009EE3), size: 20),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${orders.length} ${orders.length == 1 ? "compra registrada" : "compras registradas"}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                ),
                                Text(
                                  'Total invertido: \$${totalMxn.toStringAsFixed(2)} MXN',
                                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const Icon(Icons.chevron_right, color: Color(0xFF009EE3)),
                      ],
                    ),
                  ),
                ),

                // Tarjetas interactivas de cada compra (ver detalle + botón directo PDF)
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: previewOrders.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final order = previewOrders[idx];
                    final firstTitle = order.items.isNotEmpty
                        ? order.items.first.product.name
                        : (order.isSubscription ? 'Membresía FitPulse' : 'Pedido #${order.displayOperationId}');

                    return InkWell(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => OrderDetailScreen(order: order)),
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.secondary.withOpacity(0.35)),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: (order.isSubscription ? AppColors.primary : const Color(0xFF009EE3))
                                    .withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                order.isSubscription ? Icons.card_membership : Icons.local_shipping_outlined,
                                color: order.isSubscription ? AppColors.primary : const Color(0xFF009EE3),
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    firstTitle,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Op #${order.displayOperationId} • ${order.paymentCardBrand} •••• ${order.paymentLast4}',
                                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.green.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          '\$${order.effectiveAmountMxn.toStringAsFixed(0)} MXN',
                                          style: const TextStyle(
                                            color: Colors.greenAccent,
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text(
                                        'Toca para detalle',
                                        style: TextStyle(color: Color(0xFF009EE3), fontSize: 10, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Descargar PDF',
                              icon: const Icon(Icons.picture_as_pdf, color: AppColors.primaryLight, size: 22),
                              onPressed: () {
                                PdfReceiptService().openPdfPreviewScreen(
                                  context,
                                  order: order,
                                  buyerName: user?.displayName ?? 'Atleta FitPulse',
                                  buyerEmail: user?.email ?? 'cliente@fitpulse.club',
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                if (orders.length > 4) ...[
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const OrdersHistoryScreen()),
                      );
                    },
                    child: Text(
                      'Ver las ${orders.length} compras y filtros completos →',
                      style: const TextStyle(color: Color(0xFF009EE3), fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );

    final logoutButton = OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.error,
        side: const BorderSide(color: AppColors.error),
        minimumSize: const Size(double.infinity, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: const Icon(Icons.logout, size: 20),
      label: const Text('CERRAR SESIÓN', style: TextStyle(fontWeight: FontWeight.bold)),
      onPressed: () async {
        await authProvider.signOut();
        if (context.mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
            (route) => false,
          );
        }
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil de Atleta'),
        actions: [
          IconButton(
            icon: Icon(themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode),
            tooltip: 'Cambiar Modo Claro / Oscuro',
            onPressed: () => themeProvider.toggleTheme(),
          ),
        ],
      ),
      body: isHorizontal
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 4,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        identityCard,
                        const SizedBox(height: 22),
                        logoutButton,
                      ],
                    ),
                  ),
                ),
                const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
                Expanded(
                  flex: 6,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        settingsCard,
                        const SizedBox(height: 20),
                        ordersSection,
                      ],
                    ),
                  ),
                ),
              ],
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  identityCard,
                  const SizedBox(height: 24),
                  settingsCard,
                  const SizedBox(height: 24),
                  ordersSection,
                  const SizedBox(height: 28),
                  logoutButton,
                ],
              ),
            ),
    );
  }

  void _showLargePhotoDialog(BuildContext context, String imageUrl, String name) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.darkSurface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.primary, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.8),
                      blurRadius: 24,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Column(
                    children: [
                      CachedImageWrapper(
                        imageUrl: imageUrl,
                        width: 260,
                        height: 260,
                        fit: BoxFit.cover,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                name,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white70),
                              onPressed: () => Navigator.of(ctx).pop(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPhotoPickerSheet(BuildContext context, AuthProvider authProvider) {
    final picker = ImagePicker();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.darkSurface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Actualizar Foto de Perfil',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Elige una nueva foto para actualizar tu imagen de atleta.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.photo_camera, color: AppColors.primary),
                  title: const Text('Tomar Foto con la Cámara', style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Captura tu foto con la cámara del teléfono', style: TextStyle(color: Colors.grey)),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    try {
                      final XFile? photo = await picker.pickImage(
                        source: ImageSource.camera,
                        maxWidth: 800,
                        maxHeight: 800,
                        imageQuality: 85,
                      );
                      if (photo != null) {
                        final file = File(photo.path);
                        final success = await authProvider.updateProfilePhoto(file);
                        if (context.mounted && success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('✅ Foto de perfil actualizada con éxito'),
                              backgroundColor: AppColors.secondary,
                            ),
                          );
                        }
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al subir foto: $e'), backgroundColor: AppColors.error),
                        );
                      }
                    }
                  },
                ),
                const Divider(color: Colors.white12),
                ListTile(
                  leading: const Icon(Icons.photo_library, color: AppColors.secondary),
                  title: const Text('Elegir de la Galería', style: TextStyle(color: Colors.white)),
                  subtitle: const Text('Selecciona una imagen guardada en tu dispositivo', style: TextStyle(color: Colors.grey)),
                  onTap: () async {
                    Navigator.of(ctx).pop();
                    try {
                      final XFile? image = await picker.pickImage(
                        source: ImageSource.gallery,
                        maxWidth: 800,
                        maxHeight: 800,
                        imageQuality: 85,
                      );
                      if (image != null) {
                        final file = File(image.path);
                        final success = await authProvider.updateProfilePhoto(file);
                        if (context.mounted && success) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('✅ Foto de perfil actualizada con éxito'),
                              backgroundColor: AppColors.secondary,
                            ),
                          );
                        }
                      }
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error al subir foto: $e'), backgroundColor: AppColors.error),
                        );
                      }
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
