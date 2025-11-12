/// 模式类型枚举
enum ModeType {
  /// 驱蚊模式
  mosquitoRepellent,
  /// 香氛模式
  aroma,
}

/// 驱蚊子模式类型
enum MosquitoSubMode {
  /// 正常驱蚊
  normal,
  /// 强力驱蚊
  strong,
}

/// 模式模型
class ModeModel {
  /// 当前模式类型
  final ModeType currentMode;
  
  /// 当前驱蚊子模式（仅在驱蚊模式下有效）
  final MosquitoSubMode? mosquitoSubMode;

  ModeModel({
    required this.currentMode,
    this.mosquitoSubMode,
  });

  /// 复制并更新属性
  ModeModel copyWith({
    ModeType? currentMode,
    MosquitoSubMode? mosquitoSubMode,
  }) {
    return ModeModel(
      currentMode: currentMode ?? this.currentMode,
      mosquitoSubMode: mosquitoSubMode ?? this.mosquitoSubMode,
    );
  }
}

