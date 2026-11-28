import 'package:flutter/foundation.dart';
import 'package:run_to_claim/data/models/color_palette_item.dart';

class ColorPaletteResponse {
  final List<ColorPaletteItem> colors;

  const ColorPaletteResponse({
    this.colors = const [],
  });

  factory ColorPaletteResponse.fromJson(Map<String, dynamic> json) {
    final list = json['colors'] as List? ?? [];
    return ColorPaletteResponse(
      colors: list
          .map((c) => ColorPaletteItem.fromJson(c as Map<String, dynamic>))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'colors': colors.map((c) => c.toJson()).toList(),
      };

  ColorPaletteResponse copyWith({
    List<ColorPaletteItem>? colors,
  }) {
    return ColorPaletteResponse(
      colors: colors ?? this.colors,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ColorPaletteResponse &&
          runtimeType == other.runtimeType &&
          listEquals(colors, other.colors);

  @override
  int get hashCode => Object.hashAll(colors);
}
