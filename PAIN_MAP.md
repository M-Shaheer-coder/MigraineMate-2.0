# Migraine Mate | 3D pain map

The new question **Where did it hurt?** appears below intensity and duration in the migraine entry form. The head turns to the area you choose. The brain is a visual reference. The markers show areas you select on your head or neck. A diary cannot determine a medical cause or locate the origin of a migraine inside the brain.

## Start with one download

**If you extracted the full project**, open the folder containing `pubspec.yaml` in VS Code or Android Studio. All files and imports are in place. Go straight to **Run the app**.

**If you extracted the smaller update**, keep the extracted `PainMap_Update` folder outside your current project. Stop the app and save any open files. In PowerShell, open a terminal inside `PainMap_Update`, then run the following command. Replace the example path with the folder containing your current `pubspec.yaml`. You can type `dart .\install.dart ` and drag your current project folder into the terminal to fill in its path.

```powershell
dart .\install.dart "C:\path\to\MigraineMate_Aurora_Starter"
```

The installer uses the Dart SDK that ships with Flutter. It checks the files it will touch, copies existing versions into an `originals-...` folder beside the installer, then applies the update. Keep that backup. If your local code has changed, the installer lists the different files and stops before writing. Use the manual instructions below to merge those differences. You can run the installer again after a successful install. It skips files already up to date.

To undo an update, restore the backed-up files to the same relative paths. Remove only the files you added for this feature. This does not change your existing Firestore records.

## Run the app

Run these commands in the **project** folder containing `pubspec.yaml`. The model files are assets, so stop the previous run and start a new one.

```powershell
flutter pub get
flutter run
```

For Chrome use `flutter run -d chrome`. For the normal app, keep your existing Firebase project and account. The full project includes your original client configuration. No new Firebase project or database migration is required.

**Try only the 3D view** with this separate entry point. It uses sample selections in memory, opens without login and makes no Firebase writes. The sun or moon switches between the two themes.

```powershell
flutter run -d chrome -t tool/pain_map_demo.dart
```

## Try a complete entry

1. Open **Home → Log a migraine**. Set intensity to 8 and enter a duration.
2. Under **Where did it hurt?**, tap **Left temple** and **Forehead**. Left and right refer to your own body. In a front view your left appears on the viewer’s right.
3. Drag sideways to rotate. Use two fingers or the + and − buttons to zoom. The lower-left control switches between front and back. The upper-right control resets the view. Tap a dot or label again to remove it. **Whole head** replaces the individual head sites. You can select **Neck** separately.
4. Save the entry. Tap **3D map** under **Home → Recent activity**, on the selected date in **Calendar**, or in **Home → Open migraine diary**. Tap any saved label to focus the model.
5. To revise a log, open the diary, scroll to **Your migraine history**, tap **Edit**, change or clear locations, then tap **Update entry**. Entries created before this feature have no selected areas until edited.
6. Open **Insights & Analytics → 3D pain history**. The card appears when at least one entry has a location. A count of 3/5 means 3 of the 5 entries with locations included that area. Counts can overlap because several areas can hurt in one episode.

## File and import guide

All paths are relative to your project folder. In the update ZIP, `files/` contains the working files. `baseline/` contains text copies of the original files for comparison. Never paste the whole update folder inside `lib/`.

| Path | Purpose |
| --- | --- |
| `lib/features/pain_map/pain_location.dart` | Defines nine choices, left/right placement, camera angles, saved identifiers and history counts. |
| `lib/features/pain_map/pain_model.dart` | Loads both 3D meshes once. Projects their vertices, shades the surfaces, and keeps tap targets aligned during rotation. |
| `lib/features/pain_map/pain_map.dart` | Contains the editable map, saved-entry link, history card, rotation, zoom and intensity colours. |
| `assets/pain_map/head.mesh` and `assets/pain_map/brain.mesh` | Local geometry for the head and brain. Both files are required for 3D rendering. |
| `pubspec.yaml` | Registers both assets under the existing Flutter section. No new dependency. |
| `lib/screens/diary/add_episode_screen.dart` | Holds the selection, restores it when editing, and saves it with the current episode. |
| `lib/screens/diary/diary_screen.dart` | Opens a saved map next to the existing Edit action. |
| `lib/screens/dashboard/dashboard_screen.dart` | Adds the diary shortcut and the recent entry links. |
| `lib/widgets/migraine_calendar.dart` | Shows a saved map link in each selected date’s entry. |
| `lib/screens/insights/insights_screen.dart` | Builds the history card from the existing episode stream. |
| `tool/pain_map_demo.dart` | Standalone theme and interaction preview. |
| `test/pain_map_test.dart` | Checks selection, rendering, data, edits and history with a local test store. |

