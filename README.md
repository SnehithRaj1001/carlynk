# autonova

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Environment Setup

Create a local `.env` file in the project root before running the app. The app reads Firebase and Cloudinary values from that file at startup.

Required keys:
- `CLOUDINARY_CLOUD_NAME`
- `CLOUDINARY_UPLOAD_PRESET`
- `FIREBASE_API_KEY_WEB`
- `FIREBASE_APP_ID_WEB`
- `FIREBASE_MEASUREMENT_ID_WEB`
- `FIREBASE_API_KEY_ANDROID`
- `FIREBASE_APP_ID_ANDROID`
- `FIREBASE_API_KEY_IOS`
- `FIREBASE_APP_ID_IOS`
- `FIREBASE_ANDROID_CLIENT_ID`
- `FIREBASE_IOS_CLIENT_ID`
- `FIREBASE_IOS_BUNDLE_ID`
- `FIREBASE_API_KEY_WINDOWS`
- `FIREBASE_APP_ID_WINDOWS`
- `FIREBASE_MEASUREMENT_ID_WINDOWS`
- `FIREBASE_MESSAGING_SENDER_ID`
- `FIREBASE_PROJECT_ID`
- `FIREBASE_AUTH_DOMAIN`
- `FIREBASE_STORAGE_BUCKET`

## Offer Payments (Dummy)

Important: native platform Firebase config files (`android/app/google-services.json` and `ios/Runner/GoogleService-Info.plist`) have been redacted in this repo. To run on device or emulator, place your original files locally:

Android:
1. Copy your downloaded `google-services.json` into `android/app/google-services.json`.

iOS:
1. Copy `GoogleService-Info.plist` into `ios/Runner/GoogleService-Info.plist`.

These files are intentionally ignored by git for security — keep them out of version control.

Chat offer finalization currently uses a dummy payment flow for local/demo use.

When the buyer taps `Finalize Offer` on an accepted offer:
- message payment status changes to `processing`
- then automatically changes to `paid`
