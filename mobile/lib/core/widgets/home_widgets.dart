import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'async_states.dart';

/// Pieces of the Home tabs (student and teacher), so both feel the same.

/// One home section: skeleton → data, or an inline error with retry.
Widget asyncSection<T>(
  BuildContext context,
  AsyncValue<T> value, {
  required Widget Function(T data) builder,
  required VoidCallback onRetry,
  required double height,
}) {
  final data = value.value;
  if (data != null) {
    // A failed refresh keeps the earlier data; say so instead of hiding it.
    if (!value.hasError || value.isLoading) return builder(data);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RefreshFailedNotice(
          error: value.error!,
          onRetry: onRetry,
          padding: const EdgeInsets.only(bottom: Space.md),
        ),
        builder(data),
      ],
    );
  }
  if (value.hasError) {
    return GlassCard(
      child: ErrorState(error: value.error!, onRetry: onRetry),
    );
  }
  return SkeletonBox(height: height);
}

class InlineEmptyCard extends StatelessWidget {
  const InlineEmptyCard({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => GlassCard(
    child: Padding(
      padding: const EdgeInsets.all(Space.lg),
      child: Row(
        children: [
          Icon(icon, color: context.colors.onSurfaceVariant),
          const SizedBox(width: Space.md),
          Expanded(child: Text(text, style: context.text.bodyLarge)),
        ],
      ),
    ),
  );
}
