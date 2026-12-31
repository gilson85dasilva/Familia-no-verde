import 'dart:ui';
import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  /// When [strong] is true, uses the more opaque variant used inside
  /// #main-app panels (matches `--panel-strong` from the web CSS).
  final bool strong;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius = 24,
    this.strong = false,
  });

  @override
  Widget build(BuildContext context) {
    // Web: background: linear-gradient(180deg, rgba(255,255,255,0.45),
    //   rgba(255,255,255,0.12)), var(--panel)
    // Strong variant: linear-gradient(180deg, rgba(255,255,255,0.94),
    //   rgba(255,253,247,0.90)), var(--panel-strong)
    final topOpacity = strong ? 0.94 : 0.45;
    final bottomOpacity = strong ? 0.90 : 0.12;
    final borderOpacity = strong ? 0.92 : 0.72;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: padding ?? const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withOpacity(topOpacity),
                Colors.white.withOpacity(bottomOpacity),
              ],
            ),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: Colors.white.withOpacity(borderOpacity),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: AppTheme.color2.withOpacity(0.08),
                blurRadius: 60,
                spreadRadius: 0,
                offset: const Offset(0, 24),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
