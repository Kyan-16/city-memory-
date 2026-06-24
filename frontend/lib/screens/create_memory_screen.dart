import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import '../api/api_service.dart';
import '../api/memory_api.dart';
import '../models/memory.dart';
import '../providers/auth_provider.dart';
import '../providers/memory_list_provider.dart';
import '../routes/app_router.dart';
import '../widgets/app_components.dart';

class _ImageData {
  final Uint8List bytes;
  final String name;
  _ImageData({required this.bytes, required this.name});
}

/// 发布/编辑记忆页面
class CreateMemoryScreen extends ConsumerStatefulWidget {
  final Memory? memory; // 如果传入 memory，则为编辑模式

  const CreateMemoryScreen({super.key, this.memory});

  @override
  ConsumerState<CreateMemoryScreen> createState() => _CreateMemoryScreenState();
}

class _CreateMemoryScreenState extends ConsumerState<CreateMemoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  final _locationNameController = TextEditingController();
  final _aiPromptController = TextEditingController();
  final ApiService _apiService = ApiService();

  int? _yearTag;
  bool _isPublic = true;
  bool _isLoading = false;
  bool _isUploadingImages = false;
  bool _isUploadingVideo = false;
  bool _isGeneratingContent = false;
  bool _showAiInput = false;
  bool _isLocating = false;
  double? _selectedLatitude;
  double? _selectedLongitude;
  final List<_ImageData> _selectedImages = [];
  // 编辑模式下已有的图片 URL
  final List<String> _existingImages = [];

  // 视频相关
  File? _selectedVideo;
  VideoPlayerController? _videoController;
  String? _videoUrl;

  // 编辑模式相关
  bool get _isEditMode => widget.memory != null;
  Memory? get _editingMemory => widget.memory;

  @override
  void initState() {
    super.initState();
    // 如果是编辑模式，预填充数据
    if (_isEditMode) {
      _initializeEditMode();
    }
  }

  /// 初始化编辑模式数据
  void _initializeEditMode() {
    final memory = _editingMemory!;
    _titleController.text = memory.title;
    _contentController.text = memory.content;
    _locationNameController.text = memory.locationName ?? '';
    _yearTag = memory.yearTag;
    _isPublic = memory.isPublic ?? true;
    _selectedLatitude = memory.latitude;
    _selectedLongitude = memory.longitude;
    _videoUrl = memory.videoUrl;

    // 加载已有图片
    if (memory.images != null && memory.images!.isNotEmpty) {
      _existingImages.addAll(memory.images!);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _locationNameController.dispose();
    _aiPromptController.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  void _setSampleLocation() {
    setState(() {
      _selectedLatitude = 39.9042;
      _selectedLongitude = 116.4074;
      if (_locationNameController.text.trim().isEmpty) {
        _locationNameController.text = '北京';
      }
    });
    _showSuccess('已使用默认示例坐标');
  }

  void _clearLocation() {
    setState(() {
      _selectedLatitude = null;
      _selectedLongitude = null;
    });
  }

  Future<void> _pickImages() async {
    try {
      final picker = ImagePicker();
      final List<XFile> photos = await picker.pickMultiImage();
      if (photos.isNotEmpty) {
        final newImages = <_ImageData>[];
        for (final photo in photos) {
          final bytes = await photo.readAsBytes();
          newImages.add(_ImageData(bytes: bytes, name: photo.name));
        }
        setState(() => _selectedImages.addAll(newImages));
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
        final name = photo.name;
        setState(
            () => _selectedImages.add(_ImageData(bytes: bytes, name: name)));
      }
    } catch (e) {
      _showError('拍照失败：$e');
    }
  }

  /// 使用当前位置 - 使用 geolocator 获取定位并自动获取地址名称
  Future<void> _pickLocationFromCurrentPosition() async {
    // 1. 检查 GPS 服务是否开启
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showError('请开启GPS定位服务');
      return;
    }

    // 2. 检查并请求定位权限
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showError('定位权限被拒绝，请在设置中开启');
        return;
      }
    }
    if (permission == LocationPermission.deniedForever) {
      _showError('定位权限被永久拒绝，请在系统设置中开启');
      return;
    }

    if (!mounted) return;

    // 3. 显示加载状态
    setState(() => _isLocating = true);

    try {
      // 4. 使用 geolocator 获取当前位置（使用中等精度加快定位速度，10秒超时）
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );

      if (!mounted) return;

      // 打印定位结果用于调试
      debugPrint(
          'GPS定位成功 (WGS-84): ${position.latitude}, ${position.longitude}');
      debugPrint('精度: ${position.accuracy}米');

      // 5. 更新坐标状态
      setState(() {
        _selectedLatitude = position.latitude;
        _selectedLongitude = position.longitude;
      });

      // 6. 调用后端逆地理编码接口获取地址名称（5秒超时）
      final addressInfo = await _getAddressFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 5), onTimeout: () {
        debugPrint('逆地理编码请求超时，使用坐标作为地址');
        return null;
      });

      if (!mounted) return;

      setState(() => _isLocating = false);

      if (addressInfo != null && addressInfo['address'] != null) {
        // 成功获取地址，自动填入地点名称
        _locationNameController.text = addressInfo['address'];
        _showSuccess('已获取位置：${addressInfo['address']}');

        // 缓存省市区信息（用于后续发布）
        debugPrint(
            '地址详情: ${addressInfo['province']} ${addressInfo['city']} ${addressInfo['district']}');
      } else {
        // 逆地理编码失败，使用坐标作为备用
        final coordStr =
            '${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
        _locationNameController.text = coordStr;
        _showError('获取地址失败，请手动输入地点名称');
      }
    } catch (e) {
      debugPrint('定位错误: $e');
      if (mounted) {
        setState(() => _isLocating = false);
        _showError('获取定位失败：$e');
      }
    }
  }

  /// 调用后端逆地理编码接口，将坐标转换为地址
  Future<Map<String, dynamic>?> _getAddressFromCoordinates(
      double lat, double lng) async {
    try {
      final response = await _apiService.get(
        '/api/map/reverse-geocode/wgs84',
        queryParameters: {
          'lat': lat,
          'lng': lng,
        },
      );

      final data = response.data as Map<String, dynamic>?;

      if (data != null && data['code'] == 200 && data['data'] != null) {
        final result = data['data'] as Map<String, dynamic>;
        return {
          'address': result['address'] as String?,
          'province': result['province'] as String?,
          'city': result['city'] as String?,
          'district': result['district'] as String?,
          'street': result['street'] as String?,
          'streetNumber': result['streetNumber'] as String?,
          'sematicDescription': result['sematicDescription'] as String?,
        };
      }

      debugPrint('逆地理编码失败: ${data?['message']}');
      return null;
    } catch (e) {
      debugPrint('逆地理编码请求错误: $e');
      return null;
    }
  }

  void _removeImage(int index) =>
      setState(() => _selectedImages.removeAt(index));

  /// 删除已有图片（编辑模式）
  void _removeExistingImage(int index) =>
      setState(() => _existingImages.removeAt(index));

  /// 选择视频
  Future<void> _pickVideo() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.video,
        allowMultiple: false,
      );

      if (result != null && result.files.single.path != null) {
        final file = File(result.files.single.path!);
        final fileSize = await file.length();

        // 限制视频大小为 100MB
        if (fileSize > 100 * 1024 * 1024) {
          _showError('视频文件过大，请选择小于 100MB 的视频');
          return;
        }

        setState(() {
          _selectedVideo = file;
        });

        // 初始化视频播放器
        _videoController?.dispose();
        _videoController = VideoPlayerController.file(file)
          ..initialize().then((_) {
            if (mounted) setState(() {});
          });
      }
    } catch (e) {
      _showError('选择视频失败：$e');
    }
  }

  /// 移除视频
  void _removeVideo() {
    _videoController?.dispose();
    _videoController = null;
    setState(() {
      _selectedVideo = null;
      _videoUrl = null;
    });
  }

  /// 上传视频
  Future<String?> _uploadVideo() async {
    if (_selectedVideo == null) return null;

    setState(() => _isUploadingVideo = true);
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          _selectedVideo!.path,
          filename: _selectedVideo!.path.split('/').last,
          contentType: MediaType('video', 'mp4'),
        ),
      });

      final response = await _apiService.post(
        '/api/upload/video',
        data: formData,
      );

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        if (data['code'] == 200 && data['data'] != null) {
          return data['data'] as String;
        }
      }
    } catch (e) {
      debugPrint('上传视频失败: $e');
      _showError('上传视频失败：$e');
    } finally {
      if (mounted) setState(() => _isUploadingVideo = false);
    }
    return null;
  }

  Future<String?> _uploadImage(_ImageData imageData) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromBytes(imageData.bytes,
            filename: imageData.name, contentType: MediaType('image', 'jpeg')),
      });
      final response =
          await _apiService.post('/api/upload/image', data: formData);
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        if (data['code'] == 200 && data['data'] != null)
          return data['data'] as String;
      }
    } catch (e) {
      debugPrint('上传图片失败: $e');
    }
    return null;
  }

  Future<List<String>> _uploadAllImages() async {
    if (_selectedImages.isEmpty) return [];
    setState(() => _isUploadingImages = true);
    final uploadedUrls = <String>[];
    try {
      for (final image in _selectedImages) {
        final url = await _uploadImage(image);
        if (url != null) uploadedUrls.add(url);
      }
    } finally {
      if (mounted) setState(() => _isUploadingImages = false);
    }
    return uploadedUrls;
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.red));
    }
  }

  void _showSuccess(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.green));
    }
  }

  /// 使用 DeepSeek AI 根据用户输入的关键词生成记忆内容
  Future<void> _generateContentWithAI() async {
    final prompt = _aiPromptController.text.trim();
    if (prompt.isEmpty) {
      _showError('请输入关键词或描述，AI 将据此生成内容');
      return;
    }

    setState(() => _isGeneratingContent = true);

    try {
      final response = await _apiService.post(
        '/api/ai/generate',
        data: {
          'prompt': prompt,
          'model': 'deepseek-chat',
          'max_tokens': 800,
          'temperature': 0.7,
        },
      );
      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final data = response.data as Map<String, dynamic>;
        if (data['code'] == 200 && data['data'] != null) {
          final generatedContent = data['data'] as String;
          setState(() {
            _contentController.text = generatedContent;
          });
          _showSuccess('AI 生成成功！');
        } else {
          _showError('生成失败：${data['message'] ?? '未知错误'}');
        }
      } else {
        _showError('AI 生成失败，请稍后重试');
      }
    } catch (e) {
      _showError('AI 生成失败：$e');
    } finally {
      if (mounted) setState(() => _isGeneratingContent = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      // 上传新选择的图片
      var newImageUrls = <String>[];
      if (_selectedImages.isNotEmpty) {
        newImageUrls = await _uploadAllImages();
        if (newImageUrls.length != _selectedImages.length) {
          _showError('部分图片上传失败，请重试');
          return;
        }
      }

      // 合并已有图片和新上传的图片
      final allImages = [..._existingImages, ...newImageUrls];

      // 上传视频
      String? videoUrl;
      if (_selectedVideo != null) {
        videoUrl = await _uploadVideo();
        if (videoUrl == null) {
          _showError('视频上传失败，请重试');
          return;
        }
      }

      final request = CreateMemoryRequest(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
        locationName: _locationNameController.text.trim().isEmpty
            ? null
            : _locationNameController.text.trim(),
        latitude: _selectedLatitude ?? 0.0,
        longitude: _selectedLongitude ?? 0.0,
        images: allImages.isEmpty ? [] : allImages,
        videoUrl: videoUrl ?? _videoUrl,
        yearTag: _yearTag,
        isPublic: _isPublic,
      );

      if (_isEditMode) {
        // 编辑模式：调用更新接口
        final response =
            await MemoryApi().updateMemory(_editingMemory!.id, request);
        if (mounted) {
          if (response.isSuccess) {
            ref.read(memoryListProvider.notifier).refresh();
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('修改成功！')));
            Navigator.pop(context, true); // 返回 true 表示编辑成功
          } else {
            _showError('修改失败：${response.message}');
          }
        }
      } else {
        // 创建模式：调用创建接口
        final response = await MemoryApi().createMemory(request);
        if (mounted) {
          if (response.isSuccess) {
            ref.read(memoryListProvider.notifier).refresh();
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('发布成功！')));
            Navigator.pop(context);
          } else {
            _showError('发布失败：${response.message}');
          }
        }
      }
    } catch (e) {
      _showError(_isEditMode ? '修改失败：$e' : '发布失败：$e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBusy = _isLoading || _isUploadingImages || _isGeneratingContent;

    return Consumer(
      builder: (context, ref, child) {
        final authState = ref.watch(authProvider);
        final isAuthenticated = authState.isAuthenticated;

        // 如果未登录，显示登录提示
        if (!isAuthenticated) {
          return _buildLoginRequired(context);
        }

        return child!;
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_isEditMode ? '编辑记忆' : '发布记忆'),
          actions: [
            TextButton(
              onPressed: isBusy ? null : _submit,
              child: isBusy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(_isEditMode ? '保存修改' : '发布',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              AppSectionCard(
                title: '写下这一刻',
                subtitle: '用标题和正文记录你的城市故事',
                child: Column(
                  children: [
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                          labelText: '标题 *',
                          hintText: '给你的记忆起个标题',
                          prefixIcon: Icon(Icons.title)),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? '请输入标题'
                              : null,
                      maxLength: 100,
                    ),
                    const SizedBox(height: 12),
                    // AI 生成区域（可折叠/展开）
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.deepPurple.shade100),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () =>
                                setState(() => _showAiInput = !_showAiInput),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Icon(Icons.auto_fix_high,
                                      size: 18,
                                      color: Colors.deepPurple.shade600),
                                  const SizedBox(width: 8),
                                  Text(
                                    'AI 辅助生成',
                                    style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.deepPurple.shade700),
                                  ),
                                  const Spacer(),
                                  Icon(
                                    _showAiInput
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                    size: 20,
                                    color: Colors.deepPurple.shade400,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_showAiInput) ...[
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 12),
                              child: Divider(height: 1),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 10, 12, 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _aiPromptController,
                                      textInputAction: TextInputAction.send,
                                      decoration: InputDecoration(
                                        hintText:
                                            '描述你想要的内容，例如：帮我写一段关于南京梧桐大道的记忆...',
                                        hintStyle:
                                            const TextStyle(fontSize: 13),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          borderSide: BorderSide.none,
                                        ),
                                        filled: true,
                                        fillColor: Colors.white,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 10),
                                        isDense: true,
                                      ),
                                      style: const TextStyle(fontSize: 14),
                                      onSubmitted: (_) =>
                                          _generateContentWithAI(),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    height: 38,
                                    child: ElevatedButton(
                                      onPressed: _isGeneratingContent
                                          ? null
                                          : _generateContentWithAI,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.deepPurple,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(20)),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                      ),
                                      child: _isGeneratingContent
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.white))
                                          : const Text('AI 生成',
                                              style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    TextFormField(
                      controller: _contentController,
                      decoration: InputDecoration(
                        labelText: '正文 *',
                        hintText: '记录下你的城市记忆...',
                        prefixIcon: const Icon(Icons.notes),
                        alignLabelWithHint: true,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return '请输入正文';
                        if (value.trim().length < 10) return '正文至少10个字符';
                        return null;
                      },
                      maxLines: 8,
                      maxLength: 2000,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionCard(
                title: '地点与年份',
                subtitle: '让记忆落在具体的城市坐标和时间里',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _locationNameController,
                      decoration: const InputDecoration(
                          labelText: '地点名称',
                          hintText: '例如：天安门广场',
                          prefixIcon: Icon(Icons.place_outlined)),
                      maxLength: 100,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(18)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.location_on,
                                  color: theme.colorScheme.primary),
                              const SizedBox(width: 8),
                              Text('记忆位置',
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700)),
                              const Spacer(),
                              if (_selectedLatitude != null &&
                                  _selectedLongitude != null)
                                TextButton.icon(
                                    onPressed: _clearLocation,
                                    icon: const Icon(Icons.close, size: 16),
                                    label: const Text('清除')),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (_selectedLatitude != null &&
                              _selectedLongitude != null)
                            Text(
                                '已选择：${_selectedLatitude!.toStringAsFixed(6)}, ${_selectedLongitude!.toStringAsFixed(6)}',
                                style: TextStyle(
                                    color: Colors.blue.shade700,
                                    fontWeight: FontWeight.w600))
                          else
                            Text('暂未设置位置，记忆将不会显示在地图上',
                                style:
                                    TextStyle(color: Colors.blueGrey.shade700)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _isLocating
                                      ? null
                                      : _pickLocationFromCurrentPosition,
                                  icon: _isLocating
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(Icons.my_location, size: 18),
                                  label:
                                      Text(_isLocating ? '定位中...' : '使用当前位置'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _clearLocation,
                                  icon: const Icon(Icons.clear, size: 18),
                                  label: const Text('清除位置'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int?>(
                      decoration: const InputDecoration(
                          labelText: '年代标签',
                          prefixIcon: Icon(Icons.calendar_month_outlined)),
                      hint: const Text('选择年代'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('无')),
                        ...List.generate(50, (index) {
                          final year = 1980 + index;
                          return DropdownMenuItem(
                              value: year, child: Text('$year年'));
                        }),
                      ],
                      onChanged: (value) => setState(() => _yearTag = value),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('公开记忆'),
                      subtitle: const Text('关闭后仅自己可见'),
                      value: _isPublic,
                      onChanged: (value) => setState(() => _isPublic = value),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionCard(
                title: '配图',
                subtitle: '图片会让你的城市记忆更生动',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                            child: ElevatedButton.icon(
                                onPressed: _pickImages,
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('相册选择'))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: ElevatedButton.icon(
                                onPressed: _takePhoto,
                                icon: const Icon(Icons.photo_camera_outlined),
                                label: const Text('拍照'))),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('支持多图，单张图片建议不超过 5MB',
                        style: TextStyle(
                            color: Colors.grey.shade600, fontSize: 12)),
                    // 显示已有图片（编辑模式）
                    if (_existingImages.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 96,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _existingImages.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (context, index) => Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.network(
                                  _existingImages[index].startsWith('http')
                                      ? _existingImages[index]
                                      : '${ApiService.baseUrl}${_existingImages[index]}',
                                  width: 96,
                                  height: 96,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Container(
                                    width: 96,
                                    height: 96,
                                    color: Colors.grey.shade300,
                                    child: const Icon(Icons.broken_image),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: GestureDetector(
                                  onTap: () => _removeExistingImage(index),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle),
                                    child: const Icon(Icons.close,
                                        size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    // 显示新选择的图片
                    if (_selectedImages.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 96,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _selectedImages.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 10),
                          itemBuilder: (context, index) => Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Image.memory(
                                    _selectedImages[index].bytes,
                                    width: 96,
                                    height: 96,
                                    fit: BoxFit.cover),
                              ),
                              Positioned(
                                top: 6,
                                right: 6,
                                child: GestureDetector(
                                  onTap: () => _removeImage(index),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle),
                                    child: const Icon(Icons.close,
                                        size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (_isUploadingImages) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 6),
                      Text('正在上传图片...',
                          style: TextStyle(
                              color: theme.colorScheme.primary, fontSize: 12)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _sectionCard(
                title: '视频',
                subtitle: '添加视频让你的记忆更生动（可选，最大 100MB）',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_selectedVideo == null) ...[
                      ElevatedButton.icon(
                        onPressed: _pickVideo,
                        icon: const Icon(Icons.video_library_outlined),
                        label: const Text('选择视频'),
                      ),
                      const SizedBox(height: 8),
                      Text('支持格式：MP4、MOV、AVI、MKV，最大 100MB',
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 12)),
                    ] else ...[
                      // 视频预览
                      Container(
                        width: double.infinity,
                        height: 200,
                        decoration: BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _videoController != null &&
                                _videoController!.value.isInitialized
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: AspectRatio(
                                  aspectRatio:
                                      _videoController!.value.aspectRatio,
                                  child: VideoPlayer(_videoController!),
                                ),
                              )
                            : const Center(
                                child: CircularProgressIndicator(),
                              ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (_videoController != null &&
                              _videoController!.value.isInitialized)
                            IconButton(
                              onPressed: () {
                                setState(() {
                                  if (_videoController!.value.isPlaying) {
                                    _videoController!.pause();
                                  } else {
                                    _videoController!.play();
                                  }
                                });
                              },
                              icon: Icon(
                                _videoController!.value.isPlaying
                                    ? Icons.pause
                                    : Icons.play_arrow,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              _selectedVideo!.path.split('/').last,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _removeVideo,
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: const Text('移除'),
                          ),
                        ],
                      ),
                    ],
                    if (_isUploadingVideo) ...[
                      const SizedBox(height: 14),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 6),
                      Text('正在上传视频...',
                          style: TextStyle(
                              color: theme.colorScheme.primary, fontSize: 12)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isBusy ? null : _submit,
                  child: isBusy
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white)),
                            SizedBox(width: 12),
                            Text('发布中...'),
                          ],
                        )
                      : Text(_isEditMode ? '保存修改' : '发布记忆'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoginRequired(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? '编辑记忆' : '发布记忆'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.lock_outline,
                size: 80,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 24),
              Text(
                '需要登录',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '登录后才能发布记忆',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => context.goLogin(),
                  icon: const Icon(Icons.login),
                  label: const Text('登录 / 注册'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('返回'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionCard(
      {required String title,
      required String subtitle,
      required Widget child}) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: child,
          ),
        ],
      ),
    );
  }
}
