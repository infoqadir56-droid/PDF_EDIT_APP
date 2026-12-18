enum ReduceLevel { high, medium, low }

class ReduceLevelConfig {
  const ReduceLevelConfig({
    required this.imageDpi,
    required this.jpegQuality,
    required this.scaleFactor,
  });

  final int imageDpi;
  final int jpegQuality;
  final double scaleFactor;

  static const values = <ReduceLevel, ReduceLevelConfig>{
    ReduceLevel.high: ReduceLevelConfig(
      imageDpi: 96,
      jpegQuality: 45,
      scaleFactor: 0.75,
    ),
    ReduceLevel.medium: ReduceLevelConfig(
      imageDpi: 120,
      jpegQuality: 65,
      scaleFactor: 1,
    ),
    ReduceLevel.low: ReduceLevelConfig(
      imageDpi: 150,
      jpegQuality: 80,
      scaleFactor: 1,
    ),
  };

  static ReduceLevelConfig forLevel(ReduceLevel level) => values[level]!;

  static ReduceLevel fromName(String? value) => ReduceLevel.values.firstWhere(
    (level) => level.name == value,
    orElse: () => ReduceLevel.high,
  );
}
