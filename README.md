# Wakey

A simple alarm app for Android and iPhone. The alarm only stops when you solve a puzzle.

## What is in it

- One list of alarms with on/off switches. Tap + to add, tap an alarm to edit, swipe left to delete.
- One edit screen: time, repeat days, puzzle, difficulty, optional label, and a "Try this puzzle" button.
- People (top right of the list): sign in, link with partner, family or friends, and choose who may set alarms for you. Alarms they set show "From <name>"; you can switch them off, and they are told. Needs Firebase, see FIREBASE_SETUP.md.
- A ringing screen with no snooze and no stop button. Back does nothing. Swiping the app or the notification away does not silence it.

| Puzzle | Easy | Medium | Hard |
|---|---|---|---|
| Math | 3 sums, a + b | 3 sums, a × b + c | 5 sums, a × b − c with bigger numbers |
| Memory | 3×3 grid, 3 tiles, 1 round | 4×4, 5 tiles, 2 rounds | 5×5, 7 tiles, 3 rounds |
| Shake | 20 shakes | 40 shakes | 70 shakes |
| Typing | short phrase | one sentence | longer sentence, capitals and punctuation count |

## Status

The code has not been compiled or run yet, and the security rules and push function have not been tested against a real Firebase project. Expect a round of fixes on the first build.

## Run it on Android (Windows)

1. Install Flutter 3.41 or newer and Android Studio: https://docs.flutter.dev/get-started/install/windows
2. In this folder run: `powershell -ExecutionPolicy Bypass -File .\setup.ps1`
3. Connect an Android phone with USB debugging on (or start an emulator) and run `flutter run`.

On Samsung, Xiaomi, Oppo and similar phones, also turn off battery optimisation for the app, or the system may stop alarms.

## Run it on iPhone

This needs a Mac with Xcode; an iPhone app cannot be built on Windows. On the Mac, after running the same `flutter create` and `flutter pub add` commands from `setup.ps1`:

1. In Xcode, Runner > Signing & Capabilities > Background Modes: tick "Audio, AirPlay, and Picture in Picture" and "Background fetch".
2. In `ios/Runner/Info.plist` add `BGTaskSchedulerPermittedIdentifiers` with the item `com.gdelataillade.fetch`.
3. In `ios/Runner/AppDelegate.swift` add `import UserNotifications` and `import alarm`, and inside `didFinishLaunchingWithOptions` add:
   `UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate` and `SwiftAlarmPlugin.registerBackgroundTasks()`
4. In `ios/Podfile`, enable notification permission for permission_handler (`PERMISSION_NOTIFICATIONS=1`), as described in that package's README.

iPhone limit: if the app is force-closed from the app switcher, the alarm will not ring. The app shows a warning notification when that happens. Android does not have this limit.

## Where things are

- `app_src/lib/main.dart` starts the app and opens the ringing screen when an alarm goes off
- `app_src/lib/models.dart` alarm data, puzzle types, difficulty levels
- `app_src/lib/alarm_store.dart` saves alarms and schedules them
- `app_src/lib/home_screen.dart`, `edit_screen.dart`, `ring_screen.dart` the three screens
- `app_src/lib/cloud.dart` sign-in, people, shared alarms (Firebase)
- `app_src/lib/people_screen.dart`, `partner_alarms_screen.dart` the two partner screens
- `firebase/` security rules and the push function
- `app_src/lib/puzzles/` one file per puzzle; change counts and difficulty numbers at the top of each file
