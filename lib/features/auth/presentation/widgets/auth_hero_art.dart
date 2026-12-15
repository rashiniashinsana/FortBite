import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// Shared hero artwork for the FortBite auth experience.
///
/// Uses [FortHeroImageUrl] so the splash medallion, login and register banners
/// all show the same Galle Fort / artisan coffee hero image, degrading to a
/// branded espresso gradient when offline.
abstract final class AuthHeroArt {
  static const String fortHeroImageUrl =
      'https://images.unsplash.com/photo-1497935586058-8f6d38a415fe?auto=format&fit=crop&w=900&q=80';
}

/// A hero image that never fails: on load/offline it renders a warm
/// espresso gradient with a brass-gold cafe mark instead of a broken asset.
class FortHeroImage extends StatelessWidget {
  const FortHeroImage({
    super.key,
    this.imageUrl = AuthHeroArt.fortHeroImageUrl,
    this.fit = BoxFit.cover,
    this.placeholderIcon = Icons.local_cafe_rounded,
    this.placeholderSize = 44,
  });

  final String imageUrl;
  final BoxFit fit;
  final IconData placeholderIcon;
  final double placeholderSize;

  Widget _fallback() {
    return Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryEspresso,
            AppColors.espressoDark,
            Color(0xFF2D1B10),
          ],
        ),
      ),
      child: Icon(placeholderIcon, size: placeholderSize, color: AppColors.accentGold),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) return _fallback();
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: fit,
      placeholder: (context, url) => _fallback(),
      errorWidget: (context, url, error) => _fallback(),
    );
  }
}

/// A circular, brass-gold framed hero medallion for the splash screen.
class FortHeroMedallion extends StatelessWidget {
  const FortHeroMedallion({
    super.key,
    this.size = 140,
    this.imageUrl = AuthHeroArt.fortHeroImageUrl,
  });

  final double size;
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.accentGold, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.32),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipOval(
        child: FortHeroImage(
          imageUrl: imageUrl,
          placeholderIcon: Icons.local_cafe_rounded,
          placeholderSize: size * 0.44,
        ),
      ),
    );
  }
}

/// A wide banner for login/register: hero photo with a dark espresso gradient
/// overlay so foreground text stays legible, rounded bottom corners, and a
/// fully offline-safe fallback.
class FortHeroBanner extends StatelessWidget {
  const FortHeroBanner({
    super.key,
    this.height = 220,
    this.imageUrl = AuthHeroArt.fortHeroImageUrl,
    this.bottomRadius = 28,
    this.child,
  });

  final double height;
  final String imageUrl;
  final double bottomRadius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(bottomRadius)),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FortHeroImage(imageUrl: imageUrl),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0x996F4E37),
                    Color(0x8C4A3222),
                    Color(0xF22D1B10),
                  ],
                ),
              ),
            ),
            ?child,
          ],
        ),
      ),
    );
  }
}
