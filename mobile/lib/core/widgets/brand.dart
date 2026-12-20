import 'package:material_ui/material_ui.dart';

/// The "M." mark from logo/logo.png, cropped to its bounds — never redrawn
/// or recolored.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.height = 28});
  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/mentorio_mark.png',
    height: height,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'Mentorio',
  );
}

/// Mark + "Mentorio" lettering (logo/logo_mentorio.png). The lettering is
/// dark: use it on light backgrounds only (the sign-in screens).
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.height = 40});
  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/brand/mentorio_wordmark.png',
    height: height,
    filterQuality: FilterQuality.medium,
    semanticLabel: 'Mentorio',
  );
}
