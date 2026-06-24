import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';
import 'package:http_parser/http_parser.dart';
import '../utils/error_message_helper.dart';

/// API 服务类
/// 封装 Dio，处理网络请求、Token 拦截器、错误处理等
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  late Dio _dio;
  final Logger _logger = Logger();

  // 后端基础 URL
  // 优先级：
  // 1. --dart-define=API_BASE_URL 参数
  // 2. 环境变量 API_BASE_URL
  // 3. 默认地址
  static String get baseUrl {
    // 优先使用命令行参数 --dart-define=API_BASE_URL
    const fromDefine = String.fromEnvironment('API_BASE_URL');
    if (fromDefine.isNotEmpty) return fromDefine;

    // 其次使用环境变量
    final fromEnv =
        const String.fromEnvironment('API_BASE_URL', defaultValue: '');
    if (fromEnv.isNotEmpty) return fromEnv;

    // 默认地址（内网穿透地址）
    return 'http://u6facdc6.natappfree.cc';
  }

  // Token 存储 Key
  static const String _tokenKey = 'auth_token';

  /// 初始化 Dio
  void init() {
    _dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // 添加拦截器
    _dio.interceptors.add(_authInterceptor());
    _dio.interceptors.add(_logInterceptor());
    _dio.interceptors.add(_errorInterceptor());
  }

  /// 认证拦截器 - 自动添加 Token
  Interceptor _authInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) async {
        // 获取本地存储的 Token
        final token = await getToken();
        if (token != null && token.isNotEmpty && token != 'null') {
          options.headers['Authorization'] = 'Bearer $token';
          _logger.d('添加 Token 到请求头: Bearer $token');
        } else {
          options.headers.remove('Authorization');
        }
        return handler.next(options);
      },
      onResponse: (response, handler) {
        return handler.next(response);
      },
      onError: (error, handler) async {
        // Token 过期处理 (401)
        if (error.response?.statusCode == 401) {
          _logger.w('Token 过期，需要重新登录');
          await clearToken();
          // TODO: 可以在这里触发重新登录或跳转到登录页
        }
        return handler.next(error);
      },
    );
  }

  /// 日志拦截器
  Interceptor _logInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        _logger.i('请求: ${options.method} ${options.path}');
        _logger.d('请求头: ${options.headers}');
        _logger.d('请求体: ${options.data}');
        return handler.next(options);
      },
      onResponse: (response, handler) {
        _logger.i('响应: ${response.statusCode} ${response.requestOptions.path}');
        _logger.d('响应体: ${response.data}');
        return handler.next(response);
      },
      onError: (error, handler) {
        _logger.e('请求错误: ${error.message}');
        final errorData = error.response?.data;
        if (errorData is Map<String, dynamic>) {
          _logger.e('错误响应: ${errorData['message'] ?? errorData}');
        } else {
          _logger.e('错误响应: $errorData');
        }
        return handler.next(error);
      },
    );
  }

  /// 错误处理拦截器
  Interceptor _errorInterceptor() {
    return InterceptorsWrapper(
      onError: (error, handler) {
        String message = '网络请求失败';

        switch (error.type) {
          case DioExceptionType.connectionTimeout:
          case DioExceptionType.sendTimeout:
          case DioExceptionType.receiveTimeout:
            message = '请求超时，请检查网络连接';
            break;
          case DioExceptionType.connectionError:
            message = '网络连接失败，请检查网络设置';
            break;
          case DioExceptionType.badResponse:
            message = ErrorMessageHelper.fromDioException(error);
            break;
          default:
            message = ErrorMessageHelper.fromDioException(error);
        }

        _logger.e('错误信息: $message');
        return handler.next(error);
      },
    );
  }

  // ==================== HTTP 方法封装 ====================

  /// GET 请求
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.get(
      path,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// POST 请求
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// PUT 请求
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.put(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// DELETE 请求
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    return await _dio.delete(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// 上传文件
  Future<Response> uploadFile(
    String path,
    String filePath, {
    String fieldName = 'file',
    Map<String, dynamic>? extraData,
  }) async {
    final formData = FormData.fromMap({
      fieldName: await MultipartFile.fromFile(
        filePath,
        contentType: MediaType('image', 'jpeg'),
      ),
      if (extraData != null) ...extraData,
    });

    return await _dio.post(
      path,
      data: formData,
    );
  }

  // ==================== Token 管理 ====================

  /// 保存 Token
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _logger.i('Token 已保存');
  }

  /// 获取 Token
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// 清除 Token
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _logger.i('Token 已清除');
  }

  /// 检查是否已登录
  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // ==================== 用户头像缓存 ====================

  static const String _userAvatarKey = 'user_avatar';

  /// 保存用户头像 URL
  Future<void> saveUserAvatar(String avatarUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userAvatarKey, avatarUrl);
    _logger.i('用户头像已缓存: $avatarUrl');
  }

  /// 获取用户头像 URL
  Future<String?> getUserAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userAvatarKey);
  }

  /// 清除用户头像缓存
  Future<void> clearUserAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userAvatarKey);
    _logger.i('用户头像缓存已清除');
  }
}

/// API 异常类
class ApiException implements Exception {
  final int code;
  final String message;

  ApiException(this.code, this.message);

  @override
  String toString() => 'ApiException(code: $code, message: $message)';
}
