import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_service.dart';
import '../routes/app_router.dart';
import 'home_screen.dart';

class CityItem {
  final String name;
  final int count;
  CityItem({required this.name, required this.count});

  factory CityItem.fromJson(Map<String, dynamic> json) {
    return CityItem(
      name: json['city'] as String? ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class CategoryBrowserPage extends ConsumerStatefulWidget {
  const CategoryBrowserPage({super.key});

  @override
  ConsumerState<CategoryBrowserPage> createState() =>
      _CategoryBrowserPageState();
}

class _CategoryBrowserPageState extends ConsumerState<CategoryBrowserPage> {
  final ApiService _apiService = ApiService();

  List<CityItem> _cities = [];
  List<int> _decades = [];
  bool _isLoadingCities = true;
  bool _isLoadingDecades = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    await Future.wait([_loadCities(), _loadDecades()]);
  }

  Future<void> _loadCities() async {
    try {
      final response = await _apiService.get('/api/categories/cities');
      if (response.data['code'] == 200 && response.data['data'] != null) {
        final rawList = response.data['data'] as List<dynamic>;
        setState(() {
          _cities = rawList
              .map((item) => CityItem.fromJson(item as Map<String, dynamic>))
              .toList();
          _isLoadingCities = false;
        });
      } else {
        setState(() => _isLoadingCities = false);
      }
    } catch (e) {
      setState(() => _isLoadingCities = false);
    }
  }

  Future<void> _loadDecades() async {
    try {
      final response = await _apiService.get('/api/categories/decades');
      if (response.data['code'] == 200 && response.data['data'] != null) {
        setState(() {
          _decades = List<int>.from(response.data['data']);
          _isLoadingDecades = false;
        });
      } else {
        setState(() => _isLoadingDecades = false);
      }
    } catch (e) {
      setState(() => _isLoadingDecades = false);
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _isLoadingCities = true;
      _isLoadingDecades = true;
    });
    await _loadCategories();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = _isLoadingCities || _isLoadingDecades;

    return Scaffold(
      appBar: AppBar(
        title: const Text('分类浏览'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: isLoading ? null : _refresh,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle(Icons.location_city, '按城市浏览'),
                    const SizedBox(height: 12),
                    _buildCitiesGrid(),
                    const SizedBox(height: 32),
                    _buildSectionTitle(Icons.history, '按年代浏览'),
                    const SizedBox(height: 12),
                    _buildDecadesGrid(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildCitiesGrid() {
    if (_cities.isEmpty) {
      return _buildEmptyState('暂无城市数据');
    }
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _cities.map((city) => _buildCityChip(city)).toList(),
    );
  }

  Widget _buildCityChip(CityItem city) {
    return ActionChip(
      avatar: const Icon(Icons.place, size: 18),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(city.name),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.blue.shade100,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '${city.count}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade700,
              ),
            ),
          ),
        ],
      ),
      backgroundColor: Colors.blue.shade50,
      side: BorderSide(color: Colors.blue.shade200),
      onPressed: () => _onCitySelected(city.name),
    );
  }

  Widget _buildDecadesGrid() {
    if (_decades.isEmpty) {
      return _buildEmptyState('暂无年代数据');
    }
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: _decades.map((decade) => _buildDecadeChip(decade)).toList(),
    );
  }

  Widget _buildDecadeChip(int decade) {
    final label = '${decade}年代';
    return ActionChip(
      avatar: const Icon(Icons.calendar_today, size: 18),
      label: Text(label),
      backgroundColor: Colors.orange.shade50,
      side: BorderSide(color: Colors.orange.shade200),
      onPressed: () => _onDecadeSelected(decade),
    );
  }

  Widget _buildEmptyState(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text(message, style: TextStyle(color: Colors.grey.shade600)),
        ],
      ),
    );
  }

  void _onCitySelected(String city) {
    ref.read(memoryListProvider.notifier).setFilters(city: city);
    ref.read(memoryListProvider.notifier).loadMemories(refresh: true);
    context.goHome();
  }

  void _onDecadeSelected(int decade) {
    ref.read(memoryListProvider.notifier).setFilters(decade: decade);
    ref.read(memoryListProvider.notifier).loadMemories(refresh: true);
    context.goHome();
  }
}
