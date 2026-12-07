import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/mercado_pago_service.dart';
import '../../core/utils/responsive_layout.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/mercado_pago_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/subscription_provider.dart';
import '../../widgets/mercado_pago_sandbox_dialog.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatelessWidget {
  final bool isSubscription;

  const CheckoutScreen({super.key, required this.isSubscription});

  static const Color mpBlue = Color(0xFF009EE3);
  static const Color mpDarkBlue = Color(0xFF002D5E);
  static const Color mpGreen = Color(0xFF00A650);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => MercadoPagoProvider(),
      child: _MercadoPagoCheckoutView(isSubscription: isSubscription),
    );
  }
}

class _MercadoPagoCheckoutView extends StatelessWidget {
  final bool isSubscription;

  const _MercadoPagoCheckoutView({required this.isSubscription});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final subscription = context.watch<SubscriptionProvider>();
    final auth = context.watch<AuthProvider>();
    final mp = context.watch<MercadoPagoProvider>();

    final double totalMxn = isSubscription ? subscription.currentPlanPrice : cart.total;
    final String conceptTitle = isSubscription
        ? 'Membresía ${subscription.selectedPlan.name} (${subscription.billingCycle == BillingCycle.monthly ? "Mensual" : "Anual"})'
        : 'FitPulse Pro Shop (${cart.totalItemsCount} ${cart.totalItemsCount == 1 ? "artículo" : "artículos"})';

