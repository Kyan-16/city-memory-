import '../models/api_response.dart';
import 'api_service.dart';

/// 点赞相关 API
class LikeApi {
  final ApiService _apiService = ApiService();

  /// 点赞记忆
  Future<ApiResponse<void>> likeMemory(int memoryId) async {
    try {
      final response = await _apiService.post('/api/likes/memory/$memoryId');
      return ApiResponse<void>.fromJson(response.data, (json) {});
    } catch (e) {
      return ApiResponse(code: 500, message: '点赞失败: $e', data: null);
    }
  }

  /// 取消点赞
  Future<ApiResponse<void>> unlikeMemory(int memoryId) async {
    try {
      final response = await _apiService.delete('/api/likes/memory/$memoryId');
      return ApiResponse<void>.fromJson(response.data, (json) {});
    } catch (e) {
      return ApiResponse(code: 500, message: '取消点赞失败: $e', data: null);
    }
  }

  /// 检查是否已点赞
  /// 返回 bool 值表示是否已点赞
  Future<ApiResponse<bool>> checkLiked(int memoryId) async {
    try {
      final response =
          await _apiService.get('/api/likes/memory/$memoryId/check');
      // ApiResponse.fromJson 会自动处理 {liked: bool} 格式的数据
      return ApiResponse<bool>.fromJson(
        response.data,
        (json) => json as bool,
      );
    } catch (e) {
      return ApiResponse(code: 500, message: '检查点赞状态失败: $e', data: null);
    }
  }
}
