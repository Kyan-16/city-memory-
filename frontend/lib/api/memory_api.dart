import '../models/memory.dart';
import '../models/api_response.dart';
import 'api_service.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

/// 记忆相关 API
class MemoryApi {
  final ApiService _apiService = ApiService();

  /// 获取记忆列表
  /// [keyword] 可选，搜索关键词（标题、内容、地点名称模糊匹配）
  /// [city] 可选，城市筛选
  /// [decade] 可选，年代筛选
  Future<ApiResponse<PageResponse<Memory>>> getMemories({
    int page = 0,
    int size = 10,
    String? keyword,
    String? city,
    int? decade,
  }) async {
    try {
      final queryParameters = <String, dynamic>{
        'page': page,
        'size': size,
      };

      // 如果有搜索关键词，添加到请求参数
      if (keyword != null && keyword.isNotEmpty) {
        queryParameters['keyword'] = keyword;
      }

      // 如果有城市筛选，添加到请求参数
      if (city != null && city.isNotEmpty) {
        queryParameters['city'] = city;
      }

      // 如果有年代筛选，添加到请求参数
      if (decade != null) {
        queryParameters['decade'] = decade;
      }

      final response = await _apiService.get(
        '/api/memories',
        queryParameters: queryParameters,
      );

      return ApiResponse<PageResponse<Memory>>.fromJson(
        response.data,
        (json) => PageResponse<Memory>.fromJson(
          json as Map<String, dynamic>,
          (item) => Memory.fromJson(item as Map<String, dynamic>),
        ),
      );
    } catch (e) {
      debugPrint('获取记忆列表失败: $e');
      return ApiResponse(code: 500, message: '获取记忆列表失败: $e', data: null);
    }
  }

