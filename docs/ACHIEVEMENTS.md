# Recomp Achievements — version 1.1.0

Donkey Kong Arcade PC-Port by edremix

## Status

The Windows game integration is implemented using the official Recomp Achievements C SDK, pinned at commit 3b95f14d195a56e24cc12608d52b408398bd561a. The SDK and third-party licenses are bundled. RetroAchievements is not enabled. This is an original event-based set; no RetroAchievements conditions, titles, descriptions or artwork were copied.

The public catalog currently has no entry matching edremix/Donkey-Kong-Arcade-PC-Port. The supplied achievements/donkey-kong.events.draft.json is a testable draft, not an approved online set. It deliberately omits game rather than inventing a catalog ID. Before publication, claim/submit the game at https://recomplauncher.com/dev, assign its actual ID to the list's game field in the developer hub, and have the achievement set and board reviewed. The SDK hello leaves game empty and lets the launcher identify its own session. No account credentials or website submission are performed by the game.

## Original achievement set

| ID | Name | Condition | Points | Role |
| --- | --- | --- | --- | --- |
| 1 | Steel Underfoot | Clear a girder stage during live play. | 5 | progression |
| 2 | Factory Exit | Clear a conveyor stage during live play. | 10 | progression |
| 3 | Upward Bound | Clear an elevator stage during live play. | 10 | progression |
| 4 | Loose Connections | Clear a rivet stage during live play. | 10 | progression |
| 5 | The Whole Construction Site | Clear all four stage types on one credit. | 25 | win |
| 6 | A Clean Shift | Clear any stage without dying anywhere in that stage. | 5 | Challenge |
| 7 | Leave Nothing Behind | Collect every non-hammer item in a stage and clear it without dying. | 10 | Challenge |
| 8 | Quick Work | Clear a stage without dying in at most 45 seconds of active play. | 10 | Challenge |
| 9 | Time in the Bank | Clear a stage with at least 5,000 bonus points remaining. | 10 | Challenge |
| 10 | Returning Hero | Clear the rivet stage in level 3 or later. | 25 | Challenge |
| 11 | Veteran of the Girders | Clear the rivet stage in level 5 or later. | 50 | Challenge |
| 12 | Five Digits | Reach 10,000 points on one credit. | 5 | Challenge |
| 13 | Solid Shift | Reach 40,000 points on one credit. | 10 | Challenge |
| 14 | Six Digits | Reach 100,000 points on one credit. | 25 | Challenge |
| 15 | One Hammer, Four Hazards | Destroy four enemies during one hammer pickup. | 10 | Challenge |
| 16 | Crowded Airspace | Jump over at least three enemies in the same jump. | 10 | Challenge |

The first four achievements are progression; clearing all four stage types on one credit is the win condition. Together these establish Beaten once the hosted set is approved. All 16 are required for Mastered. Board 1, One Credit High Score, receives the final score at game over; quitting a credit does not submit a score.

## Ranked and Casual

The launcher decides the final ranking. Normal play reports live events; rewind immediately sends casual with reason rewind, successful restores also taint the session, and loading a slot sends save_loaded. These flags are deliberately outside the rewind/save snapshot. Starting a new credit, dying, or loading an older snapshot cannot undo them. Start a fresh launcher session to become eligible for Ranked again. Automated self-tests, --demo and --stage are marked Casual before any event can be emitted. Successfully creating a save state also marks the session Casual. Reading slot previews or opening menus does not taint it.

No achievement history is imported from old saves. Restores reset unstored challenge counters to prevent pre-load and post-load progress combining; completion and score events must occur again during play. A stage death blocks the no-death, fast-clear and all-items challenge for that stage, including respawns. Intro, pause and transition time is excluded from active stage timing.

## Architecture and data

Godot emits compact DKACH-prefixed JSON only when the parent enables DKONG_ACH_BRIDGE. DonkeyKong.exe dispatches these messages through the official SDK in runtime/RecompAchievements.dll. A roughly 60 Hz events-only heartbeat in the parent services reconnects and launcher messages without writing a log line each game frame. All SDK calls are serialized. Engine stdout and stderr are drained through EOF on the SDK thread before shutdown, including messages emitted just before the engine exits. The absolute DLL path is loaded with safe Windows library search flags; running from another working directory is supported. There is no extra Godot engine extension and no network account API in the game.

With neither RL_SESSION nor RL_ACH_TEST, the bridge is disabled and the game still plays normally. Game saves keep their existing format. RecompLauncher owns achievement persistence, sync, notifications and leaderboard acceptance. SDK test logs are redirected to the selected game data directory under logs/recomp-achievements-test.log. No local pretend account unlock store is created.

## Build and test

Initialize the pinned SDK first with `git submodule update --init --recursive` (or clone with `--recurse-submodules`). GitHub source ZIPs omit submodule files; obtain the SDK at the pinned commit before building from such an archive. Build-Portable.ps1 now requires CMake and Visual Studio C++ Build Tools for x64. It builds the pinned SDK DLL with the static MSVC runtime, then packs that DLL, the draft list and all licenses. Godot 4.5.1, the Windows template, .NET compiler and the licensed Node runtime remain required as before. No ROM is used to compile or package the game.

For the official SDK test mode, set RL_ACH_TEST to the absolute path of achievements/donkey-kong.events.draft.json, unset RL_SESSION, and start DonkeyKong.exe with --headless -- --self-test. Use a disposable --data directory with imported data: test logs and isolated test saves belong there. The game tests check thresholds, duplicate events, stage masks, death/time limits, sticky Casual and real score/rewind/save hooks.

Run scripts/Test-Achievements.ps1 with -Package, -Rom and an empty disposable -TestData directory. It imports your private copy, then runs tests/achievement-sdk.cjs with the official SDK test mode. Add -LivePipeTest to run tests/achievement-pipe.cjs: a local Node named-pipe test server which remains available for SDK reconnects, followed by a normal fresh session. The server verifies all 16 events, SDK hello/version, Casual-before-event ordering, save loading, the leaderboard result, and a clean new normal session. It also checks startup from an unrelated working directory. Both checks passed against the built Windows package. Earlier single-connection test harnesses could not handle reconnects and were replaced; a local test server must keep accepting connections like the real launcher. This is a local integration test, not a live RecompLauncher account test.

Not yet verified: public account unlock/sync, approved Beaten/Mastered badges, real launcher toast rendering, Android, native Linux/macOS, Proton/Steam Deck. A hosted, approved set is required for public account functionality.

## Android edition

The ROM-free Android 1.1.0 APK is built separately and uses the same tracker/events through a GDScript implementation of the documented authenticated loopback channel. It reads RL_SESSION from the Android intent; no Windows DLL is used on Android. See ANDROID-INSTALLATION.md and ANDROID-SETUP.md. Host-side converter/protocol tests and APK signing/structure audits passed; physical-device and online-account tests remain unverified.
