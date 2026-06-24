import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';

import '../api/api_service.dart';
import '../api/comment_api.dart';
import '../api/like_api.dart';
import '../api/memory_api.dart';
import '../models/comment.dart';
import '../models/memory.dart';
import '../providers/auth_provider.dart';
import '../routes/app_router.dart';
import '../utils/image_url_helper.dart';

class MemoryDetailState {
  final Memory? memory;
  final bool isLoading;
  final String? error;
  final bool isLiked;
  final bool isLikeLoading;
  final List<Comment> comments;
  final bool isCommentsLoading;
  final bool showCommentInput;

  MemoryDetailState({
    this.memory,
    this.isLoading = false,
    this.error,
    this.isLiked = false,
    this.isLikeLoading = false,
    this.comments = const [],
    this.isCommentsLoading = false,
    this.showCommentInput = false,
  });

  MemoryDetailState copyWith({
    Memory? memory,
    bool? isLoading,
    String? error,
    bool? isLiked,
    bool? isLikeLoading,
    List<Comment>? comments,
    bool? isCommentsLoading,
    bool? showCommentInput,
  }) {
    return MemoryDetailState(
      memory: memory ?? this.memory,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isLiked: isLiked ?? this.isLiked,
      isLikeLoading: isLikeLoading ?? this.isLikeLoading,
      comments: comments ?? this.comments,
      isCommentsLoading: isCommentsLoading ?? this.isCommentsLoading,
      showCommentInput: showCommentInput ?? this.showCommentInput,
    );
  }
}

class MemoryDetailNotifier extends StateNotifier<MemoryDetailState> {
  final MemoryApi _memoryApi = MemoryApi();
  final LikeApi _likeApi = LikeApi();
  final CommentApi _commentApi = CommentApi();
  final int memoryId;

  MemoryDetailNotifier(this.memoryId)
      : super(MemoryDetailState(isLoading: true)) {
    loadMemory();
  }

  Future<void> loadMemory() async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _memoryApi.getMemoryById(memoryId);
      if (response.isSuccess && response.data != null) {
        state = state.copyWith(memory: response.data, isLoading: false);
        await Future.wait([checkLiked(), loadComments()]);
      } else {
        state = state.copyWith(
            isLoading: false, error: response.message ?? '获取记忆详情失败');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '网络错误：$e');
    }
  }

  Future<void> refresh() async => loadMemory();

  Future<void> checkLiked() async {
    try {
      final response = await _likeApi.checkLiked(memoryId);
      if (response.isSuccess && response.data != null) {
        state = state.copyWith(isLiked: response.data!);
      }
    } catch (_) {}
  }

  Future<bool> toggleLike() async {
    if (state.isLikeLoading) return false;
    state = state.copyWith(isLikeLoading: true);
    try {
      if (state.isLiked) {
        final response = await _likeApi.unlikeMemory(memoryId);
        if (response.isSuccess) {
          state = state.copyWith(
              isLiked: false,
              isLikeLoading: false,
              memory: state.memory
                  ?.copyWith(likeCount: (state.memory?.likeCount ?? 1) - 1));
          return true;
        }
      } else {
        final response = await _likeApi.likeMemory(memoryId);
        if (response.isSuccess) {
          state = state.copyWith(
              isLiked: true,
              isLikeLoading: false,
              memory: state.memory
                  ?.copyWith(likeCount: (state.memory?.likeCount ?? 0) + 1));
          return true;
        }
      }
    } catch (_) {}
    state = state.copyWith(isLikeLoading: false);
    return false;
  }

  Future<void> loadComments() async {
    state = state.copyWith(isCommentsLoading: true);
    try {
      final response = await _commentApi.getComments(memoryId: memoryId);
      if (response.isSuccess && response.data != null) {
        state = state.copyWith(
            comments: response.data!.content, isCommentsLoading: false);
      } else {
        state = state.copyWith(isCommentsLoading: false);
      }
    } catch (_) {
      state = state.copyWith(isCommentsLoading: false);
    }
  }

  Future<bool> submitComment(String content) async {
    if (content.trim().isEmpty) return false;
    try {
      final response = await _commentApi.createComment(
          memoryId: memoryId, content: content.trim());
      if (response.isSuccess) {
        await loadComments();
        await refresh();
        return true;
      }
    } catch (_) {}
    return false;
  }

  void toggleCommentInput() =>
      state = state.copyWith(showCommentInput: !state.showCommentInput);
}

final memoryDetailProvider =
    StateNotifierProvider.family<MemoryDetailNotifier, MemoryDetailState, int>(
  (ref, memoryId) => MemoryDetailNotifier(memoryId),
);

class MemoryDetailScreen extends ConsumerStatefulWidget {
  final int memoryId;

