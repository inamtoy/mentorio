import 'dart:ui' show lerpDouble;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../glass/glass_container.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';
import 'brand.dart';

/// Every scrolling page: a pinned header whose large title shrinks as
/// scrolling starts, while a glass background fades in under it (status bar
/// included), then the page's slivers. The bottom padding clears the
/// floating tab bar: with `extendBody`, the shell's Scaffold reports the
/// bar's height plus the system inset as bottom padding.
class GlassPage extends StatelessWidget {
  const GlassPage({
    super.key,
    required this.title,
    required this.slivers,
    this.showMark = false,
    this.actions = const [],
    this.onRefresh,
    this.showBack = false,
    this.footer,
  });

  /// A back button above the title, for pages pushed inside a tab.
  final bool showBack;
  final String title;
  final List<Widget> slivers;
  final bool showMark;
  final List<Widget> actions;
  final RefreshCallback? onRefresh;

  /// A form's main button. It stays in place under the scrolling content:
  /// above the tab bar, and above the keyboard while typing. Where that
  /// would leave too little room to read (landscape with the keyboard
  /// open), it follows the content instead.
  final Widget? footer;

  static const double _minHeightForFooter = 320;

  static const double barHeight = 56;

  double get _expandedHeight => showBack ? barHeight + 48 : barHeight + Space.lg;

  @override
  Widget build(BuildContext context) {
    final footer = this.footer;
    if (footer == null) return _scroll(context, bottom: MediaQuery.paddingOf(context).bottom);
    final safe = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final pinned = box.maxHeight - safe.bottom >= _minHeightForFooter;
        final button = Padding(
          padding: EdgeInsets.fromLTRB(Space.page + safe.left, Space.sm, Space.page + safe.right, Space.sm),
          child: footer,
        );
        // The content ends where the button starts, so a focused field is
        // never scrolled to a spot behind the button or the keyboard.
        return Column(
          children: [
            Expanded(child: _scroll(context, bottom: 0, last: pinned ? null : button)),
            if (pinned) button,
            SizedBox(height: safe.bottom),
          ],
        );
      },
    );
  }

  Widget _scroll(BuildContext context, {required double bottom, Widget? last}) {
    final padding = MediaQuery.paddingOf(context);
    final dark = context.theme.brightness == Brightness.dark;
    final scroll = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      slivers: [
        SliverAppBar(
          pinned: true,
          automaticallyImplyLeading: false,
          forceMaterialTransparency: true,
          systemOverlayStyle: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          toolbarHeight: barHeight,
          collapsedHeight: barHeight,
          expandedHeight: _expandedHeight,
          flexibleSpace: _Header(title: title, showMark: showMark, showBack: showBack, actions: actions),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: Space.sm)),
        for (final sliver in slivers)
          // Landscape: keep content clear of a camera cut-out.
          SliverPadding(
            padding: EdgeInsets.only(left: padding.left, right: padding.right),
            sliver: sliver,
          ),
        if (last != null) SliverToBoxAdapter(child: last),
        SliverToBoxAdapter(child: SizedBox(height: bottom + Space.xl)),
      ],
    );
    if (onRefresh == null) return scroll;
    return RefreshIndicator(edgeOffset: padding.top + _expandedHeight, onRefresh: onRefresh!, child: scroll);
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.showMark, required this.showBack, required this.actions});

  final String title;
  final bool showMark;
  final bool showBack;
  final List<Widget> actions;

  static const _largeSize = 28.0;
  static const _smallSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final s = context.dependOnInheritedWidgetOfExactType<FlexibleSpaceBarSettings>()!;
    // 0 = expanded, 1 = collapsed. Content first passes under the header at 1.
    final t = ((s.maxExtent - s.currentExtent) / (s.maxExtent - s.minExtent)).clamp(0.0, 1.0);
    final safe = MediaQuery.paddingOf(context);
    const bar = GlassPage.barHeight;
    final text = _Title(title, size: lerpDouble(_largeSize, _smallSize, t)!);

    return Stack(
      fit: StackFit.expand,
      children: [
        if (t > 0) GlassContainer(radius: 0, strength: t, child: const SizedBox.expand()),
        Padding(
          padding: EdgeInsets.only(top: safe.top, left: safe.left, right: safe.right),
          child: MediaQuery.withClampedTextScaling(
            // The header's height is fixed; its text is already the largest.
            maxScaleFactor: 1.3,
            child: showBack
                ? Stack(
                    children: [
                      Positioned(
                        left: Space.xs,
                        right: Space.md,
                        top: 0,
                        height: bar,
                        child: Row(children: [const BackButton(), const Spacer(), ...actions]),
                      ),
                      Positioned(
                        // Clears the back button before rising next to it.
                        left: lerpDouble(Space.page, Space.sm + kMinTouchTarget, (t * 2).clamp(0, 1)),
                        right: lerpDouble(Space.page, actions.isEmpty ? Space.page : 96, t),
                        top: lerpDouble(bar, 0, t),
                        height: lerpDouble(48, bar, t),
                        child: text,
                      ),
                    ],
                  )
                : Padding(
                    padding: EdgeInsets.only(left: Space.page, right: actions.isEmpty ? Space.page : Space.md),
                    child: Row(
                      children: [
                        if (showMark) ...[BrandMark(height: lerpDouble(28, 22, t)!), const SizedBox(width: Space.md)],
                        Expanded(child: text),
                        ...actions,
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// One line. A long title first gets smaller (never below the collapsed
/// size), and only then ends in "…".
class _Title extends StatelessWidget {
  const _Title(this.text, {required this.size});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = context.text.headlineSmall!.copyWith(fontSize: size);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final fitted = painter.width <= box.maxWidth ? size : size * box.maxWidth / painter.width * 0.98;
        painter.dispose();
        return Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            header: true,
            child: Text(
              text,
              style: style.copyWith(fontSize: fitted.clamp(_Header._smallSize, _Header._largeSize)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }
}
