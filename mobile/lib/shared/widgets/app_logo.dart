import 'package:flutter/material.dart';

/// Reusable branded logo widget.
///
/// Usage:
///   AppLogo()                    // default 52×52
///   AppLogo(size: 80)            // larger version
///   AppLogo(size: 80, withShadow: true) // with drop-shadow
class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 52,
    this.borderRadius,
    this.withShadow = false,
  });

  final double size;
  final double? borderRadius;
  final bool withShadow;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? size * 0.28;

    Widget logo = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.asset(
        'assets/images/app_logo.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Graceful fallback if asset is missing
        errorBuilder: (_, __, ___) => _FallbackLogo(logoSize: size, logoRadius: radius),
      ),
    );

    if (withShadow) {
      logo = Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B5E20).withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: logo,
      );
    }

    return SizedBox(width: size, height: size, child: logo);
  }
}

/// Fallback icon-based logo used when the PNG asset cannot be loaded.
class _FallbackLogo extends StatelessWidget {
  const _FallbackLogo({required this.logoSize, required this.logoRadius});
  final double logoSize;
  final double logoRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: logoSize,
      height: logoSize,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1B5E20), Color(0xFF43A047)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(logoRadius),
      ),
      child: Icon(
        Icons.inventory_2_rounded,
        color: Colors.white,
        size: logoSize * 0.52,
      ),
    );
  }
}
