import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/widgets/runner_avatar.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/services/avatar_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/features/profile/avatar_crop_screen.dart';

/// The signed-in runner's photo with a camera badge. Tapping opens
/// View / Take photo / Choose from library / Remove, then crop → compress →
/// upload, showing the new photo immediately while it uploads.
class EditableProfileAvatar extends StatefulWidget {
  const EditableProfileAvatar({
    super.key,
    required this.user,
    this.radius = 41,
    this.avatarService,
    this.color,
    this.name,
    this.showChangeButton = false,
  });

  final FullUserProfileResponse user;
  final double radius;

  /// Ring/initials color; defaults to the runner's saved territory color
  /// (Edit Profile passes the color being picked).
  final Color? color;
  final AvatarService? avatarService;

  /// Name for the initials; defaults to the saved name (Edit Profile passes
  /// the name being typed).
  final String? name;

  /// Adds a "Change Photo" button under the avatar.
  final bool showChangeButton;

  @override
  State<EditableProfileAvatar> createState() => _EditableProfileAvatarState();
}

class _EditableProfileAvatarState extends State<EditableProfileAvatar> {
  late final AvatarService _service = widget.avatarService ?? AvatarService();
  ImageProvider? _preview;
  bool _busy = false;

  bool get _hasPhoto => widget.user.avatarUrl.startsWith('http');
  String get _heroTag => 'avatar-${widget.user.id}';

  String get _name {
    final full =
        [widget.user.firstName, widget.user.lastName ?? ''].join(' ').trim();
    return full.isNotEmpty ? full : widget.user.username;
  }

  @override
  void didUpdateWidget(covariant EditableProfileAvatar old) {
    super.didUpdateWidget(old);
    // The server now serves the new photo; drop the local preview.
    if (old.user.avatarUrl != widget.user.avatarUrl && !_busy) _preview = null;
  }

  Future<void> _openSheet() async {
    if (_busy) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppTheme.darkSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            if (_hasPhoto)
              const _SheetAction(
                  icon: Icons.fullscreen, label: 'View photo', value: 'view'),
            const _SheetAction(
                icon: Icons.photo_camera_outlined,
                label: 'Take photo',
                value: 'camera'),
            const _SheetAction(
              icon: Icons.photo_library_outlined,
              label: 'Choose from library',
              value: 'gallery',
            ),
            if (_hasPhoto)
              const _SheetAction(
                icon: Icons.delete_outline,
                label: 'Remove photo',
                value: 'remove',
                destructive: true,
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'view':
        _view();
      case 'camera':
        await _change(ImageSource.camera);
      case 'gallery':
        await _change(ImageSource.gallery);
      case 'remove':
        await _remove();
    }
  }

  void _view() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, __, ___) => AvatarViewerScreen(
          url: widget.user.avatarUrl,
          heroTag: _heroTag,
          title: _name,
        ),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  Future<void> _change(ImageSource source) async {
    final picked = await _service.pick(source);
    if (picked == null || !mounted) return;
    final crop = await Navigator.of(context).push<AvatarCrop>(
      MaterialPageRoute(builder: (_) => AvatarCropScreen(bytes: picked)),
    );
    if (crop == null || !mounted) return;

    setState(() => _busy = true);
    try {
      final jpeg = await _service.prepare(picked, crop);
      if (!mounted) return;
      setState(() => _preview = MemoryImage(jpeg));
      await _service.upload(jpeg);
      await SessionService.instance.refreshQuietly();
      HapticFeedback.mediumImpact();
      if (mounted) showAppSnackBar(context, 'Profile photo updated');
    } catch (e) {
      if (!mounted) return;
      setState(() => _preview = null);
      showAppSnackBar(context, _messageFor(e, 'Couldn\'t update your photo.'),
          isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkSurface,
        title: const Text('Remove photo?',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
        content: const Text('Your initials will show instead.',
            style: TextStyle(color: Color(0xFFB8C2D1))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child:
                const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child:
                const Text('Remove', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _service.remove();
      await SessionService.instance.refreshQuietly();
      HapticFeedback.mediumImpact();
      if (mounted) showAppSnackBar(context, 'Profile photo removed');
    } catch (e) {
      if (mounted) {
        showAppSnackBar(context, _messageFor(e, 'Couldn\'t remove your photo.'),
            isError: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _messageFor(Object e, String fallback) {
    if (e is ApiException) {
      if (e.isRouteMissing) return 'Photo uploads are coming soon.';
      if (e.statusCode == 413) {
        return 'That photo is too large. Try another one.';
      }
      return e.userMessage;
    }
    if (e is FormatException) return e.message;
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppTheme.fromHex(widget.user.territoryColor);
    final badge = widget.radius * 0.62;
    final avatar = Semantics(
      button: true,
      label: _busy ? 'Uploading profile photo' : 'Change profile photo',
      child: GestureDetector(
        key: const Key('editable_avatar'),
        onTap: _openSheet,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            RunnerAvatar(
              url: widget.user.avatarUrl,
              name: widget.name ?? _name,
              color: color,
              radius: widget.radius,
              ring: true,
              heroTag: _heroTag,
              localImage: _preview,
            ),
            if (_busy)
              Positioned.fill(
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black45,
                  ),
                  child: const Center(
                    child: SizedBox(
                      width: 26,
                      height: 26,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: badge,
                height: badge,
                decoration: BoxDecoration(
                  color: AppTheme.lime,
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: AppTheme.darkBackground, width: 2.5),
                ),
                child: Icon(Icons.photo_camera,
                    size: badge * 0.52, color: AppTheme.navy),
              ),
            ),
          ],
        ),
      ),
    );
    if (!widget.showChangeButton) return avatar;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        avatar,
        const SizedBox(height: 6),
        TextButton(
          key: const Key('change_photo'),
          onPressed: _busy ? null : _openSheet,
          child: const Text('Change Photo'),
        ),
      ],
    );
  }
}

class _SheetAction extends StatelessWidget {
  const _SheetAction({
    required this.icon,
    required this.label,
    required this.value,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Colors.redAccent : Colors.white;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(label,
          style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      onTap: () => Navigator.pop(context, value),
    );
  }
}

/// Full-screen, zoomable view of a profile photo.
class AvatarViewerScreen extends StatelessWidget {
  const AvatarViewerScreen({
    super.key,
    required this.url,
    required this.heroTag,
    required this.title,
  });

  final String url;
  final Object heroTag;
  final String title;

  @override
  Widget build(BuildContext context) {
    final side = MediaQuery.sizeOf(context).shortestSide;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: Center(
        child: InteractiveViewer(
          maxScale: 4,
          child: Hero(
            tag: heroTag,
            child: SizedBox.square(
              dimension: side,
              child: CachedNetworkImage(
                imageUrl: url,
                cacheManager: RunnerAvatar.cacheManager,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white54,
                    size: 48),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
