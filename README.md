# BaseRun API Client SDK (Flutter / Dart)

Production-grade, null-safe, testable Dart/Flutter API client SDK for the **BASER (BaseRun)** platform. This SDK mirrors the backend API specification across all 12 mobile screens and routers.

---

## 1. Architecture

```text
lib/
├── main.dart                    # Loads .env, installs SecureTokenStore, runs the app
├── app.dart                     # Routes (typed args), global 401 → login redirect
├── core/
│   ├── theme/app_theme.dart     # Light/dark palette, AppTheme.fromHex
│   ├── utils/geo.dart           # WKT parsing, distance/area, run formatting
│   └── widgets/                 # OsmTurfMap, bottom nav, buttons, error/empty states
├── data/
│   ├── api/                     # ApiConfig (env, TokenStore), ApiClient (timeouts, errors)
│   ├── models/                  # Typed request/response models (match /openapi.json)
│   └── services/                # One service per API area + device services
│       ├── session_service.dart # Signed-in runner (GET /users/me), restore/sign-out
│       ├── auth_service.dart    # login, register, check-username, logout
│       ├── users_service.dart   # profile, identity, runs, territories, achievements
│       ├── runs_service.dart    # start, telemetry, pause/resume, finish
│       ├── territories_service.dart  # nearby, home map, claim, detail, challenge
│       ├── clubs_service.dart   # list, join, leaderboard
│       ├── friends_service.dart # search, requests, friends (spec: friends_api.md)
│       ├── avatar_service.dart  # photo pick → crop → 512px JPEG → upload (spec: avatar_api.md)
│       ├── notifications_service.dart, notification_center.dart  # feed + unread badge (spec: notifications_api.md)
│       ├── device_location_service.dart  # permissions + GPS (Android foreground service)
│       ├── route_proximity_service.dart  # pocket sensor + nearest-territory route
│       ├── heading_service.dart # gyro + compass fusion for the map's direction beam
│       └── pedometer_service.dart
└── features/
    ├── welcome/   auth/   location/   home/   clubs/   friends/   notifications/   profile/   territory/
    └── run/
        ├── run_tracker.dart     # GPS filtering, distance, loop closure, telemetry buffer
        └── run_in_progress_screen.dart, run_summary_screen.dart, run_models.dart
```

Screens talk to the backend only through the typed services; there is no mock
or fallback data. Failures surface as retryable error states using
`ApiException.userMessage`.

### Run → claim flow

1. `POST /api/v1/runs/start` (after location permission and a GPS fix).
2. `RunTracker` accepts fixes with accuracy ≤ 30 m, ignores sub-3 m jitter and
   >12 m/s jumps, excludes paused time, and buffers points to
   `POST /runs/{id}/telemetry` every 10 s / 20 points (retried on failure).
3. The loop closes once the runner has covered ≥ 300 m and returned within
   50 m of the first fix (the server's claim rule; its `is_loop_closed`
   verdict from telemetry/finish always wins).
4. `POST /runs/{id}/finish` sends steps, active seconds, end position and all
   points; the server computes distance/duration/pace. The summary offers
   `POST /territories/claim-from-run` only for closed, unclaimed loops, and the
   result screen handles `success`, `fortified`, `takeover` and
   `challenge_failed`.
5. Offline starts use a client-generated `act_…` id; the server creates the
   run from the first telemetry batch or the finish call.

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
import 'package:run_to_claim/data/api/api_config.dart';
import 'package:run_to_claim/data/models/login_request.dart';
import 'package:run_to_claim/data/models/update_identity_request.dart';
import 'package:run_to_claim/data/services/auth_service.dart';
import 'package:run_to_claim/data/services/users_service.dart';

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

## 4. Engineering Highlights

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

## 5. Running Tests

Run the unit and widget tests (services, run tracking, and end-to-end screen
flows against an in-memory fake backend built from real API responses):

```bash
flutter test
```
