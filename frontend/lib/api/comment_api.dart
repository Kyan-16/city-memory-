import '../models/comment.dart';
import '../models/api_response.dart';
import 'api_service.dart';

/// 评论相关 API
class CommentApi {
  final ApiService _apiService = ApiService();

  /// 获取记忆的评论列表
  Future<ApiResponse<PageResponse<Comment>>> getComments({
    required int memoryId,
    int page = 0,
    int size = 10,
  }) async {
    try {
      final response = await _apiService.get(
        '/api/comments/memory/$memoryId',
        queryParameters: {'page': page, 'size': size},
      );

      return ApiResponse<PageResponse<Comment>>.fromJson(
        response.data,
        (json) => PageResponse<Comment>.fromJson(
          json as Map<String, dynamic>,
          (item) => Comment.fromJson(item as Map<String, dynamic>),
        ),
      );
    } catch (e) {
      return ApiResponse(code: 500, message: '获取评论列表失败: $e', data: null);
    }
  }

  /// 发表评论
  Future<ApiResponse<Comment>> createComment({
    required int memoryId,
    required String content,
    int? parentId,
  }) async {
    try {
      final response = await _apiService.post(
        '/api/comments/memory/$memoryId',
        data: {
          'content': content,
          if (parentId != null) 'parentId': parentId,
        },
      );

      return ApiResponse<Comment>.fromJson(
        response.data,
        (json) => Comment.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      return ApiResponse(code: 500, message: '发表评论失败: $e', data: null);
    }
  }

  /// 删除评论
  Future<ApiResponse<void>> deleteComment(int commentId) async {
    try {
      final response = await _apiService.delete('/api/comments/$commentId');
      return ApiResponse<void>.fromJson(response.data, (json) {});
    } catch (e) {
      return ApiResponse(code: 500, message: '删除评论失败: $e', data: null);
    }
  }

  /// 获取用户发表的评论列表
  Future<ApiResponse<PageResponse<Comment>>> getUserComments({
    int page = 0,
    int size = 10,
  }) async {
    try {
      final response = await _apiService.get(
        '/api/user/comments',
        queryParameters: {'page': page, 'size': size},
      );

      return ApiResponse<PageResponse<Comment>>.fromJson(
        response.data,
        (json) => PageResponse<Comment>.fromJson(
          json as Map<String, dynamic>,
          (item) => Comment.fromJson(item as Map<String, dynamic>),
        ),
      );
    } catch (e) {
      return ApiResponse(code: 500, message: '获取评论列表失败: $e', data: null);
    }
  }
}