### Manual integration for a project with newer local changes

Copy the three new Dart files, both model files, the demo and the test into their matching directories. Create missing folders in the VS Code Explorer with **New Folder**. For each existing file, compare the version under `baseline/` with the one in `files/` and apply the changes to your own file. These are the important connections.

**1. Register the models** under the existing `flutter:` key. If you have an assets list already, append just the two paths.

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/pain_map/head.mesh
    - assets/pain_map/brain.mesh
```

**2. In the entry screen**, add the two imports near the top. These relative paths are from `lib/screens/diary/`.

```dart
import '../../features/pain_map/pain_location.dart';
import '../../features/pain_map/pain_map.dart';
```

Declare the selection inside `_AddEpisodeScreenState`, next to `_symptoms`.

```dart
Set<PainLocation> _locations = {};
```

In `initState()`, below `final data = widget.initialData;`, restore the saved values.

```dart
_locations = PainLocation.read(data);
```

In the form's list of children, put this card between the duration and symptoms cards.

```dart
GlassCard(
  child: PainMap(
    severity: _severity.round(),
    locations: _locations,
    enabled: !_saving,
    onChanged: (value) => setState(() => _locations = value),
  ),
),
const SizedBox(height: 12),
```

In `_save()`, add one field inside the existing `episodeData` map. The add and update paths already use that map.

```dart
'painLocations': _locations.map((area) => area.name).toList(),
```

The included entry screen also accepts an optional `DataService? dataService` constructor argument for the automated tests. Keep the matching `late final` initialisation in the state when merging. Normal app callers need no new arguments.

**3. Import the viewer** in the dashboard, diary and insights screens with `import '../../features/pain_map/pain_map.dart';`. In `lib/widgets/migraine_calendar.dart`, use `import '../features/pain_map/pain_map.dart';`. Insert `EpisodeMapLink(data),` under the episode details inside each entry’s column. In Insights, insert `PainHistoryCard(episodes),` after the header. The dashboard also imports `../diary/diary_screen.dart` for the new shortcut. There is no separate route registration in `main.dart`.

## How the colours and motion follow your app

The map reads the theme provided by `MigraineMateApp` through `Theme.of(context)`. It reuses `GlassCard` and your existing `AppColors` and `ComfortColors`. The older widget name `AuroraBackground` remains because its implementation already reads your current colours. The update leaves `lib/core/theme/app_theme.dart`, `lib/app.dart` and the theme setting unchanged.

| Mode | Surface and text | Selection behaviour |
| --- | --- | --- |
| Oceanic Noir | Oceanic Noir #182B37, Deepsea Core #303F4B and Modern Lavender #A9ABB2 | A short rotation focuses the selected area. The head stays still afterwards. |
| Comfort Mode | Warm Ivory #F7F1E8, white ivory #FFFDF8 and Deep Mocha #35291F | The view changes immediately. Automatic rotation and the entry background motion are disabled. |

The system’s reduced-motion setting also disables automatic rotation. Manual rotation remains available. The score uses `painColor()` in `pain_map.dart`. Numbered pins and label dots use the fixed nine-colour AreaKey palette in `pain_model.dart`. The 1–3, 4–6, 7–8 and 9–10 bands are visual choices for a self-rated score.

## Data and verification

The existing service writes the extra list to `users/{uid}/episodes/{episodeId}`. For example, a saved list can contain `["leftTemple", "forehead"]`. An empty list clears a previous selection. No AI call, note scanning or extra database query is required. No changes were made to Firebase rules or credentials.

Run `flutter analyze` and `flutter test` from the project folder. The tests use a local stand-in for the database. The browser preview uses the same 3D widget as the form. Test your own sign-in and Firestore access when running the connected app. If the models are missing, check that both file paths match the YAML exactly, run `flutter pub get`, and restart the app. The labels remain usable if the 3D assets fail to load.

## 3D model credits

The head and brain use geometry adapted from Mint’s [Bald Male Head](https://mint.gg/free-3d-models/bald-male-head) and [Anatomical Human Brain](https://mint.gg/free-3d-models/anatomical-human-brain), offered under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Textures were removed, the two meshes were aligned and packed for Dart, and surface shading was prepared for the theme colours. These are illustrative models.
