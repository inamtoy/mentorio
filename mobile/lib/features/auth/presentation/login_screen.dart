import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/brand.dart';
import '../../../core/widgets/form_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.notice});

  /// Shown above the form, e.g. after a password reset.
  final String? notice;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _loginId = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _loginId.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(_loginId.text, _password.text);
      TextInput.finishAutofillContext();
    } on Object catch (e) {
      if (mounted) setState(() => _error = describeLoginError(context.l10n, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final auth = ref.watch(authControllerProvider);
    final expired = auth is SignedOut && auth.sessionExpired;
    String? required(String? v) => (v == null || v.trim().isEmpty) ? l.errorRequired : null;

    return Scaffold(
      body: GlassBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.xxl),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AutofillGroup(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: BrandLogo(height: 44)),
                        const SizedBox(height: Space.xxl),
                        FormCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l.loginTitle, style: context.text.headlineSmall),
                              const SizedBox(height: Space.xs),
                              Text(
                                l.loginSubtitle,
                                style: context.text.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                              ),
                              const SizedBox(height: Space.xl),
                              if (widget.notice != null || expired) ...[
                                _Notice(widget.notice ?? l.sessionExpired),
                                const SizedBox(height: Space.lg),
                              ],
                              TextFormField(
                                controller: _loginId,
                                autofillHints: const [AutofillHints.username],
                                textInputAction: TextInputAction.next,
                                autocorrect: false,
                                enableSuggestions: false,
                                validator: required,
                                decoration: InputDecoration(labelText: l.loginIdLabel, hintText: l.loginIdHint),
                              ),
                              const SizedBox(height: Space.lg),
                              PasswordField(
                                controller: _password,
                                label: l.passwordLabel,
                                validator: required,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _submit(),
                              ),
                              if (_error != null) ...[
                                const SizedBox(height: Space.lg),
                                FormErrorBanner(_error!),
                              ],
                              const SizedBox(height: Space.xl),
                              BusyButton(label: l.signIn, busy: _busy, onPressed: _submit),
                              const SizedBox(height: Space.sm),
                              TextButton(
                                onPressed: _busy ? null : () => context.push('/forgot-password'),
                                child: Text(l.forgotPassword),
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
        ),
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.primary;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Radii.md),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: color, size: 20),
            const SizedBox(width: Space.sm),
            Expanded(child: Text(message, style: context.text.bodyMedium)),
          ],
        ),
      ),
    );
  }
}
