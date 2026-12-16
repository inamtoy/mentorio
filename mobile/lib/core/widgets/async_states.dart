import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/api_exception.dart';
import '../data/cached_fetch.dart';
import '../format/formats.dart';
import '../glass/glass_mode.dart';
import '../l10n.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Slivers for an [AsyncValue] of a [Snapshot]: skeleton while loading for
/// the first time, error with "Retry" when there is nothing to show, and
/// the data (with an "offline, as of …" notice when it came from cache).
/// While a refresh runs, the previous data stays on screen; if that refresh
/// fails for a reason a cached copy can't cover (403, 404, …), the error is
/// shown above the previous data with "Retry", never swallowed.
List<Widget> snapshotSlivers<T>(
  BuildContext context,
  AsyncValue<Snapshot<T>> value, {
  required List<Widget> Function(T data) data,
  required VoidCallback onRetry,
  int skeletonCount = 4,
  double skeletonHeight = 88,
}) {
  final snapshot = value.value;
  if (snapshot != null) {
    return [
      if (value.hasError && !value.isLoading)
        SliverToBoxAdapter(
          child: RefreshFailedNotice(error: value.error!, onRetry: onRetry),
        )
      else if (snapshot.isStale)
        SliverToBoxAdapter(child: StaleNotice(savedAt: snapshot.savedAt!)),
      ...data(snapshot.data),
    ];
  }
  if (value.hasError) {
    return [
      SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorState(error: value.error!, onRetry: onRetry),
      ),
    ];
  }
  return [SkeletonList(count: skeletonCount, itemHeight: skeletonHeight)];
}

/// Placeholder rows shaped like the content, gently pulsing (static when
/// the system asks for reduced motion).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.count = 4, this.itemHeight = 88});
  final int count;
  final double itemHeight;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: Space.lg),
      sliver: SliverList.separated(
        itemCount: count,
        separatorBuilder: (_, _) => const SizedBox(height: Space.md),
        itemBuilder: (_, _) => SkeletonBox(height: itemHeight),
      ),
    );
  }
}

class SkeletonBox extends StatefulWidget {
  const SkeletonBox({super.key, required this.height, this.radius = Radii.lg});
  final double height;
  final double radius;

  @override
  State<SkeletonBox> createState() => _SkeletonBoxState();
}

class _SkeletonBoxState extends State<SkeletonBox> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.45,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = GlassScope.of(context).reduceMotion || MediaQuery.disableAnimationsOf(context);
    if (still) {
      _pulse.value = 0.7;
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      child: FadeTransition(
        opacity: _pulse,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            color: context.colors.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        ),
      ),
    );
  }
}

/// Nothing to show yet, said plainly.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.body, this.action});
  final IconData icon;
  final String title;
  final String? body;

  /// The obvious next step, when there is one (e.g. "New assignment").
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: context.colors.onSurfaceVariant),
          const SizedBox(height: Space.md),
          Text(title, textAlign: TextAlign.center, style: context.text.titleMedium),
          if (body != null) ...[
            const SizedBox(height: Space.xs),
            Text(
              body!,
              textAlign: TextAlign.center,
              style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ],
          if (action != null) ...[const SizedBox(height: Space.lg), action!],
        ],
      ),
    );
  }
}

/// A load failed and there is no saved copy: what happened, and a retry.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final offline = error is ApiException && (error as ApiException).isConnectivity;
    return Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            offline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
            size: 48,
            color: context.colors.onSurfaceVariant,
          ),
          const SizedBox(height: Space.md),
          Text(describeError(l, error), textAlign: TextAlign.center, style: context.text.bodyLarge),
          const SizedBox(height: Space.lg),
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: Text(l.retry)),
        ],
      ),
    );
  }
}

/// Shown above cached data: offline, and how old the data is.
/// A refresh failed while earlier data is still on screen.
class RefreshFailedNotice extends StatelessWidget {
  const RefreshFailedNotice({
    super.key,
    required this.error,
    required this.onRetry,
    this.padding = const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
  });
  final Object error;
  final VoidCallback onRetry;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final danger = context.status.danger;
    return Padding(
      padding: padding,
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.only(left: Space.md),
          decoration: BoxDecoration(
            color: danger.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(color: danger.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Icon(Icons.error_outline_rounded, size: 20, color: danger),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  describeError(l, error),
                  style: context.text.bodySmall?.copyWith(color: context.colors.onSurface),
                ),
              ),
              TextButton(onPressed: onRetry, child: Text(l.retry)),
            ],
          ),
        ),
      ),
    );
  }
}

class StaleNotice extends StatelessWidget {
  const StaleNotice({super.key, required this.savedAt});
  final DateTime savedAt;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final warning = context.status.warning;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
          decoration: BoxDecoration(
            color: warning.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(Radii.md),
            border: Border.all(color: warning.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Icon(Icons.cloud_off_rounded, size: 20, color: warning),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  '${l.offlineBanner}. ${l.staleData(formatDateTime(toTashkent(savedAt)))}',
                  style: context.text.bodySmall?.copyWith(color: context.colors.onSurface),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small rounded label for a status.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.color, this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(Radii.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
          Text(
            label,
            style: context.text.labelMedium?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Section heading inside a page.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.lg + Space.xs, Space.lg, Space.lg, Space.sm),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(text, style: context.text.titleSmall?.copyWith(color: context.colors.onSurfaceVariant)),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}
