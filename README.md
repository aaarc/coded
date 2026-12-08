# Coded

Coded is an offline Android tracker for LeetCode practice. Log a solve to watch a pixel-art flame transform into a mech. It holds its pose on your dashboard and home-screen widget until your next solve starts the animation again.

You enter each problem yourself. Your solve history and unlocks stay on your device, so you can use Coded without connecting a LeetCode account.

## Log a solve

Tap **Log a solve**, enter the problem number and name, then choose **Easy**, **Medium**, or **Hard**. You can log multiple problems on the same day. The dashboard shows today's count, your current streak, and the next milestone. The **Logbook** groups solves by the date you recorded them.

## How the streak works

One solve keeps a daily streak going. If you miss one day, you can recover it by logging two solves the following day. Extra solves count toward your total but cannot be saved for a future missed day.

For example, suppose you finish Monday on a five-day streak and miss Tuesday. Your second solve on Wednesday brings the streak to seven days and triggers the week-one milestone. Both problems appear under Wednesday in the Logbook.

## Unlocks and the home-screen widget

- **Library.** Your first solve reveals a mech from the hidden collection. Reach streak milestones to discover more and see their longer reveal animations. Locked entries hide their names and artwork until you earn them.
- **Widget.** Tap **Add home-screen widget** on the dashboard, or choose **Coded streak** from your launcher's widget picker. Once you unlock a mech, its reveal plays when the widget loads and ends on the robot. Tap the artwork to watch it again or tap the streak to log another solve.

## Run on Android

Use a Flutter SDK compatible with Dart 3.8.1 or later in the 3.x series, an Android SDK, and a connected Android device or running emulator. From the project root, run:

```sh
flutter pub get
flutter run
```

To build an installable test APK, run `flutter build apk --debug`. The APK is written to `build/app/outputs/flutter-apk/app-debug.apk`.

## Development

The app UI and streak logic are written in Flutter and Dart. The native Android widget is written in Kotlin and uses animation frames rendered from the same Flutter artwork as the dashboard.

Run `flutter test` to check streak recovery, milestone unlocks, replay, and persistence. Run `flutter analyze` for static analysis.
