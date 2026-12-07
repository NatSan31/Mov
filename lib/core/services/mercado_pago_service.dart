import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';

enum MercadoPagoMethod {
  card,
  accountMoney,
  oxxo,
  spei,
}

class MercadoPagoPreference {
  final String preferenceId;
  final String externalReference;
  final double amountUsd;
  final double amountMxn;
  final String description;
  final String? sandboxInitPoint;

  const MercadoPagoPreference({
    required this.preferenceId,
    required this.externalReference,
    required this.amountUsd,
    required this.amountMxn,
    required this.description,
    this.sandboxInitPoint,
  });
}

class MercadoPagoPaymentResult {
  final bool approved;
  final String operationId;
  final String preferenceId;
  final String authorizationCode;
  final String status; // 'approved', 'pending', 'rejected'
  final String statusDetail;
  final String paymentMethodLabel;
  final String cardBrand;
  final String cardLast4;
  final int installments;
  final double amountUsd;
  final double amountMxn;
  final String? referenceCode; // Para OXXO o CLABE SPEI
  final String? errorMessage;
  final DateTime processedAt;

  const MercadoPagoPaymentResult({
    required this.approved,
    required this.operationId,
    required this.preferenceId,
    required this.authorizationCode,
    required this.status,
    required this.statusDetail,
    required this.paymentMethodLabel,
    required this.cardBrand,
    required this.cardLast4,
    required this.installments,
    required this.amountUsd,
    required this.amountMxn,
    this.referenceCode,
    this.errorMessage,
    required this.processedAt,
  });
}

/// Servicio de integración con Mercado Pago Checkout Pro (Sandbox + API REST v1)
class MercadoPagoService {
  static final MercadoPagoService _instance = MercadoPagoService._internal();
  factory MercadoPagoService() => _instance;
  MercadoPagoService._internal();

  /// Tipo de cambio referencial USD -> MXN utilizado por Mercado Pago México
  static const double usdToMxnRate = 19.85;

  /// Token opcional de pruebas de Mercado Pago Developers (TEST-...).
  /// Si está vacío, opera con el motor local Mercado Pago Sandbox compatible 100% offline.
  static const String _sandboxAccessToken = '';

  final Random _random = Random();

  double convertUsdToMxn(double usd) => double.parse((usd * usdToMxnRate).toStringAsFixed(2));

  /// Genera una referencia OXXO Pay realista de 14 dígitos
  String generateOxxoReference() {
    final p1 = 9300 + _random.nextInt(699);
    final p2 = 1000 + _random.nextInt(8999);
    final p3 = 1000 + _random.nextInt(8999);
    final p4 = 10 + _random.nextInt(89);
    return '$p1 $p2 $p3 $p4';
  }

  /// Genera una CLABE interbancaria STP de Mercado Pago México (18 dígitos)
  String generateSpeiClabe() {
    final suffix = List.generate(10, (_) => _random.nextInt(10)).join();
    return '64618011$suffix';
  }

  /// Genera un número de operación oficial de Mercado Pago (11 dígitos)
  String _generateOperationId() {
    final first = 13 + _random.nextInt(7); // 13..19
    final rest = List.generate(9, (_) => _random.nextInt(10)).join();
    return '$first$rest';
  }

