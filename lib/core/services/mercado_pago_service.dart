import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/cart_item_model.dart';
import '../../models/order_model.dart';
import '../../models/product_model.dart';
import 'firebase_service.dart';

class MercadoPagoPreference {
  final String preferenceId;
  final String externalReference;
  final double amountMxn;
  final String description;
  final String? sandboxInitPoint;
  final String? initPoint;
  final bool isLiveSandboxApi;
  final bool preferInitPoint;

  const MercadoPagoPreference({
    required this.preferenceId,
    required this.externalReference,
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
  final String status; // 'approved', 'pending', 'in_process', 'rejected'
  final String statusDetail;
  final String paymentMethodLabel;
  final String cardBrand;
  final String cardLast4;
  final int installments;
  final double amountMxn;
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
    required this.amountMxn,
    this.errorMessage,
    this.isSandboxReal = true,
    required this.processedAt,
  });
}

/// Transacción real obtenida desde GET https://api.mercadopago.com/v1/payments/search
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
      paymentMethodId: (json['payment_method_id']?.toString() ?? 'MP').toUpperCase(),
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

/// Servicio real de Mercado Pago Checkout Pro (MXN puro + sincronización con Firestore)
class MercadoPagoService {
  static final MercadoPagoService _instance = MercadoPagoService._internal();
  factory MercadoPagoService() => _instance;
  MercadoPagoService._internal();

