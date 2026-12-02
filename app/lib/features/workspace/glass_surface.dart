import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../app/uqoder_theme.dart';

/// Superficie translúcida común para paneles superpuestos y barras flotantes.
/// El desenfoque solo se activa cuando el panel tiene fondo detrás.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 16,
    this.opacity = 0.94,
    this.blur = false,
    this.padding,
  });

  final Widget child;
  final double borderRadius;
  final double opacity;
  final bool blur;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    Widget content = DecoratedBox(
      decoration: BoxDecoration(
        color: UqoderColors.surface.withValues(alpha: opacity),
        borderRadius: radius,
        border: Border.all(color: UqoderColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      ),
    );
    if (blur) {
      content = ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: content,
        ),
      );
    }
    return content;
  }
}