  const MemoryDetailScreen({super.key, required this.memoryId});

  @override
  ConsumerState<MemoryDetailScreen> createState() => _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends ConsumerState<MemoryDetailScreen> {
  int _currentImageIndex = 0;

  // 视频播放器相关
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  bool _isVideoInitialized = false;
  bool _isVideoError = false;

  @override
  void dispose() {
    _videoPlayerController?.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  /// 初始化视频播放器
  void _initializeVideo(String videoUrl) {
    _isVideoError = false;
    final fullVideoUrl = ImageUrlHelper.getFullImageUrl(videoUrl);
    _videoPlayerController =
        VideoPlayerController.networkUrl(Uri.parse(fullVideoUrl))
          ..initialize().then((_) {
            if (mounted) {
              setState(() {
                _isVideoInitialized = true;
                _isVideoError = false;
                _chewieController = ChewieController(
                  videoPlayerController: _videoPlayerController!,
                  aspectRatio: _videoPlayerController!.value.aspectRatio,
                  autoPlay: false,
                  looping: false,
                  placeholder: Container(
                    color: Colors.black,
                    child: const Center(
                      child: CircularProgressIndicator(),
                    ),
                  ),
                );
              });
            }
          }).catchError((error) {
            debugPrint('视频初始化失败: $error');
            if (mounted) {
              setState(() => _isVideoError = true);
            }
          });
  }

  @override
  Widget build(BuildContext context) {
    final memoryId = widget.memoryId;
    final state = ref.watch(memoryDetailProvider(memoryId));
    final notifier = ref.read(memoryDetailProvider(memoryId).notifier);
    final authState = ref.watch(authProvider);
    final isAuthenticated = authState.isAuthenticated;

    // 检查当前用户是否是记忆作者
    final currentUser = authState.user;
    final isAuthor = currentUser != null &&
        state.memory != null &&
        state.memory!.user?.id == currentUser.id;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('记忆详情'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.goHome(),
        ),
        actions: [
          // 编辑按钮（仅作者可见）
          if (isAuthor)
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => _editMemory(context, state.memory!),
            ),
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: state.isLoading ? null : notifier.refresh),
        ],
      ),
      body:
          _buildBody(context, ref, state, notifier, isAuthenticated, memoryId),
      bottomNavigationBar: state.showCommentInput && isAuthenticated
          ? _buildCommentInput(context, ref, notifier)
          : null,
    );
  }

  Widget _buildBody(
      BuildContext context,
      WidgetRef ref,
      MemoryDetailState state,
      MemoryDetailNotifier notifier,
      bool isAuthenticated,
      int memoryId) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
              const SizedBox(height: 12),
              Text('加载失败', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(state.error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                  onPressed: notifier.refresh,
                  icon: const Icon(Icons.refresh),
                  label: const Text('重新加载')),
            ],
          ),
        ),
      );
    }
    if (state.memory == null) return const Center(child: Text('记忆不存在'));

    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildHero(context, state.memory!)),
          SliverToBoxAdapter(
              child: _buildContent(context, ref, state, state.memory!,
                  isAuthenticated, memoryId)),
        ],
      ),
    );
  }

  Widget _buildHero(BuildContext context, Memory memory) {
    final images = memory.images ?? const [];
    // 过滤无效图片URL
    final validImages = images
        .where((e) =>
            e.isNotEmpty && (e.startsWith('/images/') || e.startsWith('http')))
        .toList();
    final imageUrls =
        validImages.map((url) => ImageUrlHelper.getFullImageUrl(url)).toList();

    final screenWidth = MediaQuery.of(context).size.width;
    final imageHeight = screenWidth * 0.75;

    return Container(
      height: imageHeight + 40, // 图片高度 + 圆点指示器区域
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Theme.of(context).colorScheme.primary, Colors.blue.shade200],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          // 图片轮播区域
          Expanded(
            child: imageUrls.isEmpty
                ? _buildPlaceholder(context)
                : PageView.builder(
                    itemCount: imageUrls.length,
                    onPageChanged: (index) {
                      setState(() {
                        _currentImageIndex = index;
                      });
                    },
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () =>
                            _showImageViewer(context, imageUrls, index),
                        child: CachedNetworkImage(
                          imageUrl: imageUrls[index],
                          fit: BoxFit.cover,
                          httpHeaders: {
                            'User-Agent':
                                'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                            'Referer': ApiService.baseUrl,
                          },
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(
                              color: Colors.white70,
                            ),
                          ),
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(
                              Icons.error_outline,
                              color: Colors.white70,
                              size: 48,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          // 圆点指示器（多张图片时显示）
          if (imageUrls.length > 1) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                imageUrls.length,
                (index) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: index == _currentImageIndex
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey.shade400,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ] else ...[
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  // 图片占位图
  Widget _buildPlaceholder(BuildContext context) {
    return Container(
      color: Colors.grey.shade300,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_outlined,
              size: 64,
              color: Colors.grey.shade500,
            ),
            const SizedBox(height: 8),
            Text(
              '暂无图片',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 全屏图片查看器
  void _showImageViewer(
      BuildContext context, List<String> imageUrls, int initialIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ImageViewerScreen(
          imageUrls: imageUrls,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context,
      WidgetRef ref,
      MemoryDetailState state,
      Memory memory,
      bool isAuthenticated,
      int memoryId) {
    return Container(
      transform: Matrix4.translationValues(0, -18, 0),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundImage: memory.user?.avatarUrl != null
                        ? CachedNetworkImageProvider(
                            ImageUrlHelper.getFullAvatarUrl(
                                memory.user!.avatarUrl!))
                        : null,
                    child: memory.user?.avatarUrl == null
                        ? const Icon(Icons.person, size: 18)
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(memory.user?.username ?? '匿名用户',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        if (memory.createdAt != null)
                          Text(_formatDate(memory.createdAt!),
                              style: TextStyle(
                                  color: Colors.grey.shade600, fontSize: 12)),
                      ],
                    ),
                  ),
                  if (memory.isPublic != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color: memory.isPublic!
                              ? Colors.blue.shade50
                              : Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(999)),
                      child: Text(memory.isPublic! ? '公开' : '私密',
                          style: TextStyle(
                              color: memory.isPublic!
                                  ? Colors.blue.shade700
                                  : Colors.orange.shade700,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(memory.content,
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(height: 1.7, color: Colors.grey.shade800)),

              // 视频播放区域
              if (memory.videoUrl != null && memory.videoUrl!.isNotEmpty) ...[
                const SizedBox(height: 20),
                _buildVideoPlayer(memory.videoUrl!),
              ],

              const SizedBox(height: 20),
              Row(
                children: [
                  _buildActionPill(
                      icon: state.isLiked
                          ? Icons.favorite
                          : Icons.favorite_border,
                      label: '${memory.likeCount ?? 0}',
                      active: state.isLiked,
                      loading: state.isLikeLoading,
                      onTap: isAuthenticated
                          ? () async => await ref
                              .read(memoryDetailProvider(memoryId).notifier)
                              .toggleLike()
                          : () => _showLoginPrompt(context)),
                  const SizedBox(width: 12),
                  _buildActionPill(
                      icon: Icons.mode_comment_outlined,
                      label: '${memory.commentCount ?? 0}',
                      active: state.showCommentInput,
                      loading: false,
                      onTap: isAuthenticated
                          ? () => ref
                              .read(memoryDetailProvider(memoryId).notifier)
                              .toggleCommentInput()
                          : () => _showLoginPrompt(context)),
                  const SizedBox(width: 12),
                  _buildActionPill(
                      icon: Icons.visibility_outlined,
                      label: '${memory.viewCount ?? 0}',
                      active: false,
                      loading: false,
                      onTap: () {}),
                ],
              ),
              // 游客提示
              if (!isAuthenticated) ...[
                const SizedBox(height: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 16, color: Colors.blue.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '登录后可点赞和评论',
                          style: TextStyle(
                              fontSize: 12, color: Colors.blue.shade700),
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.goLogin(),
                        child: const Text('去登录'),
                      ),
                    ],
                  ),
                ),
              ],
              if (state.comments.isNotEmpty) ...[
                const SizedBox(height: 22),
                Divider(color: Colors.grey.shade200),
                const SizedBox(height: 12),
                Text('评论 ${state.comments.length}',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (state.isCommentsLoading)
                  const Center(
                      child: Padding(
                          padding: EdgeInsets.all(18),
                          child: CircularProgressIndicator()))
                else
                  ...state.comments.map((c) => _buildCommentItem(context, c)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 构建视频播放器
  Widget _buildVideoPlayer(String videoUrl) {
    // 如果视频控制器未初始化，先初始化
    if (_videoPlayerController == null) {
      _initializeVideo(videoUrl);
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: _isVideoInitialized && _chewieController != null
              ? Chewie(controller: _chewieController!)
              : _isVideoError
                  ? GestureDetector(
                      onTap: () {
                        _videoPlayerController?.dispose();
                        _videoPlayerController = null;
                        _chewieController?.dispose();
                        _chewieController = null;
                        _isVideoInitialized = false;
                        _initializeVideo(videoUrl);
                      },
                      child: Container(
                        color: Colors.black,
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.videocam_off,
                                  color: Colors.white54, size: 40),
                              const SizedBox(height: 8),
                              const Text(
                                '视频加载失败',
                                style: TextStyle(color: Colors.white54),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                videoUrl.contains('http') ? '点击重试' : '视频地址无效',
                                style: const TextStyle(
                                    color: Colors.white38, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.black,
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(color: Colors.white),
                            SizedBox(height: 12),
                            Text(
                              '加载视频中...',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                    ),
        ),
      ),
    );
  }

  Widget _buildActionPill(
      {required IconData icon,
      required String label,
      required bool active,
      required bool loading,
      required VoidCallback onTap}) {
    final color = active ? Colors.red : Colors.grey.shade700;
    return Expanded(
      child: InkWell(
        onTap: loading ? null : onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
              color:
                  active ? Colors.red.withOpacity(0.08) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(999)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            loading
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child:
                        CircularProgressIndicator(strokeWidth: 2, color: color))
                : Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(color: color, fontWeight: FontWeight.w700))
          ]),
        ),
      ),
    );
  }

  Widget _buildCommentItem(BuildContext context, Comment comment) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundImage: comment.user?.avatarUrl != null
                ? CachedNetworkImageProvider(
                    ImageUrlHelper.getFullAvatarUrl(comment.user!.avatarUrl!))
                : null,
            child: comment.user?.avatarUrl == null
                ? const Icon(Icons.person, size: 16)
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(comment.user?.username ?? '匿名用户',
                      style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade800)),
                  const SizedBox(height: 4),
                  Text(comment.content,
                      style:
                          TextStyle(height: 1.45, color: Colors.grey.shade800)),
                  if (comment.createdAt != null) ...[
                    const SizedBox(height: 4),
                    Text(_formatDate(comment.createdAt!),
                        style: TextStyle(
                            fontSize: 11, color: Colors.grey.shade500)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentInput(
      BuildContext context, WidgetRef ref, MemoryDetailNotifier notifier) {
    final controller = TextEditingController();
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Colors.grey.shade200))),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                    hintText: '写下你的评论...',
                    prefixIcon: const Icon(Icons.chat_bubble_outline),
                    filled: true,
                    fillColor: Colors.grey.shade50),
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (value) async {
                  if (value.trim().isEmpty) return;
                  final success = await notifier.submitComment(value);
                  if (success) {
                    controller.clear();
                    notifier.toggleCommentInput();
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: () async {
                final content = controller.text;
                if (content.trim().isEmpty) return;
                final success = await notifier.submitComment(content);
                if (success) {
                  controller.clear();
                  notifier.toggleCommentInput();
                }
              },
              icon: Icon(Icons.send,
                  color: Theme.of(context).colorScheme.primary),
            ),
            IconButton(
                onPressed: () => notifier.toggleCommentInput(),
                icon: const Icon(Icons.close)),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}年前';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}个月前';
    if (diff.inDays > 0) return '${diff.inDays}天前';
    if (diff.inHours > 0) return '${diff.inHours}小时前';
    if (diff.inMinutes > 0) return '${diff.inMinutes}分钟前';
    return '刚刚';
  }

  void _showLoginPrompt(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('需要登录'),
        content: const Text('请先登录后再进行此操作'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              context.goLogin();
            },
            child: const Text('去登录'),
          ),
        ],
      ),
    );
  }

  /// 编辑记忆
  void _editMemory(BuildContext context, Memory memory) async {
    final result = await context.pushEditMemory(memory);
    // 如果编辑成功，刷新记忆详情
    if (result == true) {
      ref.read(memoryDetailProvider(memory.id).notifier).refresh();
    }
  }
}

