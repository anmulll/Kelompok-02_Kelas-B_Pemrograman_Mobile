import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pembungkus interaktif ringan dengan efek tekan taktil (`scale 0.975`)
/// dan haptic feedback opsional agar kartu/tombol terasa hidup serta responsif.
class CourtMatePressable extends StatefulWidget {
  const CourtMatePressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.pressedScale = 0.975,
    this.enableHaptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final double pressedScale;
  final bool enableHaptic;

  @override
  State<CourtMatePressable> createState() => _CourtMatePressableState();
}

class _CourtMatePressableState extends State<CourtMatePressable> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _handleTap() {
    if (widget.enableHaptic) {
      HapticFeedback.selectionClick();
    }
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? widget.pressedScale : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap != null ? _handleTap : null,
          onTapDown: widget.onTap != null ? (_) => _setPressed(true) : null,
          onTapUp: widget.onTap != null ? (_) => _setPressed(false) : null,
          onTapCancel: widget.onTap != null ? () => _setPressed(false) : null,
          borderRadius: widget.borderRadius,
          splashColor: Colors.white.withValues(alpha: 0.05),
          highlightColor: Colors.white.withValues(alpha: 0.03),
          child: widget.child,
        ),
      ),
    );
  }
}
