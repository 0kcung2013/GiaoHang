import 'package:flutter/material.dart';

/// Reveals the new selection without replacing the content's widget state.
class AdminIsometricReveal extends StatefulWidget {
  const AdminIsometricReveal({
    super.key,
    required this.selection,
    required this.child,
  });

  final Object? selection;
  final Widget child;

  @override
  State<AdminIsometricReveal> createState() => _AdminIsometricRevealState();
}

class _AdminIsometricRevealState extends State<AdminIsometricReveal>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );
  late final _curve = _controller.drive(CurveTween(curve: Curves.easeOutCubic));
  late final _fade = _curve.drive(Tween(begin: 0.24, end: 1.0));
  late final _slide = _curve.drive(
    Tween(begin: const Offset(0, 7), end: Offset.zero),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void didUpdateWidget(covariant AdminIsometricReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selection != widget.selection &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    child: AnimatedBuilder(
      animation: _slide,
      builder: (context, child) =>
          Transform.translate(offset: _slide.value, child: child),
      child: widget.child,
    ),
  );
}
