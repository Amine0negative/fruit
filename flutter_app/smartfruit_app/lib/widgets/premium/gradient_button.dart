import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/premium_theme.dart';

class GradientButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final Gradient gradient;
  final VoidCallback onPressed;
  final bool isLoading;
  final double? width;
  final double height;
  final EdgeInsets? padding;

  const GradientButton({
    super.key,
    required this.label,
    this.icon,
    required this.gradient,
    required this.onPressed,
    this.isLoading = false,
    this.width,
    this.height = 56,
    this.padding,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: PremiumTheme.fastAnimation,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        setState(() => _isPressed = true);
        _controller.forward();
      },
      onTapUp: (_) {
        setState(() => _isPressed = false);
        _controller.reverse();
        if (!widget.isLoading) widget.onPressed();
      },
      onTapCancel: () {
        setState(() => _isPressed = false);
        _controller.reverse();
      },
      child: AnimatedScale(
        scale: _isPressed ? 0.95 : 1.0,
        duration: PremiumTheme.fastAnimation,
        curve: PremiumTheme.defaultCurve,
        child: Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: widget.gradient,
            borderRadius: BorderRadius.circular(PremiumTheme.radiusM),
            boxShadow: _isPressed ? PremiumTheme.softShadow : PremiumTheme.mediumShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: Padding(
              padding: widget.padding ?? const EdgeInsets.symmetric(
                horizontal: PremiumTheme.spacingL,
                vertical: PremiumTheme.spacingM,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isLoading)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  else if (widget.icon != null) ...[
                    Icon(widget.icon, color: Colors.white, size: 20),
                    const SizedBox(width: PremiumTheme.spacingS),
                  ],
                  Text(
                    widget.label,
                    style: PremiumTheme.buttonText.copyWith(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        )
            .animate()
            .shimmer(
              duration: 2000.ms,
              color: Colors.white.withOpacity(0.3),
            )
            .then()
            .shimmer(
              duration: 2000.ms,
              color: Colors.white.withOpacity(0.3),
            ),
      ),
    );
  }
}

