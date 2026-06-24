import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/auth_api.dart';
import '../api/api_service.dart';
import '../models/auth.dart';
import '../models/user.dart';

/// 认证状态类
class AuthState {
  final User? user;
  final bool isLoading;
  final String? error;
  final bool isAuthenticated;

  AuthState({
    this.user,
    this.isLoading = false,
    this.error,
    this.isAuthenticated = false,
  });

  AuthState copyWith({
    User? user,
    bool? isLoading,
    String? error,
    bool? isAuthenticated,
  }) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

/// 认证状态 Notifier
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthApi _authApi = AuthApi();
  final ApiService _apiService = ApiService();

  AuthNotifier() : super(AuthState()) {
    // 默认以游客模式进入，不自动恢复登录状态
    // 如需恢复自动登录，取消下面这行的注释
    // checkAuthStatus();
  }

  /// 检查认证状态
  /// 注意：此方法默认不在启动时调用，需要手动触发
  Future<void> checkAuthStatus() async {
    final isLoggedIn = await _authApi.isLoggedIn();
    if (isLoggedIn) {
      // 获取当前用户信息
      await refreshUserInfo();
    }
  }

  /// 刷新用户信息
  Future<void> refreshUserInfo() async {
    final response = await _authApi.getCurrentUser();
    if (response.isSuccess && response.data != null) {
      final user = response.data!;
      // 添加日志：记录当前登录用户和获取到的用户信息
      debugPrint(
          '刷新用户信息: 当前用户ID=${state.user?.id}, 用户名=${state.user?.username}');
      debugPrint(
          '获取到用户: ID=${user.id}, 用户名=${user.username}, 头像=${user.avatarUrl}');
      state = state.copyWith(
        user: user,
        isAuthenticated: true,
      );
      // 同步更新头像缓存
      if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
        await _apiService.saveUserAvatar(user.avatarUrl!);
      }
    } else {
      debugPrint('刷新用户信息失败: ${response.message}');
    }
  }

  /// 从 JSON 数据更新用户信息（用于头像上传等场景）
  Future<void> updateUserFromJson(Map<String, dynamic> json) async {
    try {
      final user = User.fromJson(json);
      state = state.copyWith(
        user: user,
        isAuthenticated: true,
      );
      // 同步更新头像缓存
      if (user.avatarUrl != null && user.avatarUrl!.isNotEmpty) {
        await _apiService.saveUserAvatar(user.avatarUrl!);
      }
    } catch (e) {
      // 如果解析失败，回退到刷新用户信息
      await refreshUserInfo();
    }
  }

  /// 登录
  Future<bool> login(String username, String password) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final request = LoginRequest(
        username: username,
        password: password,
      );

      final response = await _authApi.login(request);

      if (response.isSuccess && response.data != null) {
        // 登录成功后，立即刷新用户信息以获取统计数据
        await refreshUserInfo();
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          error: null,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.message,
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: '登录失败: $e',
      );
      return false;
    }
  }

  /// 注册
  Future<bool> register(String username, String email, String password) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final request = RegisterRequest(
        username: username,
        email: email,
        password: password,
      );

      final response = await _authApi.register(request);

      if (response.isSuccess && response.data != null) {
        // 注册成功后，立即刷新用户信息以获取统计数据
        await refreshUserInfo();
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          error: null,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.message,
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: '注册失败: $e',
      );
      return false;
    }
  }

  /// 退出登录
  Future<void> logout() async {
    await _authApi.logout();
    await _apiService.clearUserAvatar();
    state = AuthState();
  }

  /// 清除错误
  void clearError() {
    state = state.copyWith(error: null);
  }
}

/// 认证 Provider
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
