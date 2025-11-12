import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import '../controllers/device_controller.dart';
import '../models/gear_model.dart';

/// 档位控制卡片组件
class GearControlCard extends StatelessWidget {
  const GearControlCard({super.key});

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
          // 标题
          Text(
            '档位控制',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          SizedBox(height: 12.h),
          // 档位列表
          Obx(() => ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.gears.length,
            separatorBuilder: (context, index) => SizedBox(height: 12.h),
            itemBuilder: (context, index) {
              final gear = controller.gears[index];
              return _GearItem(
                gear: gear,
                onModify: () {
                  _showModifyDialog(context, controller, gear);
                },
              );
            },
          )),
        ],
      ),
    );
  }

  /// 显示修改对话框
  void _showModifyDialog(
    BuildContext context,
    DeviceController controller,
    GearModel gear,
  ) {
    int selectedHours = gear.timerHours;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text('修改定时', style: TextStyle(fontSize: 18.sp)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('选择定时时长（小时）', style: TextStyle(fontSize: 14.sp)),
              SizedBox(height: 16.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [1, 2, 4, 6, 8, 12, 24].map((hours) {
                  final isSelected = selectedHours == hours;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedHours = hours;
                      });
                    },
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? const Color(0xFF2196F3) 
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8.r),
                        border: Border.all(
                          color: isSelected 
                              ? const Color(0xFF2196F3) 
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: Text(
                        '$hours小时',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('取消', style: TextStyle(fontSize: 14.sp)),
            ),
            TextButton(
              onPressed: () {
                controller.updateGearTimer(gear.number, selectedHours);
                Navigator.of(context).pop();
                Get.snackbar('提示', '定时已修改为${selectedHours}小时');
              },
              child: Text('确定', style: TextStyle(fontSize: 14.sp)),
            ),
          ],
        ),
      ),
    );
  }
}

/// 档位项组件
class _GearItem extends StatelessWidget {
  final GearModel gear;
  final VoidCallback onModify;

  const _GearItem({
    required this.gear,
    required this.onModify,
  });

  /// 获取颜色
  Color _getColor(String colorName) {
    switch (colorName) {
      case 'green':
        return const Color(0xFF4CAF50);
      case 'yellow':
        return const Color(0xFFFFC107);
      case 'white':
        return Colors.grey.shade400;
      default:
        return Colors.grey;
    }
  }

  /// 获取背景颜色
  Color _getBackgroundColor(String colorName) {
    switch (colorName) {
      case 'green':
        return const Color(0xFFE8F5E9);
      case 'yellow':
        return const Color(0xFFFFF9C4);
      case 'white':
        return Colors.white;
      default:
        return Colors.grey.shade50;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _getColor(gear.color);
    final backgroundColor = _getBackgroundColor(gear.color);
    
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(
          color: gear.isSelected ? color : Colors.transparent,
          width: gear.isSelected ? 2 : 0,
        ),
      ),
      child: Row(
        children: [
          // 档位编号圆圈
          Container(
            width: 32.w,
            height: 32.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
            ),
            child: Center(
              child: Text(
                '${gear.number}',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          // 档位名称和定时信息
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gear.name,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '当前定时: ${gear.timerHours}小时',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          // 修改按钮
          OutlinedButton(
            onPressed: onModify,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF2196F3)),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
            child: Text(
              '修改',
              style: TextStyle(
                fontSize: 14.sp,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

