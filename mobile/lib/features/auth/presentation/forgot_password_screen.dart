import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_controller.dart';
import '../../../core/glass/glass_backdrop.dart';
import '../../../core/l10n.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/widgets/form_widgets.dart';
import '../data/auth_repository.dart';

/// The existing Telegram reset: login ID → open the bot → type the 6-digit
/// code and a new password. Same backend flow as the web's
/// /forgot-password page.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _loginId = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  PasswordResetTicket? _ticket;
  DateTime? _expiresAt;
  Duration _left = Duration.zero;
  Timer? _timer;
  bool _busy = false;
  String? _error;
  String? _passwordError;

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in [_loginId, _code, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> _start() async {
    if (!_formKey.currentState!.validate()) return;
    await _run(() async {
      final ticket = await _repo.startPasswordReset(_loginId.text);
      _ticket = ticket;
      _expiresAt = DateTime.now().add(Duration(seconds: ticket.expiresInSeconds));
      _tick();
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
      await _openBot();
    });
  }

  void _tick() {
    final left = _expiresAt == null ? Duration.zero : _expiresAt!.difference(DateTime.now());
    if (!mounted) return;
    setState(() => _left = left.isNegative ? Duration.zero : left);
    if (_left == Duration.zero) _timer?.cancel();
  }

  Future<void> _openBot() async {
    final url = Uri.tryParse(_ticket?.botUrl ?? '');
    final ok = url != null && await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.telegramOpenFailed)));
    }
  }

  Future<void> _confirmReset() async {
    if (!_formKey.currentState!.validate()) return;
    await _run(() async {
      await _repo.confirmPasswordReset(token: _ticket!.token, code: _code.text, newPassword: _password.text);
      if (mounted) context.go('/login', extra: context.l10n.resetDone);
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _passwordError = null;
    });
    try {
      await action();
    } on ApiException catch (e) {
      if (!mounted) return;
      final l = context.l10n;
      setState(() {
        if (e.statusCode == 503) {
          _error = l.resetUnavailable;
        } else if ((e.firstFieldError('password') ?? e.firstFieldError('new_password')) case final message?) {
          _passwordError = message; // password policy, worded by the server
        } else if (e.firstFieldError('code') != null) {
          _error = l.resetCodeWrong;
        } else {
          _error = e.kind == ApiErrorKind.validation && e.serverMessage.isNotEmpty
              ? e.serverMessage
              : describeError(l, e);
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _startOver() {
    _timer?.cancel();
    setState(() {
      _ticket = null;
      _expiresAt = null;
      _error = null;
      _code.clear();
      _password.clear();
      _confirm.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final expired = _ticket != null && _left == Duration.zero;
    String? required(String? v) => (v == null || v.trim().isEmpty) ? l.errorRequired : null;

    return Scaffold(
      appBar: AppBar(title: Text(l.resetTitle)),
      extendBodyBehindAppBar: true,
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
                        if (_ticket == null) ...[
                          Text(l.resetIntro, style: context.text.bodyLarge),
                          const SizedBox(height: Space.xl),
                          TextFormField(
                            controller: _loginId,
                            autofillHints: const [AutofillHints.username],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _start(),
                            validator: required,
                            decoration: InputDecoration(labelText: l.loginIdLabel, hintText: l.loginIdHint),
                          ),
                          if (_error != null) ...[const SizedBox(height: Space.lg), FormErrorBanner(_error!)],
                          const SizedBox(height: Space.xl),
                          BusyButton(label: l.resetContinue, busy: _busy, onPressed: _start),
                        ] else if (expired) ...[
                          FormErrorBanner(l.resetExpired),
                          const SizedBox(height: Space.xl),
                          FilledButton(onPressed: _startOver, child: Text(l.resetStartOver)),
                        ] else ...[
                          Text(l.resetBotHint, style: context.text.bodyLarge),
                          const SizedBox(height: Space.lg),
                          OutlinedButton.icon(
                            onPressed: _openBot,
                            icon: const Icon(Icons.send_rounded),
                            label: Text(l.resetOpenTelegram),
                          ),
                          const SizedBox(height: Space.sm),
                          Text(
                            l.resetExpiresIn(_mmss(_left)),
                            textAlign: TextAlign.center,
                            style: context.text.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: Space.xl),
                          TextFormField(
                            controller: _code,
                            keyboardType: TextInputType.number,
                            // Numeric keyboards show no "next" key unless asked.
                            textInputAction: TextInputAction.next,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            maxLength: 6,
                            validator: (v) => RegExp(r'^\d{6}$').hasMatch(v?.trim() ?? '') ? null : l.resetCodeInvalid,
                            decoration: InputDecoration(labelText: l.resetCodeLabel, counterText: ''),
                          ),
                          const SizedBox(height: Space.lg),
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
                            onSubmitted: (_) => _confirmReset(),
                            validator: (v) => v != _password.text ? l.passwordsDontMatch : null,
                          ),
                          if (_error != null) ...[const SizedBox(height: Space.lg), FormErrorBanner(_error!)],
                          const SizedBox(height: Space.xl),
                          BusyButton(label: l.resetSubmit, busy: _busy, onPressed: _confirmReset),
                          TextButton(onPressed: _busy ? null : _startOver, child: Text(l.resetStartOver)),
                        ],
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

  static String _mmss(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
