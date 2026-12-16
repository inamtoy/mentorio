import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/config/env.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/form_widgets.dart';

/// Admins, parents and super-admins: the session was already closed on
/// the server at sign-in; this only points them to the website.
class UnsupportedRoleScreen extends ConsumerWidget {
  const UnsupportedRoleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return Scaffold(
      body: GlassBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(Space.xl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandMark(height: 56)),
                    const SizedBox(height: Space.xxl),
                    FormCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l.unsupportedTitle, style: context.text.headlineSmall),
                          const SizedBox(height: Space.md),
                          Text(l.unsupportedBody, style: context.text.bodyLarge),
                          const SizedBox(height: Space.xl),
                          FilledButton.icon(
                            onPressed: () => launchUrl(Uri.parse(Env.webUrl), mode: LaunchMode.externalApplication),
                            icon: const Icon(Icons.open_in_new_rounded),
                            label: Text(l.openWebsite),
                          ),
                          const SizedBox(height: Space.sm),
                          OutlinedButton(
                            onPressed: () => ref.read(authControllerProvider.notifier).backToLogin(),
                            child: Text(l.useAnotherAccount),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
