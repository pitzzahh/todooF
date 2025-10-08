import 'package:flutter/material.dart';

/// An animated counter that scrolls numbers in from top (when increasing)
/// or bottom (when decreasing) with a smooth transition effect.
class AnimatedCounter extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final Duration duration;

  const AnimatedCounter({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 300),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: value, end: value),
      duration: duration,
      builder: (context, value, child) {
        return AnimatedSwitcher(
          duration: duration,
          transitionBuilder: (Widget child, Animation<double> animation) {
            // Get the current and previous values to determine direction
            final isIncreasing = (child.key as ValueKey<int>).value >= value;

            final offsetAnimation =
                Tween<Offset>(
                  begin: Offset(0.0, isIncreasing ? -1.0 : 1.0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeInOut),
                );

            return ClipRect(
              child: SlideTransition(
                position: offsetAnimation,
                child: FadeTransition(opacity: animation, child: child),
              ),
            );
          },
          child: Text('$value', key: ValueKey<int>(value), style: style),
        );
      },
    );
  }
}

/// Alternative implementation using explicit animation controller
/// for more control over the animation behavior
class RollingCounter extends StatefulWidget {
  final int value;
  final TextStyle? style;
  final Duration duration;
  final Curve curve;

  const RollingCounter({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 400),
    this.curve = Curves.easeOut,
  });

  @override
  State<RollingCounter> createState() => _RollingCounterState();
}

class _RollingCounterState extends State<RollingCounter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int _previousValue = 0;

  @override
  void initState() {
    super.initState();
    _previousValue = widget.value;
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(parent: _controller, curve: widget.curve);
  }

  @override
  void didUpdateWidget(RollingCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _previousValue = oldWidget.value;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        final progress = _animation.value;
        final diff = widget.value - _previousValue;

        // Determine slide direction
        final isIncreasing = diff > 0;
        final slideOffset = isIncreasing
            ? (1.0 - progress) *
                  -1.0 // Slide from top
            : (1.0 - progress) * 1.0; // Slide from bottom

        return ClipRect(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Outgoing number (fading out)
              if (progress < 1.0)
                Transform.translate(
                  offset: Offset(0, -slideOffset * 20),
                  child: Opacity(
                    opacity: 1.0 - progress,
                    child: Text('$_previousValue', style: widget.style),
                  ),
                ),
              // Incoming number (fading in)
              Transform.translate(
                offset: Offset(0, slideOffset * 20),
                child: Opacity(
                  opacity: progress,
                  child: Text('${widget.value}', style: widget.style),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A digit-by-digit rolling counter that animates each digit independently
/// This creates a more sophisticated odometer-style effect
class OdometerCounter extends StatelessWidget {
  final int value;
  final TextStyle? style;
  final Duration duration;

  const OdometerCounter({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 500),
  });

  @override
  Widget build(BuildContext context) {
    final digits = value.toString().split('');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: digits.map((digit) {
        return _AnimatedDigit(
          digit: int.parse(digit),
          style: style,
          duration: duration,
        );
      }).toList(),
    );
  }
}

class _AnimatedDigit extends StatelessWidget {
  final int digit;
  final TextStyle? style;
  final Duration duration;

  const _AnimatedDigit({
    required this.digit,
    this.style,
    required this.duration,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      transitionBuilder: (Widget child, Animation<double> animation) {
        final digitKey = (child.key as ValueKey<int>).value;
        final isIncreasing = digitKey >= digit;

        final offsetAnimation = Tween<Offset>(
          begin: Offset(0.0, isIncreasing ? -1.0 : 1.0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeInOut));

        return ClipRect(
          child: SlideTransition(
            position: offsetAnimation,
            child: FadeTransition(opacity: animation, child: child),
          ),
        );
      },
      child: Text('$digit', key: ValueKey<int>(digit), style: style),
    );
  }
}
