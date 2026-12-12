/// Bentuk error standar API (`{error: {code, message, details?}}`).
library;

class ApiErrorDetail {
  const ApiErrorDetail({
    required this.path,
    required this.code,
    required this.message,
  });

  final String path;
  final String code;
  final String message;

  factory ApiErrorDetail.fromJson(Map<String, dynamic> json) {
    return ApiErrorDetail(
      path: json['path']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'path': path,
    'code': code,
    'message': message,
  };
}

/// Exception untuk semua kegagalan API/jaringan, siap ditampilkan ke user.
class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.details,
    this.statusCode,
  });

  /// Code stabil dari API, mis. `VALIDATION_ERROR`, `AUTH_TOKEN_INVALID`,
  /// `TYPE_LOCKED`, atau `NETWORK_ERROR` untuk gangguan jaringan.
  final String code;
  final String message;
  final List<ApiErrorDetail>? details;
  final int? statusCode;

  bool get isNetworkError => code == 'NETWORK_ERROR';

  @override
  String toString() => message;
}
