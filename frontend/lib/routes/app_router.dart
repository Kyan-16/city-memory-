import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../models/memory.dart';
import '../screens/login_screen.dart';
import '../screens/main_screen.dart';
import '../screens/register_screen.dart';
import '../screens/memory_detail_screen.dart';
import '../screens/create_memory_screen.dart';
import '../screens/map_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/my_memories_screen.dart';
import '../screens/my_likes_screen.dart';
import '../screens/my_comments_screen.dart';

/// 应用路由配置
class AppRouter {
  // 路由路径常量
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String memoryDetail = '/memory/:id';
  static const String createMemory = '/create-memory';
  static const String map = '/map';
  static const String profile = '/profile';
  static const String myMemories = '/my-memories';
  static const String myLikes = '/my-likes';
  static const String myComments = '/my-comments';

  /// 创建 GoRouter 实例
  static GoRouter createRouter() {
    return GoRouter(
      initialLocation: home,
      debugLogDiagnostics: true,
      routes: [
        // 首页（包含底部导航栏）
        GoRoute(path: home, builder: (context, state) => const MainScreen()),
        // 登录页
        GoRoute(path: login, builder: (context, state) => const LoginScreen()),
        // 注册页
        GoRoute(
          path: register,
          builder: (context, state) => const RegisterScreen(),
        ),
        // 记忆详情页
        GoRoute(
          path: memoryDetail,
          builder: (context, state) {
            final memoryId = int.parse(state.pathParameters['id']!);
            return MemoryDetailScreen(memoryId: memoryId);
          },
        ),
        // 创建/编辑记忆页
        GoRoute(
          path: createMemory,
          builder: (context, state) {
            final memory = state.extra as Memory?;
            return CreateMemoryScreen(memory: memory);
          },
        ),
        // 地图页
        GoRoute(path: map, builder: (context, state) => const MapScreen()),
        // 个人中心页
        GoRoute(
          path: profile,
          builder: (context, state) => const ProfileScreen(),
        ),
        // 我的记忆页
        GoRoute(
          path: myMemories,
          builder: (context, state) => const MyMemoriesScreen(),
        ),
        // 我的点赞页
        GoRoute(
          path: myLikes,
          builder: (context, state) => const MyLikesScreen(),
        ),
        // 我的评论页
        GoRoute(
          path: myComments,
          builder: (context, state) => const MyCommentsScreen(),
        ),
      ],
      // 错误页面
      errorBuilder: (context, state) =>
          Scaffold(body: Center(child: Text('页面未找到: ${state.uri.path}'))),
    );
  }
}

/// 路由扩展方法
extension GoRouterExtension on BuildContext {
  /// 跳转到首页
  void goHome() => GoRouter.of(this).go(AppRouter.home);

  /// 跳转到首页并携带筛选参数
  void goHomeWithFilter({String? city, int? decade}) {
    final queryParams = <String, String>{};
    if (city != null) queryParams['city'] = city;
    if (decade != null) queryParams['decade'] = decade.toString();

    final uri = Uri(
        path: AppRouter.home,
        queryParameters: queryParams.isEmpty ? null : queryParams);
    GoRouter.of(this).go(uri.toString());
  }

  /// 跳转到登录页
  void goLogin() => GoRouter.of(this).go(AppRouter.login);

  /// 跳转到注册页
  void goRegister() => GoRouter.of(this).go(AppRouter.register);

  /// 跳转到记忆详情页
  void goMemoryDetail(int id) => GoRouter.of(this).go('/memory/$id');

  /// 跳转到创建记忆页
  void goCreateMemory() => GoRouter.of(this).push(AppRouter.createMemory);

  /// 跳转到编辑记忆页
  Future<bool?> pushEditMemory(Memory memory) => GoRouter.of(this).push<bool>(
        AppRouter.createMemory,
        extra: memory,
      );

  /// 跳转到地图页
  void goMap() => GoRouter.of(this).go(AppRouter.map);

  /// 跳转到个人中心页
  void goProfile() => GoRouter.of(this).go(AppRouter.profile);

  /// 跳转到我的记忆页
  void goMyMemories() => GoRouter.of(this).push(AppRouter.myMemories);

  /// 跳转到我的点赞页
  void goMyLikes() => GoRouter.of(this).push(AppRouter.myLikes);

  /// 跳转到我的评论页
  void goMyComments() => GoRouter.of(this).push(AppRouter.myComments);

  /// 返回上一页
  void goBack() => GoRouter.of(this).pop();
}
