import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/memory_api.dart';
import '../models/memory.dart';
import '../routes/app_router.dart';
import '../widgets/memory_card.dart';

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

class MemoryListNotifier extends StateNotifier<MemoryListState> {
  final MemoryApi _memoryApi = MemoryApi();
  String? _cityFilter;
  int? _decadeFilter;

  MemoryListNotifier() : super(MemoryListState());

  /// 设置筛选条件
  void setFilters({String? city, int? decade}) {
    _cityFilter = city;
    _decadeFilter = decade;
  }

  /// 清除筛选条件
  void clearFilters() {
    _cityFilter = null;
    _decadeFilter = null;
  }

  Future<void> loadMemories({bool refresh = false}) async {
    if (state.isLoading || state.isRefreshing) return;

    final page = refresh ? 0 : state.currentPage;
    state =
        state.copyWith(isLoading: !refresh, isRefreshing: refresh, error: null);

    try {
      final response = await _memoryApi.getMemories(
        page: page,
        size: 10,
        city: _cityFilter,
        decade: _decadeFilter,
      );

      if (response.isSuccess && response.data != null) {
        final newMemories = response.data!.content;
        final allMemories =
            refresh ? newMemories : [...state.memories, ...newMemories];

        state = state.copyWith(
          memories: allMemories,
          isLoading: false,
          isRefreshing: false,
          hasMore: !response.data!.last,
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
          isLoading: false, isRefreshing: false, error: '网络错误：$e');
    }
  }

  Future<void> refresh() async {
    state = MemoryListState();
    await loadMemories(refresh: true);
  }

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading) return;
    await loadMemories();
  }

  /// 获取当前筛选条件
  String? get cityFilter => _cityFilter;
  int? get decadeFilter => _decadeFilter;
  bool get hasFilter => _cityFilter != null || _decadeFilter != null;
}

final memoryListProvider =
    StateNotifierProvider<MemoryListNotifier, MemoryListState>(
        (ref) => MemoryListNotifier());

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // 延迟到下一帧处理，确保 GoRouter 状态已就绪
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _init();
    });
  }

  void _init() {
    _applyUrlFilters();
    _loadData();
  }

  /// 从 URL 参数中读取筛选条件
  void _applyUrlFilters() {
    final router = GoRouter.of(context);
    final uri = router.routeInformationProvider.value.uri;
    final city = uri.queryParameters['city'];
    final decadeStr = uri.queryParameters['decade'];
    final decade = decadeStr != null ? int.tryParse(decadeStr) : null;

    if (city != null || decade != null) {
      ref.read(memoryListProvider.notifier).setFilters(
            city: city,
            decade: decade,
          );
    }
  }

  void _loadData() {
    ref.read(memoryListProvider.notifier).loadMemories(refresh: true);
  }

  /// 清除筛选条件
  void _clearFilters() {
    ref.read(memoryListProvider.notifier).clearFilters();
    // 清除 URL 参数
    context.goHome();
    _loadData();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      ref.read(memoryListProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final memoryState = ref.watch(memoryListProvider);
    final notifier = ref.read(memoryListProvider.notifier);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('城市记忆'),
        actions: [
          IconButton(
              icon: const Icon(Icons.map_outlined),
              onPressed: () => context.goMap()),
          IconButton(
              icon: const Icon(Icons.person_outline),
              onPressed: () => context.goProfile()),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(memoryListProvider.notifier).refresh(),
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildHeroHeader(context)),
            SliverPadding(
              padding: const EdgeInsets.only(top: 8, bottom: 24),
              sliver: _buildBody(memoryState),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.goCreateMemory(),
        icon: const Icon(Icons.add),
        label: const Text('发布记忆'),
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context) {
    final notifier = ref.read(memoryListProvider.notifier);
    final hasFilter = notifier.hasFilter;
    final cityFilter = notifier.cityFilter;
    final decadeFilter = notifier.decadeFilter;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 96, 20, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.primary.withOpacity(0.75),
            Colors.blue.shade50,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '记录城市，也记录自己。',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            '发现身边的故事，分享你的独家记忆。',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withOpacity(0.92),
                ),
          ),
          // 显示筛选标签
          if (hasFilter) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                if (cityFilter != null)
                  Chip(
                    avatar:
                        const Icon(Icons.place, size: 18, color: Colors.white),
                    label: Text(cityFilter,
                        style: const TextStyle(color: Colors.white)),
                    backgroundColor: Colors.white24,
                    deleteIcon:
                        const Icon(Icons.close, size: 18, color: Colors.white),
                    onDeleted: () {
                      if (decadeFilter != null) {
                        notifier.setFilters(city: null, decade: decadeFilter);
                        context.goHomeWithFilter(decade: decadeFilter);
                      } else {
                        _clearFilters();
                      }
                      _loadData();
                    },
                  ),
                if (decadeFilter != null)
                  Chip(
                    avatar: const Icon(Icons.calendar_today,
                        size: 18, color: Colors.white),
                    label: Text('${decadeFilter}年代',
                        style: const TextStyle(color: Colors.white)),
                    backgroundColor: Colors.white24,
                    deleteIcon:
                        const Icon(Icons.close, size: 18, color: Colors.white),
                    onDeleted: () {
                      if (cityFilter != null) {
                        notifier.setFilters(city: cityFilter, decade: null);
                        context.goHomeWithFilter(city: cityFilter);
                      } else {
                        _clearFilters();
                      }
                      _loadData();
                    },
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(MemoryListState state) {
    if (state.isLoading && state.memories.isEmpty) {
      return const SliverFillRemaining(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.error != null && state.memories.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text(state.error!, style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: _loadData, child: const Text('重试')),
            ],
          ),
        ),
      );
    }

    if (state.memories.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.photo_library_outlined,
                  size: 72, color: Colors.grey[400]),
              const SizedBox(height: 16),
              Text('还没有记忆',
                  style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[700],
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('点击右下角按钮发布第一条记忆吧',
                  style: TextStyle(fontSize: 14, color: Colors.grey[500])),
            ],
          ),
        ),
      );
    }

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          if (index == state.memories.length) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: state.hasMore
                    ? const CircularProgressIndicator()
                    : const SizedBox.shrink(),
              ),
            );
          }
          return MemoryCard(memory: state.memories[index]);
        },
        childCount: state.memories.length + (state.hasMore ? 1 : 0),
      ),
    );
  }
}