  static const String _prefTokenKey = 'mp_sandbox_access_token';
  static const String _prefPublicKey = 'mp_sandbox_public_key';
  static const String defaultSandboxAccessToken = '';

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
      return const MercadoPagoAccountInfo(connected: false, error: 'Ingresa tu Access Token de prueba.');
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
          error: 'Token rechazado por Mercado Pago (HTTP ${res.statusCode}). Verifica que pegaste el Access Token (el código largo).',
        );
      }
    } catch (e) {
      return MercadoPagoAccountInfo(
        connected: false,
        error: 'Error de red conectando con api.mercadopago.com: $e',
      );
    }
  }

  /// Crea una preferencia real en POST https://api.mercadopago.com/checkout/preferences (100% MXN)
  Future<MercadoPagoPreference?> createPreference({
    required String title,
    required double amountMxn,
    List<CartItemModel>? cartItems,
    bool isSubscription = false,
  }) async {
    final token = await getAccessToken();
    if (token.isEmpty) return null;

    final prefix = isSubscription ? 'FPSUB' : 'FPORD';
    final extRef = '$prefix-${DateTime.now().millisecondsSinceEpoch}';

    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
      final request = await client.postUrl(
        Uri.parse('https://api.mercadopago.com/checkout/preferences'),
      );
      request.headers.set('Authorization', 'Bearer $token');
      request.headers.set('Content-Type', 'application/json');

      final List<Map<String, dynamic>> itemsPayload;
      if (cartItems != null && cartItems.isNotEmpty) {
        final rawSum = cartItems.fold<double>(0.0, (s, it) => s + it.totalPrice);
        final ratio = rawSum > 0 ? (amountMxn / rawSum) : 1.0;
        itemsPayload = cartItems.map((it) {
          final adjustedUnit = double.parse((it.product.price * ratio).toStringAsFixed(2));
          return {
            'id': it.product.id,
            'title': it.product.name,
            'description': it.product.category,
            'quantity': it.quantity,
            'currency_id': 'MXN',
            'unit_price': adjustedUnit > 0 ? adjustedUnit : 1.0,
          };
        }).toList();
      } else {
        itemsPayload = [
          {
            'title': title,
            'quantity': 1,
            'currency_id': 'MXN',
            'unit_price': double.parse(amountMxn.toStringAsFixed(2)),
          }
        ];
      }

      // Deep-link fitpulse://mp/success para que "Volver a la tienda" regrese directo a la app
      final Map<String, dynamic> payload = {
        'items': itemsPayload,
        'external_reference': extRef,
        'statement_descriptor': 'FITPULSE CLUB',
        'back_urls': {
          'success': 'fitpulse://mp/success',
          'failure': 'fitpulse://mp/failure',
          'pending': 'fitpulse://mp/pending',
        },
        'auto_return': 'approved',
      };

      request.write(jsonEncode(payload));
      final response = await request.close().timeout(const Duration(seconds: 8));
      final body = await response.transform(utf8.decoder).join();
      client.close();

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        return MercadoPagoPreference(
          preferenceId: decoded['id']?.toString() ?? 'MP-PREF-$extRef',
          externalReference: extRef,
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
    return null;
  }

  /// Busca el pago acreditado en Mercado Pago por external_reference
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

  /// Lista las transacciones recientes directamente desde la API de Mercado Pago Developers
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

  /// Sincroniza automáticamente los pagos reales de Mercado Pago que aún no estén en Firestore /orders del usuario
  Future<int> syncMercadoPagoPaymentsToUserProfile(String userId) async {
    if (userId.isEmpty) return 0;
    final token = await getAccessToken();
    if (token.isEmpty) return 0;

    try {
      final firebase = FirebaseService();
      if (firebase.firestore == null) return 0;

      final mpPayments = await fetchRecentSandboxPayments(limit: 20);
      if (mpPayments.isEmpty) return 0;

      final existingDocs = await firebase.firestore!
          .collection('orders')
          .where('userId', isEqualTo: userId)
          .get();

      final existingIds = existingDocs.docs.map((d) => d.id).toSet();
      final existingOpIds = existingDocs.docs
          .map((d) => d.data()['mercadoPagoOperationId']?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .toSet();

      int imported = 0;
      for (final tx in mpPayments) {
        if (tx.id.isEmpty) continue;
        final docId = 'MP-${tx.id}';
        if (existingIds.contains(docId) || existingOpIds.contains(tx.id)) {
          continue;
        }

        final isSub = (tx.externalReference?.startsWith('FPSUB') ?? false) ||
            tx.description.toLowerCase().contains('membresía') ||
            tx.description.toLowerCase().contains('plan');

        final statusEs = tx.status == 'approved'
            ? (isSub ? 'Suscripción Activa • Mercado Pago' : 'Aprobado vía Mercado Pago')
            : tx.status == 'pending' || tx.status == 'in_process'
                ? 'Pendiente • Mercado Pago'
                : 'Rechazado (${tx.status})';

        final syntheticProduct = ProductModel(
          id: 'mp_item_${tx.id}',
          name: tx.description.isNotEmpty ? tx.description : 'Compra Mercado Pago #${tx.id}',
          description: 'Operación acreditada en Mercado Pago',
          price: tx.amount,
          category: isSub ? 'Membresía Club' : 'Pro Shop',
          imageUrl: isSub
              ? 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?auto=format&fit=crop&w=600&q=80'
              : 'https://images.unsplash.com/photo-1579722821273-0f6c7d44362f?auto=format&fit=crop&w=600&q=80',
          rating: 5.0,
          stock: 1,
        );

        final order = OrderModel(
          id: docId,
          userId: userId,
          items: [CartItemModel(product: syntheticProduct, quantity: 1)],
          subtotal: tx.amount,
          discount: 0.0,
          total: tx.amount,
          createdAt: tx.dateCreated,
          status: statusEs,
          paymentLast4: tx.last4,
          paymentCardBrand: tx.paymentMethodId,
          mercadoPagoOperationId: tx.id,
          authorizationCode: 'MP-${tx.status.toUpperCase()}',
          paymentMethodLabel: 'Mercado Pago • ${tx.paymentMethodId} •••• ${tx.last4} (${tx.installments}x)',
          installments: tx.installments,
          amountMxn: tx.amount,
          isSandboxReal: true,
          isSubscription: isSub,
        );

        await firebase.saveOrder(order);
        imported++;
      }

      return imported;
    } catch (e) {
      debugPrint('[MercadoPagoService] Error sincronizando pagos a Firestore: $e');
      return 0;
    }
  }
}
