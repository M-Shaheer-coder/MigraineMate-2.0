# Migraine Mate X • Flutter project

The supplied MigraineMate_Aurora_Starter (2).zip matched the pre-map source. This edition includes the 3D map and the Migraine Mate X upgrades. Generated builds, IDE caches, debug logs and machine-specific SDK paths are omitted. Your existing Firebase client configuration, sign-in, account data paths, rules file, mail reset, medication and hydration records, emergency contact dialer and PDF service are included. No cloud changes are required for the existing owner-only rules. No cloud services have been deployed as part of this update.

## New in 2.2 • One Send button

Ask Neura in the AI tab. Typing, pressing the keyboard Send key and voice commands use the same automatic choices. The old row of method buttons has been removed.

| Message | Action |
| --- | --- |
| How many migraines did I have this month? | Filter account records in the app |
| Which of those were severe? | Reuse the previous selection |
| What causes migraine aura? | Ask the existing online AI |
| Search the web for migraine and sleep | Open medical-site results |
| Find studies on migraine and sleep | Display Europe PMC papers |
| Steps today | Read the local counter |

Use Send and remember the first time you allow a service. Each of Online AI, Google search and Europe PMC has its own switch under AI → Automatic sending. Permissions apply to your signed-in account on this device. Turn off the switch to ask again. Cancel leaves your draft available. Certain messages containing personal terms still require review. Routing uses keyword rules and can misclassify messages. Keep automatic permissions off for any service you do not want to receive your text automatically. The app never appends private record data or conversation history to external questions. Microphone and automatic voice submission are separate preferences.

## Windows release build

This source package reduces the Gradle heap limit from 8 GB to 3 GB, uses one worker and runs Kotlin compilation inside the Gradle process. It keeps the same Firebase project and Android application ID. This is a mitigation for possible memory pressure. The previous JVM crash requires the crash header to diagnose.

Extract into a new folder, close other builds and run Build-APK.bat. The script copies release output to apk-build.log. If the JVM crashes, it looks for a local hs_err_pid log and saves the first 35 lines to jvm-summary.txt. Check the timestamp and remove personal paths or secrets before sharing excerpts. No logs are sent automatically.

## New in 2.1

Extract this ZIP into its own new folder. It opens directly at the project root. On Windows double-click Build-APK.bat to build the updated Android package and reveal it in Explorer. The package uses development signing. You can also run `flutter pub get` followed by `flutter build apk --release`.

- Every recorded pain area now has a fixed colour and number on the model and the corresponding label. Tap View below the map to turn to a selected location. A larger glow indicates greater intensity, or frequency in the history view. The score and the location colours are separate.
- Open Home → Manage steps or More → Step counter. Enable counting and allow Physical activity. Keep the app visible and walk with the phone for 30 steps. Android may deliver totals in batches. The first reading sets the starting point. Automatic tracking pauses when the app is hidden or the phone locks. No background service runs.
- Android uses the hardware counter, then a step detector if available. Motion estimate means accelerometer peaks are used instead. Shaking the phone may add false steps. When permission is denied or on web, use Set today’s total. It replaces today's local count. Change goal adjusts the initial 6,000. Daily totals use the phone's local calendar and stay on this device, keyed by account. No GPS or Firestore uploads for steps.
- Ask the assistant “Steps today”, “My steps yesterday”, “Steps this week” (last seven days), or “Open step counter”.
- Automated checks use simulated step events. Test the permission dialog, real walking and sensor choice on your own phone.

## Run on Windows

Extract the whole ZIP into a short path such as D:\Projects. Open MigraineMate_Auto, the folder containing pubspec.yaml, in VS Code. The tested Flutter SDK was 3.50.3 with Dart 3.14.3. Use a current Android SDK and JDK 17 for Android. Run the following in PowerShell.

```powershell
flutter doctor
flutter pub get
flutter devices
flutter run
```

On Windows you can also double-click Run-Windows.bat. Use `Run-Windows.bat test` or `Run-Windows.bat chrome` in Command Prompt for tests or Chrome.

For Chrome use `flutter run -d chrome`. For Android connect a phone with USB debugging enabled, allow the computer and choose the phone. Use `flutter test` to run the included automated checks. A debug APK can be generated locally with `flutter build apk --debug`. Keep your original ZIP as a backup. These builds use the same application ID and project as your original. Use a test login when trying sample data. Real saves and deletes affect that account.