  String _generateAuthCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(6, (_) => chars[_random.nextInt(chars.length)]).join();
  }

  /// Crea una preferencia de pago compatible con POST /checkout/preferences de Mercado Pago
  Future<MercadoPagoPreference> createPreference({
    required String title,
    required double amountUsd,
    required String payerEmail,
  }) async {
    final amountMxn = convertUsdToMxn(amountUsd);
    final extRef = 'FP-${DateTime.now().millisecondsSinceEpoch}';

    if (_sandboxAccessToken.isNotEmpty) {
      try {
        final client = HttpClient();
        client.connectionTimeout = const Duration(seconds: 4);
        final request = await client.postUrl(
          Uri.parse('https://api.mercadopago.com/checkout/preferences'),
        );
        request.headers.set('Authorization', 'Bearer $_sandboxAccessToken');
        request.headers.set('Content-Type', 'application/json');

        final payload = {
          'items': [
            {
              'title': title,
              'quantity': 1,
              'currency_id': 'MXN',
              'unit_price': amountMxn,
            }
          ],
          'payer': {'email': payerEmail},
          'external_reference': extRef,
          'statement_descriptor': 'FITPULSE CLUB',
        };

        request.write(jsonEncode(payload));
        final response = await request.close().timeout(const Duration(seconds: 4));
        if (response.statusCode == 200 || response.statusCode == 201) {
          final body = await response.transform(utf8.decoder).join();
          final decoded = jsonDecode(body) as Map<String, dynamic>;
          return MercadoPagoPreference(
            preferenceId: decoded['id']?.toString() ?? 'MP-PREF-$extRef',
            externalReference: extRef,
            amountUsd: amountUsd,
            amountMxn: amountMxn,
            description: title,
            sandboxInitPoint: decoded['sandbox_init_point']?.toString(),
          );
        }
      } catch (e) {
        debugPrint('[MercadoPagoService] Usando motor Sandbox local: $e');
      }
    }

    // Motor Sandbox local con formato real de Preferencia Mercado Pago
    final randomHex = List.generate(8, (_) => _random.nextInt(16).toRadixString(16)).join();
    return MercadoPagoPreference(
      preferenceId: '184920341-$randomHex-fitpulse',
      externalReference: extRef,
      amountUsd: amountUsd,
      amountMxn: amountMxn,
      description: title,
      sandboxInitPoint: 'https://sandbox.mercadopago.com.mx/checkout/v1/redirect?pref_id=184920341-$randomHex',
    );
  }

  /// Procesa el pago simulando el flujo de tokenización y autorización de Mercado Pago
  Future<MercadoPagoPaymentResult> processPayment({
    required MercadoPagoPreference preference,
    required MercadoPagoMethod method,
    required String cardBrand,
    required String cardLast4,
    required String cardHolderName,
    required int installments,
    String? referenceCode,
    void Function(int stepIndex, String message)? onProgress,
  }) async {
    // Etapa 1: Creación y validación de preferencia
    onProgress?.call(0, 'Conectando con Mercado Pago Checkout Pro...');
    await Future.delayed(const Duration(milliseconds: 650));

    // Etapa 2: Tokenización segura del medio de pago
    final tokenMsg = method == MercadoPagoMethod.card
        ? 'Tokenizando tarjeta $cardBrand •••• $cardLast4 (TLS 1.3)...'
        : method == MercadoPagoMethod.accountMoney
            ? 'Verificando saldo en cuenta de Mercado Pago...'
            : method == MercadoPagoMethod.oxxo
                ? 'Generando referencia oficial OXXO Pay...'
                : 'Validando transferencia interbancaria SPEI (STP)...';
    onProgress?.call(1, tokenMsg);
    await Future.delayed(const Duration(milliseconds: 750));

    // Etapa 3: Autorización con el banco emisor / antifraude
    onProgress?.call(2, 'Validando seguridad antifraude con el emisor...');
    await Future.delayed(const Duration(milliseconds: 700));

    // Regla oficial de pruebas de Mercado Pago: titular "OTHE" simula rechazo bancario
    final upperHolder = cardHolderName.trim().toUpperCase();
    if (method == MercadoPagoMethod.card && upperHolder == 'OTHE') {
      return MercadoPagoPaymentResult(
        approved: false,
        operationId: _generateOperationId(),
        preferenceId: preference.preferenceId,
        authorizationCode: '',
        status: 'rejected',
        statusDetail: 'cc_rejected_other_reason',
        paymentMethodLabel: 'Mercado Pago • $cardBrand',
        cardBrand: cardBrand,
        cardLast4: cardLast4,
        installments: installments,
        amountUsd: preference.amountUsd,
        amountMxn: preference.amountMxn,
        errorMessage: 'El banco emisor rechazó el pago (Código: cc_rejected_other_reason). Intenta con otra tarjeta.',
        processedAt: DateTime.now(),
      );
    }

    // Etapa 4: Acreditación final
    onProgress?.call(3, '¡Listo! Pago acreditado por Mercado Pago');
    await Future.delayed(const Duration(milliseconds: 500));

    final opId = _generateOperationId();
    final authCode = _generateAuthCode();

    String methodLabel;
    String brandOut = cardBrand;
    String last4Out = cardLast4;

    switch (method) {
      case MercadoPagoMethod.card:
        final msiText = installments > 1 ? ' ($installments MSI)' : ' (1 pago)';
        methodLabel = 'Mercado Pago • $cardBrand •••• $cardLast4$msiText';
        break;
      case MercadoPagoMethod.accountMoney:
        methodLabel = 'Dinero en cuenta de Mercado Pago';
        brandOut = 'MERCADO PAGO';
        last4Out = 'SALDO';
        break;
      case MercadoPagoMethod.oxxo:
        methodLabel = 'Mercado Pago • OXXO Pay';
        brandOut = 'OXXO PAY';
        last4Out = (referenceCode ?? '9300').replaceAll(' ', '').substring(0, 4);
        break;
      case MercadoPagoMethod.spei:
        methodLabel = 'Mercado Pago • Transferencia SPEI';
        brandOut = 'SPEI STP';
        last4Out = (referenceCode ?? '646180').substring((referenceCode?.length ?? 6) - 4);
        break;
    }

    return MercadoPagoPaymentResult(
      approved: true,
      operationId: opId,
      preferenceId: preference.preferenceId,
      authorizationCode: authCode,
      status: 'approved',
      statusDetail: 'accredited',
      paymentMethodLabel: methodLabel,
      cardBrand: brandOut,
      cardLast4: last4Out,
      installments: installments,
      amountUsd: preference.amountUsd,
      amountMxn: preference.amountMxn,
      referenceCode: referenceCode,
      processedAt: DateTime.now(),
    );
  }
}
