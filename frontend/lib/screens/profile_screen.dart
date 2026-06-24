import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../api/api_service.dart';
import '../providers/auth_provider.dart';
import '../routes/app_router.dart';
import '../utils/image_url_helper.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final ApiService _apiService = ApiService();
  bool _isUploading = false;

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(source: ImageSource.gallery);
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        await _uploadAvatar(bytes, photo.name, photo.path);
      }
    } catch (e) {
      _showError('选择图片失败：$e');
    }
  }

  Future<void> _takePhoto() async {
    try {
      final picker = ImagePicker();
      final XFile? photo = await picker.pickImage(source: ImageSource.camera);
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        await _uploadAvatar(bytes, photo.name, photo.path);
      }
    } catch (e) {
      _showError('拍照失败：$e');
    }
  }

  Future<void> _uploadAvatar(
      Uint8List? bytes, String filename, String? filePath) async {
    setState(() => _isUploading = true);
    try {
      final MultipartFile multipartFile;
      if (bytes != null) {
        multipartFile =
            await MultipartFile.fromBytes(bytes, filename: filename);
      } else if (filePath != null) {
        multipartFile =
            await MultipartFile.fromFile(filePath, filename: filename);
      } else {
        _showError('无法读取图片文件');
        return;
      }

      final formData = FormData.fromMap({
        'file': multipartFile,
      });

      final response = await _apiService.post(
        '/api/user/avatar',
        data: formData,
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        if (data['code'] == 200) {
          // 后端返回的数据中可能包含更新后的用户信息
          final userData = data['data'];
          if (userData != null && userData is Map<String, dynamic>) {
            // 直接使用后端返回的用户数据更新状态
            await ref.read(authProvider.notifier).updateUserFromJson(userData);
          } else {
            // 如果没有返回用户数据，则刷新用户信息
            await Future.delayed(const Duration(milliseconds: 300));
            await ref.read(authProvider.notifier).refreshUserInfo();
          }
          if (mounted) _showSuccess('头像上传成功');
        } else {
          _showError(data['message']?.toString() ?? '头像上传失败');
        }
      } else {
        _showError('头像上传失败');
      }
    } catch (e) {
      _showError('头像上传失败：$e');
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  void _showAvatarOptions() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('从相册选择'),
              onTap: () {
                Navigator.pop(sheetContext);
                _pickImage();
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('拍照'),
              onTap: () {
                Navigator.pop(sheetContext);
                _takePhoto();
              },
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('取消'),
              onTap: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final user = authState.user;
    final isAuthenticated = authState.isAuthenticated;
    final avatarUrl = isAuthenticated
        ? ImageUrlHelper.getFullAvatarUrl(user?.avatarUrl)
        : null;
    final username = isAuthenticated ? (user?.username ?? '用户') : '点击登录';

    return Scaffold(
      appBar: AppBar(
        title: const Text('个人中心'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('设置功能开发中')),
              );
            },
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child:
                _buildProfileHeader(isAuthenticated, user, avatarUrl, username),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Column(
                children: [
                  if (isAuthenticated) ...[
                    _buildStatsCard(user),
                    const SizedBox(height: 16),
                    _buildFunctionList(context),
                    const SizedBox(height: 16),
                    _buildLogoutButton(context, ref),
                  ] else ...[
                    _buildLoginPrompt(context),
                  ],
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(
      bool isAuthenticated, dynamic user, String? avatarUrl, String username) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withAlpha(199),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: isAuthenticated
                ? (_isUploading ? null : _showAvatarOptions)
                : () => context.goLogin(),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 46,
                  backgroundColor: Colors.white,
                  backgroundImage: avatarUrl != null
                      ? CachedNetworkImageProvider(
                          avatarUrl,
                          headers: {
                            'User-Agent':
                                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                            'Referer': ApiService.baseUrl,
                          },
                        )
                      : null,
                  child: avatarUrl == null
                      ? Text(
                          username.isNotEmpty
                              ? username.substring(0, 1).toUpperCase()
                              : '?',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        )
                      : null,
                ),
                if (_isUploading)
                  const SizedBox(
                    width: 92,
                    height: 92,
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            username,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          if (isAuthenticated)
            Text(
              user?.email ?? '',
              style: TextStyle(color: Colors.white.withAlpha(219)),
            ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(dynamic user) {
    final totalMemories = user?.totalMemories?.toString() ?? '0';
    final totalLikesReceived = user?.totalLikesReceived?.toString() ?? '0';
    final totalComments = user?.totalComments?.toString() ?? '0';

    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _StatTile(label: '发布记忆', value: totalMemories),
            _StatTile(label: '获赞总数', value: totalLikesReceived),
            _StatTile(label: '评论数', value: totalComments),
          ],
        ),
      ),
    );
  }

  Widget _buildFunctionList(BuildContext context) {
    return Card(
      elevation: 0,
      child: Column(
        children: [
          _FunctionTile(
            icon: Icons.article_outlined,
            title: '我的记忆',
            subtitle: '查看和管理我发布的记忆',
            onTap: () => context.goMyMemories(),
          ),
          const Divider(height: 1),
          _FunctionTile(
            icon: Icons.favorite_outline,
            title: '我的点赞',
            subtitle: '查看我点赞的记忆',
            onTap: () => context.goMyLikes(),
          ),
          const Divider(height: 1),
          _FunctionTile(
            icon: Icons.mode_comment_outlined,
            title: '我的评论',
            subtitle: '查看我发表的评论',
            onTap: () => context.goMyComments(),
          ),
          const Divider(height: 1),
          _FunctionTile(
            icon: Icons.info_outline,
            title: '关于',
            subtitle: '关于城市记忆',
            onTap: () => _showAboutDialog(context),
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.tonalIcon(
        onPressed: () => _showLogoutDialog(context, ref),
        icon: const Icon(Icons.logout),
        label: const Text('退出登录'),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认退出'),
        content: const Text('确定要退出登录吗？'),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.of(dialogContext, rootNavigator: true).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext, rootNavigator: true).pop();
              // 退出登录：清除Token和用户信息，不跳转页面
              await ref.read(authProvider.notifier).logout();
            },
            child: const Text('退出'),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: '城市记忆',
      applicationVersion: '1.0.0',
      applicationIcon:
          const Icon(Icons.location_city, size: 56, color: Colors.blue),
      applicationLegalese: '© 2024 城市记忆团队',
      children: const [
        SizedBox(height: 12),
        Text('城市记忆是一款记录和分享城市生活点滴的应用。'),
      ],
    );
  }

  Widget _buildLoginPrompt(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.account_circle_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            Text(
              '登录后享受更多功能',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '发布记忆 · 点赞评论 · 个人中心',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade500,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => context.goLogin(),
                icon: const Icon(Icons.login),
                label: const Text('登录 / 注册'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;

  const _StatTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(label,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
      ],
    );
  }
}

class _FunctionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FunctionTile(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
