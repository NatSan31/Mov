import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/services/mercado_pago_service.dart';
import '../models/cart_item_model.dart';

/// Provider reactivo para Checkout Pro real de Mercado Pago (sin formularios simulados, 100% MXN)
class MercadoPagoProvider extends ChangeNotifier with WidgetsBindingObserver {
  final MercadoPagoService _service = MercadoPagoService();

  bool _hasLiveSandboxToken = false;
  bool get hasLiveSandboxToken => _hasLiveSandboxToken;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isVerifying = false;
  bool get isVerifying => _isVerifying;

  String _statusMessage = '';
  String get statusMessage => _statusMessage;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  MercadoPagoPreference? _activePreference;
  MercadoPagoPreference? get activePreference => _activePreference;

  bool _awaitingWebReturn = false;
  bool get awaitingWebReturn => _awaitingWebReturn;

  MercadoPagoPaymentResult? _approvedResult;
  MercadoPagoPaymentResult? get approvedResult => _approvedResult;

  Future<void> Function(MercadoPagoPaymentResult result)? onAutoApproved;

  MercadoPagoProvider() {
    WidgetsBinding.instance.addObserver(this);
    refreshSandboxTokenStatus();
  }

  /// Al volver a la app desde el navegador de Mercado Pago, verifica automáticamente el pago
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _awaitingWebReturn && !_isVerifying) {
      verifyPaymentStatus(silentIfNotFound: true);
    }
  }

  Future<void> refreshSandboxTokenStatus() async {
    _hasLiveSandboxToken = await _service.hasLiveSandboxToken();
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Crea una preferencia real en Mercado Pago y abre el portal oficial Checkout Pro
  Future<bool> startMercadoPagoCheckout({
    required String description,
    required double amountMxn,
    List<CartItemModel>? cartItems,
    required bool isSubscription,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _approvedResult = null;
    _statusMessage = 'Creando orden segura en Mercado Pago...';
    notifyListeners();

    try {
      final pref = await _service.createPreference(
        title: description,
        amountMxn: amountMxn,
        cartItems: cartItems,
        isSubscription: isSubscription,
      );

      final url = pref?.checkoutUrl;
      if (pref == null || url == null) {
        _isLoading = false;
        _errorMessage =
            'Configura primero tu Access Token de Mercado Pago Developers tocando el ícono de llave arriba a la derecha.';
        notifyListeners();
        return false;
      }

      _activePreference = pref;
      _awaitingWebReturn = true;
      _isLoading = false;
      _statusMessage = 'Completa tu pago en Mercado Pago y regresa a FitPulse.';
      notifyListeners();

      final uri = Uri.parse(url);
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        _errorMessage = 'No se pudo abrir el navegador. Usa el botón de copiar enlace para abrirlo manualmente.';
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Error conectando con Mercado Pago: $e';
      notifyListeners();
      return false;
    }
  }

  /// Consulta GET /v1/payments/search en Mercado Pago API para confirmar si el pago ya se acreditó
  Future<MercadoPagoPaymentResult?> verifyPaymentStatus({bool silentIfNotFound = false}) async {
    final pref = _activePreference;
    if (pref == null || _isVerifying) return null;

    _isVerifying = true;
    _errorMessage = null;
    _statusMessage = 'Verificando acreditación en Mercado Pago...';
    notifyListeners();

    try {
      MercadoPagoApiTransaction? tx = await _service.findPaymentByExternalReference(pref.externalReference);

      // Si regresó justo al segundo de pagar, damos un segundo intento breve para esperar la indexación de MP
      if (tx == null) {
        await Future.delayed(const Duration(seconds: 2));
        tx = await _service.findPaymentByExternalReference(pref.externalReference);
      }

      if (tx == null) {
        _isVerifying = false;
        if (!silentIfNotFound) {
          _errorMessage =
              'Aún no recibimos confirmación de pago en Mercado Pago para esta orden. Si ya pagaste, espera unos segundos y pulsa "Verificar Pago" nuevamente.';
        }
        notifyListeners();
        return null;
      }

      final isApproved = tx.status == 'approved' || tx.status == 'in_process' || tx.status == 'pending';
      final result = MercadoPagoPaymentResult(
        approved: isApproved,
        operationId: tx.id,
        preferenceId: pref.preferenceId,
        authorizationCode: 'MP-${tx.status.toUpperCase()}',
        status: tx.status,
        statusDetail: tx.statusDetail,
        paymentMethodLabel: 'Mercado Pago • ${tx.paymentMethodId} •••• ${tx.last4} (${tx.installments}x)',
        cardBrand: tx.paymentMethodId,
        cardLast4: tx.last4,
        installments: tx.installments,
        amountMxn: tx.amount > 0 ? tx.amount : pref.amountMxn,
        isSandboxReal: true,
        errorMessage: isApproved ? null : 'Mercado Pago reportó el pago como "${tx.status}" (${tx.statusDetail}).',
        processedAt: tx.dateCreated,
      );

      _isVerifying = false;

      if (isApproved) {
        _approvedResult = result;
        _awaitingWebReturn = false;
        _activePreference = null;
        notifyListeners();
        if (onAutoApproved != null) {
          await onAutoApproved!(result);
        }
        return result;
      } else {
        _errorMessage = result.errorMessage;
        notifyListeners();
        return null;
      }
    } catch (e) {
      _isVerifying = false;
      _errorMessage = 'Error consultando Mercado Pago API: $e';
      notifyListeners();
      return null;
    }
  }

  void cancelWaiting() {
    _awaitingWebReturn = false;
    _activePreference = null;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
