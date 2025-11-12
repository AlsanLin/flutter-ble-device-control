/// 档位模型
class GearModel {
  /// 档位编号
  final int number;
  
  /// 档位名称
  final String name;
  
  /// 档位颜色（绿、黄、白等）
  final String color;
  
  /// 当前定时时长（小时）
  final int timerHours;
  
  /// 是否选中
  final bool isSelected;

  GearModel({
    required this.number,
    required this.name,
    required this.color,
    required this.timerHours,
    this.isSelected = false,
  });

  /// 复制并更新属性
  GearModel copyWith({
    int? number,
    String? name,
    String? color,
    int? timerHours,
    bool? isSelected,
  }) {
    return GearModel(
      number: number ?? this.number,
      name: name ?? this.name,
      color: color ?? this.color,
      timerHours: timerHours ?? this.timerHours,
      isSelected: isSelected ?? this.isSelected,
    );
  }
}

