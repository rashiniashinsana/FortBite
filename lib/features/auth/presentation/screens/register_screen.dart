import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/fort_brand.dart';
import '../../../../core/widgets/fort_feedback.dart';
import '../../../../core/widgets/fort_form_controls.dart';
import '../../../food_directory/presentation/providers/food_directory_provider.dart';
import '../../domain/entities/auth_user.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.initialRole = UserRole.customer});

  final UserRole initialRole;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  late UserRole _role = widget.initialRole;
  int? _cafeId;
  bool _obscurePassword = true;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _isSubmitting = true);
    final error = await ref
        .read(authProvider.notifier)
        .register(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
          role: _role,
          cafeId: _role == UserRole.vendorAdmin ? _cafeId : null,
        );
    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (error != null) {
      showFortSnackBar(context, error, isError: true);
      return;
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final cafesAsync = ref.watch(foodDirectoryProvider);

    return Scaffold(
      appBar: const FortAppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const GalleFortBanner(height: 120),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const FortHeading(
                        title: 'Join FortBite',
                        subtitle: 'Create an account to order across Galle Fort',
                        centered: true,
                        fontSize: 30,
                      ),
                      const SizedBox(height: 16),
                      RoleSwitchLine(
                        prefix: 'Sign up as',
                        selected: _role,
                        onChanged: (role) => setState(() => _role = role),
                      ),
                      const SizedBox(height: 22),
                      FortTextField(
                        label: 'Full Name',
                        controller: _nameController,
                        hint: 'Nimali Perera',
                        icon: Icons.badge_outlined,
                        textInputAction: TextInputAction.next,
                        validator: Validators.personName,
                      ),
                      const SizedBox(height: 16),
                      FortTextField(
                        label: 'Email Address',
                        controller: _emailController,
                        hint: 'name@example.com',
                        icon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 16),
                      FortTextField(
                        label: 'Password',
                        controller: _passwordController,
                        hint: 'At least 6 characters',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        validator: Validators.password,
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
                      const SizedBox(height: 16),
                      FortTextField(
                        label: 'Confirm Password',
                        controller: _confirmController,
                        hint: 'Repeat your password',
                        icon: Icons.lock_reset_rounded,
                        obscureText: _obscurePassword,
                        validator: (value) => value != _passwordController.text
                            ? 'Passwords do not match.'
                            : null,
                      ),
                      if (_role == UserRole.vendorAdmin) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Your Cafe',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: AppColors.espressoDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        cafesAsync.when(
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => const Text(
                            'Cafe list unavailable. Connect to the internet to register a vendor account.',
                            style: TextStyle(color: AppColors.terracotta),
                          ),
                          data: (cafes) => DropdownButtonFormField<int>(
                            initialValue: _cafeId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              prefixIcon: Icon(Icons.storefront_outlined),
                              hintText: 'Select the cafe you manage',
                            ),
                            items: [
                              for (final cafe in cafes)
                                DropdownMenuItem(value: cafe.id, child: Text(cafe.name)),
                            ],
                            validator: (value) =>
                                value == null ? 'Select your cafe.' : null,
                            onChanged: (value) => setState(() => _cafeId = value),
                          ),
                        ),
                      ],
                      const SizedBox(height: 28),
                      FortPrimaryButton(
                        label: 'Create Account',
                        isLoading: _isSubmitting,
                        onPressed: _register,
                      ),
                      const SizedBox(height: 20),
                      AuthSwitchPrompt(
                        question: 'Already have an account?',
                        action: 'Sign In',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ],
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
