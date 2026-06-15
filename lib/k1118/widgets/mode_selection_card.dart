import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/device_controller.dart';
import '../models/mode_model.dart';

/// Mode selection card widget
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
          // Top mode switch (Mosquito Repellent / Aroma Diffuser)
          Obx(() => _ModeSegmentedControl(
                selectedMode: controller.currentMode.value.currentMode,
                onModeChanged: (mode) {
                  controller.switchMode(mode);
                },
              )),
          SizedBox(height: 16.h),
          // Show sub-mode options based on selected mode
          Obx(() {
            final currentMode = controller.currentMode.value.currentMode;

            if (currentMode == ModeType.mosquitoRepellent) {
              // Mosquito Repellent: show Normal / Strong
              return Column(
                children: [
                  _SubModeItem(
                    title: 'Normal Repellent',
                    description: 'Gentle repellent for daily use, effectively keeps mosquitoes away',
                    isSelected: controller.currentMode.value.mosquitoSubMode ==
                        MosquitoSubMode.normal,
                    onTap: () => controller.switchSubMode('normal'),
                  ),
                  SizedBox(height: 12.h),
                  _SubModeItem(
                    title: 'Strong Repellent',
                    description: 'Powerful repellent for mosquito-heavy environments',
                    isSelected: controller.currentMode.value.mosquitoSubMode ==
                        MosquitoSubMode.strong,
                    onTap: () => controller.switchSubMode('strong'),
                  ),
                ],
              );
            } else if (currentMode == ModeType.aroma) {
              // Aroma Diffuser: show Refreshing / Sleep
              return Column(
                children: [
                  _SubModeItem(
                    title: 'Refreshing',
                    description: 'Fresh scent to energize, ideal for work and study',
                    isSelected: controller.currentMode.value.aromaSubMode ==
                        AromaSubMode.refreshing,
                    onTap: () => controller.switchSubMode('refreshing'),
                  ),
                  SizedBox(height: 12.h),
                  _SubModeItem(
                    title: 'Sleep',
                    description: 'Soothing scent to relax, helps improve sleep quality',
                    isSelected: controller.currentMode.value.aromaSubMode ==
                        AromaSubMode.sleep,
                    onTap: () => controller.switchSubMode('sleep'),
                  ),
                ],
              );
            } else {
              // Other: show under-development notice
              return Container(
                padding: EdgeInsets.symmetric(vertical: 64.h),
                child: Center(
                  child: Text(
                    'Feature under development, stay tuned',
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

/// Segmented mode controller (Mosquito / Aroma / Other)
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
          // Mosquito Repellent button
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
                    'Mosquito Repellent',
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
          // Aroma Diffuser button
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
                    'Aroma Diffuser',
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
          // Other button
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
                    'Other',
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

/// Sub-mode option item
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
            // Selection indicator (green circular radio)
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
