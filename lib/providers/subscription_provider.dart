import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../core/services/firebase_service.dart';
import '../models/cart_item_model.dart';
import '../models/order_model.dart';
import '../models/product_model.dart';
import '../models/subscription_plan_model.dart';
import 'auth_provider.dart';

enum BillingCycle { monthly, yearly }

class SubscriptionProvider extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  final List<SubscriptionPlanModel> _plans = SubscriptionPlanModel.getDefaultPlans();
  List<SubscriptionPlanModel> get plans => _plans;

  SubscriptionPlanModel _selectedPlan = SubscriptionPlanModel.getDefaultPlans()[1]; // Pro por defecto
  SubscriptionPlanModel get selectedPlan => _selectedPlan;

  BillingCycle _billingCycle = BillingCycle.monthly;
  BillingCycle get billingCycle => _billingCycle;

  bool _isProcessingSubscription = false;
  bool get isProcessingSubscription => _isProcessingSubscription;

  void selectPlan(SubscriptionPlanModel plan) {
    if (_selectedPlan.id != plan.id) {
      _selectedPlan = plan;
      notifyListeners();
    }
  }

  void setBillingCycle(BillingCycle cycle) {
    if (_billingCycle != cycle) {
      _billingCycle = cycle;
      notifyListeners();
    }
  }

  double get currentPlanPrice => _billingCycle == BillingCycle.monthly
      ? _selectedPlan.priceMonthly
      : _selectedPlan.priceYearly;

  /// Activa la suscripción y guarda el comprobante oficial en Firestore /orders para historial y descarga PDF
  Future<OrderModel?> subscribe({
    required AuthProvider authProvider,
    required String cardLast4,
    required String cardBrand,
    String? mercadoPagoOperationId,
    String? mercadoPagoPreferenceId,
    String? authorizationCode,
    String? paymentMethodLabel,
    int installments = 1,
    double? amountMxn,
    String? referenceCode,
    bool isSandboxReal = false,
  }) async {
    _isProcessingSubscription = true;
    notifyListeners();

    try {
      authProvider.updateSubscriptionTier(_selectedPlan.id);

      final cycleLabel = _billingCycle == BillingCycle.monthly ? 'Mensual' : 'Anual';
      final planAsProduct = ProductModel(
        id: 'plan_${_selectedPlan.id}',
        name: 'Membresía ${_selectedPlan.name} ($cycleLabel)',
        description: _selectedPlan.tagline,
        price: currentPlanPrice,
        category: 'Membresía Club',
        imageUrl: 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=600&q=80',
        rating: 5.0,
        stock: 999,
      );

      final order = OrderModel(
        id: mercadoPagoOperationId != null ? 'MP-$mercadoPagoOperationId' : 'SUB-${const Uuid().v4().substring(0, 8)}',
        userId: authProvider.currentUser?.uid ?? 'guest_user',
        items: [CartItemModel(product: planAsProduct, quantity: 1)],
        subtotal: currentPlanPrice,
        discount: 0.0,
        total: currentPlanPrice,
        createdAt: DateTime.now(),
        status: 'Suscripción Activa • Mercado Pago',
        paymentLast4: cardLast4,
        paymentCardBrand: cardBrand,
        mercadoPagoOperationId: mercadoPagoOperationId,
        mercadoPagoPreferenceId: mercadoPagoPreferenceId,
        authorizationCode: authorizationCode,
        paymentMethodLabel: paymentMethodLabel,
        installments: installments,
        amountMxn: amountMxn,
        referenceCode: referenceCode,
        isSandboxReal: isSandboxReal,
        isSubscription: true,
      );

      await _firebaseService.saveOrder(order);

      _isProcessingSubscription = false;
      notifyListeners();
      return order;
    } catch (e) {
      _isProcessingSubscription = false;
      notifyListeners();
      return null;
    }
  }
}
