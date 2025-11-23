/// 模式类型枚举
enum ModeType {
  /// 驱蚊模式
  mosquitoRepellent,

  /// 香氛模式
  aroma,

  /// 其他模式
  other,
}

/// 驱蚊子模式类型
enum MosquitoSubMode {
  /// 正常驱蚊
  normal,

  /// 强力驱蚊
  strong,
}

/// 香氛子模式类型
enum AromaSubMode {
  /// 提神
  refreshing,

  /// 安眠
  sleep,
}

/// 模式模型
class ModeModel {
  /// 当前模式类型
  final ModeType currentMode;

  /// 当前驱蚊子模式（仅在驱蚊模式下有效）
  final MosquitoSubMode? mosquitoSubMode;

  /// 当前香氛子模式（仅在香氛模式下有效）
  final AromaSubMode? aromaSubMode;

  ModeModel({
    required this.currentMode,
    this.mosquitoSubMode,
    this.aromaSubMode,
  });

  /// 复制并更新属性
  ModeModel copyWith({
    ModeType? currentMode,
    MosquitoSubMode? mosquitoSubMode,
    AromaSubMode? aromaSubMode,
  }) {
    return ModeModel(
      currentMode: currentMode ?? this.currentMode,
      mosquitoSubMode: mosquitoSubMode ?? this.mosquitoSubMode,
      aromaSubMode: aromaSubMode ?? this.aromaSubMode,
    );
  }
}
