import 'package:flutter/material.dart';

/// Briefly flashes green (up) or red (down) behind [child] when [tickSeq]
/// changes. [tickDirection]: 1 = up, -1 = down, 0 = unchanged (no flash).
class PriceFlash extends StatefulWidget {
  final Widget child;
  final int tickDirection;
  final int tickSeq;
  final Duration duration;

  const PriceFlash({
    super.key,
    required this.child,
    this.tickDirection = 0,
    this.tickSeq = 0,
    this.duration = const Duration(milliseconds: 350),
    this.borderRadius = BorderRadius.zero,
    this.padding = EdgeInsets.zero,
  });

  /// Rounds the flash highlight, for flashing a single value.
  final BorderRadius borderRadius;

  /// Space between the highlight edge and [child].
  final EdgeInsetsGeometry padding;

  static const upColor = Color(0x334CAF50);
  static const downColor = Color(0x33F44336);

  @override
  State<PriceFlash> createState() => _PriceFlashState();
}

class _PriceFlashState extends State<PriceFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  Color _color = Colors.transparent;

  @override
  void didUpdateWidget(PriceFlash old) {
    super.didUpdateWidget(old);
    if (widget.tickSeq != old.tickSeq && widget.tickDirection != 0) {
      _color = widget.tickDirection > 0
          ? PriceFlash.upColor
          : PriceFlash.downColor;
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only the background repaints during the animation, not the child.
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: widget.borderRadius,
          color: _controller.isAnimating
              ? Color.lerp(
                  _color,
                  Colors.transparent,
                  Curves.easeOut.transform(_controller.value),
                )
              : Colors.transparent,
        ),
        child: Padding(padding: widget.padding, child: child),
      ),
      child: widget.child,
    );
  }
}
