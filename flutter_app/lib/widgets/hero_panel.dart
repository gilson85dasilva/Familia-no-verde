import 'dart:ui';
import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

class HeroPanel extends StatelessWidget {
  /// Main headline text.
  final String title;

  /// Optional subtitle below the title.
  final String? subtitle;

  /// Widgets placed below the title/subtitle block (e.g. metric chips, buttons).
  final List<Widget> children;

  final EdgeInsetsGeometry? padding;
  final double borderRadius;

  const HeroPanel({
    super.key,
    required this.title,
    this.subtitle,
    this.children = const [],
    this.padding,
    this.borderRadius = 32,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: padding ?? const EdgeInsets.all(28),
          decoration: BoxDecoration(
            // Web .hero-panel:
            //   background: linear-gradient(160deg, rgba(25,94,99,0.98),
            //     rgba(62,131,140,0.94));
            //   border: 1px solid rgba(255,255,255,0.16);
            //   box-shadow: 0 24px 70px rgba(19,71,77,0.18);
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF195E63),
                Color(0xFF3E838C),
              ],
            ),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: Color.fromRGBO(255, 255, 255, 0.16),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Color.fromRGBO(19, 71, 77, 0.18),
                blurRadius: 70,
                offset: Offset(0, 24),
              ),
            ],
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Decorative orb — mirrors .hero-panel::before (bottom-right)
              Positioned(
                bottom: -56,
                right: -32,
                child: IgnorePointer(
                  child: Container(
                    width: 200,
                    height: 200,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.fromRGBO(252, 254, 245, 0.10),
                    ),
                  ),
                ),
              ),
              // Decorative rotated square — mirrors .hero-panel::after (top-right)
              Positioned(
                top: -28,
                right: -20,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: 22 * 3.14159 / 180,
                    child: Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Color.fromRGBO(255, 255, 255, 0.16),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Main content
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.1,
                      letterSpacing: -0.84,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color.fromRGBO(255, 255, 255, 0.72),
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (children.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    ...children,
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
