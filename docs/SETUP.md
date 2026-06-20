# Running Zona locally

This repo contains the Flutter app and the Supabase database design. Follow
these steps to run it on your machine.

## 1. Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.3+)
- An Android/iOS device or emulator
- A free [Supabase](https://supabase.com) account

## 2. Set up the database

1. Create a new project at supabase.com.
2. Open **SQL Editor** and run the contents of `supabase/schema.sql`.
   (It creates the tables, security rules, and the discovery functions.)
3. In **Storage**, create a **public** bucket named `photos`.
4. In **Authentication → Providers**, enable **Google** and follow Supabase's
   guide to add your Google OAuth client IDs.

## 3. Connect the app

Get your **Project URL** and **anon key** from
**Project Settings → API**, then run the app with them:

```bash
flutter pub get

flutter run \
  --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY \
  --dart-define=GOOGLE_WEB_CLIENT_ID=YOUR-CLIENT-ID.apps.googleusercontent.com
```

(You can also paste the values directly into `lib/config/supabase_config.dart`
for quick testing, but don't commit real keys.)

## 4. Platform setup for native pieces

- **Location:** add location permission strings to
  `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`
  (the `geolocator` package docs list the exact keys).
- **Google sign-in:** add the OAuth redirect `io.zona.app://login-callback`
  to Supabase **Auth → URL Configuration**, and configure the native
  redirect schemes per the `supabase_flutter` deep-linking guide.

## 5. What works once connected

- Google sign-in → first-run profile setup (name, gender, photo)
- Discovery grid of nearby people (photo only)
- Send / receive connection requests
- Accept with the **reveal sheet** (name / socials / green-card chat)
- Real-time chat when the green card is granted

## App structure

```
lib/
  config/      Supabase keys + theme
  models/      Dart models mirroring the DB tables
  services/    ZonaService — all backend calls
  screens/     UI: login, profile setup, discovery, requests, reveal, chat
```
