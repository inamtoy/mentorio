import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// One assignment in a list, for students and teachers alike.
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.title,
    required this.group,
    required this.chips,
    required this.due,
    required this.onTap,
    this.dueColor,
    this.hasFiles = false,
    this.trailing,
  });

  final String title;
  final String group;
  final List<Widget> chips;
  final String due;

  /// Set when the date needs attention; muted otherwise.
  final Color? dueColor;
  final bool hasFiles;

  /// Replaces the chevron (the score of graded work).
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(Space.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: context.text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: Space.xs),
                Text(
                  group,
                  style: context.text.bodyMedium?.copyWith(color: muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Space.sm),
                Wrap(
                  spacing: Space.sm,
                  runSpacing: Space.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    ...chips,
                    Text(
                      due,
                      style: context.text.bodySmall?.copyWith(
                        color: dueColor ?? muted,
                        fontWeight: dueColor == null ? null : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          if (hasFiles) ...[Icon(Icons.attach_file_rounded, size: 20, color: muted), const SizedBox(width: Space.xs)],
          trailing ?? Icon(Icons.chevron_right_rounded, color: muted),
        ],
      ),
    );
  }
}
