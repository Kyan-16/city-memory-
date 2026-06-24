import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/memory_api.dart';
import '../models/api_response.dart';
import '../models/memory.dart';
import '../providers/auth_provider.dart';
import '../routes/app_router.dart';
import '../widgets/app_components.dart';
import '../widgets/memory_card.dart';

class MyMemoriesScreen extends ConsumerStatefulWidget {
  const MyMemoriesScreen({super.key});

  @override
  ConsumerState<MyMemoriesScreen> createState() => _MyMemoriesScreenState();
}

class _MyMemoriesScreenState extends ConsumerState<MyMemoriesScreen> {
  late Future<ApiResponse<PageResponse<Memory>>> _memoriesFuture;

  @override
  void initState() {
    super.initState();
    _loadMemories();
  }

  void _loadMemories() {
    _memoriesFuture = _fetchMyMemories();
  }

  Future<ApiResponse<PageResponse<Memory>>> _fetchMyMemories() async {
    final currentUser = ref.read(authProvider).user;
    if (currentUser == null) {
      return ApiResponse(code: 401, message: '未登录', data: null);
    }
    final response = await MemoryApi().getUserMemories(
      userId: currentUser.id,
      page: 0,
      size: 100,
    );
    return response;
  }

  Future<void> _deleteMemory(Memory memory) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除记忆“${memory.title}”吗？此操作不可恢复。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('取消')),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            child: const Text('删除'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await MemoryApi().deleteMemory(memory.id);
      if (mounted) {
        if (response.isSuccess) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('删除成功')));
          setState(_loadMemories);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('删除失败：${response.message}')));
        }
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('删除失败：$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('我的记忆'),
        actions: [
          IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => setState(_loadMemories)),
        ],
      ),
      body: FutureBuilder<ApiResponse<PageResponse<Memory>>>(
        future: _memoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const AppLoadingState(message: '加载记忆中...');
          }
          if (snapshot.hasError) {
            return AppEmptyState(
              icon: Icons.error_outline,
              title: '加载失败',
              subtitle: '请稍后重试',
              actionLabel: '重试',
              onAction: () => setState(_loadMemories),
            );
          }

          final response = snapshot.data;
          if (response == null || !response.isSuccess) {
            return AppEmptyState(
              icon: Icons.error_outline,
              title: '加载失败',
              subtitle: response?.message ?? '请稍后重试',
              actionLabel: '重试',
              onAction: () => setState(_loadMemories),
            );
          }

          final memories = response.data?.content ?? [];
          if (memories.isEmpty) {
            return AppEmptyState(
              icon: Icons.article_outlined,
              title: '还没有发布记忆',
              subtitle: '点击下方按钮发布第一条记忆吧',
              actionLabel: '发布记忆',
              onAction: () => context.goCreateMemory(),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => setState(_loadMemories),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(0, 8, 0, 88),
              itemCount: memories.length,
              itemBuilder: (context, index) {
                final memory = memories[index];
                return Dismissible(
                  key: Key('memory_${memory.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  confirmDismiss: (_) async {
                    await _deleteMemory(memory);
                    return false;
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Stack(
                      children: [
                        MemoryCard(memory: memory),
                        Positioned(
                          top: 18,
                          right: 26,
                          child: Material(
                            color: Colors.white,
                            elevation: 2,
                            shape: const CircleBorder(),
                            child: PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert, size: 20),
                              onSelected: (value) async {
                                if (value == 'edit') {
                                  final result =
                                      await context.pushEditMemory(memory);
                                  if (result == true) {
                                    setState(_loadMemories);
                                  }
                                } else if (value == 'delete') {
                                  _deleteMemory(memory);
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Row(
                                    children: [
                                      Icon(Icons.edit, size: 18),
                                      SizedBox(width: 8),
                                      Text('编辑'),
                                    ],
                                  ),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(Icons.delete,
                                          size: 18, color: Colors.red),
                                      SizedBox(width: 8),
                                      Text('删除',
                                          style: TextStyle(color: Colors.red)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.goCreateMemory(),
        icon: const Icon(Icons.add),
        label: const Text('发布记忆'),
      ),
    );
  }
}
