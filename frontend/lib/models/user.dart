import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class User {
  final int id;
  final String username;
  final String? email;
  final String? avatarUrl;
  final String? bio;
  final int totalMemories;
  final int totalLikesReceived;
  final int totalComments;

  User({
    required this.id,
    required this.username,
    this.email,
    this.avatarUrl,
    this.bio,
    this.totalMemories = 0,
    this.totalLikesReceived = 0,
    this.totalComments = 0,
  });

  /// 安全的 fromJson 方法，带错误处理和日志
  factory User.fromJson(Map<String, dynamic> json) {
    try {
      // 验证必需字段
      if (json['id'] == null) {
        throw FormatException('User JSON 缺少 id 字段');
      }
      if (json['username'] == null) {
        throw FormatException('User JSON 缺少 username 字段');
      }

      // 处理 avatarUrl 字段，支持多种命名
      String? avatarUrl;
      if (json['avatarUrl'] != null) {
        avatarUrl = json['avatarUrl']?.toString();
      } else if (json['avatar_url'] != null) {
        avatarUrl = json['avatar_url']?.toString();
      }

      return User(
        id: json['id'] is int
            ? json['id'] as int
            : int.tryParse(json['id'].toString()) ?? 0,
        username: json['username']?.toString() ?? '',
        email: json['email']?.toString(),
        avatarUrl: avatarUrl,
        bio: json['bio']?.toString(),
        totalMemories: json['totalMemories'] is int
            ? json['totalMemories'] as int
            : (json['totalMemories'] != null
                ? int.tryParse(json['totalMemories'].toString()) ?? 0
                : 0),
        totalLikesReceived: json['totalLikesReceived'] is int
            ? json['totalLikesReceived'] as int
            : (json['totalLikesReceived'] != null
                ? int.tryParse(json['totalLikesReceived'].toString()) ?? 0
                : 0),
        totalComments: json['totalComments'] is int
            ? json['totalComments'] as int
            : (json['totalComments'] != null
                ? int.tryParse(json['totalComments'].toString()) ?? 0
                : 0),
      );
    } catch (e) {
      debugPrint('User.fromJson 错误: $e');
      debugPrint('输入 JSON: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() => _$UserToJson(this);

  User copyWith({
    int? id,
    String? username,
    String? email,
    String? avatarUrl,
    String? bio,
    int? totalMemories,
    int? totalLikesReceived,
    int? totalComments,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      totalMemories: totalMemories ?? this.totalMemories,
      totalLikesReceived: totalLikesReceived ?? this.totalLikesReceived,
      totalComments: totalComments ?? this.totalComments,
    );
  }
}
