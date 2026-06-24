import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/memory_api.dart';
import '../models/memory.dart';
import '../routes/app_router.dart';
import '../widgets/app_components.dart';
import '../widgets/memory_card.dart';

class MyLikesState {
  final List<Memory> memories;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final bool hasMore;

  MyLikesState({
    this.memories = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 0,
    this.hasMore = true,
  });

  MyLikesState copyWith({
    List<Memory>? memories,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    bool? hasMore,
  }) {
    return MyLikesState(
      memories: memories ?? this.memories,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
    );
  }
}

class MyLikesNotifier extends StateNotifier<MyLikesState> {
  final MemoryApi _memoryApi = MemoryApi();

  MyLikesNotifier() : super(MyLikesState(isLoading: true)) {
    loadLikes();
  }

  Future<void> loadLikes({bool refresh = false}) async {
    debugPrint('MyLikesNotifier: 开始加载点赞列表');
    if (refresh) {
      state = state.copyWith(isLoading: true, error: null, currentPage: 0, hasMore: true);
    }

    try {
      final response = await _memoryApi.getUserLikes(page: 0, size: 10);
      if (response.isSuccess && response.data != null) {
        final pageData = response.data!;
        state = state.copyWith(
          memories: pageData.content,
          isLoading: false,
          currentPage: 0,
          hasMore: !pageData.last,
        );
      } else {
        state = state.copyWith(isLoading: false, error: response.message ?? '获取点赞列表失败');
      }
    } catch (e, stackTrace) {
      debugPrint('MyLikesNotifier: 加载点赞列表异常: $e');
      debugPrint('MyLikesNotifier: 堆栈跟踪: $stackTrace');
      state = state.copyWith(isLoading: false, error: '加载失败：$e');
    }
  }

  Future<void> loadMore() async {
    if (state.isLoadingMore || !state.hasMore) return;
    state = state.copyWith(isLoadingMore: true);

    try {
      final nextPage = state.currentPage + 1;
      final response = await _memoryApi.getUserLikes(page: nextPage, size: 10);
      if (response.isSuccess && response.data != null) {
        final pageData = response.data!;
        state = state.copyWith(
          memories: [...state.memories, ...pageData.content],
          isLoadingMore: false,
          currentPage: nextPage,
          hasMore: !pageData.last,
        );
      } else {
        state = state.copyWith(isLoadingMore: false, error: response.message ?? '加载更多失败');
      }
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: '加载失败：$e');
    }
  }

  Future<void> refresh() async => loadLikes(refresh: true);
}

final myLikesProvider = StateNotifierProvider<MyLikesNotifier, MyLikesState>((ref) => MyLikesNotifier());

class MyLikesScreen extends ConsumerWidget {
  const MyLikesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(myLikesProvider);
    final notifier = ref.read(myLikesProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('我的点赞')),
      body: _buildBody(context, state, notifier),
    );
  }

  Widget _buildBody(BuildContext context, MyLikesState state, MyLikesNotifier notifier) {
    if (state.isLoading) {
      return const AppLoadingState(message: '加载点赞中...');
    }

    if (state.error != null && state.memories.isEmpty) {
      return AppEmptyState(
        icon: Icons.error_outline,
        title: '加载失败',
        subtitle: state.error!,
        actionLabel: '重新加载',
        onAction: () => notifier.refresh(),
      );
    }

    if (state.memories.isEmpty) {
      return AppEmptyState(
        icon: Icons.favorite_border,
        title: '还没有点赞任何记忆',
        subtitle: '去发现有趣的记忆吧！',
        actionLabel: '去首页',
        onAction: () => context.goHome(),
      );
    }

    return RefreshIndicator(
      onRefresh: () => notifier.refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 16),
        itemCount: state.memories.length + (state.hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == state.memories.length) {
            return state.isLoadingMore
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MemoryCard(memory: state.memories[index]),
          );
        },
      ),
    );
  }
}

