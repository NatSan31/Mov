import 'cart_item_model.dart';

class OrderModel {
  final String id;
  final String userId;
  final List<CartItemModel> items;
  final double subtotal;
  final double discount;
  final double total;
  final DateTime createdAt;
  final String status; // 'Aprobado vía Mercado Pago', 'Completado', 'Pendiente', etc.
  final String paymentLast4;
  final String paymentCardBrand;

  // Metadatos completos de Mercado Pago (compatibles hacia atrás con órdenes previas)
  final String? mercadoPagoOperationId;
  final String? mercadoPagoPreferenceId;
  final String? authorizationCode;
  final String? paymentMethodLabel;
  final int installments;
  final double? amountMxn;
  final String? referenceCode;
  final bool isSandboxReal;
  final bool isSubscription;

  OrderModel({
    required this.id,
    required this.userId,
    required this.items,
    required this.subtotal,
    this.discount = 0.0,
    required this.total,
    required this.createdAt,
    this.status = 'Completado',
    required this.paymentLast4,
    required this.paymentCardBrand,
    this.mercadoPagoOperationId,
    this.mercadoPagoPreferenceId,
    this.authorizationCode,
    this.paymentMethodLabel,
    this.installments = 1,
    this.amountMxn,
    this.referenceCode,
    this.isSandboxReal = false,
    this.isSubscription = false,
  });

  double get effectiveAmountMxn => amountMxn ?? double.parse((total * 19.85).toStringAsFixed(2));

  String get displayOperationId =>
      mercadoPagoOperationId ?? id.replaceAll('MP-', '').substring(0, id.replaceAll('MP-', '').length.clamp(0, 12)).toUpperCase();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'items': items.map((x) => x.toMap()).toList(),
      'subtotal': subtotal,
      'discount': discount,
      'total': total,
      'createdAt': createdAt.toIso8601String(),
      'status': status,
      'paymentLast4': paymentLast4,
      'paymentCardBrand': paymentCardBrand,
      'mercadoPagoOperationId': mercadoPagoOperationId,
      'mercadoPagoPreferenceId': mercadoPagoPreferenceId,
      'authorizationCode': authorizationCode,
      'paymentMethodLabel': paymentMethodLabel,
      'installments': installments,
      'amountMxn': effectiveAmountMxn,
      'referenceCode': referenceCode,
      'isSandboxReal': isSandboxReal,
      'isSubscription': isSubscription,
    };
  }

  factory OrderModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    return OrderModel(
      id: docId ?? map['id'] ?? '',
      userId: map['userId'] ?? '',
      items: (map['items'] as List<dynamic>?)
              ?.map((item) => CartItemModel.fromMap(item as Map<String, dynamic>))
              .toList() ??
          [],
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      discount: (map['discount'] as num?)?.toDouble() ?? 0.0,
      total: (map['total'] as num?)?.toDouble() ?? 0.0,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt']) ?? DateTime.now()
          : DateTime.now(),
      status: map['status'] ?? 'Completado',
      paymentLast4: map['paymentLast4'] ?? '0000',
      paymentCardBrand: map['paymentCardBrand'] ?? 'Mercado Pago',
      mercadoPagoOperationId: map['mercadoPagoOperationId']?.toString(),
      mercadoPagoPreferenceId: map['mercadoPagoPreferenceId']?.toString(),
      authorizationCode: map['authorizationCode']?.toString(),
      paymentMethodLabel: map['paymentMethodLabel']?.toString(),
      installments: (map['installments'] as num?)?.toInt() ?? 1,
      amountMxn: (map['amountMxn'] as num?)?.toDouble(),
      referenceCode: map['referenceCode']?.toString(),
      isSandboxReal: map['isSandboxReal'] == true,
      isSubscription: map['isSubscription'] == true,
    );
  }
}
