import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/services/mercado_pago_service.dart';
import '../core/utils/credit_card_validator.dart';
import '../models/cart_item_model.dart';

class MercadoPagoProvider extends ChangeNotifier {
  final MercadoPagoService _service = MercadoPagoService();

  // Controladores gestionados por el Provider para conservar datos al girar la pantalla
  final TextEditingController cardNumberController = TextEditingController();
  final TextEditingController cardHolderController = TextEditingController();
  final TextEditingController expiryController = TextEditingController();
  final TextEditingController cvvController = TextEditingController();
  final TextEditingController payerEmailController = TextEditingController();

  MercadoPagoMethod _selectedMethod = MercadoPagoMethod.card;
  MercadoPagoMethod get selectedMethod => _selectedMethod;

  int _selectedInstallments = 1;
  int get selectedInstallments => _selectedInstallments;

  final double walletBalanceMxn = 8500.00;

  late String _oxxoReference;
  String get oxxoReference => _oxxoReference;

  late String _speiClabe;
  String get speiClabe => _speiClabe;

  bool _isProcessing = false;
  bool get isProcessing => _isProcessing;

  int _processingStep = 0;
  int get processingStep => _processingStep;

  String _processingMessage = '';
  String get processingMessage => _processingMessage;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  MercadoPagoPaymentResult? _lastResult;
  MercadoPagoPaymentResult? get lastResult => _lastResult;

  // Estado de Mercado Pago Developers Sandbox Real (Checkout Pro Web Oficial)
  bool _hasLiveSandboxToken = false;
  bool get hasLiveSandboxToken => _hasLiveSandboxToken;

  MercadoPagoPreference? _pendingWebPreference;
  MercadoPagoPreference? get pendingWebPreference => _pendingWebPreference;

  bool _awaitingWebReturn = false;
  bool get awaitingWebReturn => _awaitingWebReturn;

  MercadoPagoProvider({String? initialEmail, String? initialHolder}) {
    _oxxoReference = _service.generateOxxoReference();
    _speiClabe = _service.generateSpeiClabe();

    if (initialEmail != null && initialEmail.isNotEmpty) {
      payerEmailController.text = initialEmail;
    }
    if (initialHolder != null && initialHolder.isNotEmpty) {
      cardHolderController.text = initialHolder.toUpperCase();
    }

    cardNumberController.addListener(_onFormFieldChanged);
    cardHolderController.addListener(_onFormFieldChanged);
    expiryController.addListener(_onFormFieldChanged);
    cvvController.addListener(_onFormFieldChanged);

    refreshSandboxTokenStatus();
  }

  Future<void> refreshSandboxTokenStatus() async {
    _hasLiveSandboxToken = await _service.hasLiveSandboxToken();
    notifyListeners();
  }

  void _onFormFieldChanged() {
    if (_errorMessage != null) {
      _errorMessage = null;
    }
    notifyListeners();
  }

  CardType get detectedCardType => CreditCardValidator.detectCardType(cardNumberController.text);

  String get cardBrandName {
    switch (detectedCardType) {
      case CardType.visa:
        return 'VISA';
      case CardType.mastercard:
        return 'MASTERCARD';
      case CardType.amex:
        return 'AMEX';
      case CardType.discover:
        return 'DISCOVER';
      case CardType.unknown:
        return 'TARJETA';
    }
  }

  String get displayCardNumber {
    final text = cardNumberController.text.trim();
    if (text.isEmpty) return '•••• •••• •••• ••••';
    return text;
  }

  String get displayCardHolder {
    final text = cardHolderController.text.trim();
    if (text.isEmpty) return 'NOMBRE DEL TITULAR';
    return text.toUpperCase();
  }

  String get displayExpiry {
    final text = expiryController.text.trim();
    if (text.isEmpty) return 'MM/AA';
    return text;
  }

  double convertToMxn(double usd) => _service.convertUsdToMxn(usd);

  void selectMethod(MercadoPagoMethod method) {
    if (_selectedMethod != method) {
      _selectedMethod = method;
      _errorMessage = null;
      if (method != MercadoPagoMethod.card) {
        _selectedInstallments = 1;
      }
      notifyListeners();
    }
  }

  void selectInstallments(int installments) {
    if (_selectedInstallments != installments) {
      _selectedInstallments = installments;
      notifyListeners();
    }
  }

  void fillSandboxTestCard({required bool mastercard}) {
    if (mastercard) {
      cardNumberController.text = '5200 8282 8282 8210';
      expiryController.text = '11/29';
      cvvController.text = '123';
    } else {
      cardNumberController.text = '4509 9535 6623 3704';
      expiryController.text = '12/28';
      cvvController.text = '123';
    }
    if (cardHolderController.text.trim().isEmpty) {
      cardHolderController.text = 'APRO FITPULSE';
    }
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Crea una preferencia real en Mercado Pago Developers y abre el Checkout Pro oficial (sandbox_init_point)
  Future<bool> launchRealMercadoPagoCheckoutPro({
    required String description,
    required double amountUsd,
    List<CartItemModel>? cartItems,
  }) async {
    _isProcessing = true;
    _processingStep = 0;
    _processingMessage = 'Creando preferencia real en api.mercadopago.com...';
    _errorMessage = null;
    notifyListeners();

    try {
      final email = payerEmailController.text.trim().isNotEmpty
          ? payerEmailController.text.trim()
          : 'test_user_fitpulse@testuser.com';

      final pref = await _service.createPreference(
        title: description,
        amountUsd: amountUsd,
        payerEmail: email,
        cartItems: cartItems,
      );

      final targetUrl = pref.checkoutUrl;
      if (!pref.isLiveSandboxApi || targetUrl == null) {
        _isProcessing = false;
        _errorMessage =
            'Para abrir el Checkout Pro web oficial de Mercado Libre Sandbox, configura primero tu Access Token de pruebas en el botón de llave superior.';
        notifyListeners();
        return false;
      }

      _pendingWebPreference = pref;
      _awaitingWebReturn = true;
      _isProcessing = false;
      notifyListeners();

      final uri = Uri.parse(targetUrl);
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        _errorMessage = 'No se pudo abrir el navegador hacia Mercado Pago Sandbox.';
        _awaitingWebReturn = false;
        notifyListeners();
        return false;
      }
      return true;
    } catch (e) {
      _isProcessing = false;
      _errorMessage = 'Error abriendo Checkout Pro de Mercado Pago: $e';
      notifyListeners();
      return false;
    }
  }

