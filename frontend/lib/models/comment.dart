import 'package:json_annotation/json_annotation.dart';
import 'user.dart';

part 'comment.g.dart';

@JsonSerializable()
class Comment {
  final int id;
  final User? user;
  final int memoryId;
  final String? memoryTitle;  // 所属记忆标题
  final int? parentId;
  final String content;
  final DateTime? createdAt;

  Comment({
    required this.id,
    this.user,
    required this.memoryId,
    this.memoryTitle,
    this.parentId,
    required this.content,
    this.createdAt,
  });

  factory Comment.fromJson(Map<String, dynamic> json) => _$CommentFromJson(json);
  Map<String, dynamic> toJson() => _$CommentToJson(this);
}

@JsonSerializable()
class CreateCommentRequest {
  final int? parentId;
  final String content;

  CreateCommentRequest({
    this.parentId,
    required this.content,
  });

  factory CreateCommentRequest.fromJson(Map<String, dynamic> json) =>
      _$CreateCommentRequestFromJson(json);
  Map<String, dynamic> toJson() => _$CreateCommentRequestToJson(this);
}
