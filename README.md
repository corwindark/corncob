# Corncob - Todo List App

A beautiful, minimal todo list app that blends the functionality of a calendar event with a task list. Built with Flutter.

## Features

- **Day View**: Navigate through days with swipe gestures or arrow buttons
- **Recurring Tasks**: Create daily, weekly, monthly, or yearly recurring tasks
- **Series Editing**: Edit single instances, this-and-following, or all tasks in a series (like calendar apps)
- **Animated Completion**: Satisfying checkbox animations with burst effect and strikethrough
- **Local Storage**: All data stored locally using SQLite (Drift)

## Screenshots

The app features a warm coral accent color with a clean cream background for a pleasant, minimal aesthetic.

## Getting Started

### Prerequisites

1. **Flutter SDK** - [Install Flutter](https://docs.flutter.dev/get-started/install)
2. **Android Studio** - For Android SDK and emulator
3. **Enable Developer Mode on Windows** (for plugin symlinks):
   ```
   start ms-settings:developers
   ```

### Installation

```bash
# Clone and navigate to the project
cd corncob

# Get dependencies
flutter pub get

# Generate Drift database code (already done, but run if you modify database.dart)
dart run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
```

### Running on Android

**Using an emulator:**
1. Open Android Studio → Virtual Device Manager
2. Create and start an Android emulator
3. Run: `flutter run`

**Using a physical device:**
1. Enable Developer Options on your Android phone:
   - Go to Settings → About Phone
   - Tap "Build Number" 7 times
2. Enable USB Debugging in Developer Options
3. Connect phone via USB
4. Run: `flutter run`

## Project Structure

```
lib/
├── main.dart                 # App entry point
├── database/
│   └── database.dart         # Drift SQLite database
├── models/
│   ├── recurrence.dart       # RecurrenceType enum
│   └── task.dart             # SeriesEditOption enum
├── providers/
│   └── task_provider.dart    # Riverpod state management
├── screens/
│   ├── day_view_screen.dart  # Main task list screen
│   └── task_edit_screen.dart # Create/edit task screen
└── widgets/
    ├── animated_checkbox.dart # Checkbox with burst animation
    ├── day_navigator.dart     # Date navigation header
    ├── series_edit_dialog.dart # Recurring task edit options
    └── task_tile.dart         # Task list item
```

## Tech Stack

- **Flutter 3.x** - UI framework
- **Riverpod** - State management
- **Drift** - SQLite database ORM
- **Google Fonts** - Typography (Nunito & Quicksand)

## Building for Release

```bash
# Build APK
flutter build apk

# Build App Bundle (for Play Store)
flutter build appbundle
```

The release APK will be at `build/app/outputs/flutter-apk/app-release.apk`

## Future iOS Support

This app is built with Flutter, so it can be easily deployed to iOS when you have access to a Mac. The same codebase will work on both platforms.

## License

MIT License