    // Registrar callback de registro automático cuando el usuario regresa desde Mercado Pago
    mp.onAutoApproved = (result) async {
      if (!context.mounted) return;
      await _finalizeAndNavigate(
        context,
        mpResult: result,
        auth: auth,
        cart: cart,
        subscription: subscription,
      );
    };

    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: CheckoutScreen.mpDarkBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: CheckoutScreen.mpBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.handshake_outlined, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
            const Text(
              'Mercado Pago',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              mp.hasLiveSandboxToken ? Icons.verified_outlined : Icons.vpn_key_outlined,
              color: mp.hasLiveSandboxToken ? const Color(0xFF69F0AE) : Colors.white,
            ),
            tooltip: 'Credenciales Mercado Pago Developers',
            onPressed: () async {
              final ok = await showMercadoPagoSandboxDialog(context);
              if (ok == true) {
                await mp.refreshSandboxTokenStatus();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          children: [
            isHorizontal
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 10, 20),
                          child: _buildSummaryCard(context, cart, subscription, conceptTitle, totalMxn),
                        ),
                      ),
                      const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
                      Expanded(
                        flex: 5,
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(10, 16, 20, 20),
                          child: _buildPaymentActionColumn(
                            context,
                            mp,
                            auth,
                            cart,
                            subscription,
                            conceptTitle,
                            totalMxn,
                          ),
                        ),
                      ),
                    ],
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSummaryCard(context, cart, subscription, conceptTitle, totalMxn),
                        const SizedBox(height: 20),
                        _buildPaymentActionColumn(
                          context,
                          mp,
                          auth,
                          cart,
                          subscription,
                          conceptTitle,
                          totalMxn,
                        ),
                      ],
                    ),
                  ),

            if (mp.isLoading || mp.isVerifying) _buildLoadingOverlay(mp),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(
    BuildContext context,
    CartProvider cart,
    SubscriptionProvider subscription,
    String conceptTitle,
    double totalMxn,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [CheckoutScreen.mpDarkBlue, Color(0xFF004C8C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: CheckoutScreen.mpBlue.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.receipt_long, color: CheckoutScreen.mpBlue, size: 18),
              const SizedBox(width: 8),
              const Text(
                'RESUMEN DE TU PEDIDO',
                style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: CheckoutScreen.mpGreen.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: CheckoutScreen.mpGreen),
                ),
                child: const Text(
                  'MXN',
                  style: TextStyle(color: Color(0xFF69F0AE), fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            conceptTitle,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
          ),
          const SizedBox(height: 12),

          // Desglose exacto de artículos o beneficios de suscripción
          if (!isSubscription) ...[
            ...cart.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity}x ${item.product.name}',
                        style: const TextStyle(color: Colors.white70, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '\$${item.totalPrice.toStringAsFixed(2)} MXN',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
            if (cart.discountAmount > 0) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Cupón ${cart.appliedCouponCode}', style: const TextStyle(color: Color(0xFF69F0AE), fontSize: 12)),
                  Text(
                    '-\$${cart.discountAmount.toStringAsFixed(2)} MXN',
                    style: const TextStyle(color: Color(0xFF69F0AE), fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Envío', style: TextStyle(color: Colors.white60, fontSize: 12)),
                Text(
                  cart.shippingCost == 0 ? 'GRATIS' : '\$${cart.shippingCost.toStringAsFixed(2)} MXN',
                  style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ] else ...[
            Text(
              subscription.selectedPlan.tagline,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
            const SizedBox(height: 8),
            ...subscription.selectedPlan.benefits.take(3).map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Color(0xFF69F0AE), size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(b, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                        ),
                      ],
                    ),
                  ),
                ),
          ],

          const Divider(height: 24, color: Colors.white24),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'TOTAL A PAGAR',
                style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold),
              ),
              Text(
                '\$${totalMxn.toStringAsFixed(2)} MXN',
                style: const TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentActionColumn(
    BuildContext context,
    MercadoPagoProvider mp,
    AuthProvider auth,
    CartProvider cart,
    SubscriptionProvider subscription,
    String conceptTitle,
    double totalMxn,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tarjeta informativa de Mercado Pago Checkout Pro
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: CheckoutScreen.mpBlue.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: CheckoutScreen.mpBlue.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.handshake_outlined, color: CheckoutScreen.mpBlue, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Pago Seguro con Mercado Pago',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Text(
                          mp.hasLiveSandboxToken
                              ? 'Pasarela oficial conectada y lista'
                              : 'Configura tu Access Token para continuar',
                          style: TextStyle(
                            color: mp.hasLiveSandboxToken ? CheckoutScreen.mpGreen : Colors.orangeAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Al continuar serás dirigido al portal oficial de Mercado Pago, donde podrás pagar con:',
                style: TextStyle(color: Colors.grey, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _methodChip(Icons.credit_card, 'Crédito y Débito'),
                  _methodChip(Icons.calendar_month, 'Meses Sin Intereses'),
                  _methodChip(Icons.account_balance_wallet, 'Cuenta Mercado Pago'),
                  _methodChip(Icons.storefront, 'Efectivo / OXXO'),
                  _methodChip(Icons.account_balance, 'SPEI'),
                ],
              ),
            ],
          ),
        ),

        if (mp.errorMessage != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.error),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(mp.errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 12)),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 18),

        // Si ya abrió Mercado Pago, mostramos el panel de confirmación automática + manual + copia para Incógnito
        if (mp.awaitingWebReturn)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CheckoutScreen.mpGreen.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: CheckoutScreen.mpGreen, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.hourglass_top, color: CheckoutScreen.mpGreen, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Esperando confirmación de Mercado Pago',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Al completar tu pago en Mercado Pago, regresa aquí y confirmaremos tu operación para registrarla en tu perfil y generar tu PDF.',
                  style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.4),
                ),
                const SizedBox(height: 14),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CheckoutScreen.mpGreen,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.verified, size: 20),
                  label: const Text(
                    'CONFIRMAR PAGO ACREDITADO',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
                  ),
                  onPressed: () => mp.verifyPaymentStatus(silentIfNotFound: false),
                ),
                const SizedBox(height: 10),
                if (mp.activePreference?.checkoutUrl != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: CheckoutScreen.mpBlue,
                      side: const BorderSide(color: CheckoutScreen.mpBlue),
                      minimumSize: const Size(double.infinity, 42),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text(
                      'COPIAR ENLACE (ABRIR EN INCÓGNITO)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: mp.activePreference!.checkoutUrl!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Enlace copiado. Pégalo en Chrome Incógnito para pagar con tu cuenta de prueba.'),
                          backgroundColor: CheckoutScreen.mpBlue,
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: mp.cancelWaiting,
                  child: const Text('Cancelar y generar un nuevo enlace', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ),
              ],
            ),
          )
        else
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: CheckoutScreen.mpBlue,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 56),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 4,
            ),
            icon: const Icon(Icons.handshake_outlined, size: 22),
            label: Text(
              mp.hasLiveSandboxToken
                  ? 'PAGAR \$${totalMxn.toStringAsFixed(2)} MXN CON MERCADO PAGO'
                  : 'CONECTAR MERCADO PAGO PARA PAGAR',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.3),
              textAlign: TextAlign.center,
            ),
            onPressed: mp.isLoading
                ? null
                : () async {
                    if (!mp.hasLiveSandboxToken) {
                      final ok = await showMercadoPagoSandboxDialog(context);
                      if (ok == true) {
                        await mp.refreshSandboxTokenStatus();
                      }
                      return;
                    }

                    final authenticated = await BiometricService().authenticate(
                      localizedReason: 'Autoriza tu pago de \$${totalMxn.toStringAsFixed(2)} MXN con Mercado Pago',
                    );
                    if (!authenticated) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Confirmación biométrica requerida para abrir Mercado Pago.'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                      return;
                    }

                    await mp.startMercadoPagoCheckout(
                      description: conceptTitle,
                      amountMxn: totalMxn,
                      cartItems: isSubscription ? null : cart.items,
                      isSubscription: isSubscription,
                    );
                  },
          ),

        const SizedBox(height: 16),

        // Sello Compra Protegida
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: CheckoutScreen.mpBlue.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: CheckoutScreen.mpBlue.withOpacity(0.25)),
          ),
          child: const Row(
            children: [
              Icon(Icons.shield_outlined, color: CheckoutScreen.mpBlue, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Compra Protegida por Mercado Pago. Tu recibo oficial y comprobante PDF se guardarán automáticamente en tu perfil.',
                  style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.3),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _methodChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: CheckoutScreen.mpBlue),
          const SizedBox(width: 5),
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildLoadingOverlay(MercadoPagoProvider mp) {
    return Container(
      color: Colors.black.withOpacity(0.78),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: CheckoutScreen.mpBlue, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: CheckoutScreen.mpBlue, strokeWidth: 3.5),
              const SizedBox(height: 16),
              const Text(
                'Mercado Pago',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                mp.statusMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _finalizeAndNavigate(
    BuildContext context, {
    required MercadoPagoPaymentResult mpResult,
    required AuthProvider auth,
    required CartProvider cart,
    required SubscriptionProvider subscription,
  }) async {
    OrderModel? savedOrder;

    if (isSubscription) {
      savedOrder = await subscription.subscribe(
        authProvider: auth,
        cardLast4: mpResult.cardLast4,
        cardBrand: mpResult.cardBrand,
        mercadoPagoOperationId: mpResult.operationId,
        mercadoPagoPreferenceId: mpResult.preferenceId,
        authorizationCode: mpResult.authorizationCode,
        paymentMethodLabel: mpResult.paymentMethodLabel,
        installments: mpResult.installments,
        amountMxn: mpResult.amountMxn,
        isSandboxReal: true,
      );
      if (savedOrder != null && context.mounted) {
        context.read<NotificationProvider>().triggerMockNotification(
              '⭐ ¡Suscripción Activada con Mercado Pago!',
              'Operación #${mpResult.operationId} por \$${mpResult.amountMxn.toStringAsFixed(2)} MXN aprobada.',
            );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderSuccessScreen(
              orderId: savedOrder!.id,
              amount: mpResult.amountMxn,
              isSubscription: true,
              subscriptionPlanName: subscription.selectedPlan.name,
              mpOperationId: mpResult.operationId,
              mpPaymentMethod: mpResult.paymentMethodLabel,
              mpAuthCode: mpResult.authorizationCode,
              order: savedOrder,
            ),
          ),
        );
      }
    } else {
      savedOrder = await cart.processOrder(
        userId: auth.currentUser?.uid ?? 'guest_user',
        cardLast4: mpResult.cardLast4,
        cardBrand: mpResult.cardBrand,
        mercadoPagoOperationId: mpResult.operationId,
        mercadoPagoPreferenceId: mpResult.preferenceId,
        authorizationCode: mpResult.authorizationCode,
        paymentMethodLabel: mpResult.paymentMethodLabel,
        installments: mpResult.installments,
        amountMxn: mpResult.amountMxn,
        isSandboxReal: true,
      );
      if (savedOrder != null && context.mounted) {
        context.read<NotificationProvider>().triggerMockNotification(
              '🎉 ¡Pago Acreditado en Mercado Pago!',
              'Operación #${mpResult.operationId} por \$${mpResult.amountMxn.toStringAsFixed(2)} MXN aprobada.',
            );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderSuccessScreen(
              orderId: savedOrder!.id,
              amount: savedOrder.total,
              isSubscription: false,
              mpOperationId: mpResult.operationId,
              mpPaymentMethod: mpResult.paymentMethodLabel,
              mpAuthCode: mpResult.authorizationCode,
              order: savedOrder,
            ),
          ),
        );
      }
    }
  }
}
