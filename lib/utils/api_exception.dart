class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final dynamic originalError;

  const ApiException(
    this.message, {
    this.statusCode,
    this.originalError,
  });

  @override
  String toString() {
    return 'ApiException: $message${statusCode != null ? ' (Status: $statusCode)' : ''}';
  }

  bool get isNetworkError => _isNetworkError(statusCode);
  bool get isServerError => _isServerError(statusCode);
  bool get isClientError => _isClientError(statusCode);

  static bool _isNetworkError(int? statusCode) {
    return statusCode == null;
  }

  static bool _isServerError(int? statusCode) {
    if (statusCode == null) return false;
    return statusCode >= 500 && statusCode < 600;
  }

  static bool _isClientError(int? statusCode) {
    if (statusCode == null) return false;
    return statusCode >= 400 && statusCode < 500;
  }
}