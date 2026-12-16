import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/form_widgets.dart';

/// Shown right after sign-in while the account still has an
/// admin-chosen password (`must_change_password`). Nothing else in the app
/// works until it's replaced — the backend refuses every other call.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _current = TextEditingController(
    text: ref.read(authControllerProvider.notifier).pendingCurrentPassword ?? '',
  );
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  String? _currentError;
  String? _passwordError;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = _currentError = _passwordError = null;
    });
    try {
      await ref
          .read(authControllerProvider.notifier)
          .changePassword(currentPassword: _current.text, newPassword: _password.text);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.passwordChanged)));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        if (e.kind == ApiErrorKind.forbidden && e.serverMessage.startsWith('Current password')) {
          _currentError = l.currentPasswordWrong;
        } else if (e.firstFieldError('password') case final message?) {
          _passwordError = message;
        } else {
          _error = describeError(l, e);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hasPending = ref.read(authControllerProvider.notifier).pendingCurrentPassword != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.changePasswordTitle),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => ref.read(authControllerProvider.notifier).logout(),
            child: Text(l.logout),
          ),
        ],
      ),
      body: GlassBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Space.xl),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: FormCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l.changePasswordBody, style: context.text.bodyLarge),
                        const SizedBox(height: Space.xl),
                        if (!hasPending) ...[
                          PasswordField(
                            controller: _current,
                            label: l.currentPasswordLabel,
                            errorText: _currentError,
                            validator: (v) => (v ?? '').isEmpty ? l.errorRequired : null,
                          ),
                          const SizedBox(height: Space.lg),
                        ] else if (_currentError != null) ...[
                          FormErrorBanner(_currentError!),
                          const SizedBox(height: Space.lg),
                        ],
                        PasswordField(
                          controller: _password,
                          label: l.newPasswordLabel,
                          autofillHints: const [AutofillHints.newPassword],
                          errorText: _passwordError,
                          validator: (v) => (v ?? '').length < 8 ? l.passwordTooShort : null,
                        ),
                        const SizedBox(height: Space.lg),
                        PasswordField(
                          controller: _confirm,
                          label: l.confirmPasswordLabel,
                          autofillHints: const [AutofillHints.newPassword],
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _submit(),
                          validator: (v) => v != _password.text ? l.passwordsDontMatch : null,
                        ),
                        if (_error != null) ...[const SizedBox(height: Space.lg), FormErrorBanner(_error!)],
                        const SizedBox(height: Space.xl),
                        BusyButton(label: l.save, busy: _busy, onPressed: _submit),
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
