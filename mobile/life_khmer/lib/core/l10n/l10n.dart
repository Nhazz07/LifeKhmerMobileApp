import 'package:flutter/widgets.dart';

import '../../localization/generated/app_localizations.dart';
import '../network/api_failure.dart';

extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

extension ApiFailureL10n on AppLocalizations {
  String messageFor(Object error) {
    final failure = ApiFailure.from(error);
    return switch (failure.kind) {
      ApiFailureKind.network => errorNetwork,
      ApiFailureKind.timeout => errorTimeout,
      ApiFailureKind.cancelled => errorUnknown,
      ApiFailureKind.unauthorized => errorUnauthorized,
      ApiFailureKind.forbidden => errorForbidden,
      ApiFailureKind.notFound => errorNotFound,
      ApiFailureKind.validation => errorValidation,
      ApiFailureKind.conflict => errorConflict,
      ApiFailureKind.rateLimited => errorRateLimited,
      ApiFailureKind.unavailable => errorUnavailable,
      ApiFailureKind.server => errorServer,
      ApiFailureKind.unknown => errorUnknown,
    };
  }
}
