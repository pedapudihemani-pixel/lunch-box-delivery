import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class PartnerBrandIcon extends StatelessWidget {
  const PartnerBrandIcon({
    super.key,
    this.size = 76,
    this.showBorder = true,
  });

  final double size;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(
                color: AppColors.primary.withValues(alpha: 0.16),
                width: 1.5,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.14),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/app_logo.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: AppColors.primarySoft,
            alignment: Alignment.center,
            child: Icon(
              Icons.two_wheeler_rounded,
              color: AppColors.primary,
              size: size * 0.48,
            ),
          ),
        ),
      ),
    );
  }
}
