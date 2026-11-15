import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';

/// Circular profile photo, in the style of the big social apps:
/// disk-cached, decoded at display size, a shimmer while loading, and the
/// runner's initials on their territory color when there's no photo.
class RunnerAvatar extends StatelessWidget {
  const RunnerAvatar({
    super.key,
    required this.url,
    required this.color,
    this.radius = 20,
    this.name,
    this.ring = false,
    this.heroTag,
    this.localImage,
  });

  final String? url;
  final Color color;
  final double radius;

  /// Used for the initials fallback.
  final String? name;

  /// Draws a territory-color ring with a small gap (Stories-style).
  final bool ring;
  final Object? heroTag;

  /// Freshly picked photo shown immediately while it uploads.
  final ImageProvider? localImage;

  /// Shared image cache; overridable so tests don't need a platform cache
  /// directory. Null uses the package's default disk cache.
  static BaseCacheManager? cacheManager;

  static String initialsFor(String? name) {
    final words = (name ?? '')
        .trim()
        .split(RegExp(r'[\s._-]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    if (words.length == 1) return words.first.characters.first.toUpperCase();
    return (words[0].characters.first + words[1].characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    Widget avatar = SizedBox.square(
        dimension: size, child: ClipOval(child: _content(context)));
    if (heroTag != null) avatar = Hero(tag: heroTag!, child: avatar);
    if (!ring) return avatar;
    final gap = radius > 30 ? 3.0 : 2.0;
    return Container(
      padding: EdgeInsets.all(gap),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: gap),
      ),
      child: avatar,
    );
  }

  Widget _content(BuildContext context) {
    if (localImage != null) {
      return Image(
          image: localImage!, fit: BoxFit.cover, gaplessPlayback: true);
    }
    final src = url?.trim() ?? '';
    if (src.isEmpty || !src.startsWith('http')) return _fallback();
    final px = (radius * 2 * MediaQuery.devicePixelRatioOf(context)).round();
    return CachedNetworkImage(
      imageUrl: src,
      cacheManager: cacheManager,
      memCacheWidth: px,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (_, __) => _Shimmer(color: color),
      errorWidget: (_, __, ___) => _fallback(),
    );
  }

  Widget _fallback() {
    final initials = initialsFor(name);
    final onColor =
        color.computeLuminance() > 0.45 ? AppTheme.navy : Colors.white;
    return ColoredBox(
      color: color,
      child: Center(
        child: initials.isEmpty
            ? Icon(Icons.person, color: onColor, size: radius * 1.1)
            : Text(
                initials,
                // Sized to the circle, so system text scaling would overflow it.
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  color: onColor,
                  fontSize: radius * (initials.length > 1 ? 0.78 : 0.95),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }
}

/// Soft animated sweep shown while a photo downloads.
class _Shimmer extends StatefulWidget {
  const _Shimmer({required this.color});

  final Color color;

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.color.withValues(alpha: 0.18);
    final hi = widget.color.withValues(alpha: 0.38);
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-1.5 + _c.value * 3, -0.3),
            end: Alignment(-0.5 + _c.value * 3, 0.3),
            colors: [base, hi, base],
          ),
        ),
      ),
    );
  }
}
