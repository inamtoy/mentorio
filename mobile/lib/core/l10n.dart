import 'package:flutter/widgets.dart';

import '../l10n/generated/app_localizations.dart';
import 'api/api_exception.dart';

export '../l10n/generated/app_localizations.dart';

extension L10nX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// One sentence for any failure: what happened and what to do. Uses the
/// localized text for every kind it knows; the backend's own (English)
/// message only as a last resort.
String describeError(AppLocalizations l, Object error) {
  if (error is! ApiException) return l.errorUnknown;
  return switch (error.kind) {
    ApiErrorKind.offline => l.errorOffline,
    ApiErrorKind.timeout => l.errorTimeout,
    ApiErrorKind.rateLimited => l.errorRateLimited,
    ApiErrorKind.server => l.errorServer,
    ApiErrorKind.forbidden => l.errorForbidden,
    ApiErrorKind.validation when error.serverMessage.isNotEmpty => error.serverMessage,
    _ => l.errorUnknown,
  };
}

/// Login-specific wording for a failed sign-in.
String describeLoginError(AppLocalizations l, Object error) {
  if (error is ApiException && error.kind == ApiErrorKind.unauthorized) {
    final message = error.serverMessage;
    if (message.startsWith('Too many')) return l.errorLockedOut;
    if (message.startsWith('Account is')) return l.errorAccountInactive;
    return l.errorInvalidCredentials;
  }
  return describeError(l, error);
}
