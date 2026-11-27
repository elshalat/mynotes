# MyNotes

MyNotes is a cross-platform Flutter application for creating, editing, deleting, and sharing personal notes. Authentication is handled with Firebase Authentication, and notes are synchronized in real time with Cloud Firestore.

## Features

- Register and sign in with email and password, or Google on iOS and Android
- Email verification and password reset
- Create, edit, and delete rich-text notes
- Real-time note synchronization with notes isolated by Firebase user ID
- Add images to notes; image files are uploaded to Cloudflare R2 through an authenticated Worker
- Share note content with other apps
- Light and dark themes, loading states, and user-facing error dialogs

## Tech Stack

- Flutter and Dart
- State management: BLoC (`bloc`, `flutter_bloc`)
- Rich-text editing: Flutter Quill
- Authentication and data: Firebase Core, Firebase Authentication, Cloud Firestore, Google Sign-In
- Image storage: Cloudflare Workers and R2; the TypeScript Worker verifies Firebase ID tokens with `jose`
- Supporting packages: `image_picker`, `http`, `share_plus`, Equatable
- Testing: Flutter Test and Integration Test

## Architecture

The project uses a layered architecture with feature-oriented folders and BLoC-based state management.
