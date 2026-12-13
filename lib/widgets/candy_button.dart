import 'package:flutter/material.dart';

import '../game/game_settings.dart';
import 'sunset_background.dart';

/// Basınca aşağı çöken, şeker gibi tombul buton.
class CandyButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Color color;
  final Color foregroundColor;
  final EdgeInsetsGeometry padding;
  final double radius;

  const CandyButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color = Colors.white,
    this.foregroundColor = AppColors.plum,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.radius = 18,
  });

  @override
  State<CandyButton> createState() => _CandyButtonState();
}

class _CandyButtonState extends State<CandyButton> {
  static const double _depth = 4;
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final base =
        enabled ? widget.color : Color.lerp(widget.color, Colors.grey, 0.45)!;
    final rim = Color.lerp(base, Colors.black, 0.22)!;
    final foreground = enabled
        ? widget.foregroundColor
        : widget.foregroundColor.withValues(alpha: 0.5);
    final pressed = _pressed && enabled;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: enabled
          ? () {
              Haptics.selection();
              widget.onPressed!();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        margin: EdgeInsets.only(
          top: pressed ? _depth : 0,
          bottom: pressed ? 0 : _depth,
        ),
        padding: widget.padding,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(widget.radius),
          boxShadow: pressed
              ? const []
              : [BoxShadow(color: rim, offset: const Offset(0, _depth))],
        ),
        child: IconTheme(
          data: IconThemeData(color: foreground, size: 22),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: foreground,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
            child: Center(widthFactor: 1, heightFactor: 1, child: widget.child),
          ),
        ),
      ),
    );
  }
}
