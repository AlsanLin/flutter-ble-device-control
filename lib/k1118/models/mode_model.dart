/// Mode type enumeration for the device.
enum ModeType {
  /// Mosquito repellent mode
  mosquito,
  /// Fragrance (aroma) diffuser mode
  aroma,
  /// Other / unknown mode
  other,
}

/// Sub-mode types for mosquito repellent mode.
enum MosquitoSubMode {
  /// Normal mosquito repellent (100-110°C)
  normal,
  /// Strong mosquito repellent (110-120°C)
  strong,
}

/// Sub-mode types for fragrance diffuser mode.
enum AromaSubMode {
  /// Refreshing / energizing (80-85°C)
  refreshing,
  /// Sleep / relaxation (85-90°C)
  sleep,
}

/// Mode model holding the current device mode and sub-mode state.
class ModeModel {
  /// Current operating mode type
  final ModeType type;

  /// Current mosquito sub-mode (valid only when mode is mosquito)
  final MosquitoSubMode? mosquitoSubMode;

  /// Current aroma sub-mode (valid only when mode is aroma)
  final AromaSubMode? aromaSubMode;

  ModeModel({
    required this.type,
    this.mosquitoSubMode,
    this.aromaSubMode,
  });

  /// Creates a copy with optionally updated properties.
  ModeModel copyWith({
    ModeType? type,
    MosquitoSubMode? mosquitoSubMode,
    AromaSubMode? aromaSubMode,
  }) {
    return ModeModel(
      type: type ?? this.type,
      mosquitoSubMode: mosquitoSubMode ?? this.mosquitoSubMode,
      aromaSubMode: aromaSubMode ?? this.aromaSubMode,
    );
  }
}