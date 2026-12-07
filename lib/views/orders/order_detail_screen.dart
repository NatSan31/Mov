import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/mercado_pago_service.dart';
import '../../core/services/pdf_receipt_service.dart';
import '../../core/utils/responsive_layout.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/cached_network_image_wrapper.dart';

class OrderDetailScreen extends StatelessWidget {
  final OrderModel order;

  const OrderDetailScreen({super.key, required this.order});

  static const Color mpBlue = Color(0xFF009EE3);
  static const Color mpDarkBlue = Color(0xFF002D5E);
  static const Color mpGreen = Color(0xFF00A650);

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().currentUser;
    final buyerName = user?.displayName ?? 'Atleta FitPulse';
    final buyerEmail = user?.email ?? 'cliente@fitpulse.club';
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    final dateFormatted = DateFormat('dd MMM yyyy • HH:mm').format(order.createdAt);
    final totalMxn = order.effectiveAmountMxn;
    final subtotalMxn = totalMxn * 0.862;
    final ivaMxn = totalMxn * 0.138;
    final discountMxn = MercadoPagoService().convertUsdToMxn(order.discount);

    final headerCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [mpDarkBlue, Color(0xFF004C8C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: mpGreen.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: mpGreen),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle, color: Color(0xFF69F0AE), size: 14),
                    const SizedBox(width: 5),
                    Text(
                      order.status,
                      style: const TextStyle(color: Color(0xFF69F0AE), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              if (order.isSandboxReal)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: mpBlue.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'MP SANDBOX API',
                    style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Operación #${order.displayOperationId}',
            style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            '$dateFormatted hrs',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TOTAL ACREDITADO', style: TextStyle(color: Colors.white54, fontSize: 10)),
                  Text(
                    '\$${totalMxn.toStringAsFixed(2)} MXN',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              Text(
                '\$${order.total.toStringAsFixed(2)} USD',
                style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );

    final itemsCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'ARTÍCULOS COMPRADOS',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1, color: Colors.grey),
              ),
              Text(
                '${order.items.fold<int>(0, (s, i) => s + i.quantity)} ud.',
                style: const TextStyle(color: mpBlue, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ],
          ),
          const Divider(height: 18, color: Colors.white12),
          if (order.items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Compra registrada en FitPulse Club',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            )
          else
            ...order.items.map((item) {
              final unitMxn = MercadoPagoService().convertUsdToMxn(item.product.price);
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    CachedImageWrapper(
                      imageUrl: item.product.imageUrl,
                      width: 54,
                      height: 54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.quantity}x \$${unitMxn.toStringAsFixed(2)} MXN • ${item.product.category}',
                            style: const TextStyle(color: Colors.grey, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '\$${(unitMxn * item.quantity).toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: AppColors.secondary),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );

    final paymentBreakdownCard = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color ?? AppColors.darkCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: mpBlue.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.receipt_long, color: mpBlue, size: 18),
              SizedBox(width: 8),
              Text(
                'DESGLOSE DE PAGO MERCADO PAGO',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1, color: mpBlue),
              ),
            ],
          ),
          const Divider(height: 18, color: Colors.white12),
          _row('ID de Orden', order.id.toUpperCase()),
          _row('Operación Mercado Pago', '#${order.displayOperationId}'),
          _row(
            'Medio de Pago',
            order.paymentMethodLabel ?? '${order.paymentCardBrand} •••• ${order.paymentLast4}',
          ),
          _row(
            'Parcialidades',
            order.installments > 1 ? '${order.installments} Meses Sin Intereses' : '1 solo pago',
          ),
          if (order.authorizationCode != null && order.authorizationCode!.isNotEmpty)
            _row('Código de Autorización', order.authorizationCode!),
          if (order.referenceCode != null && order.referenceCode!.isNotEmpty)
            _row('Referencia / CLABE', order.referenceCode!),
          const Divider(height: 16, color: Colors.white12),
          _row('Subtotal (sin IVA)', '\$${subtotalMxn.toStringAsFixed(2)} MXN'),
          if (discountMxn > 0) _row('Descuento Cupón', '-\$${discountMxn.toStringAsFixed(2)} MXN', color: mpGreen),
          _row('IVA (16%)', '\$${ivaMxn.toStringAsFixed(2)} MXN'),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('TOTAL PAGADO', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
              Text(
                '\$${totalMxn.toStringAsFixed(2)} MXN',
                style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: mpGreen),
              ),
            ],
          ),
        ],
      ),
    );

    final pdfActions = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 52),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.picture_as_pdf),
          label: const Text(
            'VER Y DESCARGAR COMPROBANTE PDF',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          ),
          onPressed: () {
            PdfReceiptService().openPdfPreviewScreen(
              context,
              order: order,
              buyerName: buyerName,
              buyerEmail: buyerEmail,
            );
          },
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: mpBlue,
            side: const BorderSide(color: mpBlue),
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.share_outlined, size: 18),
          label: const Text(
            'COMPARTIR / GUARDAR PDF DIRECTO',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          onPressed: () async {
            await PdfReceiptService().shareDirectPdf(
              order: order,
              buyerName: buyerName,
              buyerEmail: buyerEmail,
            );
          },
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('Compra #${order.displayOperationId}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primaryLight),
            tooltip: 'Generar PDF',
            onPressed: () {
              PdfReceiptService().openPdfPreviewScreen(
                context,
                order: order,
                buyerName: buyerName,
                buyerEmail: buyerEmail,
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: isHorizontal
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 16, 10, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          headerCard,
                          const SizedBox(height: 16),
                          itemsCard,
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
                          paymentBreakdownCard,
                          const SizedBox(height: 16),
                          pdfActions,
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    headerCard,
                    const SizedBox(height: 16),
                    itemsCard,
                    const SizedBox(height: 16),
                    paymentBreakdownCard,
                    const SizedBox(height: 20),
                    pdfActions,
                    const SizedBox(height: 24),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: color),
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
