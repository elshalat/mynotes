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
- Share note content with others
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
- Integration Test

## Architecture

The project uses a layered architecture with feature-oriented folders and BLoC-based state management.