/// 全屏图片查看器
class ImageViewerScreen extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const ImageViewerScreen({
    super.key,
    required this.imageUrls,
    required this.initialIndex,
  });

  @override
  State<ImageViewerScreen> createState() => _ImageViewerScreenState();
}

class _ImageViewerScreenState extends State<ImageViewerScreen> {
  late int _currentIndex;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Text(
          '${_currentIndex + 1} / ${widget.imageUrls.length}',
          style: const TextStyle(color: Colors.white),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.imageUrls.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          return InteractiveViewer(
            minScale: 0.5,
            maxScale: 4.0,
            child: Center(
              child: CachedNetworkImage(
                imageUrl: widget.imageUrls[index],
                fit: BoxFit.contain,
                httpHeaders: {
                  'User-Agent':
                      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                  'Referer': ApiService.baseUrl,
                },
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white70,
                  ),
                ),
                errorWidget: (context, url, error) => const Center(
                  child: Icon(
                    Icons.error_outline,
                    color: Colors.white70,
                    size: 48,
                  ),
                ),
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: widget.imageUrls.length > 1
          ? SafeArea(
              child: Container(
                color: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    widget.imageUrls.length,
                    (index) => GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: Container(
                        width: 8,
                        height: 8,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: index == _currentIndex
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
