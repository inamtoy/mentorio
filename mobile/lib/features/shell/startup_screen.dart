import 'package:material_ui/material_ui.dart';

import '../../core/widgets/brand.dart';

/// Shown for the moment it takes to read the keystore, right after the
/// native splash — same mark, same place, so the hand-off is seamless.
class StartupScreen extends StatelessWidget {
  const StartupScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: BrandMark(height: 72)));
}
