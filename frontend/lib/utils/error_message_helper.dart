import 'package:dio/dio.dart';

class ErrorMessageHelper {
  static String fromDioException(Object error) {
    if (error is DioException) {
      final response = error.response;
      final data = response?.data;
      final statusCode = response?.statusCode;

      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return '请求超时，请检查网络连接';
      }

      if (error.type == DioExceptionType.connectionError) {
        return '网络连接失败，请检查网络设置';
      }

      if (statusCode == 401) {
        return '登录已过期，请重新登录';
      }

      if (statusCode == 403) {
        return '没有权限执行此操作';
      }

      if (statusCode == 404) {
        return '请求的资源不存在';
      }

      if (statusCode == 429) {
        return '请求过于频繁，请稍后再试';
      }

      if (statusCode != null && statusCode >= 500) {
        return '服务器开小差了，请稍后重试';
      }

      if (data is Map<String, dynamic>) {
        final message = data['message']?.toString();
        if (message != null && message.isNotEmpty) {
          return message;
        }
      }

      if (data is String && data.trim().isNotEmpty) {
        return data;
      }

      return error.message ?? '网络请求失败';
    }

    return error.toString();
  }
}
