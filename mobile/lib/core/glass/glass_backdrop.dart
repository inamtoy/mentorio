import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// The page background: the plain scaffold color, filling the page. Pages
/// pushed inside a tab need it too, or the page below would show through.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.theme.scaffoldBackgroundColor,
    child: SizedBox.expand(child: child),
  );
}
