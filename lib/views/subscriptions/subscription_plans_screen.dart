import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../models/subscription_plan_model.dart';
import '../../providers/subscription_provider.dart';
import '../../providers/auth_provider.dart';
import '../checkout/checkout_screen.dart';

class SubscriptionPlansScreen extends StatelessWidget {
  const SubscriptionPlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final subProvider = context.watch<SubscriptionProvider>();
    final authProvider = context.watch<AuthProvider>();
    final currentTier = authProvider.currentUser?.subscriptionTier ?? 'none';
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    final billingSelector = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => subProvider.setBillingCycle(BillingCycle.monthly),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: subProvider.billingCycle == BillingCycle.monthly ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'MENSUAL',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: subProvider.billingCycle == BillingCycle.monthly ? Colors.white : Colors.grey,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () => subProvider.setBillingCycle(BillingCycle.yearly),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: subProvider.billingCycle == BillingCycle.yearly ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'ANUAL',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: subProvider.billingCycle == BillingCycle.yearly ? Colors.white : Colors.grey,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        '-20%',
                        style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Membresías del Club'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isHorizontal ? 24 : 20, vertical: 16),
        child: Column(
          children: [
            if (isHorizontal)
              Row(
                children: [
                  const Expanded(
                    flex: 6,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Eleva tu Potencial al Siguiente Nivel',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Compara beneficios y paga de forma segura con Mercado Pago.',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(width: 280, child: billingSelector),
                ],
              )
            else ...[
              const Text(
                'Eleva tu Potencial al Siguiente Nivel',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Elige el plan ideal para tus objetivos. Cambia o cancela cuando quieras.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              billingSelector,
            ],

            const SizedBox(height: 20),

            // En horizontal muestra los planes lado a lado en columnas comparativas
            if (isHorizontal)
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 680) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: subProvider.plans.map((plan) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: _buildPlanCard(context, plan, subProvider, currentTier, compact: true),
                          ),
                        );
                      }).toList(),
                    );
                  }
                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: subProvider.plans.map((plan) {
                      return SizedBox(
                        width: (constraints.maxWidth - 14) / 2,
                        child: _buildPlanCard(context, plan, subProvider, currentTier, compact: true),
                      );
                    }).toList(),
                  );
                },
              )
            else
              ...subProvider.plans.map(
                (plan) => _buildPlanCard(context, plan, subProvider, currentTier, compact: false),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard(
    BuildContext context,
    SubscriptionPlanModel plan,
    SubscriptionProvider subProvider,
    String currentTier, {
    required bool compact,
  }) {
    final isUserCurrentTier = currentTier == plan.id;
    final price = subProvider.billingCycle == BillingCycle.monthly
        ? plan.priceMonthly
        : (plan.priceYearly / 12.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isUserCurrentTier
              ? AppColors.secondary
              : plan.isPopular
                  ? AppColors.primary
                  : Colors.white10,
          width: plan.isPopular || isUserCurrentTier ? 2 : 1,
        ),
        boxShadow: [
          if (plan.isPopular)
            BoxShadow(
              color: AppColors.primary.withOpacity(0.18),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: Column(
        children: [
          if (plan.isPopular)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: const Text(
                'MÁS POPULAR',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.all(compact ? 16 : 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        plan.name,
                        style: TextStyle(fontSize: compact ? 16 : 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                    if (isUserCurrentTier)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Text(
                          'ACTUAL',
                          style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold, fontSize: 9),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(plan.tagline, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 14),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      '\$${price.toStringAsFixed(2)}',
                      style: TextStyle(fontSize: compact ? 24 : 30, fontWeight: FontWeight.w900),
                    ),
                    const Text('MXN / mes', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    if (subProvider.billingCycle == BillingCycle.yearly)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.secondary.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.secondary.withOpacity(0.3)),
                        ),
                        child: Text(
                          '\$${plan.priceYearly.toStringAsFixed(2)} MXN/año',
                          style: const TextStyle(color: AppColors.secondary, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Divider(color: Colors.white12),
                const SizedBox(height: 10),
                ...plan.benefits.map(
                  (benefit) => Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.secondary, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(benefit, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: plan.isPopular ? AppColors.primary : CheckoutScreen.mpBlue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 44),
                  ),
                  onPressed: () {
                    subProvider.selectPlan(plan);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CheckoutScreen(isSubscription: true),
                      ),
                    );
                  },
                  child: Text(
                    isUserCurrentTier ? 'RENOVAR PLAN' : 'SUSCRIBIRME',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
