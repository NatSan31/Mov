import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mercado_pago_service.dart';
import '../../core/services/pdf_receipt_service.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../dashboard/main_navigation_screen.dart';
import '../../widgets/custom_button.dart';

class OrderSuccessScreen extends StatelessWidget {
  final String orderId;
  final double amount;
  final bool isSubscription;
  final String? subscriptionPlanName;
  final String? mpOperationId;
  final String? mpPaymentMethod;
  final String? mpAuthCode;
  final String? mpReference;
  final OrderModel? order;

  const OrderSuccessScreen({
    super.key,
    required this.orderId,
    required this.amount,
    this.isSubscription = false,
    this.subscriptionPlanName,
    this.mpOperationId,
    this.mpPaymentMethod,
    this.mpAuthCode,
    this.mpReference,
    this.order,
  });

  static const Color mpBlue = Color(0xFF009EE3);
  static const Color mpGreen = Color(0xFF00A650);

  @override
  Widget build(BuildContext context) {
    final trackingCode = 'FPX-${orderId.substring(0, orderId.length.clamp(0, 8)).toUpperCase()}-MX';
    final operationNum = mpOperationId ?? orderId.replaceAll('MP-', '').toUpperCase();
    final amountMxn = MercadoPagoService().convertUsdToMxn(amount);
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape ||
        MediaQuery.of(context).size.width >= 760;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: mpGreen,
        foregroundColor: Colors.white,
        title: const Text('Comprobante Mercado Pago'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: isLandscape
            ? _buildLandscapeLayout(context, trackingCode, operationNum, amountMxn)
            : _buildPortraitLayout(context, trackingCode, operationNum, amountMxn),
      ),
    );
  }

  Widget _buildPortraitLayout(
    BuildContext context,
    String trackingCode,
    String operationNum,
    double amountMxn,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildApprovalHeader(operationNum),
          const SizedBox(height: 22),
          if (!isSubscription) ...[
            _buildTrackingCard(context, trackingCode),
            const SizedBox(height: 18),
          ],
          _buildFiscalReceiptCard(context, operationNum, amountMxn),
          const SizedBox(height: 24),
          _buildReturnButton(context),
        ],
      ),
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    String trackingCode,
    String operationNum,
    double amountMxn,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 10, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildApprovalHeader(operationNum),
                if (!isSubscription) ...[
                  const SizedBox(height: 16),
                  _buildTrackingCard(context, trackingCode),
                ],
              ],
            ),
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(10, 16, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFiscalReceiptCard(context, operationNum, amountMxn),
                const SizedBox(height: 20),
                _buildReturnButton(context),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildApprovalHeader(String operationNum) {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: mpGreen.withOpacity(0.18),
            shape: BoxShape.circle,
            border: Border.all(color: mpGreen, width: 2.5),
          ),
          child: const Icon(Icons.check, size: 42, color: mpGreen),
        ),
        const SizedBox(height: 14),
        Text(
          isSubscription ? '¡Listo! Suscripción Acreditada' : '¡Listo! Se acreditó tu pago',
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: mpBlue.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: mpBlue.withOpacity(0.5)),
          ),
          child: Text(
            'Operación Mercado Pago #$operationNum',
            style: const TextStyle(color: mpBlue, fontWeight: FontWeight.bold, fontSize: 11),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          isSubscription
              ? 'Tu plan $subscriptionPlanName ya está activo en tu membresía digital.'
              : 'Tu pedido fue acreditado vía Mercado Pago y transferido al centro de logística express.',
          style: const TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTrackingCard(BuildContext context, String trackingCode) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: mpGreen.withOpacity(0.4), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: const [
                  Icon(Icons.local_shipping, color: AppColors.secondary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'SEGUIMIENTO EN VIVO',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12, letterSpacing: 1),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: mpGreen.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'EN RUTA',
                  style: TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 10),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Número de Guía: $trackingCode',
            style: const TextStyle(fontFamily: 'Courier', fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 14),
          _buildTrackingStep(
            icon: Icons.credit_score,
            title: 'Pago Acreditado en Mercado Pago',
            subtitle: 'Validación biométrica y antifraude aprobada al instante',
            isCompleted: true,
            isCurrent: false,
          ),
          _buildTrackingStep(
            icon: Icons.inventory_2_outlined,
            title: 'Empacado en Almacén FitPulse',
            subtitle: 'Artículos verificados y sellados con precinto de seguridad',
            isCompleted: true,
            isCurrent: false,
          ),
          _buildTrackingStep(
            icon: Icons.two_wheeler,
            title: 'En Camino con Repartidor Express',
            subtitle: 'Repartidor: Carlos M. (Unidad Eléctrica FitPulse #12)',
            isCompleted: false,
            isCurrent: true,
          ),
          _buildTrackingStep(
            icon: Icons.home_outlined,
            title: 'Entrega Estimada en Domicilio',
            subtitle: 'Estimado de recepción: Hoy antes de las 18:30 hrs',
            isCompleted: false,
            isCurrent: false,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildFiscalReceiptCard(BuildContext context, String operationNum, double amountMxn) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: mpBlue.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'COMPROBANTE MERCADO PAGO',
                  style: TextStyle(color: mpBlue, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 0.8),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: () => _showFiscalQrDialog(context, operationNum, amountMxn),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: mpBlue.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: mpBlue.withOpacity(0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(Icons.qr_code_2, color: mpBlue, size: 18),
                      SizedBox(width: 4),
                      Text(
                        'VER QR',
                        style: TextStyle(color: mpBlue, fontSize: 10, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 16, color: Colors.white12),
          _buildReceiptRow('Operación MP', '#$operationNum'),
          if (mpAuthCode != null && mpAuthCode!.isNotEmpty)
            _buildReceiptRow('Código Autorización', mpAuthCode!),
          _buildReceiptRow(
            'Fecha & Hora',
            '${DateTime.now().day}/${DateTime.now().month}/${DateTime.now().year} - ${DateTime.now().hour}:${DateTime.now().minute.toString().padLeft(2, '0')} hrs',
          ),
          _buildReceiptRow('Medio de Pago', mpPaymentMethod ?? 'Mercado Pago Checkout Pro'),
          if (mpReference != null && mpReference!.isNotEmpty)
            _buildReceiptRow('Referencia', mpReference!),
          _buildReceiptRow('Protección', 'Compra Protegida Mercado Pago'),
          const Divider(height: 16, color: Colors.white12),
          _buildReceiptRow('Subtotal', '\$${(amountMxn * 0.862).toStringAsFixed(2)} MXN'),
          _buildReceiptRow('Impuestos (IVA 16%)', '\$${(amountMxn * 0.138).toStringAsFixed(2)} MXN'),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TOTAL ACREDITADO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '\$${amountMxn.toStringAsFixed(2)} MXN',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17, color: mpGreen),
                  ),
                  Text(
                    '(\$${amount.toStringAsFixed(2)} USD)',
                    style: const TextStyle(color: Colors.grey, fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReturnButton(BuildContext context) {
    final user = context.read<AuthProvider>().currentUser;
    final effectiveOrder = order ??
        OrderModel(
          id: orderId,
          userId: user?.uid ?? '',
          items: [],
          subtotal: amount,
          total: amount,
          createdAt: DateTime.now(),
          status: 'Aprobado vía Mercado Pago',
          paymentLast4: 'MP',
          paymentCardBrand: 'Mercado Pago',
          mercadoPagoOperationId: mpOperationId,
          authorizationCode: mpAuthCode,
          paymentMethodLabel: mpPaymentMethod,
          referenceCode: mpReference,
          isSubscription: isSubscription,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: mpBlue,
            side: const BorderSide(color: mpBlue, width: 1.5),
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
          label: const Text(
            'VER Y DESCARGAR COMPROBANTE PDF',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          ),
          onPressed: () {
            PdfReceiptService().openPdfPreviewScreen(
              context,
              order: effectiveOrder,
              buyerName: user?.displayName ?? 'Atleta FitPulse',
              buyerEmail: user?.email ?? 'cliente@fitpulse.club',
            );
          },
        ),
        const SizedBox(height: 12),
        CustomButton(
          text: 'VOLVER AL INICIO',
          icon: Icons.home,
          onPressed: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
              (route) => false,
            );
          },
        ),
      ],
    );
  }

  Widget _buildTrackingStep({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool isCompleted,
    required bool isCurrent,
    bool isLast = false,
  }) {
    final color = isCompleted
        ? mpGreen
        : isCurrent
            ? AppColors.secondary
            : Colors.grey;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                shape: BoxShape.circle,
                border: Border.all(color: color, width: 2),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 30,
                color: isCompleted ? mpGreen.withOpacity(0.5) : Colors.white12,
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: isCurrent ? mpBlue : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReceiptRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  void _showFiscalQrDialog(BuildContext context, String operationNum, double amountMxn) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Factura CFDI 4.0 SAT',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.grey),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.qr_code_2, size: 170, color: Colors.black87),
                    const SizedBox(height: 6),
                    Text(
                      'MP OP: #$operationNum',
                      style: const TextStyle(
                        fontFamily: 'Courier',
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text('Emisor:', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        Text('FITPULSE MÉXICO S.A. DE C.V.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: const [
                        Text('Pasarela:', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        Text('Mercado Pago México', style: TextStyle(color: mpBlue, fontWeight: FontWeight.bold, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total:', style: TextStyle(color: Colors.grey, fontSize: 11)),
                        Text('\$${amountMxn.toStringAsFixed(2)} MXN', style: const TextStyle(color: mpGreen, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: mpBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.picture_as_pdf, size: 18),
                label: const Text('GENERAR Y DESCARGAR PDF', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  final user = context.read<AuthProvider>().currentUser;
                  final effectiveOrder = order ??
                      OrderModel(
                        id: orderId,
                        userId: user?.uid ?? '',
                        items: [],
                        subtotal: amount,
                        total: amount,
                        createdAt: DateTime.now(),
                        status: 'Aprobado vía Mercado Pago',
                        paymentLast4: 'MP',
                        paymentCardBrand: 'Mercado Pago',
                        mercadoPagoOperationId: mpOperationId,
                        authorizationCode: mpAuthCode,
                        paymentMethodLabel: mpPaymentMethod,
                        referenceCode: mpReference,
                        isSubscription: isSubscription,
                      );
                  PdfReceiptService().openPdfPreviewScreen(
                    context,
                    order: effectiveOrder,
                    buyerName: user?.displayName ?? 'Atleta FitPulse',
                    buyerEmail: user?.email ?? 'cliente@fitpulse.club',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
