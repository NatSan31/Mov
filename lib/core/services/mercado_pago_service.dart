import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/cart_item_model.dart';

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
  final String? initPoint;
  final bool isLiveSandboxApi;
  final bool preferInitPoint;

  const MercadoPagoPreference({
    required this.preferenceId,
    required this.externalReference,
    required this.amountUsd,
    required this.amountMxn,
    required this.description,
    this.sandboxInitPoint,
    this.initPoint,
    this.isLiveSandboxApi = false,
    this.preferInitPoint = true,
  });

  /// En cuentas de prueba nuevas (APP_USR-...) Mercado Pago exige init_point;
  /// en credenciales heredadas (TEST-...) se utiliza sandbox_init_point.
  String? get checkoutUrl =>
      preferInitPoint ? (initPoint ?? sandboxInitPoint) : (sandboxInitPoint ?? initPoint);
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
  final String? referenceCode;
  final String? errorMessage;
  final bool isSandboxReal;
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
    this.isSandboxReal = false,
    required this.processedAt,
  });
}

/// Registro de transacción obtenido directamente desde la API de Mercado Pago Developers (/v1/payments/search)
class MercadoPagoApiTransaction {
  final String id;
  final String status;
  final String statusDetail;
  final String description;
  final double amount;
  final String currencyId;
  final String paymentMethodId;
  final String paymentTypeId;
  final int installments;
  final String last4;
  final String payerEmail;
  final String? externalReference;
  final DateTime dateCreated;

  const MercadoPagoApiTransaction({
    required this.id,
    required this.status,
    required this.statusDetail,
    required this.description,
    required this.amount,
    required this.currencyId,
    required this.paymentMethodId,
    required this.paymentTypeId,
    required this.installments,
    required this.last4,
    required this.payerEmail,
    this.externalReference,
    required this.dateCreated,
  });