## A short demo

1. Tap the palette beside the logo. Select Sakura or Cyber Matrix, choose Ripple, then switch to Solar Flare. Select Accent, move Hue and save a named look. Enable Automatic theme to pick a day palette from 7 am and a night palette from 7 pm. The app checks local time at startup and once a minute while open. Select a transition, then switch presets to see it play. Choose a different Scene to change the moving background. Comfort mode takes precedence. The slider icon on Home opens the dashboard editor. Drag a handle or hide a panel with its eye.
2. Select AI and tap the microphone. Allow microphone access. Say “Log a migraine, pain seven out of ten, left temple, nausea, stress, two hours”. Check the transcript and press the arrow. Review all fields including the default severity of 5 if no score was recognized. The form writes only when you press Save entry. On the calendar, long-press a past date to start a dated entry.
3. Try “Show my last five episodes”, “Which of those were severe?”, “Replay them”, then “Export them”. Severe is a display filter of 8–10. Rotate the 3D model or play back the selected episodes. A blank map means the user did not mark a location.
4. Try “Compare months”, “My triggers”, “My check-ins”, “Water today”, “My medications”, “Set hue to 245”, “Make everything blue”, “Open calendar” or “Stop animations”. Try “Show migraines above seven lasting more than two hours”. Duration filtering requires a number and hour or minute units. Read the displayed filters before relying on results.
5. Under Voice preferences choose the language, automatic command execution, spoken replies, speech speed or assistant name. Automatic commands start only after tapping the mic. There is no always-listening wake word. English has the most command coverage. Urdu speech availability depends on your device. Selected Urdu and Roman Urdu phrases are mapped to English intents. Answers are in English.
6. Send a general question directly. Use “Search the web for migraine and sleep” for medical-site results or “Research migraine and sleep” for Europe PMC articles. The existing AI worker must be online for general answers.
7. Open More for every tool, the startup device lock, profile, settings and sign-out. Set an emergency contact before trying SOS. Quiet mode starts a foreground timer. Leaving the screen ends the timer. Zen Space has three synthesized sound loops and a breathing animation.

## What stays private

Personal questions use Dart filters on the signed-in user's Firestore records. They do not send those records to a language model. The local parser supports specific commands and follow-ups. It is not a general interpreter. New check-ins use users/{uid}/checkins. Saved account colours use customLook on the user profile. Theme upload and download are manual. Device presets, wallpaper, layout and voice settings are local to the installation and shared across logins. QR and JSON theme exports contain style parameters only.

Device speech recognition and read-aloud may use online services. General AI sends the approved text to the original Cloudflare Worker. Browser search sends the approved query and site restrictions to Google. Weather sends the city and coordinates to Open-Meteo. Weather comparisons assume that city for each date. The app displays personal observations, not diagnoses. Startup lock requests the device credential on opening a session. It does not encrypt files or relock every time you switch apps.

## Source map

| Area | Start here |
| --- | --- |
| Startup and app-wide colours | lib/main.dart, lib/app.dart, lib/core/theme/app_theme.dart |
| Presets, colour editing, wallpaper and sharing | lib/studio/style.dart, lib/studio/editor.dart |
| Navigation and dashboard | lib/screens/home, lib/screens/dashboard, lib/studio/routes.dart |
| Voice, text and search | lib/screens/ai/ai_screen.dart, lib/services/records.dart, lib/services/ai_service.dart, lib/services/assistant_router.dart, lib/services/search.dart |
| Model, orbital motion and severity dial | lib/features/pain_map, lib/studio/motion.dart |
| Replay, weather, timer and Zen Space | lib/studio/tools.dart |
| Original model credits | PAIN_MAP.md |
| Full-resolution logo | assets/mark.png |

## Verification and limits

The widget tests use synthetic data, with layouts at 320, 360 and 412 logical pixels. Tests exercise the redesigned dashboard, assistant, editor, charts, calendar, login, registration, replay and several tools. They cannot guarantee every device, keyboard or translated layout. Flutter may report deprecation notices for the original Material imports. Android hardware, real Firebase access, microphone recognition, PDF printing, QR camera scanning, local authentication and online services require a device or account check. This is a source project with development signing. Do not publish it with debug signing.

This version implements a set of the proposed designs. It does not include every experimental transition, fully resizable dashboard widgets, unrestricted multi-command AI, AI-generated wallpapers, health forecasts or continuous background monitoring.
