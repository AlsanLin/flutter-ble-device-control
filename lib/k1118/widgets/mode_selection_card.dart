import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/device_controller.dart';
import '../models/mode_model.dart';

/// 模式选择卡片组件
class ModeSelectionCard extends StatelessWidget {
  const ModeSelectionCard({super.key});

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 模式切换开关
          Obx(() => Row(
            children: [
              Expanded(
                child: _ModeToggleButton(
                  title: '驱蚊模式',
                  isSelected: controller.currentMode.value.currentMode == ModeType.mosquitoRepellent,
                  onTap: () => controller.switchMode(ModeType.mosquitoRepellent),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: _ModeToggleButton(
                  title: '香氛模式',
                  isSelected: controller.currentMode.value.currentMode == ModeType.aroma,
                  onTap: () => controller.switchMode(ModeType.aroma),
                ),
              ),
            ],
          )),
          // 驱蚊子模式选项（仅在驱蚊模式下显示）
          Obx(() => controller.currentMode.value.currentMode == ModeType.mosquitoRepellent
              ? Padding(
                  padding: EdgeInsets.only(top: 16.h),
                  child: Column(
                    children: [
                      _SubModeItem(
                        title: '正常驱蚊',
                        description: '功能简介功能简介功能简介功能简介',
                        isSelected: controller.currentMode.value.mosquitoSubMode == MosquitoSubMode.normal,
                        onTap: () => controller.switchMosquitoSubMode(MosquitoSubMode.normal),
                      ),
                      SizedBox(height: 12.h),
                      _SubModeItem(
                        title: '强力驱蚊',
                        description: '功能简介功能简介功能简介功能简介功能简介',
                        isSelected: controller.currentMode.value.mosquitoSubMode == MosquitoSubMode.strong,
                        onTap: () => controller.switchMosquitoSubMode(MosquitoSubMode.strong),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink()),
          // 香氛子模式选项（仅在香氛模式下显示）
          Obx(() => controller.currentMode.value.currentMode == ModeType.aroma
              ? Padding(
                  padding: EdgeInsets.only(top: 16.h),
                  child: Column(
                    children: [
                      _SubModeItem(
                        title: '提神',
                        description: '功能简介功能简介功能简介功能简介',
                        isSelected: controller.currentMode.value.aromaSubMode == AromaSubMode.refreshing,
                        onTap: () => controller.switchAromaSubMode(AromaSubMode.refreshing),
                      ),
                      SizedBox(height: 12.h),
                      _SubModeItem(
                        title: '安眠',
                        description: '功能简介功能简介功能简介功能简介功能简介',
                        isSelected: controller.currentMode.value.aromaSubMode == AromaSubMode.sleep,
                        onTap: () => controller.switchAromaSubMode(AromaSubMode.sleep),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink()),
        ],
      ),
    );
  }
}

/// 模式切换按钮
class _ModeToggleButton extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _ModeToggleButton({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2196F3) : Colors.white,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: isSelected ? const Color(0xFF2196F3) : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w500,
              color: isSelected ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
    );
  }
}

/// 子模式选项项
class _SubModeItem extends StatelessWidget {
  final String title;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;

  const _SubModeItem({
    required this.title,
    required this.description,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(
            color: isSelected ? const Color(0xFF4CAF50) : Colors.transparent,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12.w),
            // 选中指示器
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF4CAF50) : Colors.grey.shade400,
                  width: 2,
                ),
                color: isSelected ? const Color(0xFF4CAF50) : Colors.transparent,
              ),
              child: isSelected
                  ? Icon(
                      Icons.check,
                      size: 14.sp,
                      color: Colors.white,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

