# Treasure Hunt

A Firebase-backed Flutter app for running live, QR-powered treasure-hunt games.

## Features

- Participant login with a live score and current-clue view.
- QR scanning that validates clue order and prevents duplicate scoring.
- Admin dashboard for creating riddles, generating QR codes, and resetting teams.
- Real-time team leaderboard powered by Cloud Firestore.
- Optional clue images and external intel links stored in Firebase Storage.

## Tech stack

- Flutter and Dart
- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- `mobile_scanner`, `qr_flutter`, and `image_picker`

## Screenshots

| Login | Admin dashboard |
| --- | --- |
| `docs/screenshots/login.png` | `docs/screenshots/admin-dashboard.png` |

## Run locally

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and connect an Android device or start an emulator.
2. Create a Firebase project and enable Email/Password sign-in in Firebase Authentication.
3. Register your Android app in Firebase and download `google-services.json` to `android/app/google-services.json`. This file is intentionally gitignored.
4. Create an admin Firebase Authentication user and assign its ID token the custom claim `{ "admin": true }` using the Firebase Admin SDK.
5. Configure Firestore and Storage security rules so only users with the `admin` claim can manage teams, riddles, and uploads.
6. Install dependencies and run the app:

   ```bash
   flutter pub get
   flutter run
   ```

## Security notes

- Firebase configuration, environment files, and signing material are excluded from version control.
- Admin access uses Firebase Authentication and requires an `admin` custom claim; the app contains no default credentials.
- Use a distinct password for each team in a production event and avoid storing plaintext passwords in Firestore.
