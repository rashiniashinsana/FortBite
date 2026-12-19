import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/app_theme.dart';

/// Circular gold seal used beside the FortBite wordmark.
class FortEmblem extends StatelessWidget {
  const FortEmblem({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.espressoDark.withValues(alpha: 0.35),
        border: Border.all(color: AppColors.accentGold, width: 1.6),
      ),
      padding: EdgeInsets.all(size * 0.08),
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: AppColors.accentGold.withValues(alpha: 0.55),
            width: 0.8,
          ),
        ),
        child: Icon(
          Icons.coffee_rounded,
          size: size * 0.5,
          color: AppColors.accentGold,
        ),
      ),
    );
  }
}

class FortWordmark extends StatelessWidget {
  const FortWordmark({super.key, this.emblemSize = 36, this.fontSize = 28});

  final double emblemSize;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FortEmblem(size: emblemSize),
        const SizedBox(width: 10),
        Text(
          'FortBite',
          style: AppTheme.serif(fontSize: fontSize, color: AppColors.accentGold),
        ),
      ],
    );
  }
}

/// Espresso brand bar from the FortBite design: centred emblem + wordmark.
class FortAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FortAppBar({super.key, this.title, this.actions, this.bottom});

  /// When null the FortBite wordmark is shown; otherwise a serif page title.
  final String? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(64 + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: 64,
      title: title == null
          ? const FortWordmark(emblemSize: 34, fontSize: 26)
          : Text(title!),
      actions: actions,
      bottom: bottom,
    );
  }
}

/// Serif page heading with an optional muted subtitle, as on the sign-in page.
class FortHeading extends StatelessWidget {
  const FortHeading({
    super.key,
    required this.title,
    this.subtitle,
    this.centered = false,
    this.fontSize = 26,
  });

  final String title;
  final String? subtitle;
  final bool centered;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final align = centered ? TextAlign.center : TextAlign.start;
    return Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Text(title, textAlign: align, style: AppTheme.serif(fontSize: fontSize)),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: align,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: AppColors.mutedUmber,
            ),
          ),
        ],
      ],
    );
  }
}
