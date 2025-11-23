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
          // 顶部模式切换（驱蚊模式/香氛模式）
          Obx(() => _ModeSegmentedControl(
                selectedMode: controller.currentMode.value.currentMode,
                onModeChanged: (mode) {
                  controller.switchMode(mode);
                },
              )),
          SizedBox(height: 16.h),
          // 根据选中的模式显示对应的子模式选项
          Obx(() {
            final currentMode = controller.currentMode.value.currentMode;

            if (currentMode == ModeType.mosquitoRepellent) {
              // 驱蚊模式：显示正常驱蚊和强力驱蚊
              return Column(
                children: [
                  _SubModeItem(
                    title: '正常驱蚊',
                    description: '温和驱蚊，适合日常使用，有效驱赶蚊虫',
                    isSelected: controller.currentMode.value.mosquitoSubMode ==
                        MosquitoSubMode.normal,
                    onTap: () => controller.switchSubMode('normal'),
                  ),
                  SizedBox(height: 12.h),
                  _SubModeItem(
                    title: '强力驱蚊',
                    description: '高效驱蚊，适合蚊虫较多的环境，驱蚊效果更强',
                    isSelected: controller.currentMode.value.mosquitoSubMode ==
                        MosquitoSubMode.strong,
                    onTap: () => controller.switchSubMode('strong'),
                  ),
                ],
              );
            } else if (currentMode == ModeType.aroma) {
              // 香氛模式：显示提神和安眠
              return Column(
                children: [
                  _SubModeItem(
                    title: '提神',
                    description: '清新香氛，提神醒脑，适合工作学习时使用',
                    isSelected: controller.currentMode.value.aromaSubMode ==
                        AromaSubMode.refreshing,
                    onTap: () => controller.switchSubMode('refreshing'),
                  ),
                  SizedBox(height: 12.h),
                  _SubModeItem(
                    title: '安眠',
                    description: '舒缓香氛，放松身心，有助于改善睡眠质量',
                    isSelected: controller.currentMode.value.aromaSubMode ==
                        AromaSubMode.sleep,
                    onTap: () => controller.switchSubMode('sleep'),
                  ),
                ],
              );
            } else {
              // 其他模式：显示功能开发中提示
              return Container(
                padding: EdgeInsets.symmetric(vertical: 64.h),
                child: Center(
                  child: Text(
                    '功能开发中，敬请期待',
                    style: TextStyle(
                      fontSize: 14.sp,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
              );
            }
          }),
        ],
      ),
    );
  }
}

/// 模式分段控制器（驱蚊模式/香氛模式/其他模式）
class _ModeSegmentedControl extends StatelessWidget {
  final ModeType selectedMode;
  final Function(ModeType) onModeChanged;

  const _ModeSegmentedControl({
    required this.selectedMode,
    required this.onModeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isMosquitoSelected = selectedMode == ModeType.mosquitoRepellent;
    final isAromaSelected = selectedMode == ModeType.aroma;
    final isOtherSelected = selectedMode == ModeType.other;

    return Container(
      child: Row(
        children: [
          Container(
            width: 30.w,
          ),
          // 驱蚊模式按钮
          Expanded(
            child: GestureDetector(
              onTap: () => onModeChanged(ModeType.mosquitoRepellent),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                decoration: BoxDecoration(
                  color: isMosquitoSelected
                      ? const Color(0xFF2196F3)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(8.r),
                    bottomLeft: Radius.circular(8.r),
                  ),
                ),
                child: Center(
                  child: Text(
                    '驱蚊模式',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      color: isMosquitoSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // 香氛模式按钮
          Expanded(
            child: GestureDetector(
              onTap: () => onModeChanged(ModeType.aroma),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                decoration: BoxDecoration(
                  color: isAromaSelected
                      ? const Color(0xFF2196F3)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.zero,
                ),
                child: Center(
                  child: Text(
                    '香氛模式',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      color: isAromaSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // 其他模式按钮
          Expanded(
            child: GestureDetector(
              onTap: () => onModeChanged(ModeType.other),
              child: Container(
                padding: EdgeInsets.symmetric(vertical: 12.h),
                decoration: BoxDecoration(
                  color: isOtherSelected
                      ? const Color(0xFF2196F3)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(8.r),
                    bottomRight: Radius.circular(8.r),
                  ),
                ),
                child: Center(
                  child: Text(
                    '其他模式',
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w500,
                      color: isOtherSelected ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Container(
            width: 30.w,
          ),
        ],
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
            // 选中指示器（绿色圆形单选按钮）
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF4CAF50)
                      : Colors.grey.shade400,
                  width: 2,
                ),
                color:
                    isSelected ? const Color(0xFF4CAF50) : Colors.transparent,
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
