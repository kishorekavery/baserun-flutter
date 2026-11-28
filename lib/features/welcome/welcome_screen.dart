import 'dart:async';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:run_to_claim/core/theme/app_theme.dart';
import 'package:run_to_claim/data/models/app_config_response.dart';
import 'package:run_to_claim/data/services/app_info_service.dart';
import 'package:run_to_claim/data/services/device_location_service.dart';
import 'package:run_to_claim/data/services/session_service.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.appInfoService, this.appVersion});

  final AppInfoService? appInfoService;

  /// Installed version; read from the platform when not given (tests).
  final String? appVersion;

  /// Compares dotted versions numerically (`1.10.0` > `1.9.2`).
  static int compareVersions(String a, String b) {
    List<int> parts(String v) => v
        .split('+')
        .first
        .split('.')
        .map((p) => int.tryParse(p.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList();
    final x = parts(a), y = parts(b);
    for (var i = 0; i < 3; i++) {
      final d = (i < x.length ? x[i] : 0) - (i < y.length ? y[i] : 0);
      if (d != 0) return d.sign;
    }
    return 0;
  }

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final AppInfoService _appInfo;
  AppConfigResponse? _config;
  bool _updateRequired = false;
  late final Future<void> _configLoaded;

  /// True while checking for a saved session; hides "Get Started" so a
  /// returning runner isn't shown the onboarding button for a split second.
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _appInfo = widget.appInfoService ?? AppInfoService();
    _configLoaded = _loadConfig();
    _restoreSession();
  }

  Future<void> _loadConfig() async {
    try {
      final cfg = await _appInfo.getAppConfig();
      final installed = widget.appVersion ?? await _installedVersion();
      if (mounted) {
        setState(() {
          _config = cfg;
          _updateRequired = installed != null &&
              cfg.minVersion != null &&
              WelcomeScreen.compareVersions(installed, cfg.minVersion!) < 0;
        });
      }
    } catch (_) {
      // Branding falls back to the built-in copy.
    }
  }

  static Future<String?> _installedVersion() async {
    try {
      // Never let a slow platform channel hold up the splash screen.
      return (await PackageInfo.fromPlatform()
              .timeout(const Duration(seconds: 2)))
          .version;
    } catch (_) {
      return null;
    }
  }

  bool get _blocked => (_config?.maintenanceMode ?? false) || _updateRequired;

  Future<void> _restoreSession() async {
    var signedIn = false;
    try {
      signedIn = await SessionService.instance.restore();
    } catch (_) {
      // Offline with a saved token: let the runner retry from Get Started.
    }
    // Don't let a saved session skip the maintenance notice.
    await _configLoaded;
    if (!mounted) return;
    if (signedIn && !_blocked) {
      await _goHome();
      return;
    }
    setState(() => _restoring = false);
  }

  Future<void> _goHome() async {
    final location = DeviceLocationService();
    final locEnabled = await location.hasLocationBeenEnabled();
    if (locEnabled) {
      unawaited(
          location.getCurrentPosition(timeout: const Duration(seconds: 4)));
    }
    if (!mounted) return;
    Navigator.pushReplacementNamed(
      context,
      locEnabled ? '/home' : '/location-permission',
    );
  }

  Future<void> _onGetStarted() async {
    setState(() => _restoring = true);
    var signedIn = false;
    try {
      signedIn = await SessionService.instance.restore();
    } catch (_) {}
    if (!mounted) return;
    if (signedIn) {
      await _goHome();
      return;
    }
    setState(() => _restoring = false);
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1D),
      body: Stack(
        children: [
          // 1. High-Impact Overhead Runner Hero Image
          Positioned.fill(
            child: Image.asset(
              'assets/images/welcome_runner.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.0, -0.2),
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF16253B),
                        Color(0xFF0F1A2A),
                        Color(0xFF0A0F1D),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // 2. Multi-stop Cinematic Overlay Gradients for readability
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0.0, 0.35, 0.65, 0.95, 1.0],
                  colors: [
                    const Color(0xFF0A0F1D).withValues(alpha: 0.45),
                    Colors.transparent,
                    const Color(0xFF0A0F1D).withValues(alpha: 0.65),
                    const Color(0xFF0A0F1D).withValues(alpha: 0.95),
                    const Color(0xFF0A0F1D),
                  ],
                ),
              ),
            ),
          ),

          // Content Layer
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(flex: 3),

                  // BASER Brand Hero Logo
                  Image.asset(
                    'assets/images/logo_dark.png',
                    height: 64,
                    fit: BoxFit.contain,
                    alignment: Alignment.centerLeft,
                    errorBuilder: (context, error, stackTrace) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              'assets/images/app_icon_dark.png',
                              width: 52,
                              height: 52,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'BASER',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2.0,
                                ),
                              ),
                              Text(
                                'ACTIVITY TRACKER',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 2.0,
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Dynamic Tagline from Backend API (Screen 1)
                  Text(
                    _config?.tagline ??
                        'YOUR RUN.\nYOUR TERRITORY.\nA BIGGER WORLD.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                      height: 1.25,
                    ),
                  ),

                  const SizedBox(height: 8),

                  if (_config != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _config!.activeSeason.toUpperCase(),
                        style: const TextStyle(
                          color: AppTheme.cyan,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),

                  const Spacer(flex: 2),

                  if (_blocked)
                    Container(
                      key: const Key('welcome_blocked_notice'),
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.gold),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _updateRequired
                                ? Icons.system_update
                                : Icons.construction,
                            color: AppTheme.gold,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _updateRequired
                                  ? 'Update required. Please install the latest version of BASER '
                                      '(${_config?.minVersion} or newer) to keep running.'
                                  : 'BASER is down for maintenance. Please check back soon.',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        key: const Key('get_started_button'),
                        onPressed: _restoring ? null : _onGetStarted,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.lime,
                          foregroundColor: const Color(0xFF101828),
                          disabledBackgroundColor:
                              AppTheme.lime.withValues(alpha: 0.6),
                          elevation: 8,
                          shadowColor: AppTheme.lime.withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _restoring
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Color(0xFF101828),
                                ),
                              )
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Get Started',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Icon(Icons.arrow_forward, size: 20),
                                ],
                              ),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Bottom Quote
                  Center(
                    child: Text(
                      _config?.welcomeQuote ?? 'Run. Explore. Claim. Belong.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
