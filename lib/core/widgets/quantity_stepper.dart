import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Pill-shaped − / count / + control. Shows a single "Add" button at zero.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.quantity,
    required this.onChanged,
    this.min = 0,
    this.max = 20,
    this.enabled = true,
    this.addLabel = 'Add',
  });

  final int quantity;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;
  final bool enabled;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    if (quantity <= 0 && min == 0) {
      return SizedBox(
        height: 36,
        child: OutlinedButton.icon(
          onPressed: enabled ? () => onChanged(1) : null,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 36),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            side: const BorderSide(color: AppColors.accentGold),
            shape: const StadiumBorder(),
          ),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text(addLabel),
        ),
      );
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.goldSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.accentGold),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: quantity <= 1 && min == 0
                ? Icons.delete_outline_rounded
                : Icons.remove_rounded,
            tooltip: 'Decrease',
            onTap: enabled && quantity > min ? () => onChanged(quantity - 1) : null,
          ),
          SizedBox(
            width: 28,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: textTheme.titleSmall?.copyWith(
                color: AppColors.espressoDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: 'Increase',
            onTap: enabled && quantity < max ? () => onChanged(quantity + 1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.tooltip, this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 18,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 18,
            color: onTap == null
                ? AppColors.mutedUmber.withValues(alpha: 0.4)
                : AppColors.espressoDark,
          ),
        ),
      ),
    );
  }
}
