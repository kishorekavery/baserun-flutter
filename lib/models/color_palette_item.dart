class ColorPaletteItem {
  final String name;
  final String hex;

  const ColorPaletteItem({
    required this.name,
    required this.hex,
  });

  factory ColorPaletteItem.fromJson(Map<String, dynamic> json) {
    return ColorPaletteItem(
      name: json['name'] as String? ?? '',
      hex: json['hex'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'hex': hex,
      };

  ColorPaletteItem copyWith({
    String? name,
    String? hex,
  }) {
    return ColorPaletteItem(
      name: name ?? this.name,
      hex: hex ?? this.hex,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ColorPaletteItem &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          hex == other.hex;

  @override
  int get hashCode => name.hashCode ^ hex.hashCode;
}
