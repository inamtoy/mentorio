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
    this.onChanged,
    this.autofillHints = const [AutofillHints.password],
    this.errorText,
    this.enabled = true,
    this.scrollPadding = const EdgeInsets.all(20),
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String>? validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final Iterable<String> autofillHints;
  final String? errorText;
  final bool enabled;

  /// Room kept around the caret when the keyboard opens.
  final EdgeInsets scrollPadding;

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
      enabled: widget.enabled,
      scrollPadding: widget.scrollPadding,
      obscureText: _obscure,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: widget.autofillHints,
      textInputAction: widget.textInputAction,
      onFieldSubmitted: widget.onSubmitted,
      onChanged: widget.onChanged,
      validator: widget.validator,
      decoration: InputDecoration(
        labelText: widget.label,
        errorText: widget.errorText,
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
    final colors = context.colors;
    return FilledButton(
      // Busy is not "unavailable": keep the primary color behind the spinner.
      style: busy ? FilledButton.styleFrom(disabledBackgroundColor: colors.primary) : null,
      onPressed: busy ? null : onPressed,
      child: busy
          ? SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: colors.onPrimary))
          : Text(label),
    );
  }
}
