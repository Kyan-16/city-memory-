import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_baidu_mapapi_base/flutter_baidu_mapapi_base.dart'
    show BMFCoordinate, BMFEdgeInsets;
import 'package:flutter_baidu_mapapi_map/flutter_baidu_mapapi_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../api/memory_api.dart';
import '../api/api_service.dart';
import '../models/memory.dart';
import '../routes/app_router.dart';
import '../widgets/app_components.dart';

class MapState {
  final List<Memory> memories;
  final bool isLoading;
  final String? error;
  final int? selectedDecade;
  final List<int> availableDecades;
  final bool isLoadingDecades;

  MapState({
    this.memories = const [],
    this.isLoading = false,
    this.error,
    this.selectedDecade,
    this.availableDecades = const [],
    this.isLoadingDecades = false,
  });

  MapState copyWith({
    List<Memory>? memories,
    bool? isLoading,
    String? error,
    int? selectedDecade,
    List<int>? availableDecades,
    bool? isLoadingDecades,
  }) {
    return MapState(
      memories: memories ?? this.memories,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      selectedDecade: selectedDecade ?? this.selectedDecade,
      availableDecades: availableDecades ?? this.availableDecades,
      isLoadingDecades: isLoadingDecades ?? this.isLoadingDecades,
    );
  }
}

class MapNotifier extends StateNotifier<MapState> {
  final MemoryApi _memoryApi = MemoryApi();
  final ApiService _apiService = ApiService();

  MapNotifier() : super(MapState(isLoading: true));

  Future<void> loadDecades() async {
    state = state.copyWith(isLoadingDecades: true);
    try {
      final response = await _apiService.get('/api/categories/decades');
      if (response.data['code'] == 200 && response.data['data'] != null) {
        state = state.copyWith(
          availableDecades: List<int>.from(response.data['data']),
          isLoadingDecades: false,
        );
      } else {
        state = state.copyWith(isLoadingDecades: false);
      }
    } catch (e) {
      state = state.copyWith(isLoadingDecades: false);
    }
  }

  void setDecadeFilter(int? decade) {
    state = MapState(
      memories: state.memories,
      isLoading: state.isLoading,
      error: state.error,
      selectedDecade: decade,
      availableDecades: state.availableDecades,
      isLoadingDecades: state.isLoadingDecades,
    );
  }

  Future<void> loadMemoriesInBounds({
    required double minLat,
    required double minLng,
    required double maxLat,
    required double maxLng,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final response = await _memoryApi.getMemoriesInBounds(
        minLat: minLat,
        minLng: minLng,
        maxLat: maxLat,
        maxLng: maxLng,
        decade: state.selectedDecade,
      );
      if (response.isSuccess && response.data != null) {
        final memories = response.data!
            .where((m) =>
                m.latitude != null &&
                m.longitude != null &&
                m.isPublic != false)
            .toList();
        state = state.copyWith(memories: memories, isLoading: false);
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.message.isNotEmpty ? response.message : '获取地图数据失败',
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '网络错误：$e');
    }
  }
}

