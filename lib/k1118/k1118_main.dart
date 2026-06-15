import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:k1118/device_control_page.dart';
import 'package:k1118/settings_page.dart';
import 'controllers/device_controller.dart';
import '../../realmega/running_log_manager.dart';

/// K11-18 app entry widget.
class K1118App extends StatelessWidget {
  const K1118App({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      // Design draft dimensions in dp
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, child) {
        return GetMaterialApp(
          title: 'K11-18',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            scaffoldBackgroundColor: const Color(0xFFF5F5F5),
            primarySwatch: Colors.blue,
            useMaterial3: true,
          ),
          initialRoute: '/device_control',
          getPages: [
            GetPage(
              name: '/device_control',
              page: () => const DeviceControlPage(),
              binding: BindingsBuilder(() {
                Get.put(DeviceController());
              }),
            ),
            GetPage(
              name: '/settings',
              page: () => const SettingsPage(),
            ),
          ],
        );
      },
    );
  }
}

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  RunningLogManager.instance.addLog('Requesting Bluetooth permission...');
  runApp(const K1118App());
}