// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

class SkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;
  final Animation<double>? animation;

  const SkeletonBox({
    super.key,
    this.width,
    this.height = 16,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
    this.animation,
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  Animation<double>? _animation;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    if (widget.animation == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
      );
    }
    _animation = widget.animation ?? _controller;
  }

  @override
  void didUpdateWidget(covariant SkeletonBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animation != null && widget.animation != oldWidget.animation) {
      _animation = widget.animation;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.of(context).disableAnimations;
    final controller = _controller;
    if (disabled == _disableAnimations &&
        (controller == null || controller.isAnimating == !disabled)) {
      return;
    }
    _disableAnimations = disabled;
    if (controller == null) return;
    if (disabled) {
      controller.stop();
      controller.value = 0;
    } else {
      controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: context.palette.skeletonBase,
        borderRadius: widget.borderRadius,
      ),
    );
    final animation = _animation;
    if (_disableAnimations || animation == null) return box;

    return AnimatedBuilder(
      animation: animation,
      child: box,
      builder: (context, child) {
        final shift = -1.0 + (animation.value * 2.0);
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(shift, 0),
            end: Alignment(shift + 2, 0),
            colors: [
              context.palette.skeletonBase,
              context.palette.skeletonHighlight,
              context.palette.skeletonBase,
            ],
            stops: const [0.35, 0.5, 0.65],
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

class SkeletonList extends StatefulWidget {
  final int count;
  final double itemHeight;

  const SkeletonList({
    super.key,
    this.count = 6,
    this.itemHeight = 88,
  });

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.of(context).disableAnimations;
    if (disabled == _disableAnimations && _controller.isAnimating == !disabled) {
      return;
    }
    _disableAnimations = disabled;
    if (disabled) {
      _controller.stop();
      _controller.value = 0;
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: widget.count,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _SkeletonRow(
          height: widget.itemHeight,
          animation: _controller,
        ),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  final double height;
  final Animation<double> animation;

  const _SkeletonRow({
    required this.height,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Row(
        children: [
          SkeletonBox(
            width: 40,
            height: 40,
            borderRadius: BorderRadius.circular(20),
            animation: animation,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 180, height: 10, animation: animation),
                const SizedBox(height: 6),
                SkeletonBox(height: 10, animation: animation),
                const SizedBox(height: 6),
                SkeletonBox(width: 120, height: 10, animation: animation),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
