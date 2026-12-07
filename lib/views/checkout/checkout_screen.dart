import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/mercado_pago_service.dart';
import '../../core/utils/credit_card_validator.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/mercado_pago_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/subscription_provider.dart';
import '../../models/order_model.dart';
import '../../widgets/custom_text_field.dart';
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
    final auth = context.read<AuthProvider>();

    return ChangeNotifierProvider(
      create: (_) => MercadoPagoProvider(
        initialEmail: auth.currentUser?.email,
        initialHolder: auth.currentUser?.displayName,
      ),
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

    final formKey = GlobalKey<FormState>();

    final double totalUsd = isSubscription ? subscription.currentPlanPrice : cart.total;
    final double totalMxn = mp.convertToMxn(totalUsd);

    final String conceptTitle = isSubscription
        ? 'Membresía ${subscription.selectedPlan.name} (${subscription.billingCycle == BillingCycle.monthly ? "Mensual" : "Anual"})'
        : 'FitPulse Pro Shop (${cart.totalItemsCount} ${cart.totalItemsCount == 1 ? "artículo" : "artículos"})';

    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape ||
        MediaQuery.of(context).size.width >= 760;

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
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 0.2),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'PRO',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, letterSpacing: 0.6),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              mp.hasLiveSandboxToken ? Icons.verified_outlined : Icons.vpn_key_outlined,
              color: mp.hasLiveSandboxToken ? const Color(0xFF69F0AE) : Colors.white,
            ),
            tooltip: 'Configurar Mercado Pago Developers (Sandbox)',
            onPressed: () async {
              final ok = await showMercadoPagoSandboxDialog(context);
              if (ok == true) {
                await mp.refreshSandboxTokenStatus();
              }
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Form(
              key: formKey,
              child: isLandscape
                  ? _buildLandscapeBody(context, mp, auth, cart, subscription, formKey, conceptTitle, totalUsd, totalMxn)
                  : _buildPortraitBody(context, mp, auth, cart, subscription, formKey, conceptTitle, totalUsd, totalMxn),
            ),
          ),

          // Overlay realista de procesamiento paso a paso de Mercado Pago
          if (mp.isProcessing) _buildProcessingOverlay(mp),
        ],
      ),
    );
  }

  Widget _buildPortraitBody(
    BuildContext context,
    MercadoPagoProvider mp,
    AuthProvider auth,
    CartProvider cart,
    SubscriptionProvider subscription,
    GlobalKey<FormState> formKey,
    String conceptTitle,
    double totalUsd,
    double totalMxn,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildMercadoPagoSummaryCard(context, mp, cart, conceptTitle, totalUsd, totalMxn),
          const SizedBox(height: 14),
          _buildRealSandboxCard(context, mp, auth, cart, subscription, conceptTitle, totalUsd, totalMxn),
          const SizedBox(height: 14),
          _buildMethodSelector(context, mp),
          const SizedBox(height: 18),
          if (mp.errorMessage != null) _buildErrorBanner(mp.errorMessage!),
          _buildSelectedMethodPanel(context, mp, totalMxn),
          const SizedBox(height: 22),
          _buildPayButton(context, mp, auth, cart, subscription, formKey, conceptTitle, totalUsd, totalMxn),
          const SizedBox(height: 14),
          _buildProtectionFooter(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildLandscapeBody(
    BuildContext context,
    MercadoPagoProvider mp,
    AuthProvider auth,
    CartProvider cart,
    SubscriptionProvider subscription,
    GlobalKey<FormState> formKey,
    String conceptTitle,
    double totalUsd,
    double totalMxn,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Columna Izquierda: Resumen de compra + Selector de método Mercado Pago
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 10, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildMercadoPagoSummaryCard(context, mp, cart, conceptTitle, totalUsd, totalMxn),
                const SizedBox(height: 12),
                _buildRealSandboxCard(context, mp, auth, cart, subscription, conceptTitle, totalUsd, totalMxn),
                const SizedBox(height: 12),
                _buildMethodSelector(context, mp),
                const SizedBox(height: 14),
                _buildProtectionFooter(),
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
        // Columna Derecha: Formulario del medio de pago seleccionado + Botón Pagar
        Expanded(
          flex: 6,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 14, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (mp.errorMessage != null) _buildErrorBanner(mp.errorMessage!),
                _buildSelectedMethodPanel(context, mp, totalMxn),
                const SizedBox(height: 18),
                _buildPayButton(context, mp, auth, cart, subscription, formKey, conceptTitle, totalUsd, totalMxn),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMercadoPagoSummaryCard(
    BuildContext context,
    MercadoPagoProvider mp,
    CartProvider cart,
    String conceptTitle,
    double totalUsd,
    double totalMxn,
  ) {
    final isMsi = mp.selectedMethod == MercadoPagoMethod.card && mp.selectedInstallments > 1;
    final perMonthMxn = totalMxn / mp.selectedInstallments;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [CheckoutScreen.mpDarkBlue, Color(0xFF004C8C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: CheckoutScreen.mpBlue.withOpacity(0.25),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.verified_user, color: CheckoutScreen.mpBlue, size: 18),
              const SizedBox(width: 6),
              const Text(
                'RESUMEN DE TU COMPRA',
                style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1.1),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: CheckoutScreen.mpGreen.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: CheckoutScreen.mpGreen.withOpacity(0.6)),
                ),
                child: const Text(
                  'SIN COMISIÓN',
                  style: TextStyle(color: Color(0xFF69F0AE), fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            conceptTitle,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
          ),
          if (!isSubscription && cart.items.isNotEmpty) ...[
            const SizedBox(height: 8),
            ...cart.items.map((item) => Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '• ${item.quantity}x ${item.product.name}',
                          style: const TextStyle(color: Colors.white70, fontSize: 11),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '\$${mp.convertToMxn(item.totalPrice).toStringAsFixed(2)} MXN',
                        style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                )),
          ],
          const Divider(height: 18, color: Colors.white24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMsi
                          ? '${mp.selectedInstallments}x \$${perMonthMxn.toStringAsFixed(2)} MXN'
                          : '\$${totalMxn.toStringAsFixed(2)} MXN',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      isMsi
                          ? 'Total \$${totalMxn.toStringAsFixed(2)} MXN (\$${totalUsd.toStringAsFixed(2)} USD) • Sin intereses'
                          : 'Total carrito: \$${totalUsd.toStringAsFixed(2)} USD (Tipo de cambio \$19.85)',
                      style: const TextStyle(color: Colors.white70, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.lock_outline, color: Colors.white54, size: 22),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMethodSelector(BuildContext context, MercadoPagoProvider mp) {
    final methods = [
      (MercadoPagoMethod.card, Icons.credit_card, 'Tarjeta', 'Crédito / Débito'),
      (MercadoPagoMethod.accountMoney, Icons.account_balance_wallet, 'Mercado Pago', 'Saldo en cuenta'),
      (MercadoPagoMethod.oxxo, Icons.storefront, 'OXXO Pay', 'Pago en efectivo'),
      (MercadoPagoMethod.spei, Icons.account_balance, 'SPEI', 'Transferencia'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '¿CÓMO QUIERES PAGAR?',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.1, color: Colors.grey),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 2.35,
          children: methods.map((m) {
            final isSelected = mp.selectedMethod == m.$1;
            return InkWell(
              onTap: () => mp.selectMethod(m.$1),
              borderRadius: BorderRadius.circular(14),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? CheckoutScreen.mpBlue.withOpacity(0.16)
                      : (Theme.of(context).cardTheme.color ?? AppColors.darkCard),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? CheckoutScreen.mpBlue : Colors.white12,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: isSelected ? CheckoutScreen.mpBlue : Colors.white10,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        m.$2,
                        size: 16,
                        color: isSelected ? Colors.white : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.$3,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: isSelected ? CheckoutScreen.mpBlue : null,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            m.$4,
                            style: const TextStyle(fontSize: 10, color: Colors.grey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String error) {
    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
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
            child: Text(error, style: const TextStyle(color: AppColors.error, fontSize: 12)),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedMethodPanel(BuildContext context, MercadoPagoProvider mp, double totalMxn) {
    switch (mp.selectedMethod) {
      case MercadoPagoMethod.card:
        return _buildCardPanel(context, mp, totalMxn);
      case MercadoPagoMethod.accountMoney:
        return _buildAccountMoneyPanel(context, mp, totalMxn);
      case MercadoPagoMethod.oxxo:
        return _buildOxxoPanel(context, mp, totalMxn);
      case MercadoPagoMethod.spei:
        return _buildSpeiPanel(context, mp, totalMxn);
    }
  }

  Widget _buildCardPanel(BuildContext context, MercadoPagoProvider mp, double totalMxn) {
    final List<Color> cardGradient;
    switch (mp.detectedCardType) {
      case CardType.visa:
        cardGradient = [const Color(0xFF1A2980), const Color(0xFF009EE3)];
        break;
      case CardType.mastercard:
        cardGradient = [const Color(0xFF232526), const Color(0xFFEB3349)];
        break;
      case CardType.amex:
        cardGradient = [const Color(0xFF0F2027), const Color(0xFF2C5364)];
        break;
      default:
        cardGradient = [const Color(0xFF003B73), const Color(0xFF0074D9)];
    }

    final installmentsList = [1, 3, 6, 12];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Vista previa interactiva de tarjeta estilo Mercado Pago
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: cardGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 40,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5C158),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.memory, size: 18, color: Colors.black54),
                  ),
                  Text(
                    mp.cardBrandName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                mp.displayCardNumber,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Courier',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('TITULAR', style: TextStyle(color: Colors.white54, fontSize: 9)),
                        Text(
                          mp.displayCardHolder,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('VENCE', style: TextStyle(color: Colors.white54, fontSize: 9)),
                      Text(
                        mp.displayExpiry,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Accesos rápidos de tarjetas de prueba Sandbox de Mercado Pago
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            ActionChip(
              avatar: const Icon(Icons.credit_card, size: 15, color: CheckoutScreen.mpBlue),
              label: const Text('Tarjeta Prueba Visa MP', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              onPressed: () => mp.fillSandboxTestCard(mastercard: false),
            ),
            ActionChip(
              avatar: const Icon(Icons.credit_card, size: 15, color: Colors.orangeAccent),
              label: const Text('Tarjeta Prueba MasterCard', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
              onPressed: () => mp.fillSandboxTestCard(mastercard: true),
            ),
          ],
        ),
        const SizedBox(height: 14),

        CustomTextField(
          controller: mp.cardNumberController,
          label: 'Número de Tarjeta',
          hint: '4509 9535 6623 3704',
          prefixIcon: Icons.credit_card,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(19),
            TextInputFormatter.withFunction((oldValue, newValue) {
              final text = CreditCardValidator.formatCardNumber(newValue.text);
              return TextEditingValue(
                text: text,
                selection: TextSelection.collapsed(offset: text.length),
              );
            }),
          ],
          validator: (val) {
            if (mp.selectedMethod != MercadoPagoMethod.card) return null;
            if (val == null || val.trim().isEmpty) return 'Ingresa el número de tarjeta';
            if (!CreditCardValidator.isValidLuhn(val)) return 'Número de tarjeta inválido';
            return null;
          },
        ),
        const SizedBox(height: 12),

        CustomTextField(
          controller: mp.cardHolderController,
          label: 'Nombre y Apellido del Titular',
          hint: 'Como figura en la tarjeta',
          prefixIcon: Icons.person_outline,
          validator: (val) {
            if (mp.selectedMethod != MercadoPagoMethod.card) return null;
            if (val == null || val.trim().isEmpty) return 'Ingresa el nombre del titular';
            return null;
          },
        ),
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: CustomTextField(
                controller: mp.expiryController,
                label: 'Vencimiento (MM/AA)',
                hint: '12/28',
                prefixIcon: Icons.date_range,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                  TextInputFormatter.withFunction((oldValue, newValue) {
                    var text = newValue.text;
                    if (text.length > 2) {
                      text = '${text.substring(0, 2)}/${text.substring(2)}';
                    }
                    return TextEditingValue(
                      text: text,
                      selection: TextSelection.collapsed(offset: text.length),
                    );
                  }),
                ],
                validator: (val) {
                  if (mp.selectedMethod != MercadoPagoMethod.card) return null;
                  if (val == null || !CreditCardValidator.isValidExpiryDate(val)) {
                    return 'Fecha inválida';
                  }
                  return null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CustomTextField(
                controller: mp.cvvController,
                label: 'Código de seguridad',
                hint: '123',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                validator: (val) {
                  if (mp.selectedMethod != MercadoPagoMethod.card) return null;
                  if (val == null || val.length < 3) return 'CVV inválido';
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Selector de Meses Sin Intereses (MSI) característico de Mercado Pago
        const Text(
          'ELIGE TUS MENSUALIDADES (MSI)',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: installmentsList.map((months) {
            final isSelected = mp.selectedInstallments == months;
            final perMonth = totalMxn / months;
            final label = months == 1
                ? '1x \$${totalMxn.toStringAsFixed(0)}'
                : '${months}x \$${perMonth.toStringAsFixed(0)} MSI';
            return ChoiceChip(
              label: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : null,
                ),
              ),
              selected: isSelected,
              selectedColor: CheckoutScreen.mpBlue,
              onSelected: (_) => mp.selectInstallments(months),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAccountMoneyPanel(BuildContext context, MercadoPagoProvider mp, double totalMxn) {
    final remaining = (mp.walletBalanceMxn - totalMxn).clamp(0.0, double.infinity);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CheckoutScreen.mpBlue.withOpacity(0.5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: CheckoutScreen.mpBlue.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.account_balance_wallet, color: CheckoutScreen.mpBlue, size: 24),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dinero en cuenta de Mercado Pago', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    Text('Acreditación instantánea y 0% comisión', style: TextStyle(color: Colors.grey, fontSize: 11)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Colors.white12),
          _infoRow('Titular de la cuenta', mp.payerEmailController.text.isEmpty ? 'usuario@fitpulse.club' : mp.payerEmailController.text),
          _infoRow('Saldo disponible', '\$${mp.walletBalanceMxn.toStringAsFixed(2)} MXN', valueColor: CheckoutScreen.mpGreen),
          _infoRow('Monto a debitar', '-\$${totalMxn.toStringAsFixed(2)} MXN', valueColor: CheckoutScreen.mpBlue),
          _infoRow('Saldo posterior', '\$${remaining.toStringAsFixed(2)} MXN'),
        ],
      ),
    );
  }

  Widget _buildOxxoPanel(BuildContext context, MercadoPagoProvider mp, double totalMxn) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.amber.withOpacity(0.5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFD9232E),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'OXXO PAY',
                  style: TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w900, fontSize: 12),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Pago en efectivo vía Mercado Pago',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                const Text(
                  'REFERENCIA DE PAGO',
                  style: TextStyle(color: Colors.black54, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
                ),
                const SizedBox(height: 6),
                Text(
                  mp.oxxoReference,
                  style: const TextStyle(
                    color: Colors.black87,
                    fontFamily: 'Courier',
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                const SizedBox(height: 10),
                // Código de barras simulado OXXO
                SizedBox(
                  height: 36,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(34, (i) {
                      final w = (i % 3 == 0) ? 3.0 : (i % 2 == 0 ? 2.0 : 1.2);
                      return Container(
                        width: w,
                        height: 36,
                        margin: const EdgeInsets.symmetric(horizontal: 1.1),
                        color: Colors.black87,
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: \$${totalMxn.toStringAsFixed(2)} MXN',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              TextButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: mp.oxxoReference.replaceAll(' ', '')));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Referencia OXXO copiada al portapapeles')),
                  );
                },
                icon: const Icon(Icons.copy, size: 15, color: CheckoutScreen.mpBlue),
                label: const Text('Copiar', style: TextStyle(color: CheckoutScreen.mpBlue, fontSize: 12)),
              ),
            ],
          ),
          const Text(
            'Al pulsar confirmar, Mercado Pago acreditará el comprobante OXXO Pay y generará tu recibo oficial.',
            style: TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildSpeiPanel(BuildContext context, MercadoPagoProvider mp, double totalMxn) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CheckoutScreen.mpGreen.withOpacity(0.5), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.account_balance, color: CheckoutScreen.mpGreen, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Transferencia Electrónica SPEI (STP)',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: Colors.white12),
          _infoRow('Banco Destino', 'STP (Sistema de Transferencias)'),
          _infoRow('Beneficiario', 'Mercado Pago W S.A. de C.V.'),
          _infoRow('Monto Exacto', '\$${totalMxn.toStringAsFixed(2)} MXN', valueColor: CheckoutScreen.mpGreen),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('CLABE INTERBANCARIA', style: TextStyle(color: Colors.grey, fontSize: 9, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(
                        mp.speiClabe,
                        style: const TextStyle(fontFamily: 'Courier', fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy, color: CheckoutScreen.mpBlue, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: mp.speiClabe));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('CLABE SPEI copiada al portapapeles')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Acreditación en menos de 1 minuto 24/7 respaldada por Mercado Pago.',
            style: TextStyle(color: Colors.grey, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: valueColor),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRealSandboxCard(
    BuildContext context,
    MercadoPagoProvider mp,
    AuthProvider auth,
    CartProvider cart,
    SubscriptionProvider subscription,
    String conceptTitle,
    double totalUsd,
    double totalMxn,
  ) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (mp.hasLiveSandboxToken ? CheckoutScreen.mpGreen : CheckoutScreen.mpBlue).withOpacity(0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                mp.hasLiveSandboxToken ? Icons.cloud_done_outlined : Icons.public,
                color: mp.hasLiveSandboxToken ? CheckoutScreen.mpGreen : CheckoutScreen.mpBlue,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  mp.hasLiveSandboxToken
                      ? 'Mercado Pago Developers Sandbox (API Activa)'
                      : 'Checkout Pro Web Oficial (Mercado Libre Sandbox)',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                ),
                onPressed: () async {
                  final ok = await showMercadoPagoSandboxDialog(context);
                  if (ok == true) {
                    await mp.refreshSandboxTokenStatus();
                  }
                },
                child: Text(
                  mp.hasLiveSandboxToken ? 'Token ✓' : 'Configurar',
                  style: TextStyle(
                    color: mp.hasLiveSandboxToken ? CheckoutScreen.mpGreen : CheckoutScreen.mpBlue,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          if (mp.awaitingWebReturn) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: CheckoutScreen.mpGreen.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: CheckoutScreen.mpGreen.withOpacity(0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Checkout Pro listo. Si tu navegador tiene abierta tu cuenta personal de Mercado Libre, copia el enlace y ábrelo en una pestaña Incógnito con tu Buyer Test User:',
                    style: TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 8),
                  if (mp.pendingWebPreference?.sandboxInitPoint != null) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: CheckoutScreen.mpBlue,
                        side: const BorderSide(color: CheckoutScreen.mpBlue),
                        minimumSize: const Size(double.infinity, 36),
                      ),
                      icon: const Icon(Icons.copy, size: 15),
                      label: const Text(
                        'COPIAR ENLACE SANDBOX (PARA INCÓGNITO)',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                      onPressed: () {
                        Clipboard.setData(
                          ClipboardData(text: mp.pendingWebPreference!.sandboxInitPoint!),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Enlace copiado. Pégalo en Chrome Incógnito e inicia sesión con tu cuenta Comprador de prueba.'),
                            backgroundColor: CheckoutScreen.mpBlue,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: CheckoutScreen.mpGreen,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 38),
                          ),
                          icon: const Icon(Icons.verified, size: 16),
                          label: const Text('VERIFICAR PAGO API', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () async {
                            final mpResult = await mp.verifyRealSandboxPayment();
                            if (mpResult != null && mpResult.approved && context.mounted) {
                              await _finalizeAndNavigate(
                                context,
                                mpResult: mpResult,
                                auth: auth,
                                cart: cart,
                                subscription: subscription,
                                totalUsd: totalUsd,
                                totalMxn: totalMxn,
                              );
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18, color: Colors.grey),
                        tooltip: 'Cancelar espera',
                        onPressed: mp.cancelPendingWebCheckout,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            const SizedBox(height: 6),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: CheckoutScreen.mpBlue,
                side: BorderSide(color: CheckoutScreen.mpBlue.withOpacity(0.6)),
                minimumSize: const Size(double.infinity, 38),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text(
                mp.hasLiveSandboxToken
                    ? 'PAGAR EN CHECKOUT PRO WEB (SANDBOX REAL)'
                    : 'CONECTAR MERCADO PAGO DEVELOPERS SANDBOX',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
              ),
              onPressed: mp.isProcessing
                  ? null
                  : () async {
                      if (!mp.hasLiveSandboxToken) {
                        final ok = await showMercadoPagoSandboxDialog(context);
                        if (ok == true) {
                          await mp.refreshSandboxTokenStatus();
                        }
                        return;
                      }
                      await mp.launchRealMercadoPagoCheckoutPro(
                        description: conceptTitle,
                        amountUsd: totalUsd,
                        cartItems: isSubscription ? null : cart.items,
                      );
                    },
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _finalizeAndNavigate(
    BuildContext context, {
    required MercadoPagoPaymentResult mpResult,
    required AuthProvider auth,
    required CartProvider cart,
    required SubscriptionProvider subscription,
    required double totalUsd,
    required double totalMxn,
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
        referenceCode: mpResult.referenceCode,
        isSandboxReal: mpResult.isSandboxReal,
      );
      if (savedOrder != null && context.mounted) {
        context.read<NotificationProvider>().triggerMockNotification(
              '⭐ ¡Pago Mercado Pago Acreditado!',
              'Operación #${mpResult.operationId} aprobada. Tu plan ${subscription.selectedPlan.name} está activo.',
            );
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => OrderSuccessScreen(
              orderId: savedOrder!.id,
              amount: totalUsd,
              isSubscription: true,
              subscriptionPlanName: subscription.selectedPlan.name,
              mpOperationId: mpResult.operationId,
              mpPaymentMethod: mpResult.paymentMethodLabel,
              mpAuthCode: mpResult.authorizationCode,
              mpReference: mpResult.referenceCode,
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
        referenceCode: mpResult.referenceCode,
        isSandboxReal: mpResult.isSandboxReal,
      );
      if (savedOrder != null && context.mounted) {
        context.read<NotificationProvider>().triggerMockNotification(
              '🎉 ¡Pago Acreditado en Mercado Pago!',
              'Operación #${mpResult.operationId} por \$${totalMxn.toStringAsFixed(2)} MXN aprobada.',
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
              mpReference: mpResult.referenceCode,
              order: savedOrder,
            ),
          ),
        );
      }
    }
  }

  Widget _buildPayButton(
    BuildContext context,
    MercadoPagoProvider mp,
    AuthProvider auth,
    CartProvider cart,
    SubscriptionProvider subscription,
    GlobalKey<FormState> formKey,
    String conceptTitle,
    double totalUsd,
    double totalMxn,
  ) {
    final String buttonText;
    switch (mp.selectedMethod) {
      case MercadoPagoMethod.card:
        buttonText = mp.selectedInstallments > 1
            ? 'PAGAR ${mp.selectedInstallments}x \$${(totalMxn / mp.selectedInstallments).toStringAsFixed(0)} MXN'
            : 'PAGAR \$${totalMxn.toStringAsFixed(2)} MXN CON MERCADO PAGO';
        break;
      case MercadoPagoMethod.accountMoney:
        buttonText = 'PAGAR CON DINERO EN CUENTA';
        break;
      case MercadoPagoMethod.oxxo:
        buttonText = 'CONFIRMAR PAGO OXXO PAY';
        break;
      case MercadoPagoMethod.spei:
        buttonText = 'CONFIRMAR TRANSFERENCIA SPEI';
        break;
    }

    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: CheckoutScreen.mpBlue,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        elevation: 4,
      ),
      icon: const Icon(Icons.fingerprint, size: 22),
      label: Text(
        buttonText,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 0.4),
        textAlign: TextAlign.center,
      ),
      onPressed: mp.isProcessing
          ? null
          : () async {
              if (mp.selectedMethod == MercadoPagoMethod.card) {
                if (!(formKey.currentState?.validate() ?? false)) return;
              }

              final authenticated = await BiometricService().authenticate(
                localizedReason:
                    'Autoriza tu pago de \$${totalMxn.toStringAsFixed(2)} MXN con Mercado Pago en FitPulse',
              );

              if (!authenticated) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Autenticación biométrica requerida para autorizar el pago.'),
                      backgroundColor: AppColors.error,
                    ),
                  );
                }
                return;
              }

              if (!context.mounted) return;

              final mpResult = await mp.executeCheckout(
                description: conceptTitle,
                amountUsd: totalUsd,
                cartItems: isSubscription ? null : cart.items,
              );

              if (mpResult == null || !mpResult.approved || !context.mounted) {
                return;
              }

              await _finalizeAndNavigate(
                context,
                mpResult: mpResult,
                auth: auth,
                cart: cart,
                subscription: subscription,
                totalUsd: totalUsd,
                totalMxn: totalMxn,
              );
            },
    );
  }

  Widget _buildProtectionFooter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: CheckoutScreen.mpBlue.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: CheckoutScreen.mpBlue.withOpacity(0.25)),
      ),
      child: Row(
        children: const [
          Icon(Icons.shield_outlined, color: CheckoutScreen.mpBlue, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Compra Protegida por Mercado Pago. Tus datos viajan cifrados bajo estándar TLS 1.3.',
              style: TextStyle(color: Colors.grey, fontSize: 11, height: 1.3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProcessingOverlay(MercadoPagoProvider mp) {
    final steps = [
      'Creando preferencia Checkout Pro',
      'Tokenizando medio de pago',
      'Validando con el banco emisor',
      'Acreditando pago',
    ];

    return Container(
      color: Colors.black.withOpacity(0.82),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.darkSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: CheckoutScreen.mpBlue, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (mp.processingStep == 3 ? CheckoutScreen.mpGreen : CheckoutScreen.mpBlue)
                      .withOpacity(0.18),
                  shape: BoxShape.circle,
                ),
                child: mp.processingStep == 3
                    ? const Icon(Icons.check_circle, color: CheckoutScreen.mpGreen, size: 42)
                    : const SizedBox(
                        width: 36,
                        height: 36,
                        child: CircularProgressIndicator(color: CheckoutScreen.mpBlue, strokeWidth: 3.5),
                      ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Mercado Pago',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              const SizedBox(height: 6),
              Text(
                mp.processingMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 18),
              ...List.generate(steps.length, (i) {
                final done = i < mp.processingStep || mp.processingStep == 3;
                final active = i == mp.processingStep && mp.processingStep < 3;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        done
                            ? Icons.check_circle
                            : active
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                        size: 16,
                        color: done
                            ? CheckoutScreen.mpGreen
                            : active
                                ? CheckoutScreen.mpBlue
                                : Colors.white24,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          steps[i],
                          style: TextStyle(
                            fontSize: 12,
                            color: done || active ? Colors.white : Colors.white38,
                            fontWeight: active ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
