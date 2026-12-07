import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class _ForgotFormState extends ChangeNotifier {
  final TextEditingController emailController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }
}

class ForgotPasswordScreen extends StatelessWidget {
  const ForgotPasswordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => _ForgotFormState(),
      child: const _ForgotPasswordContent(),
    );
  }
}

class _ForgotPasswordContent extends StatelessWidget {
  const _ForgotPasswordContent();

  @override
  Widget build(BuildContext context) {
    final formState = context.read<_ForgotFormState>();
    final formKey = GlobalKey<FormState>();
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar Contraseña')),
      body: SafeArea(
        child: Form(
          key: formKey,
          child: Consumer<AuthProvider>(
            builder: (context, auth, _) {
              final hero = Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.lock_reset, size: 60, color: AppColors.primary),
                  SizedBox(height: 16),
                  Text(
                    '¿Olvidaste tu contraseña?',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Ingresa el correo electrónico asociado a tu cuenta y te enviaremos las instrucciones de restablecimiento.',
                    style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.4),
                    textAlign: TextAlign.center,
                  ),
                ],
              );

              final actions = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (auth.errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.error),
                      ),
                      child: Text(auth.errorMessage!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
                    ),
                  if (auth.successMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.success.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.success),
                      ),
                      child: Text(auth.successMessage!, style: const TextStyle(color: AppColors.success, fontSize: 13)),
                    ),
                  CustomTextField(
                    controller: formState.emailController,
                    label: 'Correo Registrado',
                    hint: 'usuario@fitpulse.club',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) return 'Ingresa tu correo';
                      if (!val.contains('@')) return 'Ingresa un correo válido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  CustomButton(
                    text: 'ENVIAR ENLACE DE RECUPERACIÓN',
                    isLoading: auth.isLoading,
                    onPressed: () async {
                      if (formKey.currentState?.validate() ?? false) {
                        await auth.sendPasswordResetEmail(formState.emailController.text);
                      }
                    },
                  ),
                ],
              );

              if (isHorizontal) {
                return Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: hero,
                        ),
                      ),
                    ),
                    const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
                    Expanded(
                      flex: 5,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(28),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: actions,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    hero,
                    const SizedBox(height: 28),
                    actions,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
