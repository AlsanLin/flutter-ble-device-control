import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// 底部弹窗时间选择器
class TimerPickerBottomSheet extends StatefulWidget {
  /// 当前选中的小时数
  final int initialHours;

  /// 最小小时数
  final int minHours;

  /// 最大小时数
  final int maxHours;

  /// 确认回调
  final Function(int hours) onConfirm;

  /// 取消回调（可选，可通过点击外部区域关闭）
  final VoidCallback? onCancel;

  const TimerPickerBottomSheet({
    super.key,
    required this.initialHours,
    required this.minHours,
    required this.maxHours,
    required this.onConfirm,
    this.onCancel,
  });

  @override
  State<TimerPickerBottomSheet> createState() => _TimerPickerBottomSheetState();
}

class _TimerPickerBottomSheetState extends State<TimerPickerBottomSheet> {
  late int _selectedHours;
  late List<int> _hoursList;

  @override
  void initState() {
    super.initState();
    _selectedHours = widget.initialHours;
    // 生成小时列表
    _hoursList = List.generate(
      widget.maxHours - widget.minHours + 1,
      (index) => widget.minHours + index,
    );
  }

  /// 处理项点击
  void _handleItemTap(int hours) {
    // 执行回调
    widget.onConfirm(hours);
    // 关闭弹窗
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 12.h,
        bottom: MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.r),
          topRight: Radius.circular(20.r),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 时间选择列表
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _hoursList.length,
              itemBuilder: (context, index) {
                final hours = _hoursList[index];
                final isSelected = hours == _selectedHours;

                return InkWell(
                  onTap: () => _handleItemTap(hours),
                  child: Container(
                    height: 42.h,
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF2196F3).withOpacity(0.1)
                          : Colors.transparent,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$hours小时',
                          style: TextStyle(
                            fontSize: 16.sp,
                            color: isSelected
                                ? const Color(0xFF2196F3)
                                : Colors.black87,
                            fontWeight: isSelected
                                ? FontWeight.w500
                                : FontWeight.normal,
                          ),
                        ),
                        if (isSelected)
                          Icon(
                            Icons.check,
                            color: const Color(0xFF2196F3),
                            size: 20.sp,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
