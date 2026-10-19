# BaseRun API Client SDK (Flutter / Dart)

Production-grade, null-safe, testable Dart/Flutter API client SDK for the **Run to Claim (BaseRun)** platform. This SDK mirrors the backend API specification across all 12 mobile screens and routers.

---

## 1. Architecture & Deliverables Overview

```text
lib/
├── api/
│   ├── api_config.dart          # Environment switch, URLs, TokenStore
│   └── api_client.dart          # HTTP client, interceptor, alias redirect, ApiException
├── models/
│   ├── enums.dart               # SocialProvider, RunStatus, TerritoryStatus
│   ├── app_config_response.dart
│   ├── color_palette_item.dart
│   ├── color_palette_response.dart
│   ├── login_request.dart
│   ├── login_response.dart
│   ├── register_request.dart
│   ├── register_response.dart
│   ├── check_username_response.dart
│   ├── social_login_request.dart
│   ├── update_identity_request.dart
│   ├── identity_response.dart
│   ├── nearby_territory_item.dart
│   ├── nearby_territories_response.dart
│   ├── home_map_territory.dart
│   ├── home_map_response.dart
│   ├── start_run_request.dart
│   ├── start_run_response.dart
│   ├── gps_point.dart
│   ├── location_batch.dart
│   ├── telemetry_response.dart
│   ├── run_control_response.dart
│   ├── live_run_stats_response.dart
│   ├── finish_run_request.dart
│   ├── run_summary_response.dart
│   ├── claim_from_run_request.dart
│   ├── territory_claimed_response.dart
│   ├── territory_detail_response.dart
│   ├── challenge_request.dart
│   ├── challenge_response.dart
│   ├── club_item.dart
│   ├── club_list_response.dart
│   ├── club_leaderboard_member.dart
│   ├── club_leaderboard_response.dart
│   ├── join_club_response.dart
│   ├── full_user_profile_response.dart
│   ├── run_history_item.dart
│   ├── run_history_response.dart
│   ├── achievement_item.dart
│   ├── achievements_response.dart
│   ├── base_item.dart
│   ├── base_list_response.dart
│   ├── user_stats_response.dart
│   ├── telemetry_point_item.dart
│   ├── activity_telemetry_response.dart
│   ├── claim_base_response.dart
│   ├── run_path.dart
│   ├── root_health_response.dart
│   └── db_health_response.dart
├── services/
│   ├── app_info_service.dart     # Screen 1, 4 (config, color palette)
│   ├── auth_service.dart         # Screen 2, 3 (login, register, check-username, social)
│   ├── users_service.dart        # Screen 4, 12 (identity, profile, runs, achievements)
│   ├── runs_service.dart         # Screen 6, 7, 8 (start, telemetry, live, finish)
│   ├── territories_service.dart  # Screen 5, 6, 9, 10 (nearby, home map, claim, challenge)
│   ├── clubs_service.dart        # Screen 11 (clubs, join, leaderboard, territories)
│   └── health_service.dart       # Root & DB health checks
test/
└── services/
    ├── api_config_env_test.dart
    ├── app_info_service_test.dart
    ├── auth_service_test.dart
    ├── users_service_test.dart
    ├── runs_service_test.dart
    ├── territories_service_test.dart
    ├── clubs_service_test.dart
    └── health_service_test.dart
```

---

## 2. Environment Configuration & Backend URL (`.env`)

You can change the target backend URL by editing `.env` in the project root:

```env
# .env
BACKEND_URL=https://baserun-backend-gamma.vercel.app
ENVIRONMENT=production
```

### Changing the Backend URL:
- **Active Vercel Cloud Backend**: `BACKEND_URL=https://baserun-backend-gamma.vercel.app`
- **Local machine (macOS/Desktop/Web)**: `BACKEND_URL=http://127.0.0.1:8000`
- **Android Emulator**: `BACKEND_URL=http://10.0.2.2:8000`
- **iOS Simulator**: `BACKEND_URL=http://localhost:8000`
- **Physical Device / Local Wi-Fi**: `BACKEND_URL=http://192.168.1.120:8000`

### Dynamic Changeability in Dart:
You can also change or override the URL at runtime in Dart:
```dart
// Change URL dynamically anywhere in the app
ApiConfig.setBaseUrl('https://api.yourbaserun.com');

// Or switch environment preset
ApiConfig.setEnvironment(Environment.androidEmulator);
```

---

## 3. Quickstart: Authentication & Token Flow

The SDK manages authentication tokens via `ApiConfig.tokenStore` and attaches `Authorization: Bearer <token>` automatically on all `auth: bearer` endpoints.

```dart
import 'package:run_to_claim/api/api_config.dart';
import 'package:run_to_claim/models/enums.dart';
import 'package:run_to_claim/models/login_request.dart';
import 'package:run_to_claim/models/update_identity_request.dart';
import 'package:run_to_claim/services/auth_service.dart';
import 'package:run_to_claim/services/users_service.dart';

Future<void> main() async {
  // 1. Initialize configuration from .env
  await ApiConfig.init();


  final authService = AuthService();
  final usersService = UsersService();

  // 2. Login Flow: authenticate and automatically store JWT Bearer token
  final loginResponse = await authService.login(
    const LoginRequest(
      username: 'adventurer99',
      password: 'Password123!',
    ),
  );
  print('Logged in successfully! Token: ${loginResponse.accessToken}');

  // 3. Protected Endpoint: Access user profile (Bearer token injected automatically)
  final profile = await usersService.getCurrentUserProfile();
  print('Runner: @${profile.username}, Territories: ${profile.totalTerritories}');

  // 4. Update Identity: Validates hex color (#RRGGBB) format before sending
  final updated = await usersService.updateIdentity(
    const UpdateIdentityRequest(
      territoryColor: '#00E5FF',
      avatarUrl: 'https://example.com/avatar.jpg',
    ),
  );
  print('Territory color updated: ${updated.territoryColor}');

  // 5. Logout Flow: Clears stored token
  await authService.logout();
}
```

---

## 3. Engineering Highlights

1. **Alias Redirect Map**: `/auth/login` and `/auth/register` are resolved transparently to `/api/v1/bases/login` and `/api/v1/bases/register`.
2. **Hex Color Validation**: `UsersService.updateIdentity` asserts `#RRGGBB` hex color format prior to dispatch, throwing `ApiException(statusCode: 400, code: 'validation_error')` on malformed inputs.
3. **Telemetry Batching**: `RunsService.postTelemetry` accepts a `List<GpsPoint>` and serializes to the backend specification:
   ```json
   {
     "activity_id": "...",
     "user_id": "...",
     "points": [ ... ]
   }
   ```
4. **Clean Error Handling**: Centralized `ApiException` captures HTTP status code, error detail, error code, and raw body. Raw exceptions are never thrown.
5. **No `dynamic` in Public Signatures**: Every request body, path parameter, query parameter, and return value is explicitly typed.

---

## 4. Running Tests

Run the complete unit test suite covering all services, serialization, validation, and 401 unauthenticated flows:

```bash
flutter test
```
