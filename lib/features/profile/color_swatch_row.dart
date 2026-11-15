import 'package:flutter/material.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/widgets/app_button.dart';
import 'package:run_to_claim/core/widgets/app_text_field.dart';
import 'package:run_to_claim/data/models/color_palette_item.dart';

/// Horizontally scrolling territory colors, ending in a custom color entry.
class ColorSwatchRow extends StatelessWidget {
  const ColorSwatchRow({
    super.key,
    required this.palette,
    required this.selectedHex,
    required this.isLocked,
    required this.onSelected,
    required this.onCustom,
  });

  static const double _size = 56;

  final List<ColorPaletteItem> palette;
  final String selectedHex;
  final bool Function(ColorPaletteItem) isLocked;
  final ValueChanged<String> onSelected;
  final VoidCallback onCustom;

  @override
  Widget build(BuildContext context) {
    final selected = selectedHex.toUpperCase();
    final inPalette = palette.any((c) => c.hex.toUpperCase() == selected);
    final items = [
      // A custom color isn't in the palette, so show it where it can be seen.
      if (!inPalette) ColorPaletteItem(name: 'Custom $selected', hex: selected),
      ...palette,
    ];
    return SizedBox(
      height: _size,
      child: ListView.separated(
        key: const Key('color_swatch_row'),
        scrollDirection: Axis.horizontal,
        itemCount: items.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 4),
        itemBuilder: (_, i) {
          if (i == items.length) return _CustomEntry(onTap: onCustom);
          final item = items[i];
          return _Swatch(
            item: item,
            selected: item.hex.toUpperCase() == selected,
            locked: isLocked(item),
            onTap: () => onSelected(item.hex),
          );
        },
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.item,
    required this.selected,
    required this.locked,
    required this.onTap,
  });

  final ColorPaletteItem item;
  final bool selected;
  final bool locked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = AppTheme.fromHex(item.hex);
    final onColor =
        color.computeLuminance() > 0.4 ? AppTheme.navy : AppTheme.onDark;
    final name = locked ? '${item.name} — premium' : item.name;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !locked,
      inMutuallyExclusiveGroup: true,
      label: name,
      excludeSemantics: true,
      child: Tooltip(
        message: name,
        child: InkResponse(
          radius: 28,
          onTap: locked ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: ColorSwatchRow._size,
            height: ColorSwatchRow._size,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? scheme.onSurface : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: selected
                  ? Icon(Icons.check, color: onColor, size: 22)
                  : locked
                      ? Icon(Icons.lock,
                          color: onColor.withValues(alpha: 0.85), size: 18)
                      : null,
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomEntry extends StatelessWidget {
  const _CustomEntry({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Pick a custom color',
      excludeSemantics: true,
      child: Tooltip(
        message: 'Custom color',
        child: InkResponse(
          key: const Key('custom_color'),
          radius: 28,
          onTap: onTap,
          child: SizedBox.square(
            dimension: ColorSwatchRow._size,
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(colors: [
                    for (var hue = 0.0; hue <= 360; hue += 60)
                      HSVColor.fromAHSV(1, hue, 0.9, 1).toColor(),
                  ]),
                ),
                child: Center(
                  child: Icon(Icons.add, color: scheme.surface, size: 22),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Returns the chosen `#RRGGBB`, or null if dismissed. [premiumNameFor]
/// returns a color's name when it's locked to premium.
Future<String?> showCustomColorSheet(
  BuildContext context, {
  required String initialHex,
  required String? Function(String hex) premiumNameFor,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CustomColorSheet(
      initialHex: initialHex,
      premiumNameFor: premiumNameFor,
    ),
  );
}

class _CustomColorSheet extends StatefulWidget {
  const _CustomColorSheet({
    required this.initialHex,
    required this.premiumNameFor,
  });

  final String initialHex;
  final String? Function(String hex) premiumNameFor;

  @override
  State<_CustomColorSheet> createState() => _CustomColorSheetState();
}

class _CustomColorSheetState extends State<_CustomColorSheet> {
  static final RegExp _hexPattern = RegExp(r'^#?[0-9A-Fa-f]{6}$');

  final _formKey = GlobalKey<FormState>();
  late HSVColor _color =
      HSVColor.fromColor(AppTheme.fromHex(widget.initialHex));
  late final TextEditingController _hex =
      TextEditingController(text: widget.initialHex.toUpperCase());

  String get _normalizedHex {
    final clean = _hex.text.trim().toUpperCase();
    return clean.startsWith('#') ? clean : '#$clean';
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _onSlider(HSVColor next) {
    setState(() {
      _color = next;
      _hex.text = AppTheme.toHex(next.toColor());
    });
  }

  void _onHexChanged(String value) {
    if (!_hexPattern.hasMatch(value.trim())) return;
    setState(() => _color = HSVColor.fromColor(AppTheme.fromHex(value)));
  }

  String? _validate(String? value) {
    if (!_hexPattern.hasMatch(value?.trim() ?? '')) {
      return 'Enter a color like #00E5FF.';
    }
    final premium = widget.premiumNameFor(_normalizedHex);
    return premium == null ? null : '$premium is a premium color.';
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _normalizedHex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preview = _color.toColor();
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: preview,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        'Custom color',
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _ColorSlider(
                label: 'Hue',
                value: _color.hue,
                max: 360,
                color: preview,
                format: (v) => '${v.round()} degrees',
                onChanged: (v) => _onSlider(_color.withHue(v)),
              ),
              _ColorSlider(
                label: 'Saturation',
                value: _color.saturation,
                max: 1,
                color: preview,
                format: (v) => '${(v * 100).round()} percent',
                onChanged: (v) => _onSlider(_color.withSaturation(v)),
              ),
              _ColorSlider(
                label: 'Brightness',
                value: _color.value,
                max: 1,
                color: preview,
                format: (v) => '${(v * 100).round()} percent',
                onChanged: (v) => _onSlider(_color.withValue(v)),
              ),
              const SizedBox(height: 8),
              AppTextField(
                key: const Key('custom_color_hex'),
                controller: _hex,
                label: 'Hex color',
                autocorrect: false,
                maxLength: 7,
                validator: _validate,
                onChanged: _onHexChanged,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 16),
              AppButton(label: 'Use this color', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorSlider extends StatelessWidget {
  const _ColorSlider({
    required this.label,
    required this.value,
    required this.max,
    required this.color,
    required this.format,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double max;
  final Color color;
  final String Function(double) format;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 88,
          child: Text(
            label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: value,
            max: max,
            activeColor: color,
            semanticFormatterCallback: (v) => '$label ${format(v)}',
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
