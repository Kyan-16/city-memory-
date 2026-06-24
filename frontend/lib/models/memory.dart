import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';
import 'user.dart';

part 'memory.g.dart';

@JsonSerializable()
class Memory {
  final int id;
  final User? user;
  final String title;
  final String content;
  final String? summary;
  final String? locationName;
  final double? latitude;
  final double? longitude;
  final List<String>? images;
  final String? videoUrl;
  final int? yearTag;
  final bool? isPublic;
  final int? viewCount;
  final int? likeCount;
  final int? commentCount;
  final DateTime? createdAt;

  Memory({
    required this.id,
    this.user,
    required this.title,
    required this.content,
    this.summary,
    this.locationName,
    this.latitude,
    this.longitude,
    this.images,
    this.videoUrl,
    this.yearTag,
    this.isPublic,
    this.viewCount,
    this.likeCount,
    this.commentCount,
    this.createdAt,
  });

  /// 安全的 fromJson 方法，带错误处理和日志
  factory Memory.fromJson(Map<String, dynamic> json) {
    try {
      // 验证必需字段（使用安全方式，允许null值并提供默认值）
      if (json['id'] == null) {
        throw FormatException('Memory JSON 缺少 id 字段');
      }
      // title 和 content 允许为 null，使用默认值空字符串

      // 处理 images 字段，可能是 JSON 字符串或列表
      List<String>? images;
      if (json['images'] != null) {
        if (json['images'] is List) {
          images = (json['images'] as List).map((e) => e.toString()).toList();
        } else if (json['images'] is String) {
          // 如果 images 是字符串（JSON 字符串），尝试解析
          try {
            // 这里可能需要额外的处理，取决于后端返回的格式
            images = [json['images'] as String];
          } catch (e) {
            debugPrint('解析 images 字符串失败: $e');
          }
        }
      }

      // 处理 createdAt 字段，可能是字符串或 DateTime
      DateTime? createdAt;
      if (json['createdAt'] != null) {
        if (json['createdAt'] is String) {
          try {
            createdAt = DateTime.parse(json['createdAt'] as String);
          } catch (e) {
            debugPrint('解析 createdAt 失败: $e');
          }
        } else if (json['createdAt'] is DateTime) {
          createdAt = json['createdAt'] as DateTime;
        }
      }

      // 解析 user 字段
      User? user;
      if (json['user'] != null) {
        try {
          if (json['user'] is Map<String, dynamic>) {
            user = User.fromJson(json['user'] as Map<String, dynamic>);
          }
        } catch (e) {
          debugPrint('解析 user 字段失败: $e');
        }
      }

      return Memory(
        id: json['id'] is int
            ? json['id'] as int
            : int.tryParse(json['id'].toString()) ?? 0,
        user: user,
        title: json['title']?.toString() ?? '',
        content: json['content']?.toString() ?? '',
        summary: json['summary']?.toString(),
        locationName: json['locationName']?.toString() ??
            json['location_name']?.toString(),
        latitude: json['latitude'] is double
            ? json['latitude'] as double
            : (json['latitude'] != null
                ? double.tryParse(json['latitude'].toString())
                : null),
        longitude: json['longitude'] is double
            ? json['longitude'] as double
            : (json['longitude'] != null
                ? double.tryParse(json['longitude'].toString())
                : null),
        images: images,
        videoUrl: json['videoUrl']?.toString() ?? json['video_url']?.toString(),
        yearTag: json['yearTag'] is int
            ? json['yearTag'] as int
            : (json['yearTag'] != null
                ? int.tryParse(json['yearTag'].toString())
                : null),
        isPublic: json['isPublic'] is bool
            ? json['isPublic'] as bool
            : (json['isPublic']?.toString().toLowerCase() == 'true'),
        viewCount: json['viewCount'] is int
            ? json['viewCount'] as int
            : (json['viewCount'] != null
                ? int.tryParse(json['viewCount'].toString()) ?? 0
                : 0),
        likeCount: json['likeCount'] is int
            ? json['likeCount'] as int
            : (json['likeCount'] != null
                ? int.tryParse(json['likeCount'].toString()) ?? 0
                : 0),
        commentCount: json['commentCount'] is int
            ? json['commentCount'] as int
            : (json['commentCount'] != null
                ? int.tryParse(json['commentCount'].toString()) ?? 0
                : 0),
        createdAt: createdAt,
      );
    } catch (e) {
      debugPrint('Memory.fromJson 错误: $e');
      debugPrint('输入 JSON: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() => _$MemoryToJson(this);

  Memory copyWith({
    int? id,
    User? user,
    String? title,
    String? content,
    String? summary,
    String? locationName,
    double? latitude,
    double? longitude,
    List<String>? images,
    String? videoUrl,
    int? yearTag,
    bool? isPublic,
    int? viewCount,
    int? likeCount,
    int? commentCount,
    DateTime? createdAt,
  }) {
    return Memory(
      id: id ?? this.id,
      user: user ?? this.user,
      title: title ?? this.title,
      content: content ?? this.content,
      summary: summary ?? this.summary,
      locationName: locationName ?? this.locationName,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      images: images ?? this.images,
      videoUrl: videoUrl ?? this.videoUrl,
      yearTag: yearTag ?? this.yearTag,
      isPublic: isPublic ?? this.isPublic,
      viewCount: viewCount ?? this.viewCount,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

@JsonSerializable()
class CreateMemoryRequest {
  final String title;
  final String content;
  final String? locationName;
  final double? latitude;
  final double? longitude;
  final List<String>? images;
  final String? videoUrl;
  final int? yearTag;
  final bool? isPublic;

  CreateMemoryRequest({
    required this.title,
    required this.content,
    this.locationName,
    this.latitude,
    this.longitude,
    this.images,
    this.videoUrl,
    this.yearTag,
    this.isPublic,
  });

  factory CreateMemoryRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateMemoryRequestFromJson(json);
  Map<String, dynamic> toJson() => _$CreateMemoryRequestToJson(this);
}
