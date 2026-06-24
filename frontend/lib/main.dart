import 'package:flutter/material.dart';
import 'package:flutter_baidu_mapapi_base/flutter_baidu_mapapi_base.dart'
    show BMFMapSDK, BMF_COORD_TYPE;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_service.dart';
import 'routes/app_router.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ApiService().init();

  // 初始化百度地图 SDK - 使用安卓应用 AK
  // 注意：setAgreePrivacy 必须在 runApp 之前调用，且不能加 await
  BMFMapSDK.setAgreePrivacy(true);

  // 添加调试日志
  debugPrint('初始化百度地图 SDK...');
  debugPrint('使用 AK: qNJq5M1REaWqQWZi6mu3ndXK2ZmnCytL');

  BMFMapSDK.setApiKeyAndCoordType(
    'qNJq5M1REaWqQWZi6mu3ndXK2ZmnCytL',
    BMF_COORD_TYPE.BD09LL,
  );

  debugPrint('百度地图 SDK 初始化完成');

  runApp(
    const ProviderScope(
      child: CityMemoryApp(),
    ),
  );
}

class CityMemoryApp extends StatelessWidget {
  const CityMemoryApp({super.key});

  @override
  Widget build(BuildContext context) {
    final router = AppRouter.createRouter();

    return MaterialApp.router(
      title: '城市记忆',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppTheme.primary,
          brightness: Brightness.dark,
        ),
        fontFamily: 'NotoSansSC',
      ),
      themeMode: ThemeMode.light,
      routerConfig: router,
    );
  }
}
