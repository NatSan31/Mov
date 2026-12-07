import 'package:flutter/material.dart';
import '../core/services/mercado_pago_service.dart';
import '../core/utils/credit_card_validator.dart';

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

  /// Saldo simulado disponible en cuenta Mercado Pago (MXN)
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

  /// Autocompleta una tarjeta oficial de pruebas Sandbox de Mercado Pago (válida por Luhn)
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

  Future<MercadoPagoPaymentResult?> executeCheckout({
    required String description,
    required double amountUsd,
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