  /// Consulta directamente la API de Mercado Pago (/v1/payments/search) tras regresar del navegador Sandbox
  Future<MercadoPagoPaymentResult?> verifyRealSandboxPayment() async {
    final pref = _pendingWebPreference;
    if (pref == null) return null;

    _isProcessing = true;
    _processingStep = 2;
    _processingMessage = 'Consultando estado de operación en Mercado Pago Developers...';
    _errorMessage = null;
    notifyListeners();

    try {
      final tx = await _service.findPaymentByExternalReference(pref.externalReference);
      if (tx == null) {
        _isProcessing = false;
        _errorMessage =
            'Aún no se detecta el pago en Mercado Pago Sandbox para la referencia ${pref.externalReference}. Completa el pago en la pestaña de Mercado Pago y presiona "Verificar Pago" nuevamente.';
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
        paymentMethodLabel: 'Mercado Pago Sandbox • ${tx.paymentMethodId} •••• ${tx.last4} (${tx.installments}x)',
        cardBrand: tx.paymentMethodId,
        cardLast4: tx.last4,
        installments: tx.installments,
        amountUsd: pref.amountUsd,
        amountMxn: tx.amount > 0 ? tx.amount : pref.amountMxn,
        isSandboxReal: true,
        errorMessage: isApproved ? null : 'Pago con estado "${tx.status}" (${tx.statusDetail}).',
        processedAt: tx.dateCreated,
      );

      _lastResult = result;
      _isProcessing = false;
      if (isApproved) {
        _awaitingWebReturn = false;
        _pendingWebPreference = null;
      } else {
        _errorMessage = result.errorMessage;
      }
      notifyListeners();
      return isApproved ? result : null;
    } catch (e) {
      _isProcessing = false;
      _errorMessage = 'Error verificando pago en Mercado Pago API: $e';
      notifyListeners();
      return null;
    }
  }

  void cancelPendingWebCheckout() {
    _awaitingWebReturn = false;
    _pendingWebPreference = null;
    notifyListeners();
  }

  Future<MercadoPagoPaymentResult?> executeCheckout({
    required String description,
    required double amountUsd,
    List<CartItemModel>? cartItems,
  }) async {
    _isProcessing = true;
    _processingStep = 0;
    _processingMessage = 'Iniciando sesión segura con Mercado Pago...';
    _errorMessage = null;
    notifyListeners();

    try {
      final email = payerEmailController.text.trim().isNotEmpty
          ? payerEmailController.text.trim()
          : 'cliente@fitpulse.club';

      final preference = await _service.createPreference(
        title: description,
        amountUsd: amountUsd,
        payerEmail: email,
        cartItems: cartItems,
      );

      final cleanDigits = cardNumberController.text.replaceAll(' ', '');
      final last4 = cleanDigits.length >= 4
          ? cleanDigits.substring(cleanDigits.length - 4)
          : '3704';

      String? refCode;
      if (_selectedMethod == MercadoPagoMethod.oxxo) {
        refCode = _oxxoReference;
      } else if (_selectedMethod == MercadoPagoMethod.spei) {
        refCode = _speiClabe;
      }

      final result = await _service.processPayment(
        preference: preference,
        method: _selectedMethod,
        cardBrand: cardBrandName,
        cardLast4: last4,
        cardHolderName: cardHolderController.text,
        installments: _selectedInstallments,
        referenceCode: refCode,
        onProgress: (step, msg) {
          _processingStep = step;
          _processingMessage = msg;
          notifyListeners();
        },
      );

      _lastResult = result;
      _isProcessing = false;

      if (!result.approved) {
        _errorMessage = result.errorMessage ?? 'El pago fue rechazado por el banco emisor.';
        notifyListeners();
        return null;
      }

      notifyListeners();
      return result;
    } catch (e) {
      _isProcessing = false;
      _errorMessage = 'Error al conectar con Mercado Pago: $e';
      notifyListeners();
      return null;
    }
  }

  @override
  void dispose() {
    cardNumberController.removeListener(_onFormFieldChanged);
    cardHolderController.removeListener(_onFormFieldChanged);
    expiryController.removeListener(_onFormFieldChanged);
    cvvController.removeListener(_onFormFieldChanged);
    cardNumberController.dispose();
    cardHolderController.dispose();
    expiryController.dispose();
    cvvController.dispose();
    payerEmailController.dispose();
    super.dispose();
  }
}
