import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/auth_user.dart';

/// Sketched Galle Fort + cafe illustration shown at the top of auth screens.
class GalleFortBanner extends StatelessWidget {
  const GalleFortBanner({super.key, this.height = 170});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Image.asset(
        'assets/images/galle_fort_banner.png',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(color: AppColors.warmCardSurface),
      ),
    );
  }
}

/// "Log in as Customer or Cafe Vendor" with each role name tappable.
class RoleSwitchLine extends StatelessWidget {
  const RoleSwitchLine({
    super.key,
    required this.selected,
    required this.onChanged,
    this.prefix = 'Log in as',
  });

  final UserRole selected;
  final ValueChanged<UserRole> onChanged;
  final String prefix;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: AppColors.mutedUmber,
    );

    TextSpan roleSpan(UserRole role) {
      final isSelected = role == selected;
      return TextSpan(
        text: role.label,
        recognizer: TapGestureRecognizer()..onTap = () => onChanged(role),
        style: base?.copyWith(
          fontWeight: FontWeight.w700,
          color: isSelected ? AppColors.espressoDark : AppColors.mutedUmber,
          decoration: isSelected ? TextDecoration.underline : TextDecoration.none,
          decorationColor: AppColors.accentGold,
          decorationThickness: 2.2,
        ),
      );
    }

    return Semantics(
      label: '$prefix ${selected.label}. Tap a role to switch.',
      child: Text.rich(
        TextSpan(
          style: base,
          children: [
            TextSpan(text: '$prefix '),
            roleSpan(UserRole.customer),
            const TextSpan(text: ' or '),
            roleSpan(UserRole.vendorAdmin),
          ],
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

class AuthSwitchPrompt extends StatelessWidget {
  const AuthSwitchPrompt({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  final String question;
  final String action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: AppColors.mutedUmber,
    );
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text('$question ', style: base),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            action,
            style: base?.copyWith(
              color: AppColors.goldText,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
              decorationColor: AppColors.goldText,
            ),
          ),
        ),
      ],
    );
  }
}
