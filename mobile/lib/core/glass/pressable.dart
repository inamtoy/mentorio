import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

import 'glass_mode.dart';

/// Shrinks slightly on press and springs back. Still when the system asks
/// for reduced motion.
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.96, this.semanticLabel});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  final String? semanticLabel;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(mass: 1, stiffness: 420, damping: 22);
  late final AnimationController _c = AnimationController.unbounded(vsync: this, value: 1);

  void _animateTo(double target) {
    if (GlassScope.of(context).reduceMotion || MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
      return;
    }
    _c.animateWith(SpringSimulation(_spring, _c.value, target, _c.velocity));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => _animateTo(widget.scale) : null,
        onTapUp: enabled ? (_) => _animateTo(1) : null,
        onTapCancel: enabled ? () => _animateTo(1) : null,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) => Transform.scale(scale: _c.value, child: child),
          child: widget.child,
        ),
      ),
    );
  }
}
