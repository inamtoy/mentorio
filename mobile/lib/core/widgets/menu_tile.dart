import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// A row that opens another page.
class MenuTile extends StatelessWidget {
  const MenuTile({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: 56,
    contentPadding: const EdgeInsets.symmetric(horizontal: Space.lg),
    leading: Icon(icon, color: context.colors.primary),
    title: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(label, style: context.text.bodyLarge, maxLines: 1),
    ),
    trailing: Icon(Icons.chevron_right_rounded, color: context.colors.onSurfaceVariant),
    onTap: onTap,
  );
}

/// Rows in one glass card, with thin dividers between them.
class MenuCard extends StatelessWidget {
  const MenuCard({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const Divider(indent: Space.lg, endIndent: Space.lg),
          child,
        ],
      ],
    ),
  );
}
