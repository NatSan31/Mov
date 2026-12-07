import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive_layout.dart';
import '../../providers/auth_provider.dart';
import '../../core/services/biometric_service.dart';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'email_verification_screen.dart';
import '../dashboard/main_navigation_screen.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

/// Mantiene los controladores del formulario de Login intactos al girar el teléfono
class _LoginFormState extends ChangeNotifier {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => _LoginFormState(),
      child: const _LoginScreenContent(),
    );
  }
}

class _LoginScreenContent extends StatelessWidget {
  const _LoginScreenContent();

  @override
  Widget build(BuildContext context) {
    final formState = context.read<_LoginFormState>();
    final formKey = GlobalKey<FormState>();
    final isHorizontal = ResponsiveLayout.isHorizontal(context);

    return Scaffold(
      body: SafeArea(
        child: Form(
          key: formKey,
          child: isHorizontal
              ? _buildLandscapeLayout(context, formState, formKey)
              : _buildPortraitLayout(context, formState, formKey),
        ),
      ),
    );
  }

  Widget _buildPortraitLayout(
    BuildContext context,
    _LoginFormState formState,
    GlobalKey<FormState> formKey,
  ) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(compact: false),
              const SizedBox(height: 28),
              _buildErrorBox(),
              _buildCredentialsFields(context, formState, formKey),
              const SizedBox(height: 24),
              _buildSocialAndRegisterSection(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLandscapeLayout(
    BuildContext context,
    _LoginFormState formState,
    GlobalKey<FormState> formKey,
  ) {
    return Row(
      children: [
        // Panel Izquierdo: Marca + Acceso Social / Biométrico
        Expanded(
          flex: 5,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(compact: true),
                  const SizedBox(height: 20),
                  _buildSocialAndRegisterSection(context),
                ],
              ),
            ),
          ),
        ),
        const VerticalDivider(width: 1, thickness: 1, color: Colors.white12),
        // Panel Derecho: Formulario de Correo y Contraseña
        Expanded(
          flex: 5,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildErrorBox(),
                    _buildCredentialsFields(context, formState, formKey),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader({required bool compact}) {
    return Column(
      children: [
        Center(
          child: Container(
            padding: EdgeInsets.all(compact ? 12 : 18),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: Icon(Icons.bolt, size: compact ? 34 : 48, color: AppColors.primary),
          ),
        ),
        SizedBox(height: compact ? 12 : 20),
        Text(
          '¡Bienvenido de vuelta!',
          style: TextStyle(fontSize: compact ? 22 : 26, fontWeight: FontWeight.w900),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        const Text(
          'Inicia sesión en tu cuenta de FitPulse Club',
          style: TextStyle(color: Colors.grey, fontSize: 13),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildErrorBox() {
    return Consumer<AuthProvider>(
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
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    auth.errorMessage!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ),
              ],
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildCredentialsFields(
    BuildContext context,
    _LoginFormState formState,
    GlobalKey<FormState> formKey,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomTextField(
          controller: formState.emailController,
          label: 'Correo Electrónico',
          hint: 'ejemplo@fitpulse.club',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          validator: (val) {
            if (val == null || val.trim().isEmpty) return 'Ingresa tu correo';
            if (!val.contains('@')) return 'Ingresa un correo válido';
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
            if (val == null || val.isEmpty) return 'Ingresa tu contraseña';
            if (val.length < 6) return 'Mínimo 6 caracteres';
            return null;
          },
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
              );
            },
            child: const Text(
              '¿Olvidaste tu contraseña?',
              style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Consumer<AuthProvider>(
          builder: (context, auth, _) {
            return CustomButton(
              text: 'INICIAR SESIÓN',
              isLoading: auth.isLoading,
              onPressed: () async {
                if (formKey.currentState?.validate() ?? false) {
                  final success = await auth.loginWithEmail(
                    formState.emailController.text,
                    formState.passwordController.text,
                  );
                  if (!context.mounted) return;

                  if (success) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                    );
                  } else if (auth.status == AuthStatus.unverifiedEmail) {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
                    );
                  }
                }
              },
            );
          },
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.secondary,
            side: const BorderSide(color: AppColors.secondary, width: 1.5),
            minimumSize: const Size(double.infinity, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.fingerprint, size: 22),
          label: const Text(
            'ACCESO RÁPIDO BIOMÉTRICO',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          onPressed: () async {
            final authenticated = await BiometricService().authenticate(
              localizedReason: 'Identifícate con tu huella digital o Face ID para entrar a FitPulse',
            );
            if (authenticated && context.mounted) {
              final auth = context.read<AuthProvider>();
              if (auth.currentUser != null && auth.status == AuthStatus.authenticated) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                );
                return;
              }
              final email = formState.emailController.text.trim();
              final pass = formState.passwordController.text;
              if (email.isNotEmpty && pass.length >= 6) {
                final ok = await auth.loginWithEmail(email, pass);
                if (ok && context.mounted) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Biometría verificada. Ingresa tu correo y contraseña o usa Google/GitHub.'),
                    backgroundColor: AppColors.secondary,
                  ),
                );
              }
            }
          },
        ),
      ],
    );
  }

  Widget _buildSocialAndRegisterSection(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final socialTextColor = isDark ? Colors.white : Colors.black87;
    final socialBorderColor = isDark ? Colors.white24 : Colors.black26;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Divider(color: socialBorderColor)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Text('O CONTINÚA CON', style: TextStyle(color: Colors.grey, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            Expanded(child: Divider(color: socialBorderColor)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: socialBorderColor),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  final auth = context.read<AuthProvider>();
                  final success = await auth.signInWithGoogle();
                  if (!context.mounted) return;
                  if (success) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                    );
                  } else if (auth.hasPendingAccountLink) {
                    _showAccountLinkDialog(context, auth);
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.g_mobiledata, color: Colors.redAccent, size: 28),
                    const SizedBox(width: 4),
                    Text('Google', style: TextStyle(color: socialTextColor, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: socialBorderColor),
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () async {
                  final auth = context.read<AuthProvider>();
                  final success = await auth.signInWithGitHub();
                  if (!context.mounted) return;
                  if (success) {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                    );
                  } else if (auth.hasPendingAccountLink) {
                    _showAccountLinkDialog(context, auth);
                  }
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.code, color: socialTextColor, size: 20),
                    const SizedBox(width: 8),
                    Text('GitHub', style: TextStyle(color: socialTextColor, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('¿Aún no tienes cuenta? ', style: TextStyle(color: Colors.grey, fontSize: 13)),
            GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                );
              },
              child: const Text(
                'Regístrate aquí',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Diálogo interactivo para vincular automáticamente GitHub cuando el correo ya existe en FitPulse
  void _showAccountLinkDialog(BuildContext context, AuthProvider auth) {
    final emailCtrl = TextEditingController(text: auth.pendingLinkEmail ?? '');
    final passCtrl = TextEditingController();
    final providerName = auth.pendingLinkProviderName ?? 'GitHub';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.link, color: AppColors.secondary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Vincular cuenta de $providerName',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'El correo ${auth.pendingLinkEmail ?? "asociado"} ya está registrado en FitPulse con otro método. Confirma tu cuenta una sola vez para vincular $providerName y entrar al instante:',
                style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.4),
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: emailCtrl,
                label: 'Correo de tu cuenta',
                hint: 'tu@correo.com',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: passCtrl,
                label: 'Contraseña actual',
                hint: '••••••••',
                prefixIcon: Icons.lock_outline,
                obscureText: true,
              ),
              const SizedBox(height: 14),
              Consumer<AuthProvider>(
                builder: (context, authState, _) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.link, size: 18),
                        label: Text(
                          authState.isLoading ? 'VINCULANDO...' : 'VINCULAR CON CONTRASEÑA',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                        ),
                        onPressed: authState.isLoading
                            ? null
                            : () async {
                                if (emailCtrl.text.trim().isEmpty || passCtrl.text.length < 6) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Ingresa tu correo y contraseña actual para vincular.'),
                                      backgroundColor: AppColors.warning,
                                    ),
                                  );
                                  return;
                                }
                                final ok = await authState.linkPendingWithEmailPassword(
                                  emailCtrl.text,
                                  passCtrl.text,
                                );
                                if (ok && ctx.mounted) {
                                  Navigator.of(ctx).pop();
                                  if (context.mounted) {
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                                    );
                                  }
                                }
                              },
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white24),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 44),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.g_mobiledata, color: Colors.redAccent, size: 24),
                        label: const Text(
                          'CONFIRMAR CON GOOGLE Y VINCULAR',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                        onPressed: authState.isLoading
                            ? null
                            : () async {
                                final ok = await authState.linkPendingWithGoogle();
                                if (ok && ctx.mounted) {
                                  Navigator.of(ctx).pop();
                                  if (context.mounted) {
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
                                    );
                                  }
                                }
                              },
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              auth.clearPendingLink();
              Navigator.of(ctx).pop();
            },
            child: const Text('Cancelar', style: TextStyle(color: Colors.grey)),
          ),
        ],
      ),
    );
  }
}
