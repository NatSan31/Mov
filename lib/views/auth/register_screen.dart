import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../providers/auth_provider.dart';
import 'email_verification_screen.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class _RegisterFormState extends ChangeNotifier {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }
}

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => _RegisterFormState(),
      child: const _RegisterScreenContent(),
    );
  }
}

class _RegisterScreenContent extends StatelessWidget {
  const _RegisterScreenContent();

  @override
  Widget build(BuildContext context) {
    final formState = context.read<_RegisterFormState>();
    final formKey = GlobalKey<FormState>();
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Crear Cuenta')),
      body: SafeArea(
        child: Form(
          key: formKey,
          child: isHorizontal
              ? Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(24),
                          child: _buildHero(context),
                        ),
                      ),
                    ),
                    const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
                    Expanded(
                      flex: 6,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 460),
                            child: _buildFormBody(context, formState, formKey),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHero(context),
                          const SizedBox(height: 24),
                          _buildFormBody(context, formState, formKey),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.12),
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
          ),
          child: const Icon(Icons.person_add_alt_1, size: 36, color: AppColors.primary),
        ),
        const SizedBox(height: 14),
        const Text(
          'Únete a FitPulse Club',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        const Text(
          'Regístrate con tu correo y confirma tu identidad para acceder.',
          style: TextStyle(color: Colors.grey, fontSize: 13),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildFormBody(
    BuildContext context,
    _RegisterFormState formState,
    GlobalKey<FormState> formKey,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Consumer<AuthProvider>(
          builder: (context, auth, _) {
            if (auth.errorMessage != null) {
              return Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.error),
                ),
                child: Text(
                  auth.errorMessage!,
                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
        CustomTextField(
          controller: formState.nameController,
          label: 'Nombre Completo',
          hint: 'Juan Pérez',
          prefixIcon: Icons.person_outline,
          validator: (val) => val == null || val.trim().isEmpty ? 'Ingresa tu nombre' : null,
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: formState.emailController,
          label: 'Correo Electrónico',
          hint: 'atleta@fitpulse.club',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          validator: (val) {
            if (val == null || val.trim().isEmpty) return 'Ingresa tu correo';
            if (!val.contains('@')) return 'Correo no válido';
            return null;
          },
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: formState.passwordController,
          label: 'Contraseña',
          hint: '••••••••',
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          validator: (val) {
            if (val == null || val.isEmpty) return 'Ingresa una contraseña';
            if (val.length < 6) return 'Mínimo 6 caracteres';
            return null;
          },
        ),
        const SizedBox(height: 14),
        CustomTextField(
          controller: formState.confirmPasswordController,
          label: 'Confirmar Contraseña',
          hint: '••••••••',
          prefixIcon: Icons.lock_reset,
          obscureText: true,
          validator: (val) {
            if (val != formState.passwordController.text) return 'Las contraseñas no coinciden';
            return null;
          },
        ),
        const SizedBox(height: 22),
        Consumer<AuthProvider>(
          builder: (context, auth, _) {
            return CustomButton(
              text: 'REGISTRARME',
              isLoading: auth.isLoading,
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final success = await auth.registerWithEmail(
                    formState.emailController.text,
                    formState.passwordController.text,
                    formState.nameController.text,
                  );

                  if (success && context.mounted) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
                    );
                  }
                }
              },
            );
          },
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('¿Ya tienes una cuenta? ', style: TextStyle(color: Colors.grey)),
            GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: const Text(
                'Inicia Sesión',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
