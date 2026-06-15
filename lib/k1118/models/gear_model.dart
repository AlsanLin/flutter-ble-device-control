/// Gear model representing a device intensity level.
class GearModel {
  /// Gear number (1=Green, 2=Yellow, 3=White)
  final int number;

  /// Display name of the gear level
  final String name;

  /// Color associated with the gear (green, yellow, white, etc.)
  final String color;

  /// Current countdown timer duration in hours
  final int timerHours;

  /// Whether this gear level is currently selected
  final bool isSelected;

  GearModel({
    required this.number,
    required this.name,
    required this.color,
    required this.timerHours,
    this.isSelected = false,
  });

  /// Creates a copy with optionally updated properties.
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