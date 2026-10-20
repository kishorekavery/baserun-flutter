import 'dart:async';
import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../models/auth_models.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import '../widgets/brand_header.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _displayName = TextEditingController();
  final _auth = AuthService();

  List<ColorPaletteItemModel> _palette = const [
    ColorPaletteItemModel(name: 'Neon Cyan', hex: '#00E5FF'),
    ColorPaletteItemModel(name: 'Electric Magenta', hex: '#E91E63'),
    ColorPaletteItemModel(name: 'Solar Orange', hex: '#FF9100'),
    ColorPaletteItemModel(name: 'Volt Lime', hex: '#76FF03'),
    ColorPaletteItemModel(name: 'Sunburst Yellow', hex: '#FFEA00'),
    ColorPaletteItemModel(name: 'Ocean Blue', hex: '#00B0FF'),
    ColorPaletteItemModel(name: 'Deep Purple', hex: '#7C4DFF'),
    ColorPaletteItemModel(name: 'Crimson Red', hex: '#FF1744'),
    ColorPaletteItemModel(name: 'Hot Pink', hex: '#F50057'),
    ColorPaletteItemModel(name: 'Stealth Charcoal', hex: '#37474F'),
  ];

  String _selectedHex = '#00E5FF';
  String? _initialUsername;
  bool _loading = false;
  String? _error;
  bool _saved = false;

  // Real-time username check state for Screen 4
  Timer? _debounceTimer;
  bool _isCheckingUsername = false;
  bool? _isUsernameAvailable;
  String? _usernameMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    try {
      final paletteRes = await _auth.getColorPalette();
      if (mounted && paletteRes.colors.isNotEmpty) {
        setState(() => _palette = paletteRes.colors);
      }
    } catch (_) {}

    try {
      final profile = await _auth.getProfile();
      if (mounted) {
        setState(() {
          _initialUsername = profile.username;
          if (_username.text.isEmpty && profile.username.isNotEmpty) {
            _username.text = profile.username;
          }
          if (_displayName.text.isEmpty) {
            final full = [profile.firstName, profile.lastName ?? '']
                .join(' ')
                .trim();
            _displayName.text = full.isNotEmpty ? full : profile.username;
          }
          if (profile.territoryColor.isNotEmpty) {
            _selectedHex = profile.territoryColor.toUpperCase();
          }
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _username.dispose();
    _displayName.dispose();
    super.dispose();
  }

  Color _parseHex(String hex) {
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return const Color(0xFF00E5FF);
    }
  }

  void _onUsernameChanged(String value) {
    _debounceTimer?.cancel();
    final clean = value.trim();

    // If unchanged from logged-in username, it's valid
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
          child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.navy),
        ),
      );
    }
    if (_isUsernameAvailable == true) {
      return const Icon(Icons.check_circle_rounded, color: Color(0xFF16794B));
    }
    if (_isUsernameAvailable == false) {
      return const Icon(Icons.cancel_rounded, color: Colors.redAccent);
    }
    return const SizedBox.shrink();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_isUsernameAvailable == false) {
      setState(() => _error = 'Please pick an available username.');
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _saved = false;
    });

    try {
      // Screen 4: Update Identity via PUT /users/identity
      await _auth.updateIdentity(
        username: _username.text.trim(),
        territoryColor: _selectedHex,
      );
      if (mounted) {
        setState(() {
          _saved = true;
          _initialUsername = _username.text.trim();
        });
        Navigator.pushReplacementNamed(context, '/location-permission');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save profile. Check API connection.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final display = _displayName.text.trim().isEmpty
        ? 'Your runner name'
        : _displayName.text.trim();
    final handle = _username.text.trim().isEmpty
        ? '@yourusername'
        : '@${_username.text.trim()}';
    final currentColor = _parseHex(_selectedHex);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
        ),
        title: const Text('Your profile'),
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
                    subtitle: 'Choose how you want to show up on the map.',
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
                        Container(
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
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                display,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                handle,
                                style: const TextStyle(
                                  color: Color(0xFFB8C2D1),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.bolt, color: AppTheme.cyan, size: 25),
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
                            controller: _displayName,
                            label: 'Display name',
                            hint: 'How runners will see you',
                            textCapitalization: TextCapitalization.words,
                            onChanged: (_) => setState(() {}),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Enter a display name.'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          // Screen 4: Username with real-time check & checkmark
                          AppTextField(
                            controller: _username,
                            label: 'Username',
                            hint: 'e.g. trailblazer',
                            onChanged: (v) {
                              setState(() {});
                              _onUsernameChanged(v);
                            },
                            suffixIcon: _buildUsernameSuffix(),
                            helperText: _usernameMessage != null
                                ? (_isUsernameAvailable == true
                                    ? '✓ $_usernameMessage'
                                    : '✗ $_usernameMessage')
                                : '3 to 32 letters, numbers, or underscores',
                            validator: (v) {
                              if (v == null || v.trim().length < 3) {
                                return 'Use at least 3 characters.';
                              }
                              if (v.trim().length > 32) {
                                return 'Cannot exceed 32 characters.';
                              }
                              if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(v.trim())) {
                                return 'Use letters, numbers, and underscores only.';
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
                          // Screen 4: Curated territory color palette swatches
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: _palette.map((item) {
                              final color = _parseHex(item.hex);
                              final selected =
                                  item.hex.toUpperCase() == _selectedHex.toUpperCase();
                              return Tooltip(
                                message: item.name,
                                child: GestureDetector(
                                  onTap: () => setState(
                                    () => _selectedHex = item.hex.toUpperCase(),
                                  ),
                                  child: Container(
                                    width: 42,
                                    height: 42,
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
                                        ? const Icon(
                                            Icons.check,
                                            color: AppTheme.navy,
                                            size: 22,
                                          )
                                        : null,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.shade50,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.red.shade200),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline,
                                    color: Colors.redAccent,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      _error!,
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          if (_saved) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFA5D6A7)),
                              ),
                              child: const Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    color: Color(0xFF16794B),
                                    size: 18,
                                  ),
                                  SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Identity saved successfully.',
                                      style: TextStyle(
                                        color: Color(0xFF16794B),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 22),
                          AppButton(
                            label: _saved ? 'Saved' : 'Continue',
                            loading: _loading,
                            onPressed: _saved ? null : _save,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Territory identity is updated via PUT /users/identity.',
                            style: TextStyle(
                              color: AppTheme.muted,
                              fontSize: 12,
                              height: 1.4,
                            ),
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
