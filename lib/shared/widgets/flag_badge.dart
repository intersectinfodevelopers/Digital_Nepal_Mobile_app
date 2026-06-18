import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../../core/constants/app_assets.dart';

/// White rounded card displaying the flag of Nepal.
///
/// The flag asset carries transparent margins, so the image is scaled up and
/// clipped to the card bounds to make the flag itself fill the badge.
class FlagBadge extends StatelessWidget {
  const FlagBadge({
    super.key,
    this.size = 168,
    this.borderRadius = 20,
    this.flagScale = 1.5,
    this.showShadow = true,
  });

  final double size;
  final double borderRadius;
  final double flagScale;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Transform.scale(
        scale: flagScale,
        child: Image.asset(AppAssets.nepalFlag, fit: BoxFit.cover),
      ),
    );
  }
}
