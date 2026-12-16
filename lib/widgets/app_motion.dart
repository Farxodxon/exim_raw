// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

class FadeSlideIn extends StatefulWidget {
  final int index;
  final Widget child;

  const FadeSlideIn({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  static const Duration _fadeDuration = Duration(milliseconds: 200);
  static const int _delayStepMs = 30;
  static const int _animatedLimit = 8;

  AnimationController? _controller;
  CurvedAnimation? _curve;
  Animation<double>? _opacity;
  Animation<Offset>? _offset;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = widget.index < _animatedLimit &&
        !MediaQuery.of(context).disableAnimations;
    if (!animate) {
      final controller = _controller;
      if (controller != null && controller.isAnimating) {
        controller.stop();
        controller.value = 1;
      }
      return;
    }
    if (_controller == null) {
      final delayMs = widget.index * _delayStepMs;
      final totalMs = delayMs + _fadeDuration.inMilliseconds;
      final controller = AnimationController(
        vsync: this,
        duration: Duration(milliseconds: totalMs),
      );
      final curve = CurvedAnimation(
        parent: controller,
        curve: Interval(delayMs / totalMs, 1.0, curve: Curves.easeOutCubic),
      );
      _controller = controller;
      _curve = curve;
      _opacity = curve;
      _offset = Tween<Offset>(
        begin: const Offset(0, 8),
        end: Offset.zero,
      ).animate(curve);
    }
    if (!_started) {
      _started = true;
      _controller!.forward();
    }
  }

  @override
  void dispose() {
    _curve?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null || MediaQuery.of(context).disableAnimations) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: controller,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _opacity!.value,
        child: Transform.translate(
          offset: _offset!.value,
          child: child,
        ),
      ),
    );
  }
}
