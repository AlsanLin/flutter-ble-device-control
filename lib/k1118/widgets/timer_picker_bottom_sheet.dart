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

  /// 取消回调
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
  late ScrollController _scrollController;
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
    // 计算初始滚动位置
    final initialIndex = _hoursList.indexOf(_selectedHours);
    final itemHeight = 50.h.toDouble();
    _scrollController = ScrollController(
      initialScrollOffset: initialIndex >= 0 ? initialIndex * itemHeight : 0.0,
    );

    // 延迟滚动到初始位置
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        final targetOffset =
            initialIndex >= 0 ? initialIndex * itemHeight : 0.0;
        _scrollController.animateTo(
          targetOffset,
          duration: const Duration(milliseconds: 100),
          curve: Curves.easeOut,
        );
      }
    });

    // 添加滚动监听，自动选中中间位置的项
    _scrollController.addListener(_onScroll);
  }

  /// 滚动监听
  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final itemHeight = 50.h.toDouble();
    final scrollOffset = _scrollController.offset;
    final centerOffset = 100.h.toDouble(); // 中间位置偏移

    // 计算最接近中间位置的索引
    final targetIndex = ((scrollOffset + centerOffset) / itemHeight).round();

    if (targetIndex >= 0 && targetIndex < _hoursList.length) {
      final newSelectedHours = _hoursList[targetIndex];
      if (newSelectedHours != _selectedHours) {
        setState(() {
          _selectedHours = newSelectedHours;
        });
      }
    }
  }

  /// 吸附到最近的项
  void _snapToNearestItem() {
    if (!_scrollController.hasClients) return;

    final itemHeight = 50.h.toDouble();
    final scrollOffset = _scrollController.offset;
    final centerOffset = 100.h.toDouble();

    // 计算最接近中间位置的索引
    final targetIndex = ((scrollOffset + centerOffset) / itemHeight)
        .round()
        .clamp(0, _hoursList.length - 1);
    final targetOffset = targetIndex * itemHeight;

    // 吸附到目标位置
    _scrollController.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );

    // 更新选中项
    setState(() {
      _selectedHours = _hoursList[targetIndex];
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 300.h,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20.r),
          topRight: Radius.circular(20.r),
        ),
      ),
      child: Column(
        children: [
          // 顶部操作栏
          _buildTopBar(),
          // 分隔线
          Divider(height: 1, color: Colors.grey.shade200),
          // 时间选择器
          Expanded(
            child: _buildPicker(),
          ),
        ],
      ),
    );
  }

  /// 构建顶部操作栏
  Widget _buildTopBar() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // 取消按钮
          GestureDetector(
            onTap: () {
              widget.onCancel?.call();
              Navigator.of(context).pop();
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '取消',
                  style: TextStyle(
                    fontSize: 16.sp,
                    color: const Color(0xFF2196F3),
                    fontWeight: FontWeight.w500,
                  ),
                )
              ],
            ),
          ),
          // 确认按钮
          GestureDetector(
            onTap: () {
              // 先执行回调，让调用者决定是否关闭弹窗
              widget.onConfirm(_selectedHours);
              // 如果弹窗还在，则关闭它
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).pop();
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '确认',
                  style: TextStyle(
                    fontSize: 16.sp,
                    color: const Color(0xFF2196F3),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 构建选择器
  Widget _buildPicker() {
    return Stack(
      children: [
        // 滚动列表
        NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            // 滚动结束时自动吸附
            if (notification is ScrollEndNotification) {
              _snapToNearestItem();
            }
            return false;
          },
          child: ListView.builder(
            controller: _scrollController,
            itemCount: _hoursList.length,
            itemExtent: 50.h,
            padding: EdgeInsets.symmetric(vertical: 100.h),
            itemBuilder: (context, index) {
              final hours = _hoursList[index];
              final isSelected = hours == _selectedHours;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedHours = hours;
                  });
                  // 滚动到选中项
                  final itemHeight = 50.h.toDouble();
                  _scrollController.animateTo(
                    index * itemHeight,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                  );
                },
                child: Container(
                  height: 50.h,
                  alignment: Alignment.center,
                  child: Text(
                    '$hours小时',
                    style: TextStyle(
                      fontSize: 16.sp,
                      color: Colors.black87,
                      fontWeight:
                          isSelected ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        // 选中指示线（固定在中间位置）
        Positioned(
          top: 100.h,
          left: 0,
          right: 0,
          child: Container(
            height: 50.h,
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.grey.shade300, width: 1),
                bottom: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
