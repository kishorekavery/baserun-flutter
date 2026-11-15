import 'package:run_to_claim/data/api/api_client.dart';
import 'package:run_to_claim/data/models/app_config_response.dart';
import 'package:run_to_claim/data/models/color_palette_response.dart';

class AppInfoService {
  final ApiClient _client;

  AppInfoService({ApiClient? client}) : _client = client ?? ApiClient();

  /// Screen 1: Splash Screen API
  /// GET /api/v1/app/config
  Future<AppConfigResponse> getAppConfig() async {
    final response = await _client.get('/api/v1/app/config');
    return AppConfigResponse.fromJson(response as Map<String, dynamic>);
  }

  /// Screen 4: Choose Your Identity Color Palette
  /// GET /api/v1/app/color-palette
  Future<ColorPaletteResponse> getColorPalette() async {
    final response = await _client.get('/api/v1/app/color-palette');
    return ColorPaletteResponse.fromJson(response as Map<String, dynamic>);
  }
}
