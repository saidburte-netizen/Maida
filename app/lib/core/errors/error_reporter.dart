import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'app_failure.dart';
import 'failure_mapper.dart';

class ErrorReporter {
  ErrorReporter({required this.sentryEnabled, Logger? logger})
    : _logger = logger ?? Logger();

  final bool sentryEnabled;
  final Logger _logger;

  Future<void> report(Object error, StackTrace stack, {String? context}) async {
    final failure = FailureMapper.from(error);
    _logger.e(
      'App error${context == null ? '' : ' ($context)'}',
      error: failure,
      stackTrace: stack,
    );
    if (!sentryEnabled) return;
    await Sentry.captureException(failure, stackTrace: stack);
  }

  Future<void> reportFlutterError(FlutterErrorDetails details) {
    return report(
      details.exception,
      details.stack ?? StackTrace.current,
      context: 'flutter',
    );
  }

  void reportFailure(AppFailure failure, StackTrace stack) {
    _logger.e('Handled failure', error: failure, stackTrace: stack);
    if (sentryEnabled) {
      Sentry.captureException(failure, stackTrace: stack);
    }
  }
}
