import 'package:flutter/material.dart';
import 'package:flutter_blue/flutter_blue.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../main_realmega.dart';
import '../realmega/running_log_manager.dart';
import 'pages/device_control_page.dart';

/// K11-18 应用主入口
class K1118App extends StatelessWidget {
  const K1118App({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      // 设计稿的宽度和高度，单位：dp
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return GetMaterialApp(
          title: 'K11-18',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            primarySwatch: Colors.blue,
            useMaterial3: true,
          ),
          // home: const DeviceControlPage(),
          home: StreamBuilder<BluetoothState>(
              stream: Stream.periodic(Duration(seconds: 5)).asyncExpand((event) {
                Stream<BluetoothState> state = FlutterBlue.instance.state;
                RunningLogManager.instance.addLog('请求蓝牙权限...');
                return state;
              }),
              initialData: BluetoothState.on,
              builder: (c, snapshot) {
                final state = snapshot.data!;
                if (state == BluetoothState.on) {
                  return DeviceControlPage();
                }
                return BluetoothOffScreen(state: state,);
              }),
        );
      },
    );
  }
}

