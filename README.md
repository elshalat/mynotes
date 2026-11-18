# MyNotes

MyNotes is a cross-platform Flutter application for creating, editing, deleting, and sharing personal notes. Authentication is handled with Firebase Authentication, and notes are synchronized in real time with Cloud Firestore.

## Features

- Email and password registration
- Google sign-in on iOS and Android
- Login and logout
- Email verification
- Password reset
- Create and edit notes
- Delete notes
- Real-time note synchronization
- Share note content
- Loading overlays and authentication error dialogs
- Notes isolated by Firebase user ID

## Tech Stack

- Flutter and Dart
- Flutter BLoC
- Firebase Core
- Firebase Authentication
- Cloud Firestore
- Equatable
- Flutter Test

## Architecture

The project uses a layered architecture with feature-oriented folders and BLoC-based state management.

## Google Sign-In Setup

The app's Google sign-in flow uses Firebase Authentication and the official
`google_sign_in` Flutter plugin on iOS and Android.

1. In the Firebase console, open **Authentication > Sign-in method** and enable
   **Google**. Set a support email if prompted.
2. For Android, add the app's SHA-1 and SHA-256 signing certificate fingerprints
   under **Project settings > Your apps > Android app**. For the local debug
   certificate on Windows, run:

   ```powershell
   keytool -list -v -alias androiddebugkey -keystore "$env:USERPROFILE\.android\debug.keystore" -storepass android -keypass android
   ```

   Add the release signing fingerprints as well before publishing. After
   updating Firebase, download the refreshed `google-services.json` and replace
   `android/app/google-services.json`.
3. For iOS, the Google OAuth client ID and reversed client ID from
   `GoogleService-Info.plist` must match the `GIDClientID` and URL scheme entries
   in `ios/Runner/Info.plist`. These entries are already configured for the
   current iOS bundle identifier. If you replace the Firebase app or bundle ID,
   update them from the new plist.
4. Fetch dependencies and run the app:

   ```bash
   flutter pub get
   flutter run
   ```

The Android Firebase configuration currently contains the matching Android app
and a Web OAuth client, which the Android Google Sign-In plugin requires.
