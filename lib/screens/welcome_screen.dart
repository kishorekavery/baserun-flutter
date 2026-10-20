import 'package:flutter/material.dart';
import '../app_theme.dart';
import '../models/app_models.dart';
import '../services/auth_service.dart';
import '../services/baserun_service.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  final _baseService = BaseRunService();
  final _authService = AuthService();
  AppConfigModel? _config;

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final cfg = await _baseService.getAppConfig();
    if (mounted) {
      setState(() => _config = cfg);
    }
  }

  Future<void> _onGetStarted() async {
    final isAuth = await _authService.isAuthenticated();
    if (!mounted) return;
    if (isAuth) {
      Navigator.pushReplacementNamed(context, '/home');
    } else {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0F1D),
      body: Stack(
        children: [
          // Background Runner & Cityscape Atmosphere
          Positioned.fill(
            child: Container(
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
              child: CustomPaint(
                painter: _CityRunnerBackgroundPainter(),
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

                  // Brand Hero Logo
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.lime,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.lime.withValues(alpha: 0.4),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.directions_run,
                          color: Color(0xFF101828),
                          size: 32,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RUN TO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 1.5,
                              height: 0.95,
                            ),
                          ),
                          Text(
                            'CLAIM',
                            style: TextStyle(
                              color: AppTheme.lime,
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              letterSpacing: 2.0,
                              height: 1.0,
                            ),
                          ),
                        ],
                      ),
                    ],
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

                  // Neon Lime "Get Started ->" Button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _onGetStarted,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.lime,
                        foregroundColor: const Color(0xFF101828),
                        elevation: 8,
                        shadowColor: AppTheme.lime.withValues(alpha: 0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Row(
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

class _CityRunnerBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Glowing sunset sun in the distance
    final sunCenter = Offset(w * 0.42, h * 0.40);
    final sunPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFB74D).withValues(alpha: 0.7),
          const Color(0xFFFF7043).withValues(alpha: 0.3),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: 140));
    canvas.drawCircle(sunCenter, 140, sunPaint);

    // Distant City Skyline Silhouettes
    final skylinePaint = Paint()..color = const Color(0xFF121E31);
    final skyline = Path()
      ..moveTo(0, h * 0.48)
      ..lineTo(w * 0.08, h * 0.48)
      ..lineTo(w * 0.08, h * 0.38)
      ..lineTo(w * 0.16, h * 0.38)
      ..lineTo(w * 0.16, h * 0.44)
      ..lineTo(w * 0.24, h * 0.44)
      ..lineTo(w * 0.28, h * 0.32)
      ..lineTo(w * 0.34, h * 0.32)
      ..lineTo(w * 0.34, h * 0.45)
      ..lineTo(w * 0.42, h * 0.45)
      ..lineTo(w * 0.48, h * 0.35)
      ..lineTo(w * 0.54, h * 0.35)
      ..lineTo(w * 0.54, h * 0.47)
      ..lineTo(w * 0.65, h * 0.47)
      ..lineTo(w * 0.72, h * 0.40)
      ..lineTo(w * 0.80, h * 0.40)
      ..lineTo(w * 0.85, h * 0.49)
      ..lineTo(w, h * 0.49)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(skyline, skylinePaint);

    // Glowing Runner Silhouette at Sunset
    final runnerCenter = Offset(w * 0.52, h * 0.40);
    final runnerGlow = Paint()
      ..color = const Color(0xFFFFCC80).withValues(alpha: 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(runnerCenter, 45, runnerGlow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
