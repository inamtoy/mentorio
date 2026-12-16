import 'package:material_ui/material_ui.dart';

import '../l10n.dart';
import '../theme/app_theme.dart';
import '../theme/tokens.dart';

/// Password field with a show/hide toggle (48dp target, labelled).
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.label,
    this.validator,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.autofillHints = const [AutofillHints.password],
    this.errorText,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String> autofillHints;
  final String? errorText;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return TextFormField(
      controller: widget.controller,
      obscureText: _obscure,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
        errorMaxLines: 3,
        // Out of the focus order, so the keyboard's "next" key moves on to
        // the next field instead of landing on this button (where a second
        // press toggled visibility). Still tappable and read by TalkBack.
        suffixIcon: ExcludeFocusTraversal(
          child: IconButton(
            tooltip: _obscure ? l.showPassword : l.hidePassword,
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
      ),
    );
  }
}

/// Inline error box above a form's submit button.
class FormErrorBanner extends StatelessWidget {
  const FormErrorBanner(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) {
    final danger = context.status.danger;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: danger.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(Radii.md),
          border: Border.all(color: danger.withValues(alpha: 0.35)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.error_outline, color: danger, size: 20),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Text(message, style: context.text.bodyMedium?.copyWith(color: danger)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Primary button that shows a spinner while [busy] and ignores taps.
class BusyButton extends StatelessWidget {
  const BusyButton({super.key, required this.label, required this.busy, required this.onPressed});

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: busy ? null : onPressed,
      child: busy
          ? SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: context.colors.onPrimary),
            )
          : Text(label),
    );
  }
}

/// Opaque card used for forms (glass is for floating layers only).
class FormCard extends StatelessWidget {
  const FormCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.xl),
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Radii.xl),
        border: Border.all(color: context.colors.outlineVariant),
        boxShadow: [
          BoxShadow(color: context.glassTokens.shadow, blurRadius: 30, spreadRadius: -12, offset: const Offset(0, 14)),
        ],
      ),
      child: child,
    );
  }
}
