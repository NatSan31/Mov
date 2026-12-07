import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../models/order_model.dart';
import 'mercado_pago_service.dart';

/// Servicio generador de comprobantes y facturas PDF reales y descargables para cada compra
class PdfReceiptService {
  static final PdfReceiptService _instance = PdfReceiptService._internal();
  factory PdfReceiptService() => _instance;
  PdfReceiptService._internal();

  /// Genera los bytes del documento PDF oficial de la compra
  Future<Uint8List> buildOrderReceiptPdf({
    required OrderModel order,
    String buyerName = 'Atleta FitPulse',
    String buyerEmail = 'cliente@fitpulse.club',
  }) async {
    final doc = pw.Document(
      title: 'Comprobante FitPulse #${order.displayOperationId}',
      author: 'FitPulse México S.A. de C.V.',
      subject: 'Comprobante de Compra y Pago Mercado Pago',
    );

    final mpBlue = PdfColor.fromHex('#009EE3');
    final mpDark = PdfColor.fromHex('#002D5E');
    final mpGreen = PdfColor.fromHex('#00A650');
    final fitRed = PdfColor.fromHex('#E51A2E');
    final lightGray = PdfColor.fromHex('#F4F6F8');
    final borderGray = PdfColor.fromHex('#DDE3EA');
    final textMuted = PdfColor.fromHex('#667085');

    final dateStr = DateFormat('dd/MM/yyyy HH:mm').format(order.createdAt);
    final totalMxn = order.effectiveAmountMxn;
    final subtotalMxn = totalMxn * 0.862;
    final ivaMxn = totalMxn * 0.138;
    final discountMxn = MercadoPagoService().convertUsdToMxn(order.discount);

    final qrPayload =
        'FITPULSE|OP:${order.displayOperationId}|TOTAL_MXN:${totalMxn.toStringAsFixed(2)}|USD:${order.total.toStringAsFixed(2)}|DATE:$dateStr|MP:${order.paymentCardBrand}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // 1. ENCABEZADO CORPORATIVO FITPULSE + MERCADO PAGO
          pw.Container(
            padding: const pw.EdgeInsets.all(20),
            decoration: pw.BoxDecoration(
              color: mpDark,
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(12)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'FITPULSE CLUB & PRO SHOP',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'FITPULSE MEXICO S.A. DE C.V.  •  RFC: FPM260101ABC',
                      style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9),
                    ),
                    pw.Text(
                      'Comprobante Digital de Operacion y Recibo de Pago',
                      style: pw.TextStyle(color: mpBlue, fontSize: 10, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: pw.BoxDecoration(
                    color: mpGreen,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        'PAGO ACREDITADO',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'OP #${order.displayOperationId}',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 18),

          // 2. INFORMACIÓN DEL CLIENTE Y DE LA OPERACIÓN MERCADO PAGO
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: lightGray,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                    border: pw.Border.all(color: borderGray),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'DATOS DEL COMPRADOR',
                        style: pw.TextStyle(color: mpDark, fontSize: 9, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Divider(color: borderGray, height: 10),
                      _pdfInfoRow('Titular:', buyerName),
                      _pdfInfoRow('Correo:', buyerEmail),
                      _pdfInfoRow('ID Orden:', order.id.toUpperCase()),
                      _pdfInfoRow('Fecha:', '$dateStr hrs'),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 14),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: lightGray,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                    border: pw.Border.all(color: borderGray),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'DETALLES DE MERCADO PAGO',
                        style: pw.TextStyle(color: mpBlue, fontSize: 9, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Divider(color: borderGray, height: 10),
                      _pdfInfoRow('Operacion MP:', '#${order.displayOperationId}'),
                      _pdfInfoRow(
                        'Medio de Pago:',
                        order.paymentMethodLabel ?? '${order.paymentCardBrand} •••• ${order.paymentLast4}',
                      ),
                      _pdfInfoRow(
                        'Parcialidades:',
                        order.installments > 1 ? '${order.installments} Meses Sin Intereses' : '1 solo pago',
                      ),
                      _pdfInfoRow(
                        'Estado:',
                        order.isSandboxReal ? '${order.status} (Sandbox API)' : order.status,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 20),

          // 3. TABLA DETALLADA DE ARTÍCULOS COMPRADOS
          pw.Text(
            'CONCEPTOS Y ARTICULOS ADQUIRIDOS',
            style: pw.TextStyle(color: mpDark, fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),

          pw.TableHelper.fromTextArray(
            border: pw.TableBorder.all(color: borderGray, width: 0.8),
            headerDecoration: pw.BoxDecoration(color: mpDark),
            headerStyle: pw.TextStyle(color: PdfColors.white, fontSize: 9, fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 9, color: PdfColors.black),
            oddRowDecoration: pw.BoxDecoration(color: lightGray),
            cellPadding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            columnWidths: {
              0: const pw.FlexColumnWidth(0.9),
              1: const pw.FlexColumnWidth(3.6),
              2: const pw.FlexColumnWidth(1.5),
              3: const pw.FlexColumnWidth(1.6),
            },
            headers: const ['CANT.', 'DESCRIPCION', 'PRECIO UNIT.', 'IMPORTE MXN'],
            data: order.items.isNotEmpty
                ? order.items.map((item) {
                    final unitMxn = MercadoPagoService().convertUsdToMxn(item.product.price);
                    final lineMxn = unitMxn * item.quantity;
                    return [
                      '${item.quantity}',
                      '${item.product.name}\n(${item.product.category})',
                      '\$${unitMxn.toStringAsFixed(2)}',
                      '\$${lineMxn.toStringAsFixed(2)}',
                    ];
                  }).toList()
                : [
                    [
                      '1',
                      order.isSubscription ? 'Membresia Digital FitPulse Club' : 'Pedido FitPulse Pro Shop',
                      '\$${totalMxn.toStringAsFixed(2)}',
                      '\$${totalMxn.toStringAsFixed(2)}',
                    ]
                  ],
          ),

          pw.SizedBox(height: 20),

          // 4. RESUMEN FINANCIERO + CÓDIGO QR VECTORIAL ESCANEABLE
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Código QR real vectorial
              pw.Container(
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: borderGray),
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
                ),
                child: pw.Column(
                  children: [
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: qrPayload,
                      width: 96,
                      height: 96,
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text(
                      'SELLO DIGITAL CFDI 4.0',
                      style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: mpDark),
                    ),
                    pw.Text(
                      'Compra Protegida Mercado Pago',
                      style: pw.TextStyle(fontSize: 7, color: mpBlue),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 18),

              // Totales desglosados
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: lightGray,
                    borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
                    border: pw.Border.all(color: borderGray),
                  ),
                  child: pw.Column(
                    children: [
                      _totalRow('Subtotal (sin IVA):', '\$${subtotalMxn.toStringAsFixed(2)} MXN'),
                      if (discountMxn > 0)
                        _totalRow('Descuento aplicado:', '-\$${discountMxn.toStringAsFixed(2)} MXN', color: mpGreen),
                      _totalRow('IVA (16%):', '\$${ivaMxn.toStringAsFixed(2)} MXN'),
                      pw.Divider(color: borderGray, height: 14),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'TOTAL PAGADO:',
                            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: mpDark),
                          ),
                          pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.end,
                            children: [
                              pw.Text(
                                '\$${totalMxn.toStringAsFixed(2)} MXN',
                                style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: mpGreen),
                              ),
                              pw.Text(
                                'Equivalente a \$${order.total.toStringAsFixed(2)} USD',
                                style: pw.TextStyle(fontSize: 8, color: textMuted),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          pw.SizedBox(height: 24),

          // 5. PIE DE PÁGINA OFICIAL
          pw.Container(
            width: double.infinity,
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border(top: pw.BorderSide(color: fitRed, width: 1.5)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  'Gracias por tu compra en FitPulse Club & Pro Shop. Este comprobante respalda tu transaccion procesada con Mercado Pago.',
                  style: pw.TextStyle(fontSize: 8, color: textMuted),
                  textAlign: pw.TextAlign.center,
                ),
                if (order.authorizationCode != null && order.authorizationCode!.isNotEmpty)
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(top: 3),
                    child: pw.Text(
                      'Codigo de Autorizacion: ${order.authorizationCode}  •  Preferencia: ${order.mercadoPagoPreferenceId ?? "N/A"}',
                      style: pw.TextStyle(fontSize: 7.5, color: textMuted),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _pdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 72,
            child: pw.Text(
              label,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: PdfColors.grey700),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.black),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _totalRow(String label, String value, {PdfColor? color}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 3),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey800)),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: color ?? PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  /// Abre la pantalla interactiva de vista previa, descarga, guardado y envío del PDF
  Future<void> openPdfPreviewScreen(
    BuildContext context, {
    required OrderModel order,
    required String buyerName,
    required String buyerEmail,
  }) async {
    final fileName = 'Comprobante_FitPulse_${order.displayOperationId}.pdf';

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: const Color(0xFF002D5E),
            foregroundColor: Colors.white,
            title: Text('PDF • Op #${order.displayOperationId}'),
          ),
          body: PdfPreview(
            pdfFileName: fileName,
            canChangeOrientation: false,
            canChangePageFormat: false,
            canDebug: false,
            allowPrinting: true,
            allowSharing: true,
            build: (_) => buildOrderReceiptPdf(
              order: order,
              buyerName: buyerName,
              buyerEmail: buyerEmail,
            ),
          ),
        ),
      ),
    );
  }

  /// Descarga / comparte directamente el PDF en un solo toque
  Future<void> shareDirectPdf({
    required OrderModel order,
    required String buyerName,
    required String buyerEmail,
  }) async {
    final bytes = await buildOrderReceiptPdf(
      order: order,
      buyerName: buyerName,
      buyerEmail: buyerEmail,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: 'Comprobante_FitPulse_${order.displayOperationId}.pdf',
    );
  }
}
