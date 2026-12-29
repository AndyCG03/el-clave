import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'brand_logo.dart';

class BrandedLoader extends StatefulWidget {
  final double size;
  const BrandedLoader({super.key, this.size = 34});
  @override State<BrandedLoader> createState() => _BrandedLoaderState();
}

class _BrandedLoaderState extends State<BrandedLoader> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..repeat();
  @override void dispose() { _controller.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => RotationTransition(turns: _controller, child: Container(width: widget.size, height: widget.size, padding: const EdgeInsets.all(5), decoration: BoxDecoration(color: AppColors.limeGreen, shape: BoxShape.circle, boxShadow: [BoxShadow(color: AppColors.limeGreen.withValues(alpha: .35), blurRadius: 12)]), child: const BrandLogo(variant: BrandLogoVariant.icon, height: 24)));
}
