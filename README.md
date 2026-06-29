# CHARCHA Frontend

AI-powered civic intelligence platform frontend — Flutter PWA (Web + Android + iOS).

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter (Material 3) |
| Language | Dart 3.x |
| State Management | Provider |
| Networking | Dio + HTTP |
| Routing | Go Router |
| Location | Geolocator + Google Maps |
| Storage | Shared Preferences |
| PWA | Web manifest + service worker |

## Project Structure

```
frontend/
├── lib/
│   ├── config/
│   │   ├── app_config.dart    # App-wide constants & config
│   │   └── theme.dart         # Material 3 theme (colors, typography)
│   ├── screens/
│   │   └── home_screen.dart   # Placeholder home screen
│   └── main.dart              # App entry point
├── assets/
│   ├── images/                # Image assets
│   └── icons/                 # SVG/PNG icons
├── web/
│   ├── index.html             # PWA entry HTML
│   ├── manifest.json          # PWA manifest
│   └── icons/                 # PWA icons
├── android/                   # Android platform config
├── ios/                       # iOS platform config
├── test/                      # Widget & unit tests
├── firebase.json              # Firebase Hosting config
├── .env                       # Environment variables
├── .env.example               # Environment template
└── pubspec.yaml               # Flutter dependencies
```

## Setup

```bash
cd frontend
flutter pub get
cp .env.example .env
# Edit .env with your backend API URL
flutter run -d chrome   # Runs on web at http://localhost:8080
```

## Build for Web (PWA)

```bash
flutter build web --release
```

Output goes to `build/web/`. This includes the PWA manifest and service worker.

## Environment Variables

See [`.env.example`](.env.example):

| Variable | Description | Example |
|----------|-------------|---------|
| `API_BASE_URL` | Backend API base URL | `http://localhost:5000/api` |
| `GOOGLE_MAPS_API_KEY` | Google Maps API key | `your-key` |

## Deployment

Deployed to **Firebase Hosting** (GCP free tier). See the root [`docs/DEPLOYMENT.md`](../docs/DEPLOYMENT.md) for full instructions.

```bash
firebase deploy --only hosting
```

## Planned Screens (Phase 1 MVP)

- [ ] Authentication (Login / Register)
- [ ] Community Feed
- [ ] AI Issue Reporting (upload photo → AI analysis)
- [ ] Issue Detail & Tracking (lifecycle timeline)
- [ ] Authority Directory
- [ ] Authority Dashboard
- [ ] User Profile & Impact Score
