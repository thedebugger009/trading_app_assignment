import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'controllers/app_controller.dart';
import 'core/app_theme.dart';
import 'services/portfolio_store.dart';
import 'views/splash/splash_view.dart';

/// Application composition root. It wires repositories to controllers and then
/// hands control to the view layer.
///
/// The feed speed is switched at runtime from the Market screen; the defaults
/// live in `MarketFeed.normalTps` / `MarketFeed.stressTps`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final portfolioStore = await PortfolioStore.open();
  Get.put(AppController(store: portfolioStore), permanent: true);
  runApp(const MeridianApp());
}

class MeridianApp extends GetView<AppController> {
  const MeridianApp({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final dark = controller.isDarkMode.value;
    AppPalette.isDark = dark;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: AppColors.surface,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      ),
    );
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Meridian Trade',
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: const SplashView(),
    );
  });
}
