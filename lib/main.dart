import 'package:all_in_one/controller/apps_controller.dart';
import 'package:all_in_one/controller/routine_controller.dart';
import 'package:all_in_one/pages/add_routine.dart';
import 'package:all_in_one/pages/homepage.dart';
import 'package:all_in_one/pages/import_routine.dart';
import 'package:all_in_one/pages/routine.dart';
import 'package:all_in_one/theme/app_theme.dart';
import 'package:all_in_one/theme/theme_controller.dart';
import 'package:url_strategy/url_strategy.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

void main() {
  setPathUrlStrategy();
  Get.put(ThemeController());
  Get.put(AppsController());
  Get.put(RoutineController());
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      initialRoute: "/",
      getPages: [
        GetPage(name: "/", page: () => const Homepage()),
        GetPage(name: "/routine", page: () => const Routine()),
        GetPage(name: "/routine/addroutine", page: () => const AddRoutine()),
        GetPage(name: "/routine/import", page: () => const ImportRoutinePage()),
      ],
    );
  }
}
