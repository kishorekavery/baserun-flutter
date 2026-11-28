class ColorPaletteItem {
  final String name;
  final String hex;
  final bool isPremium;

  /// Shown until `GET /api/v1/app/color-palette` responds, or if it fails.
  static const List<ColorPaletteItem> defaults = [
    ColorPaletteItem(name: 'Neon Cyan', hex: '#00E5FF'),
    ColorPaletteItem(name: 'Electric Magenta', hex: '#E91E63'),
    ColorPaletteItem(name: 'Solar Orange', hex: '#FF9100'),
    ColorPaletteItem(name: 'Volt Lime', hex: '#76FF03'),
    ColorPaletteItem(name: 'Sunburst Yellow', hex: '#FFEA00'),
    ColorPaletteItem(name: 'Ocean Blue', hex: '#00B0FF'),
    ColorPaletteItem(name: 'Deep Purple', hex: '#7C4DFF'),
    ColorPaletteItem(name: 'Crimson Red', hex: '#FF1744'),
  ];

  const ColorPaletteItem({
    required this.name,
    required this.hex,
    this.isPremium = false,
  });

  factory ColorPaletteItem.fromJson(Map<String, dynamic> json) {
    return ColorPaletteItem(
      name: json['name'] as String? ?? '',
      hex: json['hex'] as String? ?? '',
      isPremium: json['is_premium'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'hex': hex,
        'is_premium': isPremium,
      };

  ColorPaletteItem copyWith({
    String? name,
    String? hex,
    bool? isPremium,
  }) {
    return ColorPaletteItem(
      name: name ?? this.name,
      hex: hex ?? this.hex,
      isPremium: isPremium ?? this.isPremium,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ColorPaletteItem &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          hex == other.hex &&
          isPremium == other.isPremium;

  @override
  int get hashCode => name.hashCode ^ hex.hashCode ^ isPremium.hashCode;
}
