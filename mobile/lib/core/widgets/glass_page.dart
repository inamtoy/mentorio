import 'package:material_ui/material_ui.dart';

import '../glass/glass_mode.dart';
import '../glass/glass_surface.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'brand.dart';

/// A tab page: a pinned title bar that turns into a floating glass panel
/// only once content scrolls under it, then the page's slivers. Content
/// itself stays on opaque surfaces; bottom padding clears the glass tab bar.
class GlassPage extends StatelessWidget {
  const GlassPage({
    super.key,
    required this.title,
    required this.slivers,
    this.showMark = false,
    this.actions = const [],
    this.onRefresh,
    this.showBack = false,
  });

  /// A back button before the title, for pages pushed inside a tab.
  final bool showBack;
  final String title;
  final List<Widget> slivers;
  final bool showMark;
  final List<Widget> actions;
  final RefreshCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final scroll = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _GlassHeaderDelegate(
            topInset: top,
            title: title,
            showMark: showMark,
            showBack: showBack,
            actions: actions,
            reduceMotion: GlassScope.of(context).reduceMotion,
            // Resolved here, not in the delegate: a pinned header with an
            // unchanged delegate isn't rebuilt on theme changes, which left
            // a light-theme title on the dark background.
            titleStyle: context.text.titleLarge,
            glassMode: GlassScope.of(context).mode,
          ),
        ),
        ...slivers,
        SliverToBoxAdapter(child: SizedBox(height: bottom + Space.lg)),
      ],
    );
    if (onRefresh == null) return scroll;
    return RefreshIndicator(edgeOffset: top + _GlassHeaderDelegate.barHeight, onRefresh: onRefresh!, child: scroll);
  }
}

class _GlassHeaderDelegate extends SliverPersistentHeaderDelegate {
  _GlassHeaderDelegate({
    required this.topInset,
    required this.title,
    required this.showMark,
    required this.showBack,
    required this.actions,
    required this.reduceMotion,
    required this.titleStyle,
    required this.glassMode,
  });

  static const barHeight = 60.0;

  final double topInset;
  final String title;
  final bool showMark;
  final bool showBack;
  final List<Widget> actions;
  final bool reduceMotion;
  final TextStyle? titleStyle;
  final GlassMode glassMode;

  @override
  double get minExtent => topInset + barHeight + Space.sm;

  @override
  double get maxExtent => minExtent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final row = SizedBox(
      height: barHeight,
      child: Padding(
        padding: EdgeInsets.only(left: showBack ? Space.xs : Space.lg, right: Space.lg),
        child: Row(
          children: [
            if (showBack) const BackButton(),
            if (showMark) ...[const BrandMark(height: 22), const SizedBox(width: Space.md)],
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: titleStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.sm, topInset + Space.xs, Space.sm, Space.xs),
      child: AnimatedSwitcher(
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
        child: overlapsContent
            ? GlassSurface(key: const ValueKey('glass'), borderRadius: Radii.lg, mode: glassMode, child: row)
            : KeyedSubtree(key: const ValueKey('flat'), child: row),
      ),
    );
  }

  @override
  bool shouldRebuild(_GlassHeaderDelegate old) =>
      old.topInset != topInset ||
      old.title != title ||
      old.showMark != showMark ||
      old.showBack != showBack ||
      old.actions != actions ||
      old.reduceMotion != reduceMotion ||
      old.titleStyle != titleStyle ||
      old.glassMode != glassMode;
}