  /// 获取记忆详情
  Future<ApiResponse<Memory>> getMemoryById(int id) async {
    try {
      final response = await _apiService.get('/api/memories/$id');

      return ApiResponse<Memory>.fromJson(
        response.data,
        (json) => Memory.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      debugPrint('获取记忆详情失败: $e');
      return ApiResponse(code: 500, message: '获取记忆详情失败: $e', data: null);
    }
  }

  /// 创建记忆
  Future<ApiResponse<Memory>> createMemory(CreateMemoryRequest request) async {
    try {
      final response = await _apiService.post(
        '/api/memories',
        data: request.toJson(),
      );

      return ApiResponse<Memory>.fromJson(
        response.data,
        (json) => Memory.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      debugPrint('创建记忆失败: $e');
      return ApiResponse(code: 500, message: '创建记忆失败: $e', data: null);
    }
  }

  /// 删除记忆
  Future<ApiResponse<void>> deleteMemory(int id) async {
    try {
      final response = await _apiService.delete('/api/memories/$id');

      return ApiResponse<void>.fromJson(response.data, (json) {});
    } catch (e) {
      debugPrint('删除记忆失败: $e');
      return ApiResponse(code: 500, message: '删除记忆失败: $e', data: null);
    }
  }

  /// 更新记忆
  Future<ApiResponse<Memory>> updateMemory(
      int id, CreateMemoryRequest request) async {
    try {
      final response = await _apiService.put(
        '/api/memories/$id',
        data: request.toJson(),
      );

      return ApiResponse<Memory>.fromJson(
        response.data,
        (json) => Memory.fromJson(json as Map<String, dynamic>),
      );
    } catch (e) {
      debugPrint('更新记忆失败: $e');
      return ApiResponse(code: 500, message: '更新记忆失败: $e', data: null);
    }
  }

  /// 按年份查询记忆
  Future<ApiResponse<PageResponse<Memory>>> getMemoriesByYear({
    required int year,
    int page = 0,
    int size = 10,
  }) async {
    try {
      final response = await _apiService.get(
        '/api/memories/year/$year',
        queryParameters: {'page': page, 'size': size},
      );

      return ApiResponse<PageResponse<Memory>>.fromJson(
        response.data,
        (json) => PageResponse<Memory>.fromJson(
          json as Map<String, dynamic>,
          (item) => Memory.fromJson(item as Map<String, dynamic>),
        ),
      );
    } catch (e) {
      debugPrint('获取记忆列表失败: $e');
      return ApiResponse(code: 500, message: '获取记忆列表失败: $e', data: null);
    }
  }

  /// 获取用户个人的记忆列表（含隐私记忆）
  /// 调用 /api/memories/user/{userId} 接口，后端会动态过滤：
  /// - 公开记忆所有人可见
  /// - 私有记忆仅作者本人可见
  Future<ApiResponse<PageResponse<Memory>>> getUserMemories({
    required int userId,
    int page = 0,
    int size = 10,
  }) async {
    try {
      final response = await _apiService.get(
        '/api/memories/user/$userId',
        queryParameters: {'page': page, 'size': size},
      );

      return ApiResponse<PageResponse<Memory>>.fromJson(
        response.data,
        (json) => PageResponse<Memory>.fromJson(
          json as Map<String, dynamic>,
          (item) => Memory.fromJson(item as Map<String, dynamic>),
        ),
      );
    } catch (e) {
      debugPrint('获取用户记忆列表失败: $e');
      return ApiResponse(code: 500, message: '获取用户记忆列表失败: $e', data: null);
    }
  }

  /// 获取所有记忆（用于地图显示，不分页）
  /// 注意：已废弃，请使用 getMemoriesInBounds 按视野范围加载
  @deprecated
  Future<ApiResponse<List<Memory>>> getAllMemories() async {
    try {
      // 使用一个较大的 size 获取所有记忆
      final response = await _apiService.get(
        '/api/memories',
        queryParameters: {'page': 0, 'size': 1000},
      );

      final pageResponse = ApiResponse<PageResponse<Memory>>.fromJson(
        response.data,
        (json) => PageResponse<Memory>.fromJson(
          json as Map<String, dynamic>,
          (item) => Memory.fromJson(item as Map<String, dynamic>),
        ),
      );

      if (pageResponse.isSuccess && pageResponse.data != null) {
        return ApiResponse(
          code: 200,
          message: 'success',
          data: pageResponse.data!.content,
        );
      } else {
        return ApiResponse(
          code: pageResponse.code,
          message: pageResponse.message,
          data: null,
        );
      }
    } catch (e) {
      debugPrint('获取记忆列表失败: $e');
      return ApiResponse(code: 500, message: '获取记忆列表失败: $e', data: null);
    }
  }

  /// 按视野范围获取记忆列表（优化版，减少坐标转换 API 调用）
  ///
  /// [minLat] 最小纬度（西南角）
  /// [minLng] 最小经度（西南角）
  /// [maxLat] 最大纬度（东北角）
  /// [maxLng] 最大经度（东北角）
  Future<ApiResponse<List<Memory>>> getMemoriesInBounds({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
    int? decade,
  }) async {
    try {
      final queryParameters = <String, dynamic>{
        'minLat': minLat,
        'minLng': minLng,
        'maxLat': maxLat,
        'maxLng': maxLng,
      };
      if (decade != null) {
        queryParameters['decade'] = decade;
      }
      final response = await _apiService.get(
        '/api/memories/bounds',
        queryParameters: queryParameters,
      );

      return ApiResponse<List<Memory>>.fromJson(
        response.data,
        (json) => (json as List<dynamic>)
            .map((item) => Memory.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
    } catch (e) {
      debugPrint('获取视野范围内记忆失败: $e');
      return ApiResponse(code: 500, message: '获取视野范围内记忆失败: $e', data: null);
    }
  }

  /// 获取用户点赞的记忆列表
  ///
  /// 修复：添加详细的错误处理和日志，排查 JSON 解析问题
  Future<ApiResponse<PageResponse<Memory>>> getUserLikes({
    int page = 0,
    int size = 10,
  }) async {
    try {
      debugPrint('开始获取用户点赞列表，page: $page, size: $size');

      final response = await _apiService.get(
        '/api/user/likes',
        queryParameters: {'page': page, 'size': size},
      );

      // 打印原始响应数据用于调试
      debugPrint('获取点赞列表响应状态码: ${response.statusCode}');
      debugPrint('获取点赞列表响应数据类型: ${response.data.runtimeType}');

      // 检查响应数据是否为 Map 类型
      if (response.data == null) {
        debugPrint('错误：响应数据为 null');
        return ApiResponse(code: 500, message: '响应数据为空', data: null);
      }

      if (response.data is! Map<String, dynamic>) {
        debugPrint('错误：响应数据类型不正确: ${response.data.runtimeType}');
        debugPrint(
            '响应数据内容: ${response.data.toString().substring(0, response.data.toString().length > 200 ? 200 : response.data.toString().length)}');
        return ApiResponse(code: 500, message: '响应数据格式错误', data: null);
      }

      final data = response.data as Map<String, dynamic>;

      // 检查必要的字段
      if (!data.containsKey('code')) {
        debugPrint('错误：响应缺少 code 字段');
        return ApiResponse(code: 500, message: '响应格式错误：缺少 code 字段', data: null);
      }

      // 解析响应
      final apiResponse = ApiResponse<PageResponse<Memory>>.fromJson(
        data,
        (json) {
          try {
            if (json == null) {
              debugPrint('错误：data 字段为 null');
              throw FormatException('data 字段为 null');
            }
            return PageResponse<Memory>.fromJson(
              json as Map<String, dynamic>,
              (item) {
                try {
                  return Memory.fromJson(item as Map<String, dynamic>);
                } catch (e) {
                  debugPrint('解析 Memory 失败: $e');
                  debugPrint('Memory JSON: $item');
                  rethrow;
                }
              },
            );
          } catch (e) {
            debugPrint('解析 PageResponse 失败: $e');
            rethrow;
          }
        },
      );

      debugPrint('获取点赞列表成功: ${apiResponse.code}');
      return apiResponse;
    } on DioException catch (e) {
      debugPrint('Dio 错误: ${e.type}');
      debugPrint('错误消息: ${e.message}');
      if (e.response != null) {
        debugPrint('错误响应状态码: ${e.response?.statusCode}');
        debugPrint('错误响应数据: ${e.response?.data}');
      }
      return ApiResponse(
          code: 500, message: '网络请求失败: ${e.message}', data: null);
    } on FormatException catch (e) {
      debugPrint('JSON 格式错误: $e');
      return ApiResponse(code: 500, message: '数据格式错误: $e', data: null);
    } catch (e, stackTrace) {
      debugPrint('获取点赞列表失败: $e');
      debugPrint('堆栈跟踪: $stackTrace');
      return ApiResponse(code: 500, message: '获取点赞列表失败: $e', data: null);
    }
  }
}
