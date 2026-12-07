import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../core/services/mercado_pago_service.dart';

class _SandboxConfigState extends ChangeNotifier {
  final TextEditingController tokenController = TextEditingController();
  final TextEditingController publicKeyController = TextEditingController();

  bool isLoading = true;
  bool isTesting = false;
  MercadoPagoAccountInfo? accountInfo;
  String? statusMessage;

  _SandboxConfigState() {
    _loadCurrent();
  }

  Future<void> _loadCurrent() async {
    final service = MercadoPagoService();
    tokenController.text = await service.getAccessToken();
    publicKeyController.text = await service.getPublicKey();
    isLoading = false;
    notifyListeners();
  }

  Future<bool> testAndSave() async {
    isTesting = true;
    statusMessage = null;
    accountInfo = null;
    notifyListeners();

    final service = MercadoPagoService();
    final info = await service.testSandboxConnection(tokenController.text);
    accountInfo = info;

    if (info.connected) {
      await service.saveCredentials(
        accessToken: tokenController.text,
        publicKey: publicKeyController.text,
      );
      statusMessage = 'Conectado a Mercado Pago Developers (${info.nickname ?? info.email ?? "Sandbox"} • ${info.siteId ?? "MLM"})';
    } else {
      statusMessage = info.error;
    }

    isTesting = false;
    notifyListeners();
    return info.connected;
  }

  Future<void> clearToken() async {
    await MercadoPagoService().clearCredentials();
    tokenController.clear();
    publicKeyController.clear();
    accountInfo = null;
    statusMessage = 'Credenciales eliminadas. Se usará el motor integrado.';
    notifyListeners();
  }

  @override
  void dispose() {
    tokenController.dispose();
    publicKeyController.dispose();
    super.dispose();
  }
}

/// Diálogo para conectar las credenciales reales de prueba (TEST-...) de Mercado Pago Developers
Future<bool?> showMercadoPagoSandboxDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => ChangeNotifierProvider(
      create: (_) => _SandboxConfigState(),
      child: const _MercadoPagoSandboxDialogBody(),
    ),
  );
}

class _MercadoPagoSandboxDialogBody extends StatelessWidget {
  const _MercadoPagoSandboxDialogBody();

  static const Color mpBlue = Color(0xFF009EE3);
  static const Color mpGreen = Color(0xFF00A650);

  @override
  Widget build(BuildContext context) {
    final state = context.watch<_SandboxConfigState>();

    return AlertDialog(
      backgroundColor: AppColors.darkSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: mpBlue.withOpacity(0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.vpn_key_outlined, color: mpBlue, size: 20),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Mercado Pago Developers (Sandbox)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 400,
          child: state.isLoading
              ? const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator(color: mpBlue)),
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Pega tu Access Token de Prueba (TEST-...) obtenido en mercadopago.com.mx/developers para crear preferencias reales, abrir el Checkout Pro web oficial y consultar tus pagos en vivo.',
                      style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: state.tokenController,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'Courier'),
                      decoration: InputDecoration(
                        labelText: 'Access Token de Prueba (TEST-...)',
                        hintText: 'TEST-1234567890123456-...',
                        prefixIcon: const Icon(Icons.key, color: mpBlue, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: state.publicKeyController,
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'Courier'),
                      decoration: InputDecoration(
                        labelText: 'Public Key de Prueba (Opcional)',
                        hintText: 'TEST-xxxxxxxx-xxxx-...',
                        prefixIcon: const Icon(Icons.public, color: Colors.grey, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    if (state.statusMessage != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: (state.accountInfo?.connected == true ? mpGreen : AppColors.warning)
                              .withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: state.accountInfo?.connected == true ? mpGreen : AppColors.warning,
                          ),
                        ),
                        child: Text(
                          state.statusMessage!,
                          style: TextStyle(
                            color: state.accountInfo?.connected == true ? Colors.greenAccent : AppColors.warning,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: state.isTesting
              ? null
              : () async {
                  await state.clearToken();
                },
          child: const Text('Limpiar', style: TextStyle(color: Colors.grey)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cerrar', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: mpBlue,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: state.isTesting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.check_circle_outline, size: 16),
          label: Text(state.isTesting ? 'Validando...' : 'Conectar y Guardar', style: const TextStyle(fontSize: 12)),
          onPressed: state.isTesting
              ? null
              : () async {
                  final ok = await state.testAndSave();
                  if (ok && context.mounted) {
                    await Future.delayed(const Duration(milliseconds: 650));
                    if (context.mounted) Navigator.of(context).pop(true);
                  }
                },
        ),
      ],
    );
  }
}
