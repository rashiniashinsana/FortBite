import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../../core/widgets/fort_form_controls.dart';
import '../../domain/entities/auth_user.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_widgets.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isSubmitting = false;
  UserRole _role = UserRole.customer;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    final error = await ref
        .read(authProvider.notifier)
        .login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          role: _role,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (error != null) showFortSnackBar(context, error, isError: true);
  }

  Future<void> _continueAsGuest() async {
    final error = await ref.read(authProvider.notifier).continueAsGuest();
    if (error != null && mounted) showFortSnackBar(context, error, isError: true);
  }

  void _showPasswordHelp() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.creamSurface,
        title: Text('Forgot your password?', style: AppTheme.serif(fontSize: 20)),
        content: const Text(
          'Password resets are handled by the FortBite team. Email '
          'support@fortbite.lk from your registered address and we will '
          'send you a reset link.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const FortAppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const GalleFortBanner(height: 115),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: AutofillGroup(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const FortHeading(
                          title: 'Welcome Back',
                          subtitle: 'Sign in to explore Galle Fort artisan food',
                          centered: true,
                          fontSize: 26,
                        ),
                        const SizedBox(height: 12),
                        FortTextField(
                          label: 'Email Address',
                          controller: _emailController,
                          hint: 'name@example.com',
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          validator: Validators.email,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                        ),
                        const SizedBox(height: 10),
                        FortTextField(
                          label: 'Password',
                          controller: _passwordController,
                          hint: 'Your password',
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          validator: Validators.password,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          onFieldSubmitted: (_) => _signIn(),
                          suffix: IconButton(
                            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _showPasswordHelp,
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                            ),
                            child: const Text('Forgot Password?'),
                          ),
                        ),
                        const SizedBox(height: 4),
                        SizedBox(
                          height: 48,
                          child: FortPrimaryButton(
                            label: 'Sign In',
                            isLoading: _isSubmitting,
                            onPressed: _signIn,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const FortOrDivider(),
                        const SizedBox(height: 12),
                        FortActionTile(
                          icon: Icons.wifi_off_rounded,
                          title: 'Continue in Offline Guest Mode',
                          subtitle: 'For deep indoor dead zones with no signal',
                          onTap: _isSubmitting ? null : _continueAsGuest,
                        ),
                        const SizedBox(height: 14),
                        RoleSwitchLine(
                          selected: _role,
                          onChanged: (role) => setState(() => _role = role),
                        ),
                        const SizedBox(height: 8),
                        AuthSwitchPrompt(
                          question: "Don't have an account?",
                          action: 'Sign Up',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => RegisterScreen(initialRole: _role),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
