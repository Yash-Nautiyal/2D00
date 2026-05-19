# 2DOO - Smart Task Management App

Mobile-first productivity app for planning, tracking, and completing tasks with a clean, minimal interface.


<a href="[[[https://play.google.com/store/apps/details?id=com.avjindersinghsekhon.minimaltodo&utm_source=global_co&utm_medium=prtnr&utm_content=Mar2515&utm_campaign=PartBadge&pcampaignid=MKT-AC-global-none-all-co-pr-py-PartBadges-Oct1515-1](https://play.google.com/store/apps/details?id=tech.app2doo)](https://play.google.com/store/apps/details?id=tech.app2doo&pcampaignid=web_share](https://play.google.com/store/apps/details?id=tech.app2doo))">
<img alt="Get it on Google Play" src="https://play.google.com/intl/en_us/badges/images/apps/en-play-badge.png" height="50px"/>
</a>


## Table of Contents

- [About the Project](#about-the-project)
- [Screenshots](#screenshots)
- [Key Features](#key-features)
- [Tech Stack](#tech-stack)
- [Setup / Installation](#setup--installation)
- [Approach](#approach)
- [License](#license)

## About the Project

2DOO is designed for people who want strong daily planning without the complexity of heavyweight project management tools.

The app focuses on:

- fast task capture and organization,
- clear prioritization and due tracking,
- visual productivity feedback,
- reliable reminders, overdue notifications and account-level sync.

Each authenticated user can manage tasks with metadata such as due date/time, priority, subtasks, tags, and completion status.

## Screenshots

Play Store-style preview strip:

<p align="start">
  <img src="assets/screenshots/Screenshot1.png" alt="2DOO Screenshot 1" width="180" />
  <img src="assets/screenshots/Screenshot2.png" alt="2DOO Screenshot 2" width="180" />
  <img src="assets/screenshots/Screenshot3.png" alt="2DOO Screenshot 3" width="180" />
  <img src="assets/screenshots/Screenshot4.png" alt="2DOO Screenshot 4" width="180" />
  <img src="assets/screenshots/Screenshot5.png" alt="2DOO Screenshot 5" width="180" />
</p>

## Key Features

- Overdue task alerts so missed deadlines are immediately visible
- Daily focus workflow via time buckets: Today, Tomorrow, This Week, This Month
- Smart task lifecycle tracking with automatic `overdue` and `completed` status transitions
- Productivity analytics with chart-based and calendar-based performance visibility
- Real-time sync with Supabase so task state stays consistent across updates
- Push notification infrastructure with secure device-token mapping (`user_device_tokens`)
- Foreground notification delivery for in-app FCM messages
- Personalized experience with persistent theme presets, dark/light mode, and typography settings

## Tech Stack

### Frontend

- `Flutter` / `Dart`
- `flutter_bloc`, `bloc`, `equatable`

### Backend and Auth

- `supabase_flutter`
- Supabase Auth
- Supabase Postgres RPC functions
- Supabase Edge Functions

### Notifications and Monitoring

- `firebase_core`
- `firebase_messaging`
- `flutter_local_notifications`
- `firebase_analytics`
- `firebase_crashlytics`

## Setup / Installation

### 1) Prerequisites

- Flutter SDK (Dart `^3.7.2`)
- Supabase project
- Firebase project configured for target platforms

### 2) Install dependencies

```bash
git clone <your-repo-url>
cd task_app
flutter pub get
```

### 3) Configure environment variables

Create `config.json` in the root:

```json
{
  "SUPABASE_URL": "your_supabase_project_url",
  "SUPABASE_ANON_KEY": "your_supabase_anon_key"
}
```

### 4) Configure Firebase

- Ensure `lib/firebase_options.dart` is generated for your Firebase project.
- Add platform-specific Firebase config files in Android/iOS folders.

### 5) Run the app

```bash
flutter run --dart-define-from-file=config.json
```

### 6) Release build

```bash
flutter build appbundle --release --dart-define-from-file=config.json
```

## Approach

- Feature-first folder organization
- Centralized routing and route guarding via `AppRouter` + route guard logic
- BLoC state management:
  - `AuthBloc` for auth session lifecycle
  - `DashboardBloc` for task and filter state
  - `ThemeBloc` for persisted personalization
- Repository pattern for data access decoupling
- Optimistic UI updates with Supabase persistence and real-time update subscriptions

## License

No license file is currently defined in this repository.
