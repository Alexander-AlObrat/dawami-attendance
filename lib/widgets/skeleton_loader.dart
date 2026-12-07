import 'package:flutter/material.dart';

class SkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final BorderRadius borderRadius;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.35, end: 0.85).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? Colors.grey.shade800 : Colors.grey.shade300;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: baseColor.withValues(alpha: _animation.value),
            borderRadius: widget.borderRadius,
          ),
        );
      },
    );
  }
}

class DashboardSkeletonLoader extends StatelessWidget {
  const DashboardSkeletonLoader({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SkeletonBox(height: 135, borderRadius: BorderRadius.all(Radius.circular(16))),
        const SizedBox(height: 16),
        Row(
          children: const [
            Expanded(child: SkeletonBox(height: 108, borderRadius: BorderRadius.all(Radius.circular(16)))),
            SizedBox(width: 10),
            Expanded(child: SkeletonBox(height: 108, borderRadius: BorderRadius.all(Radius.circular(16)))),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: const [
            Expanded(child: SkeletonBox(height: 108, borderRadius: BorderRadius.all(Radius.circular(16)))),
            SizedBox(width: 10),
            Expanded(child: SkeletonBox(height: 108, borderRadius: BorderRadius.all(Radius.circular(16)))),
          ],
        ),
        const SizedBox(height: 16),
        const SkeletonBox(height: 50, borderRadius: BorderRadius.all(Radius.circular(14))),
        const SizedBox(height: 20),
        const SkeletonBox(width: 160, height: 20, borderRadius: BorderRadius.all(Radius.circular(8))),
        const SizedBox(height: 10),
        for (int i = 0; i < 4; i++) ...[
          const SkeletonBox(height: 76, borderRadius: BorderRadius.all(Radius.circular(14))),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
