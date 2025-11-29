import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/device_controller.dart';
import '../widgets/device_connection_card.dart';
import '../widgets/hexagon_icon.dart';
import '../widgets/mode_selection_card.dart';
import '../widgets/gear_control_card.dart';

/// 设备控制主页面
class DeviceControlPage extends StatelessWidget {
  const DeviceControlPage({super.key});

  @override
  Widget build(BuildContext context) {
    // 初始化控制器
    final controller = Get.put(DeviceController());

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        // 顶部标题栏
        title: _buildHeader(controller),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // 内容区域
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // 顶部间距
                    SizedBox(height: 10.h),
                    // 设备连接卡片
                    const DeviceConnectionCard(),
                    // 模式选择卡片
                    const ModeSelectionCard(),
                    // 档位控制卡片
                    const GearControlCard(),
                    // 底部间距
                    SizedBox(height: 20.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 构建顶部标题栏
  Widget _buildHeader(DeviceController controller) {
    return Container(
      width: double.infinity,
      // padding: EdgeInsets.symmetric(horizontal: 0.w, vertical: 16.h),
      // decoration: BoxDecoration(
        // color: Colors.white,
        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withOpacity(0.05),
        //     blurRadius: 4,
        //     offset: const Offset(0, 2),
        //   ),
        // ],
      // ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 设备型号（居中）
          Text(
            'K11-18',
            style: TextStyle(
              fontSize: 20.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          // 设置按钮（右侧）
          Positioned(
            right: 0,
            child: GestureDetector(
              onTap: () => controller.openSettings(),
              child: Container(
                width: 40.w,
                height: 40.w,
                // decoration: BoxDecoration(
                //   shape: BoxShape.circle,
                //   color: Colors.grey.shade100,
                // ),
                child: Icon(
                  Icons.settings_outlined,
                  size: 30,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
