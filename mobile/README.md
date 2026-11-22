# Clops GTM Mobile

Flutter companion app for founders using the Clops GTM workspace. It includes account sign-in and free organization onboarding, a founder-focused GTM overview, readable market research reports, workflow execution and reports, workspace settings, and secure OpenAI key setup.

## Run locally

Start the API and PostgreSQL services from the repository root with `docker compose up -d db api`. Then start Flutter with an API address reachable from your device:

```sh
cd mobile
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8001
```

`10.0.2.2` reaches the host machine from the Android emulator. The app selects that address automatically on Android unless `API_BASE_URL` is set. For the iOS simulator, use `http://localhost:8001`. For a physical device, set `API_BASE_URL` to the computer's LAN address or a public HTTPS API URL. The Flutter web development server uses port `3002`; the API's CORS origins must include `http://localhost:3002`.

## Build

```sh
flutter analyze
flutter test
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
flutter build ios --release --dart-define=API_BASE_URL=https://api.example.com
```

The app stores the sign-in token with `shared_preferences`. The OpenAI key is sent to the existing organization API key endpoint, where the backend encrypts it. Do not ship a development HTTP endpoint in a production build.
