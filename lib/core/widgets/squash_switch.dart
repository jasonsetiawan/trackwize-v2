import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

/// An on/off switch whose thumb travels on a spring and squashes as it
/// moves: it stretches along the way it's going and flattens to keep its
/// volume, then settles with a small wobble. While held, it widens toward
/// where it's about to go. With Android's "Remove animations" on, it jumps.
///
/// Colours come from the theme: the track is `primary` when on.
class SquashSwitch extends StatefulWidget {
  const SquashSwitch({
    required this.value,
    required this.onChanged,
    this.bounce = 0.6,
    super.key,
  });

  final bool value;

  /// Called with the new value when tapped; null disables the switch.
  final ValueChanged<bool>? onChanged;

  /// Spring bounciness, 0 stiff to 1 wobbly.
  final double bounce;

  static const trackWidth = 60.0;
  static const thumbSize = 26.0;
  static const padding = 3.0;

  /// How far the thumb's left edge moves between off and on.
  static const travel = trackWidth - thumbSize - padding * 2;

  /// How much wider the thumb gets while held.
  static const double _pressGrow = 7;

  @override
  State<SquashSwitch> createState() => _SquashSwitchState();
}

// Flutter: `SingleTickerProviderStateMixin` gives this State a ticker, a
// callback once per frame, which drives the AnimationController. Mixins
// are like Rust traits with default methods, added with `with`.
class _SquashSwitchState extends State<SquashSwitch>
    with SingleTickerProviderStateMixin {
  // Flutter: an unbounded controller holds any number, here the thumb's
  // offset in pixels, so a spring may overshoot past 0 or `travel` and come
  // back. A normal controller would clamp to 0..1.
  late final AnimationController _x = AnimationController.unbounded(
    vsync: this,
    value: widget.value ? SquashSwitch.travel : 0,
  );

  bool _pressed = false;

  @override
  void didUpdateWidget(SquashSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Flutter: didUpdateWidget runs when the parent rebuilds this widget
    // with new settings; comparing old and new is how a State reacts to a
    // changed input (here, the value flipping).
    if (oldWidget.value != widget.value) _moveTo(widget.value);
  }

  void _moveTo(bool on) {
    final to = on ? SquashSwitch.travel : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _x.value = to;
      return;
    }
    // A spring from here to there, with a push in the direction of travel
    // so the squash shows from the first frame.
    final spring = SpringDescription(
      mass: 1,
      stiffness: 520,
      damping: 34 - widget.bounce * 26,
    );
    _x.animateWith(SpringSimulation(spring, _x.value, to, on ? 400 : -400));
  }

  @override
  void dispose() {
    _x.dispose();
    super.dispose();
  }

  void _setPressed(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onChanged != null;
    final on = widget.value;
    // "Remove animations" makes every part of it instant.
    final still = MediaQuery.disableAnimationsOf(context);

    // Flutter: Semantics(toggled:) makes TalkBack say "switch, on/off",
    // like role="switch" with aria-checked on the web.
    return Semantics(
      toggled: on,
      enabled: enabled,
      onTap: enabled ? () => widget.onChanged!(!on) : null,
      child: GestureDetector(
        onTapDown: enabled ? (_) => _setPressed(true) : null,
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTapCancel: () => _setPressed(false),
        onTap: enabled ? () => widget.onChanged!(!on) : null,
        // The padding makes the tap target 48 tall, Android's minimum.
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Opacity(
            opacity: enabled ? 1 : 0.5,
            child: AnimatedContainer(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 300),
              width: SquashSwitch.trackWidth,
              height: SquashSwitch.thumbSize + SquashSwitch.padding * 2,
              decoration: BoxDecoration(
                color: on
                    ? scheme.primary
                    : scheme.onSurfaceVariant.withValues(alpha: 0.32),
                borderRadius: BorderRadius.circular(SquashSwitch.trackWidth),
              ),
              // Flutter: TweenAnimationBuilder eases a value toward `end`
              // whenever `end` changes; here the held-down widening.
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: _pressed ? SquashSwitch._pressGrow : 0),
                duration: still
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                // Flutter: AnimatedBuilder rebuilds only what's inside
                // `builder`, on every frame of the spring.
                builder: (context, grow, _) => AnimatedBuilder(
                  animation: _x,
                  builder: (context, _) => _thumb(scheme, on, grow),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The thumb at the spring's current offset, [grow] pixels wider while
  /// held.
  Widget _thumb(ColorScheme scheme, bool on, double grow) {
    // Faster means longer and flatter, up to a limit.
    final speed = _x.velocity.abs();
    final scaleX = 1 + math.min<double>(speed / 900, 0.55);
    final scaleY = 1 - math.min<double>(speed / 2200, 0.24);
    return Stack(
      // The stretched thumb may poke past the track for a frame or two.
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: SquashSwitch.padding,
          // Held while on, it widens to the left, toward where it'll go.
          left: SquashSwitch.padding + _x.value - (on ? grow : 0),
          width: SquashSwitch.thumbSize + grow,
          height: SquashSwitch.thumbSize,
          child: Transform.scale(
            scaleX: scaleX,
            scaleY: scaleY,
            // Stretches from the side it's leaving.
            alignment: on ? Alignment.centerRight : Alignment.centerLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: on ? scheme.onPrimary : scheme.surface,
                borderRadius: BorderRadius.circular(SquashSwitch.thumbSize),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x4D000000),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
