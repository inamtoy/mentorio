import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/brand.dart';

/// Layout of every screen before the app itself: sign-in, password reset,
/// the first password change. Plain white whatever theme is chosen, no
/// glass. Scrolls when the keyboard leaves too little room.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.logo = false,
    this.showBack = false,
    this.actions = const [],
  });

  final String title;

  /// One line; left out where it does not fit (narrow screen, large text).
  final String? subtitle;
  final Widget child;
  final bool logo;
  final bool showBack;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: AppTheme.auth(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        // Below the Theme, so text styles come from the light theme too.
        child: Builder(
          builder: (context) => Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  if (showBack || actions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.xs),
                      child: SizedBox(
                        height: 56,
                        child: Row(children: [if (showBack) const BackButton(), const Spacer(), ...actions]),
                      ),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: Space.page, vertical: Space.xl),
                        child: ConstrainedBox(
                          // Centered while it fits; from the top once it scrolls.
                          constraints: BoxConstraints(
                            minHeight: (box.maxHeight - 2 * Space.xl).clamp(0, double.infinity),
                          ),
                          child: Align(
                            // The optical center is a little above the middle.
                            alignment: logo ? const Alignment(0, -0.2) : Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 440),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (logo) ...[
                                    const Align(alignment: Alignment.centerLeft, child: BrandLogo(height: 36)),
                                    const SizedBox(height: Space.xxl),
                                  ],
                                  Text(title, style: context.text.headlineSmall),
                                  if (subtitle != null) _Subtitle(subtitle!),
                                  const SizedBox(height: Space.xxl),
                                  child,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Subtitle extends StatelessWidget {
  const _Subtitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final style = context.text.bodySmall!.copyWith(color: context.colors.onSurfaceVariant);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final fits = painter.width <= box.maxWidth;
        painter.dispose();
        if (!fits) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: Space.sm),
          child: Text(text, style: style, maxLines: 1),
        );
      },
    );
  }
}
