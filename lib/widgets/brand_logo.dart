import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logo de marca cargado SIEMPRE desde assets locales del proyecto.
/// Nunca se carga desde una URL remota (Image.network / <img src="https://...">).
enum BrandLogoVariant { icon, iconWhite, full, fullWhite }

class BrandLogo extends StatelessWidget {
  final BrandLogoVariant variant;
  final double height;

  const BrandLogo({
    super.key,
    this.variant = BrandLogoVariant.full,
    this.height = 32,
  });

  String _assetPath(BrandLogoVariant logoVariant) {
    switch (logoVariant) {
      case BrandLogoVariant.icon:
        return 'assets/logo cuadrado.png';
      case BrandLogoVariant.iconWhite:
        return 'assets/branding/logo/el_clave_icon_white.svg';
      case BrandLogoVariant.full:
        return 'assets/logo horizontal.png';
      case BrandLogoVariant.fullWhite:
        return 'assets/logo horizontal blanco.png';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveVariant = isDark
        ? (variant == BrandLogoVariant.full
            ? BrandLogoVariant.fullWhite
            : variant == BrandLogoVariant.icon
                ? BrandLogoVariant.iconWhite
                : variant)
        : variant;
    final assetPath = _assetPath(effectiveVariant);
    return Semantics(
      label: 'El Clave',
      image: true,
      child: assetPath.endsWith('.svg')
          ? SvgPicture.asset(assetPath, height: height, fit: BoxFit.contain)
          : Image.asset(assetPath, height: height, fit: BoxFit.contain),
    );
  }
}
