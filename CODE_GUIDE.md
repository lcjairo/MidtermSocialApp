# K-Files Code Guide

This guide explains the main parts of the app so you can present it confidently.

## 1) App Startup (`lib/main.dart`)
- Initializes Firebase with `DefaultFirebaseOptions.currentPlatform`.
- Starts live Firestore subscriptions for:
  - `posts` via `PostRepository.subscribe(feedPosts)`
  - `stories` via `StoryRepository.subscribe(stories)`
- Listens to auth changes and loads the signed-in user profile into `currentUser`.
- Shows:
  - `AuthPage` when signed out
  - main navigation when signed in

## 2) Shared App State (`lib/app_state.dart`)
- Holds models used by UI and services:
  - `UserAccount`, `PostItem`, `StoryItem`, `CommentItem`
- Uses `ValueNotifier` for reactive UI state:
  - `currentUser`, `feedPosts`, `stories`
  - error notifiers: `feedPostsError`, `storiesLoadError`
- `fromFirestore` factories map Firestore docs into app models.

## 3) Auth and User Profile (`lib/services/auth_service.dart`)
- Sign in / register with Firebase Auth (email+password).
- Saves profile data in Firestore `users/{uid}`.
- Loads full profile for the currently authenticated user.
- Updates display name / username / password.

## 4) Posts and Stories (`lib/services/post_repository.dart`, `story_repository.dart`)
- Subscribe to Firestore streams with ordering by `createdAt`.
- Convert docs into UI models and push them to `ValueNotifier`s.
- Upload image bytes to Storage first, then save document in Firestore.
- Capture stream errors into `feedPostsError` / `storiesLoadError` for visibility.

## 5) Storage Uploads (`lib/services/storage_service.dart`)
- Upload paths:
  - posts: `posts/{postId}/media.jpg`
  - stories: `stories/{storyId}/media.jpg`
  - avatars: `avatars/{uid}.jpg`
- Returns download URL used by Firestore docs and UI.

## 6) Image Rendering (`lib/widgets/firebase_storage_image.dart`)
- Single reusable widget for remote image URLs.
- On mobile: tries Firebase Storage SDK byte loading for Firebase URLs.
- On web: uses `Image.network` (avoids known web SDK cast issue for `getData`).
- Displays fallback placeholder and debug tooltip on failures.

## 7) Firebase Configuration
- `lib/firebase_options.dart` + `android/app/google-services.json` are both configured for:
  - project: `midterm-act-639df`
- This ensures web and Android point to the same backend data.

## 8) Rules Used
- Firestore (`firebase/firestore.rules`):
  - users: authenticated read, owner write
  - posts/stories: public read, authenticated create
- Storage (`firebase/storage.rules`):
  - public read, authenticated write

## 9) What Syncs Across Devices
- Anything stored in Firebase (auth profile, posts, stories, image URLs) syncs.
- Logging into the same account on web/mobile shows the same data.
