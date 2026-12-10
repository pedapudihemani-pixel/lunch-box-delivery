import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';

/// Tactile slide-to-confirm bar that prevents accidental taps during deliveries.
class SlideToActionButton extends StatefulWidget {
  const SlideToActionButton({
    super.key,
    required this.label,
    required this.onCompleted,
    this.backgroundColor = AppColors.success,
    this.height = 54,
  });

  final String label;
  final VoidCallback onCompleted;
  final Color backgroundColor;
  final double height;

  @override
  State<SlideToActionButton> createState() => _SlideToActionButtonState();
}

class _SlideToActionButtonState extends State<SlideToActionButton>
    with SingleTickerProviderStateMixin {
  double _dragPercent = 0.0;
  bool _completed = false;
  late final AnimationController _resetController;
  late Animation<double> _resetAnim;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    )..addListener(() {
        setState(() => _dragPercent = _resetAnim.value);
      });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _animateBack() {
    _resetAnim = Tween<double>(begin: _dragPercent, end: 0.0).animate(
      CurvedAnimation(parent: _resetController, curve: Curves.easeOutCubic),
    );
    _resetController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    const thumbInset = 4.0;
    final thumbSize = widget.height - thumbInset * 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTravel =
            (constraints.maxWidth - thumbSize - thumbInset * 2).clamp(1.0, 9999.0);
        final thumbOffset = thumbInset + (_dragPercent * maxTravel);

        return Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(6),
            boxShadow: AppColors.cardShadow,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Subtle lighter fill trail behind thumb
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: (thumbOffset + thumbSize * 0.5)
                      .clamp(0.0, constraints.maxWidth),
                  height: widget.height,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),

              // Centered label that fades out as user slides
              Opacity(
                opacity: (1.0 - _dragPercent * 1.4).clamp(0.0, 1.0),
                child: Padding(
                  padding: EdgeInsets.only(left: thumbSize * 0.5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.label,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.keyboard_double_arrow_right_rounded,
                        color: Colors.white.withValues(alpha: 0.8),
                        size: 19,
                      ),
                    ],
                  ),
                ),
              ),

              // Draggable white handle thumb
              Positioned(
                left: thumbOffset,
                top: thumbInset,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    if (_completed) return;
                    final next =
                        (_dragPercent + details.delta.dx / maxTravel).clamp(0.0, 1.0);
                    setState(() => _dragPercent = next);
                  },
                  onHorizontalDragEnd: (_) {
                    if (_completed) return;
                    if (_dragPercent >= 0.78) {
                      setState(() {
                        _dragPercent = 1.0;
                        _completed = true;
                      });
                      HapticFeedback.mediumImpact();
                      widget.onCompleted();
                    } else {
                      _animateBack();
                    }
                  },
                  child: Container(
                    width: thumbSize,
                    height: thumbSize,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      _completed
                          ? Icons.check_rounded
                          : Icons.keyboard_double_arrow_right_rounded,
                      color: widget.backgroundColor,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
