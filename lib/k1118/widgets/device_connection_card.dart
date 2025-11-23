import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/device_controller.dart';

/// 设备连接卡片组件
class DeviceConnectionCard extends StatelessWidget {
  const DeviceConnectionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<DeviceController>();
    
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // 设备图标
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: const Color(0xFFF5F5F5),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Obx(() => Icon(
              controller.isConnected.value ?
              Icons.bluetooth_connected : Icons.bluetooth,
              size: 24.sp,
              color: const Color(0xFF2196F3),
            ),
          )),
          SizedBox(width: 12.w),
          // 设备名称和连接状态
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Obx(() => Text(
                  controller.deviceName.value,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                )),
                SizedBox(height: 4.h),
                Obx(() => Text(
                  controller.isConnected.value ? '已连接' : '未连接',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: controller.isConnected.value 
                        ? const Color(0xFF4CAF50) 
                        : Colors.grey,
                  ),
                )),
              ],
            ),
          ),
          // 连接/断开按钮
          Obx(() => OutlinedButton(
            onPressed: () {
              if (controller.isConnected.value) {
                controller.disconnect();
              } else {
                controller.connect();
              }
            },
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF2196F3)),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              controller.isConnected.value ? '断开' : '连接',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.black87,
              ),
            ),
          )),
        ],
      ),
    );
  }
}

