/// Typed error raised by [ApiClient] for every failed request.
///
/// [message] is always safe to show to the partner (it is either the backend
/// `message` or a friendly connectivity message).
class ApiException implements Exception {
  const ApiException(this.message, {this.errorCode, this.statusCode});

  final String message;
  final String? errorCode;
  final int? statusCode;

  static const String networkErrorCode = 'NETWORK_ERROR';
  static const String timeoutErrorCode = 'TIMEOUT';

  /// True when the request never reached the server (offline / timeout).
  bool get isConnectivityIssue =>
      errorCode == networkErrorCode || errorCode == timeoutErrorCode;

  bool get isUnauthorized => statusCode == 401;

  /// Returns a user friendly message for any error thrown by repositories.
  static String messageOf(Object error) {
    if (error is ApiException) return error.message;
    return 'Something went wrong. Please try again.';
  }

  static String? codeOf(Object error) =>
      error is ApiException ? error.errorCode : null;

  @override
  String toString() => 'ApiException($statusCode, $errorCode): $message';
}

/// Backend error codes the partner app reacts to explicitly.
class ApiErrorCodes {
  ApiErrorCodes._();

  static const String partnerNotRegistered = 'PARTNER_NOT_REGISTERED';
  static const String partnerInactive = 'PARTNER_INACTIVE';
  static const String invalidOrderState = 'INVALID_ORDER_STATE';
  static const String boxCountMismatch = 'BOX_COUNT_MISMATCH';
  static const String partnerOffDuty = 'PARTNER_OFF_DUTY';
  static const String insufficientBalance = 'INSUFFICIENT_BALANCE';
  static const String unauthorized = 'UNAUTHORIZED';
}
