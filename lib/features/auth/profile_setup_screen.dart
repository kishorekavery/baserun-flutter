import 'dart:async';
import 'package:flutter/material.dart';

import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/core/widgets/app_button.dart';
import 'package:run_to_claim/core/widgets/app_text_field.dart';
import 'package:run_to_claim/core/widgets/brand_header.dart';
import 'package:run_to_claim/core/widgets/state_views.dart';
import 'package:run_to_claim/data/models/color_palette_item.dart';
import 'package:run_to_claim/data/models/full_user_profile_response.dart';
import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/avatar_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';
import 'package:run_to_claim/features/profile/editable_avatar.dart';

/// Username + territory color picker, shown once after registering. Later
/// changes happen in EditProfileScreen.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({
    super.key,
    this.authService,
    this.avatarService,
  });

  final AuthService? authService;
  final AvatarService? avatarService;

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  late final AuthService _auth;

  List<ColorPaletteItem> _palette = ColorPaletteItem.defaults;
  String _selectedHex = '#00E5FF';
  String? _initialUsername;
  String? _firstName;
  bool _loading = false;
  String? _error;

  Timer? _debounceTimer;
  bool _isCheckingUsername = false;
  bool? _isUsernameAvailable;
  String? _usernameMessage;

  @override
  void initState() {
    super.initState();
    _auth = widget.authService ?? AuthService();
    final user = SessionService.instance.user;
    if (user != null) _applyProfile(user);
    _loadInitialData();
  }

  void _applyProfile(FullUserProfileResponse profile) {
    _initialUsername = profile.username;
    _firstName = profile.firstName;
    if (_username.text.isEmpty) _username.text = profile.username;
    if (profile.territoryColor.isNotEmpty) {
      _selectedHex = profile.territoryColor.toUpperCase();
    }
  }

  Future<void> _loadInitialData() async {
    try {
      final paletteRes = await _auth.getColorPalette();
      if (mounted && paletteRes.colors.isNotEmpty) {
        setState(() => _palette = paletteRes.colors);
      }
    } catch (_) {
      // Keep the built-in palette.
    }

    if (SessionService.instance.user == null) {
      try {
        final profile = await _auth.getProfile();
        if (mounted) setState(() => _applyProfile(profile));
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _username.dispose();
    super.dispose();
  }

  void _onUsernameChanged(String value) {
    _debounceTimer?.cancel();
    final clean = value.trim();

    if (clean == _initialUsername) {
      setState(() {
        _isCheckingUsername = false;
        _isUsernameAvailable = true;
        _usernameMessage = 'Current username';
      });
      return;
    }

    if (clean.length < 3) {
      setState(() {
        _isCheckingUsername = false;
        _isUsernameAvailable = null;
        _usernameMessage = null;
      });
      return;
    }

    setState(() {
      _isCheckingUsername = true;
      _usernameMessage = null;
    });

    _debounceTimer = Timer(const Duration(milliseconds: 350), () async {
      try {
        final res = await _auth.checkUsername(clean);
        if (mounted && _username.text.trim() == clean) {
          setState(() {
            _isCheckingUsername = false;
            _isUsernameAvailable = res.available;
            _usernameMessage = res.message;
          });
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _isCheckingUsername = false;
            _isUsernameAvailable = null;
            _usernameMessage = null;
          });
        }
      }
    });
  }

  Widget _buildUsernameSuffix() {
    if (_isCheckingUsername) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(
          width: 18,
          height: 18,
          child:
              CircularProgressIndicator(strokeWidth: 2, color: AppTheme.navy),
        ),
      );
    }
    if (_isUsernameAvailable == true) {
      return const Icon(Icons.check_circle_rounded, color: AppTheme.success);
    }
    if (_isUsernameAvailable == false) {
      return const Icon(Icons.cancel_rounded, color: Colors.redAccent);
    }
    return const SizedBox.shrink();
  }

  Future<void> _continueAfterSave() async {
    final locationEnabled =
        await DeviceLocationService().hasLocationBeenEnabled();
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      locationEnabled ? '/home' : '/location-permission',
    );
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_isCheckingUsername) {
      setState(() => _error = 'Hang on, still checking that username.');
      return;
    }
    if (_isUsernameAvailable == false) {
      setState(() => _error = 'Please pick an available username.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final newUsername = _username.text.trim();
      await _auth.updateIdentity(
        username: newUsername != _initialUsername ? newUsername : null,
        territoryColor: _selectedHex,
      );
      await SessionService.instance.refreshQuietly();
      if (!mounted) return;
      showAppSnackBar(context, 'Identity saved');
      await _continueAfterSave();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.userMessage);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final handle = _username.text.trim().isEmpty
        ? '@yourusername'
        : '@${_username.text.trim()}';
    final display = (_firstName?.trim().isNotEmpty ?? false)
        ? _firstName!.trim()
        : 'Your runner identity';
    final currentColor = AppTheme.fromHex(_selectedHex);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Your profile'),
        actions: [
          TextButton(
            onPressed: _loading ? null : _continueAfterSave,
            child: const Text(
              'Skip',
              style:
                  TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandHeader(
                    eyebrow: 'Make it yours',
                    title: 'Create your runner identity.',
                    subtitle:
                        'Your territory color is how rivals see your bases on the map.',
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.navy,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        ListenableBuilder(
                          listenable: SessionService.instance,
                          builder: (_, __) {
                            final user = SessionService.instance.user;
                            if (user == null) {
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: currentColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.directions_run,
                                  color: AppTheme.navy,
                                  size: 30,
                                ),
                              );
                            }
                            return EditableProfileAvatar(
                              user: user,
                              radius: 29,
                              color: currentColor,
                              avatarService: widget.avatarService,
                            );
                          },
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                display,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                handle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFB8C2D1),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.bolt, color: currentColor, size: 25),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppTextField(
                            controller: _username,
                            autocorrect: false,
                            inputFormatters: const [LowerCaseTextFormatter()],
                            label: 'Username',
                            hint: 'e.g. trailblazer',
                            enabled: !_loading,
                            maxLength: 32,
                            onChanged: (v) {
                              setState(() {});
                              _onUsernameChanged(v);
                            },
                            suffixIcon: _buildUsernameSuffix(),
                            helperText: _usernameMessage != null
                                ? (_isUsernameAvailable == true
                                    ? '✓ $_usernameMessage'
                                    : '✗ $_usernameMessage')
                                : '3 to 32 letters, numbers, _ . or -',
                            validator: (v) {
                              final value = v?.trim() ?? '';
                              if (value.length < 3) {
                                return 'Use at least 3 characters.';
                              }
                              if (value.length > 32) {
                                return 'Cannot exceed 32 characters.';
                              }
                              if (!RegExp(r'^[a-zA-Z0-9_.-]+$')
                                  .hasMatch(value)) {
                                return 'Use letters, numbers, and _ . - only.';
                              }
                              if (_isUsernameAvailable == false) {
                                return 'This username is already taken.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'YOUR TERRITORY COLOR',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: _palette.map((item) {
                              final color = AppTheme.fromHex(item.hex);
                              final selected = item.hex.toUpperCase() ==
                                  _selectedHex.toUpperCase();
                              final onColor = color.computeLuminance() > 0.4
                                  ? AppTheme.navy
                                  : Colors.white;
                              final locked = item.isPremium && !selected;
                              return Semantics(
                                label: locked
                                    ? '${item.name} (premium)'
                                    : item.name,
                                selected: selected,
                                button: true,
                                child: Tooltip(
                                  message: locked
                                      ? '${item.name} — premium'
                                      : item.name,
                                  child: InkResponse(
                                    radius: 26,
                                    onTap: _loading || locked
                                        ? null
                                        : () => setState(
                                              () => _selectedHex =
                                                  item.hex.toUpperCase(),
                                            ),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 150),
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: color,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selected
                                              ? AppTheme.navy
                                              : Colors.transparent,
                                          width: 3,
                                        ),
                                      ),
                                      child: selected
                                          ? Icon(Icons.check,
                                              color: onColor, size: 22)
                                          : locked
                                              ? Icon(Icons.lock,
                                                  color: onColor.withValues(
                                                      alpha: 0.85),
                                                  size: 18)
                                              : null,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 16),
                            InlineErrorBanner(message: _error!),
                          ],
                          const SizedBox(height: 22),
                          AppButton(
                            label: 'Continue',
                            loading: _loading,
                            onPressed: _save,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
