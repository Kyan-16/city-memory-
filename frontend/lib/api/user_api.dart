import '../models/api_response.dart';
import '../models/user.dart';
import 'api_service.dart';
import 'package:flutter/foundation.dart';

/// 用户相关 API
class UserApi {
  final ApiService _apiService = ApiService();

  /// 获取用户资料
  Future<ApiResponse<User>> getProfile() async {
    try {
      final response = await _apiService.get('/api/user/profile');

      return ApiResponse<User>.fromJson(
        response.data,
        (json) => User.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      debugPrint('获取用户资料失败: $e');
      return ApiResponse(code: 500, message: '获取用户资料失败: $e', data: null);
    }
  }

  /// 更新用户资料
  Future<ApiResponse<User>> updateProfile({
    String? username,
    String? bio,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (username != null) data['username'] = username;
      if (bio != null) data['bio'] = bio;

      final response = await _apiService.put(
        '/api/user/profile',
        data: data,
      );

      return ApiResponse<User>.fromJson(
        response.data,
        (json) => User.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      debugPrint('更新用户资料失败: $e');
      return ApiResponse(code: 500, message: '更新用户资料失败: $e', data: null);
    }
  }

  /// 上传头像
  Future<ApiResponse<String>> uploadAvatar(String filePath) async {
    try {
      final response = await _apiService.uploadFile(
        '/api/user/avatar',
        filePath,
        fieldName: 'file',
      );

      return ApiResponse<String>.fromJson(
        response.data,
        (json) => json as String,
      );
    } catch (e) {
      debugPrint('上传头像失败: $e');
      return ApiResponse(code: 500, message: '上传头像失败: $e', data: null);
    }
  }

  /// 获取用户点赞列表
  Future<ApiResponse<List<int>>> getUserLikes() async {
    try {
      final response = await _apiService.get('/api/user/likes');

      return ApiResponse<List<int>>.fromJson(
        response.data,
        (json) => (json as List<dynamic>).map((e) => e as int).toList(),
      );
    } catch (e) {
      debugPrint('获取用户点赞列表失败: $e');
      return ApiResponse(code: 500, message: '获取用户点赞列表失败: $e', data: null);
    }
  }

  /// 获取用户评论列表
  Future<ApiResponse<List<dynamic>>> getUserComments() async {
    try {
      final response = await _apiService.get('/api/user/comments');

      return ApiResponse<List<dynamic>>.fromJson(
        response.data,
        (json) => json as List<dynamic>,
      );
    } catch (e) {
      debugPrint('获取用户评论列表失败: $e');
      return ApiResponse(code: 500, message: '获取用户评论列表失败: $e', data: null);
    }
  }
}
