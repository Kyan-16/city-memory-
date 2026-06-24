import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_service.dart';
import '../api/like_api.dart';
import '../models/memory.dart';
import '../routes/app_router.dart';
import '../utils/image_url_helper.dart';

/// 记忆卡片组件
class MemoryCard extends ConsumerStatefulWidget {
  final Memory memory;
  final VoidCallback? onLikeChanged;

  const MemoryCard({
    super.key,
    required this.memory,
    this.onLikeChanged,
  });

  @override
  ConsumerState<MemoryCard> createState() => _MemoryCardState();
}

class _MemoryCardState extends ConsumerState<MemoryCard> {
  final LikeApi _likeApi = LikeApi();
  bool _isLiked = false;
  int _likeCount = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _likeCount = widget.memory.likeCount ?? 0;
    _checkLikeStatus();
  }

  Future<void> _checkLikeStatus() async {
    try {
      final response = await _likeApi.checkLiked(widget.memory.id);
      if (response.isSuccess && response.data != null && mounted) {
        setState(() {
          _isLiked = response.data!;
        });
      }
    } catch (_) {}
  }

  Future<void> _toggleLike() async {
    if (_isLoading) return;

    setState(() => _isLoading = true);

    try {
      if (_isLiked) {
        final response = await _likeApi.unlikeMemory(widget.memory.id);
        if (response.isSuccess && mounted) {
          setState(() {
            _isLiked = false;
            _likeCount = _likeCount > 0 ? _likeCount - 1 : 0;
          });
          widget.onLikeChanged?.call();
        }
      } else {
        final response = await _likeApi.likeMemory(widget.memory.id);
        if (response.isSuccess && mounted) {
          setState(() {
            _isLiked = true;
            _likeCount++;
          });
          widget.onLikeChanged?.call();
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('操作失败：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Memory get memory => widget.memory;

  @override
  Widget build(BuildContext context) {
    final validImages = memory.images?.where((url) {
      if (url.isEmpty) return false;
      if (url.contains('图片上传成功')) return false;
      if (!url.startsWith('/images/') && !url.startsWith('http')) return false;
      return true;
    }).toList();

    final fullImageUrl = validImages != null && validImages.isNotEmpty
        ? ImageUrlHelper.getFullImageUrl(validImages.first)
        : null;

    final username = memory.user?.username ?? '匿名用户';
    final avatarText = username.isNotEmpty ? username.substring(0, 1).toUpperCase() : '?';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        onTap: () => context.goMemoryDetail(memory.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fullImageUrl != null && fullImageUrl.isNotEmpty)
              AspectRatio(
                aspectRatio: 1.2,
                child: CachedNetworkImage(
                  imageUrl: fullImageUrl,
                  fit: BoxFit.cover,
                  httpHeaders: {
                    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
                    'Referer': ApiService.baseUrl,
                  },
                  placeholder: (context, url) => Container(
                    color: Colors.blueGrey.shade50,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(),
                  ),
                  errorWidget: (context, url, error) => Container(
                    color: Colors.blueGrey.shade50,
                    alignment: Alignment.center,
                    child: const Icon(Icons.image_not_supported_outlined, size: 40),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    memory.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                  ),
                  if (memory.summary != null && memory.summary!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      memory.summary!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey.shade700,
                            height: 1.4,
                          ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  if (memory.locationName != null) ...[
                    Row(
                      children: [
                        Icon(Icons.place_outlined, size: 16, color: Colors.blue.shade600),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            memory.locationName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade600,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.blue.shade100,
                        child: Text(
                          avatarText,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            if (memory.createdAt != null)
                              Text(
                                _formatDate(memory.createdAt!),
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Colors.grey.shade500,
                                    ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _ActionChip(
                        icon: _isLiked ? Icons.favorite : Icons.favorite_border,
                        label: '$_likeCount',
                        active: _isLiked,
                        loading: _isLoading,
                        onTap: _toggleLike,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      _StatPill(icon: Icons.visibility_outlined, value: '${memory.viewCount ?? 0}'),
                      const SizedBox(width: 8),
                      _StatPill(icon: Icons.mode_comment_outlined, value: '${memory.commentCount ?? 0}'),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '查看详情',
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool loading;
  final VoidCallback onTap;

  const _ActionChip({required this.icon, required this.label, required this.active, required this.loading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = active ? Colors.red : Colors.grey.shade600;
    return InkWell(
      onTap: loading ? null : onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.red.withOpacity(0.08) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            loading
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: color),
                  )
                : Icon(icon, size: 15, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String value;

  const _StatPill({required this.icon, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(
            value,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
