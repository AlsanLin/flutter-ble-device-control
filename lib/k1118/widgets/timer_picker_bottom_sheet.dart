import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Bottom sheet timer picker
class TimerPickerBottomSheet extends StatefulWidget {
  /// Currently selected hours
  final int initialHours;

  /// Minimum hours
  final int minHours;

  /// Maximum hours
  final int maxHours;

  /// Confirm callback
  final Function(int hours) onConfirm;

  /// Cancel callback (optional; tap outside to dismiss)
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
    // Generate hours list
    _hoursList = List.generate(
      widget.maxHours - widget.minHours + 1,
      (index) => widget.minHours + index,
    );
  }

  /// Handles item tap
  void _handleItemTap(int hours) {
    // Execute callback
    widget.onConfirm(hours);
    // Close sheet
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
          // Time picker list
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
                          '$hoursHours',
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
