import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class AnimatedNavItem {
  const AnimatedNavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class AnimatedBottomNavBar extends StatelessWidget {
  const AnimatedBottomNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTap,
  });

  final List<AnimatedNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    const barHeight = 68.0;
    const fabSize = 54.0;
    const topOverflow = 22.0;

    return SizedBox(
      height: barHeight + topOverflow + bottomInset,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final count = items.length;
          final slotWidth = width / count;

          return TweenAnimationBuilder<double>(
            tween: Tween<double>(end: selectedIndex.toDouble()),
            duration: const Duration(milliseconds: 340),
            curve: Curves.easeOutCubic,
            builder: (context, animatedIndex, _) {
              final centerX = slotWidth * (animatedIndex + 0.5);

              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    top: topOverflow,
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: CustomPaint(
                      painter: _CurvedNavPainter(
                        centerX: centerX,
                        notchRadius: 34,
                        barColor: AppColors.surface,
                        borderColor: AppColors.border,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: centerX - fabSize / 2,
                    child: Container(
                      width: fabSize,
                      height: fabSize,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.28),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        items[selectedIndex].activeIcon,
                        color: Colors.white,
                        size: 25,
                      ),
                    ),
                  ),
                  Positioned(
                    top: topOverflow,
                    left: 0,
                    right: 0,
                    height: barHeight,
                    child: Row(
                      children: List.generate(count, (index) {
                        final item = items[index];
                        final isSelected = index == selectedIndex;

                        return Expanded(
                          child: GestureDetector(
                            onTap: () => onTap(index),
                            behavior: HitTestBehavior.opaque,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                AnimatedOpacity(
                                  opacity: isSelected ? 0.0 : 1.0,
                                  duration: const Duration(milliseconds: 180),
                                  child: Icon(
                                    item.icon,
                                    size: 24,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  item.label,
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _CurvedNavPainter extends CustomPainter {
  _CurvedNavPainter({
    required this.centerX,
    required this.notchRadius,
    required this.barColor,
    required this.borderColor,
  });

  final double centerX;
  final double notchRadius;
  final Color barColor;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final leftCurveStart = (centerX - notchRadius * 1.65).clamp(0.0, w);
    final rightCurveEnd = (centerX + notchRadius * 1.65).clamp(0.0, w);
    const notchDepth = 36.0;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(leftCurveStart, 0)
      ..cubicTo(
        centerX - notchRadius * 1.05,
        0,
        centerX - notchRadius * 0.95,
        notchDepth,
        centerX,
        notchDepth,
      )
      ..cubicTo(
        centerX + notchRadius * 0.95,
        notchDepth,
        centerX + notchRadius * 1.05,
        0,
        rightCurveEnd,
        0,
      )
      ..lineTo(w, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawShadow(
      path,
      AppColors.primary.withValues(alpha: 0.14),
      10,
      false,
    );
    canvas.drawPath(path, Paint()..color = barColor);

    final topEdge = Path()
      ..moveTo(0, 0)
      ..lineTo(leftCurveStart, 0)
      ..cubicTo(
        centerX - notchRadius * 1.05,
        0,
        centerX - notchRadius * 0.95,
        notchDepth,
        centerX,
        notchDepth,
      )
      ..cubicTo(
        centerX + notchRadius * 0.95,
        notchDepth,
        centerX + notchRadius * 1.05,
        0,
        rightCurveEnd,
        0,
      )
      ..lineTo(w, 0);

    canvas.drawPath(
      topEdge,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );
  }

  @override
  bool shouldRepaint(covariant _CurvedNavPainter oldDelegate) {
    return oldDelegate.centerX != centerX;
  }
}
