# DUCK OFF!

**Slice ducks. Avoid geese. Question your life choices.**

An offline portrait arcade game built with Godot 4.7.2 and GDScript for Android.
Swipe through airborne targets, chain combos, and unlock new ponds and blades.
On desktop, hold the left mouse button and drag.

## How to play

| Mode | Rules |
| --- | --- |
| Rogueduck | Draft one of three stackable upgrades every five waves. Upgrades reset each run. |
| Duckpocalypse | Slice tightly packed flocks to set off chain reactions. |
| Boss Rush | Beat CEO Goose, the Goosefather and the Quacken before they escape. |
| Duck or Dare | Clear a timed board, then bank the pot or double it and risk losing it on the next board. |
| Echo Pond | Every five seconds your swipes replay on the next flock. Blue rings preview ducks and red rings preview bombs. |
| Three Swipes | Clear each of six puzzle boards in at most three strokes without touching a bomb. |
| Daily Showdown | Compete on a date-seeded course and share a scorecard. |
| Party Mode | Pass one device between two to four players for matched 30-second turns. |
| Classic | Start with three lives. Avoid red rings. Missed ducks break your combo but cost no lives. |
| Quack Attack | Race a 60-second clock. Golden ducks add three seconds; hazards subtract five. |
| Zen Pond | Play without hazards or a time limit. Pause and choose **End Session** to see your results. |
| Goose Revenge | Slice geese instead of ducks. Protect the ducks and avoid bombs. |

Aim for the center of a target for a perfect cut. A close pass by a hazard earns
a near-miss bonus if you finish the swipe without hitting it. Every 20 consecutive
targets triggers ten seconds of triple-score Fever. Enemies with health bars
take multiple separate swipes.

In longer arcade runs, try circular, zigzag and backhand swipes. Pair a perfect
cut with a near miss to Thread the Needle. If the last-chance ring appears,
slice its target within two seconds. Use **Replay** on the results screen to
review your best cut or **Share** to send a PNG through Android's share sheet.
Ghost runs and the ghost toggle are stored separately in `user://social.cfg`.

Visit **Sanctuary** to decorate your pond, meet secret visitors and view blade
mastery challenges. Equip the matching blade before attempting its challenge.

Open **Journal** for daily missions, achievements and the Duckopedia. Lifetime
points unlock cosmetics automatically. Scores, discoveries, equipment and
settings are saved locally in `user://pond.cfg`.

## Run locally

Open `project.godot` in Godot 4.7.2 (standard edition) and press **F5**, or run
these commands from the repository root with Godot on your PATH:

```sh
godot --headless --import
godot --path .
```

The art and audio are checked in. No Python environment or asset generation
is required to play or export.

## Build and install on Android

Install the matching Godot export templates, OpenJDK 17 and the Android SDK
with platform-tools and build-tools. Configure the Java and Android SDK paths
in **Editor Settings > Export > Android**. See the
[Godot Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html)
for setup details.

```sh
mkdir -p build
godot --headless --import
godot --headless --export-debug Android build/DuckOff.apk
adb devices -l
adb -s DEVICE_SERIAL install -r build/DuckOff.apk
```

Replace `DEVICE_SERIAL` with the target shown by ADB. The preset builds for
ARM64 phones and x86_64 emulators. The APK is debug-signed; updating an existing
install without losing its data requires the same signing key. The game uses
vibration for optional haptics and does not require internet access.

## Tests

After importing the project, run the headless suites from the repository root:

```sh
for suite in tests/*_test.gd; do
  godot --headless --script "$suite" || exit 1
done
```

## Project layout

- `main.tscn` and `scripts/main.gd`: entry point, input, screen transitions and effects.
- `scripts/round.gd`, `director.gd` and `specials.gd`: scoring, waves, powers and bosses.
- `scripts/arcade.gd`, `lettering.gd` and `audio.gd`: interface, pixel lettering and adaptive audio.
- `scripts/profile.gd` and `journal.gd`: save migration, records, missions and unlocks.
- `assets/`: original pixel art, sound effects and music layers.
- `tools/`: optional Python art and audio generators using Pillow, NumPy, SciPy and SoundFile.
- `tests/`: round, encounter, persistence and client integration tests.
