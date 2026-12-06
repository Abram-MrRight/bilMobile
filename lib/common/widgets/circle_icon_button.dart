import 'package:flutter/material.dart';
import 'package:bilSend/core/theme/app_colors.dart';

/// Circular icon button on the page/card background — used for back/close/
/// share actions, as opposed to [HeaderBackButton] which is for dark headers.
class CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? background;
  final Color? iconColor;
  final double size;

  const CircleIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.background,
    this.iconColor,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onPressed,
      borderRadius: BorderRadius.circular(size / 2),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background ?? Theme.of(context).cardColor, shape: BoxShape.circle),
        child: Icon(icon, color: iconColor ?? AppColors.textPrimaryFor(context), size: size * 0.55),
      ),
    );
  }
}
