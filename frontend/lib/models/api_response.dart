import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';

part 'api_response.g.dart';

@JsonSerializable(genericArgumentFactories: true)
class ApiResponse<T> {
  final int code;
  final String message;
  final T? data;

  ApiResponse({
    required this.code,
    required this.message,
    this.data,
  });

  bool get isSuccess => code == 200;

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) {
    try {
      // 验证必需字段
      if (!json.containsKey('code')) {
        throw FormatException('ApiResponse JSON 缺少 code 字段');
      }
      if (!json.containsKey('message')) {
        throw FormatException('ApiResponse JSON 缺少 message 字段');
      }

      final dynamic rawData = json['data'];

      // 特殊处理点赞检查接口：data = { liked: true/false }
      // 当泛型为 bool 且后端返回 Map 时，优先提取 liked 字段。
      dynamic parsedData = rawData;
      if (T == bool && rawData is Map<String, dynamic> && rawData.containsKey('liked')) {
        parsedData = rawData['liked'];
      }

      return ApiResponse<T>(
        code: json['code'] is int ? json['code'] as int : int.tryParse(json['code'].toString()) ?? 0,
        message: json['message']?.toString() ?? '',
        data: json.containsKey('data') ? fromJsonT(parsedData) : null,
      );
    } catch (e) {
      debugPrint('ApiResponse.fromJson 错误: $e');
      debugPrint('输入 JSON: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson(Object Function(T value) toJsonT) =>
      _$ApiResponseToJson(this, toJsonT);
}

@JsonSerializable(genericArgumentFactories: true)
class PageResponse<T> {
  final List<T> content;
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;
  final bool first;
  final bool last;

  PageResponse({
    required this.content,
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
    required this.first,
    required this.last,
  });

  /// 安全的 fromJson 方法，带错误处理和日志
  factory PageResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) {
    try {
      // 验证必需字段
      if (!json.containsKey('content')) {
        throw FormatException('PageResponse JSON 缺少 content 字段');
      }

      // 解析 content 列表
      List<T> content = [];
      if (json['content'] is List) {
        content = (json['content'] as List).map((item) {
          try {
            return fromJsonT(item);
          } catch (e) {
            debugPrint('解析 content 项失败: $e');
            debugPrint('问题项: $item');
            rethrow;
          }
        }).toList();
      }

      // 安全解析数字字段（后端可能是 long，前端用 int）
      int parseInt(dynamic value, String fieldName) {
        if (value == null) {
          debugPrint('警告: $fieldName 为 null，使用默认值 0');
          return 0;
        }
        if (value is int) return value;
        if (value is double) return value.toInt();
        if (value is String) {
          final parsed = int.tryParse(value);
          if (parsed != null) return parsed;
          // 尝试解析 long 类型的字符串
          final doubleParsed = double.tryParse(value);
          if (doubleParsed != null) return doubleParsed.toInt();
        }
        debugPrint('警告: 无法解析 $fieldName: $value，使用默认值 0');
        return 0;
      }

      return PageResponse<T>(
        content: content,
        page: parseInt(json['page'], 'page'),
        size: parseInt(json['size'], 'size'),
        totalElements: parseInt(json['totalElements'], 'totalElements'),
        totalPages: parseInt(json['totalPages'], 'totalPages'),
        first: json['first'] is bool ? json['first'] as bool : json['first']?.toString().toLowerCase() == 'true',
        last: json['last'] is bool ? json['last'] as bool : json['last']?.toString().toLowerCase() == 'true',
      );
    } catch (e) {
      debugPrint('PageResponse.fromJson 错误: $e');
      debugPrint('输入 JSON: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson(Object Function(T value) toJsonT) =>
      _$PageResponseToJson(this, toJsonT);
}
