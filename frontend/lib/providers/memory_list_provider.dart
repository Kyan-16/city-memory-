import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/memory_api.dart';
import '../models/memory.dart';

/// 记忆列表状态
class MemoryListState {
  final List<Memory> memories;
  final bool isLoading;
  final bool isRefreshing;
  final bool hasMore;
  final String? error;
  final int currentPage;

  MemoryListState({
    this.memories = const [],
    this.isLoading = false,
    this.isRefreshing = false,
    this.hasMore = true,
    this.error,
    this.currentPage = 0,
  });

  MemoryListState copyWith({
    List<Memory>? memories,
    bool? isLoading,
    bool? isRefreshing,
    bool? hasMore,
    String? error,
    int? currentPage,
  }) {
    return MemoryListState(
      memories: memories ?? this.memories,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      hasMore: hasMore ?? this.hasMore,
      error: error,
      currentPage: currentPage ?? this.currentPage,
    );
  }
}

/// 记忆列表状态管理
class MemoryListNotifier extends StateNotifier<MemoryListState> {
  final MemoryApi _memoryApi = MemoryApi();

  MemoryListNotifier() : super(MemoryListState()) {
    loadMemories(refresh: true);
  }

  /// 加载记忆列表
  Future<void> loadMemories({bool refresh = false}) async {
    if (state.isLoading || state.isRefreshing) return;

    final page = refresh ? 0 : state.currentPage;

    state = state.copyWith(
      isLoading: !refresh,
      isRefreshing: refresh,
      error: null,
    );

    try {
      final response = await _memoryApi.getMemories(page: page, size: 10);

      if (response.isSuccess && response.data != null) {
        final newMemories = response.data!.content;
        final isLastPage = response.data!.last;

        state = state.copyWith(
          memories: refresh ? newMemories : [...state.memories, ...newMemories],
          isLoading: false,
          isRefreshing: false,
          hasMore: !isLastPage,
          currentPage: page + 1,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          isRefreshing: false,
          error: response.message,
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isRefreshing: false,
        error: '网络错误: $e',
      );
    }
  }

  /// 刷新列表
  Future<void> refresh() async {
    state = MemoryListState();
    await loadMemories(refresh: true);
  }

  /// 加载更多
  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading) return;
    await loadMemories();
  }
}

/// 记忆列表 Provider
final memoryListProvider =
    StateNotifierProvider<MemoryListNotifier, MemoryListState>((ref) {
  return MemoryListNotifier();
});
