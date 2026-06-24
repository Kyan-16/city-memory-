import '../api/api_service.dart';

/// 图片 URL 工具类
/// 用于处理图片 URL 的拼接和格式化
class ImageUrlHelper {
  /// 获取完整的图片 URL
  /// 
  /// [url] 可能是以下格式：
  /// - 完整 URL: http://xxx.com/images/xxx.jpg
  /// - 相对路径: /images/xxx.jpg
  /// - 文件名: xxx.jpg
  /// 
  /// 返回完整的 URL
  static String getFullImageUrl(String? url) {
    if (url == null || url.isEmpty) {
      return '';
    }

    // 如果已经是完整 URL，直接返回
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    // 确保路径以 / 开头
    String path = url.startsWith('/') ? url : '/$url';

    // 拼接 baseUrl
    return '${ApiService.baseUrl}$path';
  }

  /// 获取图片列表的完整 URL
  static List<String> getFullImageUrls(List<String>? urls) {
    if (urls == null || urls.isEmpty) {
      return [];
    }
    return urls.map((url) => getFullImageUrl(url)).toList();
  }

  /// 获取头像的完整 URL
  static String getFullAvatarUrl(String? avatarUrl) {
    return getFullImageUrl(avatarUrl);
  }
}
