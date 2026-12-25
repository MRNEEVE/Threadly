import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../storage/secure_storage_service.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.code, this.reason});

  final String message;
  final int? statusCode;
  final String? code;
  final String? reason;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();

  static VoidCallback? onUnauthorized;
  static void Function(String message, String reason)? onSuspended;

  static Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 35),
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        validateStatus: (status) => status != null && status < 600,
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = AppConfig.baseUrl;
          final token = await SecureStorageService.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final path = response.requestOptions.path;
          final isAuthEndpoint = path.contains('/api/auth/login') ||
              path.contains('/api/auth/verify-2fa');

          if (response.statusCode == 401 && !isAuthEndpoint) {
            onUnauthorized?.call();
          } else if (response.statusCode == 403 && !isAuthEndpoint) {
            final data = response.data;
            if (data is Map && data['code'] == 'ACCOUNT_SUSPENDED') {
              onSuspended?.call(
                data['message']?.toString() ??
                    'Your account has been temporarily suspended due to suspicious activity.',
                data['reason']?.toString() ?? '',
              );
            }
          }
          handler.next(response);
        },
      ),
    );

    return dio;
  }

  static final Dio _dio = _buildDio();

  static Future<dynamic> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    int maxRetries = 3,
  }) async {
    DioException? lastError;
    Response<dynamic>? response;

    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        response = await _dio.get<dynamic>(
          path,
          queryParameters: queryParameters,
        );
        if (response.statusCode != 502 &&
            response.statusCode != 503 ||
            attempt == maxRetries) {
          break;
        }
      } on DioException catch (e) {
        lastError = e;
        if (attempt == maxRetries) break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }

    if (response == null) {
      throw ApiException(_friendlyDioError(lastError));
    }
    return _handleResponse(response);
  }

  static Future<dynamic> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw ApiException(_friendlyDioError(e));
    }
  }

  static Future<dynamic> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.put<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw ApiException(_friendlyDioError(e));
    }
  }

  static Future<dynamic> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.patch<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw ApiException(_friendlyDioError(e));
    }
  }

  static Future<dynamic> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final response = await _dio.delete<dynamic>(
        path,
        data: data,
        queryParameters: queryParameters,
      );
      return _handleResponse(response);
    } on DioException catch (e) {
      throw ApiException(_friendlyDioError(e));
    }
  }

  static dynamic _handleResponse(Response<dynamic> response) {
    final code = response.statusCode ?? 500;
    final data = response.data;
    if (code >= 200 && code < 300) {
      return data;
    }

    String msg = 'Request failed ($code)';
    String? errCode;
    String? errReason;
    if (data is Map) {
      if (data['message'] != null) {
        msg = data['message'].toString();
      }
      if (data['code'] != null) {
        errCode = data['code'].toString();
      }
      if (data['reason'] != null) {
        errReason = data['reason'].toString();
      }
    } else if (data is String && data.isNotEmpty) {
      msg = data;
    }
    throw ApiException(msg, statusCode: code, code: errCode, reason: errReason);
  }

  static String _friendlyDioError(DioException? error) {
    if (error == null) return 'Network request failed';
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connection timed out. Please check your internet connection.';
      case DioExceptionType.connectionError:
        return 'Unable to reach Threadly server (${AppConfig.baseUrl}). Check your connection or environment toggle.';
      default:
        return error.message ?? 'Network error occurred';
    }
  }
}