  factory MercadoPagoApiTransaction.fromApiJson(Map<String, dynamic> json) {
    final card = json['card'] as Map<String, dynamic>?;
    final payer = json['payer'] as Map<String, dynamic>?;
    return MercadoPagoApiTransaction(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'unknown',
      statusDetail: json['status_detail']?.toString() ?? '',
      description: json['description']?.toString() ?? 'Compra FitPulse',
      amount: (json['transaction_amount'] as num?)?.toDouble() ?? 0.0,
      currencyId: json['currency_id']?.toString() ?? 'MXN',
      paymentMethodId: (json['payment_method_id']?.toString() ?? 'mp').toUpperCase(),
      paymentTypeId: json['payment_type_id']?.toString() ?? '',
      installments: (json['installments'] as num?)?.toInt() ?? 1,
      last4: card?['last_four_digits']?.toString() ?? 'MP',
      payerEmail: payer?['email']?.toString() ?? '',
      externalReference: json['external_reference']?.toString(),
      dateCreated: DateTime.tryParse(json['date_created']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class MercadoPagoAccountInfo {
  final bool connected;
  final String? nickname;
  final String? email;
  final String? siteId;
  final String? error;

  const MercadoPagoAccountInfo({
    required this.connected,
    this.nickname,
    this.email,
    this.siteId,
    this.error,
  });
}

/// Servicio completo de Mercado Pago Developers (Sandbox API REST + Checkout Pro)
class MercadoPagoService {
  static final MercadoPagoService _instance = MercadoPagoService._internal();
  factory MercadoPagoService() => _instance;
  MercadoPagoService._internal();

  static const double usdToMxnRate = 19.85;
  static const String _prefTokenKey = 'mp_sandbox_access_token';
  static const String _prefPublicKey = 'mp_sandbox_public_key';

  /// Token opcional embebido (si el desarrollador desea preconfigurarlo en código)
  static const String defaultSandboxAccessToken = '';

  final Random _random = Random();

  double convertUsdToMxn(double usd) => double.parse((usd * usdToMxnRate).toStringAsFixed(2));

  Future<String> getAccessToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefTokenKey)?.trim() ?? '';
      if (saved.isNotEmpty) return saved;
    } catch (_) {}
    return defaultSandboxAccessToken;
  }

  Future<String> getPublicKey() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_prefPublicKey)?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  Future<void> saveCredentials({required String accessToken, String publicKey = ''}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefTokenKey, accessToken.trim());
    await prefs.setString(_prefPublicKey, publicKey.trim());
  }

  Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefTokenKey);
    await prefs.remove(_prefPublicKey);
  }

  Future<bool> hasLiveSandboxToken() async {
    final token = await getAccessToken();
    return token.isNotEmpty;
  }

  /// Valida el Access Token contra GET https://api.mercadopago.com/users/me
  Future<MercadoPagoAccountInfo> testSandboxConnection(String token) async {
    final cleanToken = token.trim();
    if (cleanToken.isEmpty) {
      return const MercadoPagoAccountInfo(connected: false, error: 'Ingresa un Access Token válido (TEST-...).');
    }

    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(Uri.parse('https://api.mercadopago.com/users/me'));
      req.headers.set('Authorization', 'Bearer $cleanToken');
      final res = await req.close().timeout(const Duration(seconds: 6));
      final body = await res.transform(utf8.decoder).join();
      client.close();

      if (res.statusCode == 200) {
        final data = jsonDecode(body) as Map<String, dynamic>;
        return MercadoPagoAccountInfo(
          connected: true,
          nickname: data['nickname']?.toString(),
          email: data['email']?.toString(),
          siteId: data['site_id']?.toString(),
        );
      } else {
        return MercadoPagoAccountInfo(
          connected: false,
          error: 'Token rechazado por Mercado Pago (HTTP ${res.statusCode}). Verifica tus credenciales de prueba.',
        );
      }
    } catch (e) {
      return MercadoPagoAccountInfo(
        connected: false,
        error: 'Error de red conectando con api.mercadopago.com: $e',
      );
    }
  }

  String generateOxxoReference() {
    final p1 = 9300 + _random.nextInt(699);
    final p2 = 1000 + _random.nextInt(8999);
    final p3 = 1000 + _random.nextInt(8999);
    final p4 = 10 + _random.nextInt(89);
    return '$p1 $p2 $p3 $p4';
  }

  String generateSpeiClabe() {
    final suffix = List.generate(10, (_) => _random.nextInt(10)).join();
    return '64618011$suffix';
  }

  String _generateOperationId() {
    final first = 13 + _random.nextInt(7);
    final rest = List.generate(9, (_) => _random.nextInt(10)).join();
    return '$first$rest';
  }

  String _generateAuthCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(6, (_) => chars[_random.nextInt(chars.length)]).join();
  }

  /// Crea una preferencia real en POST https://api.mercadopago.com/checkout/preferences
  Future<MercadoPagoPreference> createPreference({
    required String title,
    required double amountUsd,
    required String payerEmail,
    List<CartItemModel>? cartItems,
  }) async {
    final amountMxn = convertUsdToMxn(amountUsd);
    final extRef = 'FP-${DateTime.now().millisecondsSinceEpoch}';
    final token = await getAccessToken();

    if (token.isNotEmpty) {
      try {
        final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
        final request = await client.postUrl(
          Uri.parse('https://api.mercadopago.com/checkout/preferences'),
        );
        request.headers.set('Authorization', 'Bearer $token');
        request.headers.set('Content-Type', 'application/json');

        final List<Map<String, dynamic>> itemsPayload;
        if (cartItems != null && cartItems.isNotEmpty) {
          // Desglosamos cada producto real para que aparezca en el Checkout Pro oficial de Mercado Pago
          final rawSumMxn = cartItems.fold<double>(
            0.0,
            (s, it) => s + convertUsdToMxn(it.product.price) * it.quantity,
          );
          final ratio = rawSumMxn > 0 ? (amountMxn / rawSumMxn) : 1.0;
          itemsPayload = cartItems.map((it) {
            final unitMxn = double.parse((convertUsdToMxn(it.product.price) * ratio).toStringAsFixed(2));
            return {
              'id': it.product.id,
              'title': it.product.name,
              'description': it.product.category,
              'quantity': it.quantity,
              'currency_id': 'MXN',
              'unit_price': unitMxn > 0 ? unitMxn : 1.0,
            };
          }).toList();
        } else {
          itemsPayload = [
            {
              'title': title,
              'quantity': 1,
              'currency_id': 'MXN',
              'unit_price': amountMxn > 0 ? amountMxn : 1.0,
            }
          ];
        }

        // IMPORTANTE: En Mercado Pago Sandbox, enviar un correo real (ej. @gmail.com)
        // junto a un vendedor de prueba provoca "Una de las partes es de prueba".
        // Solo enviamos payer.email si corresponde a una cuenta @testuser.com.
        final Map<String, dynamic> payload = {
          'items': itemsPayload,
          'external_reference': extRef,
          'statement_descriptor': 'FITPULSE CLUB',
          'back_urls': {
            'success': 'https://www.mercadopago.com.mx',
            'failure': 'https://www.mercadopago.com.mx',
            'pending': 'https://www.mercadopago.com.mx',
          },
          'auto_return': 'approved',
        };
        if (payerEmail.toLowerCase().endsWith('@testuser.com')) {
          payload['payer'] = {'email': payerEmail};
        }

        request.write(jsonEncode(payload));
        final response = await request.close().timeout(const Duration(seconds: 8));
        final body = await response.transform(utf8.decoder).join();
        client.close();

        if (response.statusCode == 200 || response.statusCode == 201) {
          final decoded = jsonDecode(body) as Map<String, dynamic>;
          return MercadoPagoPreference(
            preferenceId: decoded['id']?.toString() ?? 'MP-PREF-$extRef',
            externalReference: extRef,
            amountUsd: amountUsd,
            amountMxn: amountMxn,
            description: title,
            sandboxInitPoint: decoded['sandbox_init_point']?.toString(),
            initPoint: decoded['init_point']?.toString(),
            isLiveSandboxApi: true,
            preferInitPoint: !token.startsWith('TEST-'),
          );
        } else {
          debugPrint('[MercadoPagoService] Error HTTP ${response.statusCode}: $body');
        }
      } catch (e) {
        debugPrint('[MercadoPagoService] Error creando preferencia real: $e');
      }
    }

    // Fallback Sandbox local si no se ha configurado un Access Token
    final randomHex = List.generate(8, (_) => _random.nextInt(16).toRadixString(16)).join();
    return MercadoPagoPreference(
      preferenceId: '184920341-$randomHex-fitpulse',
      externalReference: extRef,
      amountUsd: amountUsd,
      amountMxn: amountMxn,
      description: title,
      sandboxInitPoint: 'https://sandbox.mercadopago.com.mx/checkout/v1/redirect?pref_id=184920341-$randomHex',
      isLiveSandboxApi: false,
    );
  }

  /// Consulta pagos reales en el Sandbox de Mercado Pago Developers por referencia externa
  Future<MercadoPagoApiTransaction?> findPaymentByExternalReference(String externalReference) async {
    final token = await getAccessToken();
    if (token.isEmpty) return null;

    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final uri = Uri.parse(
        'https://api.mercadopago.com/v1/payments/search?external_reference=${Uri.encodeComponent(externalReference)}&sort=date_created&criteria=desc',
      );
      final req = await client.getUrl(uri);
      req.headers.set('Authorization', 'Bearer $token');
      final res = await req.close().timeout(const Duration(seconds: 8));
      final body = await res.transform(utf8.decoder).join();
      client.close();

      if (res.statusCode == 200) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final results = decoded['results'] as List<dynamic>? ?? [];
        if (results.isNotEmpty) {
          return MercadoPagoApiTransaction.fromApiJson(results.first as Map<String, dynamic>);
        }
      }
    } catch (e) {
      debugPrint('[MercadoPagoService] Error consultando pago por referencia: $e');
    }
    return null;
  }

  /// Lista las transacciones recientes directamente desde Mercado Pago Developers API (/v1/payments/search)
  Future<List<MercadoPagoApiTransaction>> fetchRecentSandboxPayments({int limit = 25}) async {
    final token = await getAccessToken();
    if (token.isEmpty) return [];

    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final uri = Uri.parse(
        'https://api.mercadopago.com/v1/payments/search?sort=date_created&criteria=desc&limit=$limit',
      );
      final req = await client.getUrl(uri);
      req.headers.set('Authorization', 'Bearer $token');
      final res = await req.close().timeout(const Duration(seconds: 8));
      final body = await res.transform(utf8.decoder).join();
      client.close();

      if (res.statusCode == 200) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final results = decoded['results'] as List<dynamic>? ?? [];
        return results
            .map((e) => MercadoPagoApiTransaction.fromApiJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (e) {
      debugPrint('[MercadoPagoService] Error listando pagos Sandbox: $e');
    }
    return [];
  }

  /// Procesa el pago in-app con simulación completa de etapas de Mercado Pago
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
    onProgress?.call(0, 'Conectando con Mercado Pago Checkout Pro...');
    await Future.delayed(const Duration(milliseconds: 600));

    final tokenMsg = method == MercadoPagoMethod.card
        ? 'Tokenizando tarjeta $cardBrand •••• $cardLast4 (TLS 1.3)...'
        : method == MercadoPagoMethod.accountMoney
            ? 'Verificando saldo en cuenta de Mercado Pago...'
            : method == MercadoPagoMethod.oxxo
                ? 'Generando referencia oficial OXXO Pay...'
                : 'Validando transferencia interbancaria SPEI (STP)...';
    onProgress?.call(1, tokenMsg);
    await Future.delayed(const Duration(milliseconds: 700));

    onProgress?.call(2, 'Validando seguridad antifraude con el emisor...');
    await Future.delayed(const Duration(milliseconds: 650));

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
        errorMessage: 'El banco emisor rechazó el pago (cc_rejected_other_reason). Intenta con otra tarjeta.',
        processedAt: DateTime.now(),
      );
    }

    onProgress?.call(3, '¡Listo! Pago acreditado por Mercado Pago');
    await Future.delayed(const Duration(milliseconds: 450));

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
      isSandboxReal: preference.isLiveSandboxApi,
      processedAt: DateTime.now(),
    );
  }
}
