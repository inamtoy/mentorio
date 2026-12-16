import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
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
    return Card(
      child: ErrorState(error: value.error!, onRetry: onRetry),
    );
  }
  return SkeletonBox(height: height);
}

class StatCard extends StatelessWidget {
  const StatCard({super.key, required this.icon, required this.label, required this.value, this.onTap});
  final IconData icon;
  final String label;

  /// null while loading.
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.lg),
        onTap: onTap,
        child: Semantics(
          button: onTap != null,
          label: '$label: ${value ?? context.l10n.loading}',
          excludeSemantics: true,
          child: Padding(
            padding: const EdgeInsets.all(Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: context.colors.primary),
                const SizedBox(height: Space.sm),
                value == null
                    ? const SkeletonBox(height: 30, radius: Radii.sm)
                    : Text(value!, style: context.text.headlineSmall),
                const SizedBox(height: 2),
                Text(label, style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class InlineEmptyCard extends StatelessWidget {
  const InlineEmptyCard({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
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