final mapProvider =
    StateNotifierProvider<MapNotifier, MapState>((ref) => MapNotifier());

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  BMFMapController? _mapController;
  Timer? _debounceTimer;
  Timer? _initCheckTimer;
  bool _mapInitialized = false;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _initCheckTimer = Timer(const Duration(seconds: 5), () {
      if (!_mapInitialized) {
        debugPrint('⚠️ 地图初始化超时！');
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(mapProvider.notifier).loadDecades();
    });
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _initCheckTimer?.cancel();
    _mapController = null;
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onMapCreated(BMFMapController controller) {
    debugPrint('✅ 地图创建成功');
    _mapInitialized = true;
    _mapController = controller;

    controller.setMapClickedMarkerCallback(
      callback: (BMFMarker marker) {
        final memoryId = marker.id;
        if (memoryId.isNotEmpty) {
          final id = int.tryParse(memoryId);
          if (id != null) {
            context.goMemoryDetail(id);
          }
        }
      },
    );

    controller.setMapRegionDidChangeCallback(
      callback: (BMFMapStatus status) {
        _onMapRegionChanged(status);
      },
    );

    _loadMemoriesAroundDefault();
  }

  List<Memory> _cachedMemories = [];
  bool _isInitialLoad = true;

  void _loadMemoriesAroundDefault() {
    if (!_isInitialLoad) return;
    _isInitialLoad = false;

    const latDelta = 0.05;
    const lngDelta = 0.05;
    final notifier = ref.read(mapProvider.notifier);
    notifier
        .loadMemoriesInBounds(
      minLat: 39.9042 - latDelta,
      minLng: 116.4074 - lngDelta,
      maxLat: 39.9042 + latDelta,
      maxLng: 116.4074 + lngDelta,
    )
        .then((_) {
      final memories = ref.read(mapProvider).memories;
      _cachedMemories = List.from(memories);
      _addMarkers();
    });
  }

  void _onMapRegionChanged(BMFMapStatus status) {
    if (_mapController == null) return;
    _debounceTimer?.cancel();

    _debounceTimer = Timer(const Duration(milliseconds: 500), () async {
      final target = status.targetGeoPt;
      final level = status.fLevel;

      if (target != null && level != null) {
        final latDelta = 0.01 * (20 - level);
        final lngDelta = 0.01 * (20 - level);

        if (level >= 8) {
          final notifier = ref.read(mapProvider.notifier);
          await notifier.loadMemoriesInBounds(
            minLat: target.latitude - latDelta,
            minLng: target.longitude - lngDelta,
            maxLat: target.latitude + latDelta,
            maxLng: target.longitude + lngDelta,
          );
          final newMemories = ref.read(mapProvider).memories;
          _mergeMemories(newMemories);
          _addMarkers();
        }
      }
    });
  }

  void _mergeMemories(List<Memory> newMemories) {
    final existingIds = <int>{..._cachedMemories.map((m) => m.id)};
    for (final memory in newMemories) {
      if (!existingIds.contains(memory.id)) {
        _cachedMemories.add(memory);
        existingIds.add(memory.id);
      }
    }
  }

  void _addMarkers() {
    final memories = _cachedMemories.isNotEmpty
        ? _cachedMemories
        : ref.read(mapProvider).memories;
    if (_mapController == null) return;
    _mapController?.cleanAllMarkers();
    if (memories.isEmpty) return;

    for (final memory in memories) {
      if (memory.latitude == null || memory.longitude == null) continue;
      final marker = BMFMarker.icon(
        position: BMFCoordinate(memory.latitude!, memory.longitude!),
        title: memory.title,
        identifier: memory.id.toString(),
        icon: 'assets/icons/marker_red.png',
      );
      _mapController?.addMarker(marker);
    }
  }

  bool _areMemoriesEqual(List<Memory>? a, List<Memory>? b) {
    if (a == null || b == null) return a == b;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  Future<void> _moveToCurrentLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError('请开启GPS定位服务');
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError('需要定位权限才能使用此功能');
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showError('定位权限被永久拒绝，请在系统设置中开启');
      return;
    }

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('正在定位...'), duration: Duration(seconds: 2)),
      );

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final convertedCoord = await _convertCoordinate(
        position.latitude,
        position.longitude,
      );

      if (convertedCoord == null) {
        _showError('坐标转换失败');
        return;
      }

      _mapController?.setNewMapStatus(
        mapStatus: BMFMapStatus(targetGeoPt: convertedCoord, fLevel: 16),
        animateDurationMs: 500,
      );

      _loadMemoriesAroundLocation(
          convertedCoord.latitude, convertedCoord.longitude);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('定位成功'), duration: Duration(seconds: 1)),
      );
    } catch (e) {
      debugPrint('定位错误: $e');
      _showError('定位失败：$e');
    }
  }

  Future<BMFCoordinate?> _convertCoordinate(double lat, double lng) async {
    try {
      final response = await _apiService.get(
        '/api/map/coord/convert',
        queryParameters: {'lat': lat, 'lng': lng},
      );

      final data = response.data as Map<String, dynamic>?;
      if (data != null && data['code'] == 200 && data['data'] != null) {
        final result = data['data'] as Map<String, dynamic>;
        final convertedLat = result['lat'] as double?;
        final convertedLng = result['lng'] as double?;
        if (convertedLat != null && convertedLng != null) {
          return BMFCoordinate(convertedLat, convertedLng);
        }
      }
      return null;
    } catch (e) {
      debugPrint('坐标转换请求错误: $e');
      return null;
    }
  }

  Future<void> _loadMemoriesAroundLocation(double lat, double lng) async {
    const latDelta = 0.02;
    const lngDelta = 0.02;
    final notifier = ref.read(mapProvider.notifier);
    await notifier.loadMemoriesInBounds(
      minLat: lat - latDelta,
      minLng: lng - lngDelta,
      maxLat: lat + latDelta,
      maxLng: lng + lngDelta,
    );
    final newMemories = ref.read(mapProvider).memories;
    _cachedMemories = List.from(newMemories);
    _addMarkers();
  }

  /// 刷新当前地图视野内的记忆标记
  /// 通过获取当前地图中心与缩放级别重新请求视野内的帖子
  Future<void> _refreshMarkers() async {
    if (_mapController == null) return;
    try {
      final status = await _mapController?.getMapStatus();
      if (status == null) return;
      final target = status.targetGeoPt;
      final level = status.fLevel;
      if (target == null || level == null) return;

      final latDelta = 0.01 * (20 - level);
      final lngDelta = 0.01 * (20 - level);

      if (level >= 8) {
        final notifier = ref.read(mapProvider.notifier);
        _cachedMemories.clear();
        await notifier.loadMemoriesInBounds(
          minLat: target.latitude - latDelta,
          minLng: target.longitude - lngDelta,
          maxLat: target.latitude + latDelta,
          maxLng: target.longitude + lngDelta,
        );
        final newMemories = ref.read(mapProvider).memories;
        _cachedMemories = List.from(newMemories);
        _addMarkers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('已刷新，共 ${newMemories.length} 条记忆'),
              duration: const Duration(seconds: 1),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('刷新标记失败: $e');
    }
  }

  void _onDecadeSelected(int? decade) {
    ref.read(mapProvider.notifier).setDecadeFilter(decade);
    _cachedMemories.clear();
    _refreshMarkers();
  }

  Future<void> _searchLocation() async {
    final keyword = _searchController.text.trim();
    if (keyword.isEmpty) {
      _showError('请输入地点名称');
      return;
    }
    _searchFocusNode.unfocus();
    SystemChannels.textInput.invokeMethod('TextInput.hide');

    try {
      final response = await _apiService.get(
        '/api/map/geocode',
        queryParameters: {'address': keyword},
      );

      final data = response.data as Map<String, dynamic>?;
      if (data != null && data['code'] == 200 && data['data'] != null) {
        final locationData = data['data'] as Map<String, dynamic>;
        final lat = locationData['lat'] as double?;
        final lng = locationData['lng'] as double?;

        if (lat != null && lng != null) {
          final coordinate = BMFCoordinate(lat, lng);
          _mapController?.setNewMapStatus(
            mapStatus: BMFMapStatus(targetGeoPt: coordinate, fLevel: 16),
            animateDurationMs: 500,
          );
          _cachedMemories.clear();
          _loadMemoriesAroundLocation(lat, lng);
        } else {
          _showError('未找到该地点');
        }
      } else {
        _showError(data?['message'] ?? '未找到该地点');
      }
    } catch (e) {
      debugPrint('搜索地点错误: $e');
      _showError('搜索失败：$e');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Widget _buildWebMap() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.blue.shade300, Colors.blue.shade600],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(left: 50, top: 60, child: _buildMapDot(Colors.red)),
          Positioned(right: 80, top: 80, child: _buildMapDot(Colors.orange)),
          Positioned(left: 120, bottom: 70, child: _buildMapDot(Colors.green)),
          Positioned(
              right: 150, bottom: 100, child: _buildMapDot(Colors.purple)),
          Positioned(left: 200, top: 100, child: _buildMapDot(Colors.teal)),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withAlpha(26),
                  Colors.black.withAlpha(102)
                ],
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.map_outlined,
                      size: 48, color: Colors.white.withAlpha(230)),
                  const SizedBox(height: 8),
                  Text('地图探索',
                      style: TextStyle(
                          color: Colors.white.withAlpha(230),
                          fontSize: 18,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Web 端地图功能开发中',
                      style: TextStyle(
                          color: Colors.white.withAlpha(179), fontSize: 14)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapDot(Color color) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withAlpha(128), blurRadius: 6, spreadRadius: 2)
        ],
      ),
    );
  }

  Widget _buildMobileMap() {
    return BMFMapWidget(
      onBMFMapCreated: _onMapCreated,
      mapOptions: BMFMapOptions(
        center: BMFCoordinate(39.9042, 116.4074),
        zoomLevel: 12,
        mapPadding: BMFEdgeInsets(left: 16, top: 80, right: 16, bottom: 16),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFF5F5F5),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withAlpha(25),
                blurRadius: 4,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _searchController,
                focusNode: _searchFocusNode,
                textInputAction: TextInputAction.search,
                style: const TextStyle(color: Color(0xFF333333), fontSize: 14),
                decoration: InputDecoration(
                  hintText: '搜索地点',
                  hintStyle:
                      const TextStyle(color: Color(0xFF999999), fontSize: 14),
                  prefixIcon: const Icon(Icons.search,
                      color: Color(0xFF999999), size: 20),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onSubmitted: (_) => _searchLocation(),
              ),
            ),
            GestureDetector(
              onTap: _searchLocation,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: const Text('搜索',
                    style: TextStyle(
                        color: Color(0xFF333333),
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDecadeFilter() {
    final state = ref.watch(mapProvider);
    final selectedDecade = state.selectedDecade;
    final label = selectedDecade != null ? '${selectedDecade}年代' : '年代筛选';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.calendar_today, size: 18, color: Color(0xFF666666)),
          const SizedBox(width: 8),
          PopupMenuButton<int?>(
            offset: const Offset(0, 36),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            onSelected: _onDecadeSelected,
            itemBuilder: (context) {
              final items = <PopupMenuEntry<int?>>[
                PopupMenuItem<int?>(
                  value: null,
                  child: Row(
                    children: [
                      if (selectedDecade == null)
                        const Icon(Icons.check, size: 18, color: Colors.blue)
                      else
                        const SizedBox(width: 18),
                      const SizedBox(width: 8),
                      const Text('不限年代'),
                    ],
                  ),
                ),
              ];
              for (final d in state.availableDecades) {
                items.add(PopupMenuItem<int?>(
                  value: d,
                  child: Row(
                    children: [
                      if (selectedDecade == d)
                        const Icon(Icons.check, size: 18, color: Colors.blue)
                      else
                        const SizedBox(width: 18),
                      const SizedBox(width: 8),
                      Text('${d}年代'),
                    ],
                  ),
                ));
              }
              return items;
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selectedDecade != null
                    ? Colors.blue.shade50
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selectedDecade != null
                      ? Colors.blue.shade300
                      : Colors.grey.shade300,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(label,
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: selectedDecade != null
                              ? Colors.blue.shade700
                              : const Color(0xFF666666))),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_drop_down,
                      size: 20,
                      color: selectedDecade != null
                          ? Colors.blue.shade700
                          : const Color(0xFF666666)),
                ],
              ),
            ),
          ),
          if (selectedDecade != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => _onDecadeSelected(null),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  shape: BoxShape.circle,
                ),
                child:
                    const Icon(Icons.close, size: 16, color: Color(0xFF999999)),
              ),
            ),
          ],
          const Spacer(),
          Text('${state.memories.length} 条',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(mapProvider);

    ref.listen(mapProvider, (previous, next) {
      if (previous?.memories.length != next.memories.length ||
          !_areMemoriesEqual(previous?.memories, next.memories)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _addMarkers();
        });
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('地图探索'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.goHome(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _cachedMemories.clear();
              _refreshMarkers();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          SizedBox(
            height: 250.0,
            child: kIsWeb ? _buildWebMap() : _buildMobileMap(),
          ),
          _buildDecadeFilter(),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: _buildMemoryList(context, state),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'location',
            onPressed: _moveToCurrentLocation,
            child: const Icon(Icons.my_location),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.extended(
            heroTag: 'create',
            onPressed: () => context.goCreateMemory(),
            icon: const Icon(Icons.add),
            label: const Text('发布记忆'),
          ),
        ],
      ),
    );
  }

  Widget _buildMemoryList(BuildContext context, MapState state) {
    if (state.isLoading && state.memories.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.error != null && state.memories.isEmpty) {
      return Center(
        child: AppEmptyState(
          icon: Icons.error_outline,
          title: '加载失败',
          subtitle: state.error!,
          actionLabel: '重试',
          onAction: _refreshMarkers,
        ),
      );
    }

    if (state.memories.isEmpty) {
      return Center(
        child: AppEmptyState(
          icon: Icons.location_off_outlined,
          title: '暂无可展示的记忆地点',
          subtitle: '先去发布一条带定位的公开记忆吧',
          actionLabel: '去发布',
          onAction: () => context.goCreateMemory(),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: state.memories.length,
      itemBuilder: (context, index) {
        final memory = state.memories[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _buildMemoryCard(context, memory),
        );
      },
    );
  }

  Widget _buildMemoryCard(BuildContext context, Memory memory) {
    return GestureDetector(
      onTap: () => context.goMemoryDetail(memory.id),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(13),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    memory.title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  if (memory.locationName != null &&
                      memory.locationName!.isNotEmpty)
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            size: 14, color: Color(0xFF999999)),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            memory.locationName!,
                            style: const TextStyle(
                                fontSize: 12, color: Color(0xFF999999)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 4),
                  Text(
                    memory.summary ?? memory.content,
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFF666666)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.favorite_border,
                          size: 14, color: Colors.grey.shade400),
                      const SizedBox(width: 2),
                      Text('${memory.likeCount ?? 0}',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade400)),
                      const SizedBox(width: 12),
                      Icon(Icons.chat_bubble_outline,
                          size: 14, color: Colors.grey.shade400),
                      const SizedBox(width: 2),
                      Text('${memory.commentCount ?? 0}',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade400)),
                      if (memory.yearTag != null) ...[
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('${memory.yearTag}年',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.orange.shade700)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (memory.images != null && memory.images!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  memory.images!.first,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const SizedBox(width: 64, height: 64),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
