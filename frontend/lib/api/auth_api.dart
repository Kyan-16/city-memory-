import 'package:flutter/foundation.dart';

import '../models/auth.dart';
import '../models/api_response.dart';
import '../models/user.dart';
import 'api_service.dart';

/// 认证相关 API
class AuthApi {
  final ApiService _apiService = ApiService();

  /// 用户登录
  Future<ApiResponse<LoginResponse>> login(LoginRequest request) async {
    try {
      final response = await _apiService.post(
        '/api/auth/login',
        data: request.toJson(),
      );

      final apiResponse = ApiResponse<LoginResponse>.fromJson(
        response.data,
        (json) => LoginResponse.fromJson(json as Map<String, dynamic>),
      );

      // 保存 Token
      if (apiResponse.isSuccess && apiResponse.data != null) {
        await _apiService.saveToken(apiResponse.data!.token);
      }

      return apiResponse;
    } catch (e) {
      return ApiResponse(code: 500, message: '登录失败: $e', data: null);
    }
  }

  /// 用户注册
  Future<ApiResponse<LoginResponse>> register(RegisterRequest request) async {
    try {
      final response = await _apiService.post(
        '/api/auth/signup',
        data: request.toJson(),
      );

      final apiResponse = ApiResponse<LoginResponse>.fromJson(
        response.data,
        (json) => LoginResponse.fromJson(json as Map<String, dynamic>),
      );

      // 保存 Token
      if (apiResponse.isSuccess && apiResponse.data != null) {
        await _apiService.saveToken(apiResponse.data!.token);
      }

      return apiResponse;
    } catch (e) {
      return ApiResponse(code: 500, message: '注册失败: $e', data: null);
    }
  }

  /// 获取当前用户信息
  Future<ApiResponse<User>> getCurrentUser() async {
    try {
      final response = await _apiService.get('/api/auth/me');
      debugPrint('获取当前用户响应: ${response.data}');

      return ApiResponse<User>.fromJson(
        response.data,
        (json) {
          if (json is Map<String, dynamic>) {
            return User.fromJson(json);
          }
          throw FormatException(
              'User data 必须是 Map<String, dynamic>，实际类型: ${json?.runtimeType}');
        },
      );
    } catch (e) {
      debugPrint('获取当前用户失败: $e');
      return ApiResponse(code: 500, message: '获取用户信息失败: $e', data: null);
    }
  }

  /// 退出登录
  Future<void> logout() async {
    await _apiService.clearToken();
  }

  /// 检查是否已登录
  Future<bool> isLoggedIn() async {
    return await _apiService.isLoggedIn();
  }
}
