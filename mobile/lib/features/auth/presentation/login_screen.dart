import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/form_widgets.dart';
import '../../../core/widgets/glass_dialog.dart';
import '../../../core/widgets/glass_sheet.dart';
import 'auth_page.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.notice});

  /// Shown above the form, e.g. after a password reset.
  final String? notice;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _loginId = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  bool get _complete => _loginId.text.trim().isNotEmpty && _password.text.isNotEmpty;

  @override
  void dispose() {
    _loginId.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_complete) return;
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

  void _clearError(String _) {
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _forgotPassword() async {
    FocusScope.of(context).unfocus();
    final viaTelegram = await showGlassSheet<bool>(
      context,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.l10n.forgotPasswordHelp, style: context.text.bodyLarge),
            const SizedBox(height: Space.xl),
            FilledButton.icon(
              onPressed: () => closeModal(context, true),
              icon: const Icon(Icons.send_rounded),
              label: Text(context.l10n.resetViaTelegram),
            ),
            const SizedBox(height: Space.sm),
            TextButton(onPressed: () => closeModal(context, false), child: Text(context.l10n.understood)),
          ],
        ),
      ),
    );
    if ((viaTelegram ?? false) && mounted) unawaited(context.push('/forgot-password'));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final auth = ref.watch(authControllerProvider);
    final expired = auth is SignedOut && auth.sessionExpired;

    return AuthPage(
      logo: true,
      title: l.loginTitle,
      subtitle: l.loginSubtitle,
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.notice != null || expired) ...[
              _Notice(widget.notice ?? l.sessionExpired),
              const SizedBox(height: Space.md),
            ],
            TextField(
              controller: _loginId,
              enabled: !_busy,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: _clearError,
              // Scrolls far enough for the button to clear the keyboard too.
              scrollPadding: const EdgeInsets.only(top: Space.xl, bottom: 196),
              decoration: InputDecoration(labelText: l.loginIdLabel),
            ),
            const SizedBox(height: Space.md),
            PasswordField(
              controller: _password,
              label: l.passwordLabel,
              enabled: !_busy,
              textInputAction: TextInputAction.done,
              onChanged: _clearError,
              onSubmitted: (_) => _submit(),
              scrollPadding: const EdgeInsets.only(top: Space.xl, bottom: 128),
            ),
            if (_error != null) ...[
              const SizedBox(height: Space.md),
              Semantics(
                liveRegion: true,
                child: Text(_error!, style: context.text.bodyMedium?.copyWith(color: context.status.danger)),
              ),
            ],
            const SizedBox(height: Space.xl),
            ListenableBuilder(
              listenable: Listenable.merge([_loginId, _password]),
              builder: (_, _) => BusyButton(label: l.signIn, busy: _busy, onPressed: _complete ? _submit : null),
            ),
            // The button is 48 high around a 20 high text: 16 to the text.
            const SizedBox(height: 2),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: _busy ? null : _forgotPassword,
                child: Text(l.forgotPassword),
              ),
            ),
          ],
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
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(Radii.md)),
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
