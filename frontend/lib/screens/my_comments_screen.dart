import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/comment_api.dart';
import '../models/comment.dart';
import '../routes/app_router.dart';
import '../widgets/app_components.dart';

class MyCommentsState {
  final List<Comment> comments;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final bool hasMore;

  MyCommentsState({
    this.comments = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 0,
    this.hasMore = true,
  });

  MyCommentsState copyWith({
    List<Comment>? comments,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    bool? hasMore,
  }) {
    return MyCommentsState(
      comments: comments ?? this.comments,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class MyCommentsNotifier extends StateNotifier<MyCommentsState> {
  final CommentApi _commentApi = CommentApi();

  MyCommentsNotifier() : super(MyCommentsState(isLoading: true)) {
    loadComments();
  }

  Future<void> loadComments({bool refresh = false}) async {
    if (refresh) {
      state = state.copyWith(isLoading: true, error: null, currentPage: 0, hasMore: true);
    }

    try {
      final response = await _commentApi.getUserComments(page: 0, size: 10);
      if (response.isSuccess && response.data != null) {
        final pageData = response.data!;
        state = state.copyWith(
          comments: pageData.content,
          isLoading: false,
          currentPage: 0,
          hasMore: !pageData.last,
        );
      } else {
        state = state.copyWith(isLoading: false, error: response.message ?? '获取评论列表失败');
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '网络错误：$e');
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);

    try {
      final nextPage = state.currentPage + 1;
      final response = await _commentApi.getUserComments(page: nextPage, size: 10);
      if (response.isSuccess && response.data != null) {
        final pageData = response.data!;
        state = state.copyWith(
          comments: [...state.comments, ...pageData.content],
          isLoadingMore: false,
          currentPage: nextPage,
          hasMore: !pageData.last,
        );
      } else {
        state = state.copyWith(isLoadingMore: false, error: response.message ?? '加载更多失败');
      }
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: '网络错误：$e');
    }
  }

  Future<void> refresh() async => loadComments(refresh: true);
}

final myCommentsProvider = StateNotifierProvider<MyCommentsNotifier, MyCommentsState>((ref) => MyCommentsNotifier());

class MyCommentsScreen extends ConsumerWidget {
  const MyCommentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(myCommentsProvider);
    final notifier = ref.read(myCommentsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('我的评论')),
      body: _buildBody(context, state, notifier),
    );
  }

  Widget _buildBody(BuildContext context, MyCommentsState state, MyCommentsNotifier notifier) {
    if (state.isLoading) {
      return const AppLoadingState(message: '加载评论中...');
    }

    if (state.error != null && state.comments.isEmpty) {
      return AppEmptyState(
        icon: Icons.error_outline,
        title: '加载失败',
        subtitle: state.error!,
        actionLabel: '重新加载',
        onAction: () => notifier.refresh(),
      );
    }

    if (state.comments.isEmpty) {
      return AppEmptyState(
        icon: Icons.comment_outlined,
        title: '还没有发表任何评论',
        subtitle: '去记忆详情页参与讨论吧！',
        actionLabel: '去首页',
        onAction: () => context.goHome(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => notifier.refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        itemCount: state.comments.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.comments.length) {
            return state.isLoadingMore
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox.shrink();
          }
          return _buildCommentCard(context, state.comments[index]);
        },
      ),
    );
  }

  Widget _buildCommentCard(BuildContext context, Comment comment) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        elevation: 0,
        child: InkWell(
          onTap: () => context.goMemoryDetail(comment.memoryId),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.article_outlined, size: 16, color: Colors.grey.shade600),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        comment.memoryTitle ?? '未知记忆',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Icon(Icons.chevron_right, size: 20, color: Colors.grey.shade400),
                  ],
                ),
                const SizedBox(height: 12),
                Text(comment.content, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(_formatDate(comment.createdAt), style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '未知时间';
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 365) return '${(diff.inDays / 365).floor()}年前';
    if (diff.inDays > 30) return '${(diff.inDays / 30).floor()}个月前';
    if (diff.inDays > 0) return '${diff.inDays}天前';
    if (diff.inHours > 0) return '${diff.inHours}小时前';
    if (diff.inMinutes > 0) return '${diff.inMinutes}分钟前';
    return '刚刚';
  }
}

