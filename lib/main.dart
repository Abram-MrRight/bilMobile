import 'package:bilSend/core/bindings/initial_binding.dart';
import 'package:bilSend/core/theme/app_theme.dart';
import 'package:bilSend/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/routing/app_pages.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  final ThemeController themeController = Get.put(ThemeController());

  MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      return GetMaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeController.themeMode,
        debugShowCheckedModeBanner: false,
        initialBinding: InitialBinding(),
        initialRoute: Routes.SPLASH,
        getPages: AppPages.routes,
      );
    });
  }
}
