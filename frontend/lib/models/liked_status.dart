/// 点赞状态响应数据类
class LikedStatus {
  final bool liked;

  LikedStatus({required this.liked});

  factory LikedStatus.fromJson(Map<String, dynamic> json) {
    return LikedStatus(
      liked: json['liked'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'liked': liked,
    };
  }
}
