# Run to Claim — Flutter milestone 1

Starter implementation for VS Code + Flutter + Chrome:
- Login screen
- Registration screen
- Profile setup with live preview and player-color selection
- Shared theme, button, text field, and brand header widgets
- FastAPI HTTP service layer and secure token storage

## 1. Requirements

Install Flutter SDK and the VS Code Flutter/Dart extensions. Check the environment:

```bash
flutter doctor
flutter devices
```

## 2. Run

From this directory:

```bash
flutter pub get
flutter run -d chrome
```

If Chrome is not listed as a target, verify Chrome is installed and enabled as a Flutter web target.

## 3. Configure FastAPI

Edit `lib/config/api_config.dart`:
- `baseUrl`
- `loginPath`
- `registerPath`
- `profilePath`

The starter currently assumes:
- `POST /auth/login` accepts JSON `{ "email": "...", "password": "..." }`
- `POST /auth/register` accepts JSON `{ "full_name": "...", "email": "...", "password": "..." }`
- `PUT /users/me` accepts JSON `{ "username": "...", "display_name": "...", "player_color": "#C6F36B" }`
- Login/register may return `{ "access_token": "..." }` or `{ "token": "..." }`

These are examples, not facts about your existing backend. Change paths and request payloads to match your FastAPI Pydantic schemas. If your login uses `OAuth2PasswordRequestForm`, it usually expects `application/x-www-form-urlencoded` with `username` and `password`, so adapt the login request in `ApiClient`/`AuthService`.

The client sends `Authorization: Bearer <token>` for profile requests when a token is returned from login/register.

## 4. Enable CORS for local Chrome development

If the browser reports a CORS error, configure FastAPI middleware for your local Flutter web origin. Example for development only:

```python
from fastapi.middleware.cors import CORSMiddleware

app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:xxxxx",
        "http://127.0.0.1:xxxxx",
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

Replace `xxxxx` with the actual local port shown by Flutter. Do not use broad development CORS settings as a production security policy.

## 5. File structure

```text
lib/
  main.dart
  app_theme.dart
  config/api_config.dart
  screens/
    auth_screen.dart
    profile_setup_screen.dart
  services/
    api_client.dart
    auth_service.dart
  widgets/
    app_button.dart
    app_text_field.dart
    brand_header.dart
```

## Notes

- Profile setup is implemented as a form with a live preview.
- Username availability checking is not implemented because no endpoint was provided.
- After saving the profile, the app displays confirmation; the post-onboarding home/map screen is a later milestone.
- This starter does not assume or generate a backend. Match the API configuration to the backend you already built.
