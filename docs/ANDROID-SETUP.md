# Android setup and achievements — 1.1.0

Donkey Kong Arcade PC-Port by edremix

## Play and controls

The game stays in portrait. In the picture menu choose Original or Fullscreen and Classic or HD. The existing touch controls, gamepad mapping, disconnect-to-pause behavior, language settings, rewind and three save slots remain available.

Pair your Bluetooth controller in Android Settings. Use D-pad/left stick to move and climb, A/B to jump/start, Start to pause/resume, Select/Back for picture/language options, LB/L1 for rewind and RB/R1 for the save-state menu. F3 on a keyboard or the title-screen controller setup opens mapping. The initial ROM-selection button is also focusable with standard controller UI navigation; the document picker uses Android's own controls.

## Recomp Achievements

The Android app sends the same 16 original events, end-of-credit highscore and now-playing updates as Windows. It reads RECOMPLAUNCHER and RL_SESSION from the Android launch intent through Godot's AndroidRuntime bridge, including subsequent intents. Android uses the documented authenticated **tcp:port:key** channel on **127.0.0.1 only**. INTERNET permission is required for this local connection. The app contains no account login/API and does not upload the ROM. The Windows build continues to use the official native SDK; Android implements the documented game-side event protocol in GDScript.

Rewind, successfully creating a save state, loading/restoring states, debug/demo runs and continuing a pre-existing credit in a new launcher session are Casual. A new credit cannot undo Casual eligibility; restart the game in a fresh launcher session. Save previews and menus do not mark a session Casual. Without RecompLauncher the game plays normally and does not open an achievement connection.

The achievement set remains a **draft pending catalog assignment and team approval**. Installing this APK alone does not activate account unlocks, Ranked leaderboards or Beaten/Mastered badges. See ACHIEVEMENTS.md for the full set. Android cloud-save sharing/save-door support is not implemented.

## Build

Use Godot 4.5.1 with the matching Android release template, JDK 17, Android platform/build-tools 35.0.0 and Node.js. Set Godot's Android/Java SDK paths once in Editor Settings. Run scripts/Build-Android.ps1 with -Godot, -AndroidSdk, -JavaSdk and your private -Keystore. Supply the key password through the process environment DKONG_RELEASE_PASSWORD; never commit the key or password.

The script stages only public game sources and the generic icon, uses Import.tscn as Android's entry scene, compiles the small scoped-picker activity against a compile-only GodotApp stub, and includes only the real activity classes in a secondary Dex. The original Godot template supplies GodotApp, preserving engine rendering, lifecycle and controller behavior. The binary manifest is adjusted to the custom activity and minimum API 29, then the APK is 16 KB zip-aligned and release-signed. Run scripts/Audit-Android.ps1 on the final APK. Back up your private release key; updates need the same key.

No ROM is used to compile or package the app. Do not copy imported data or old all-in-one APKs into a release. Attach the APK directly, not inside a ZIP, with android-universal in the filename. The Android-only tag v1.1.0-android keeps the existing Windows v1.1.0 tag immutable.

## Tests and limits

tests/android_import_test.gd checks valid import, completed checksums, malformed archives, damaged chips and preservation of the last valid import. The Android converter's graphics and boards were compared with the Windows converter; all 13 rendered WAVs matched byte for byte. tests/android-channel.cjs exercises the actual GDScript sender with a local authenticated test server, including all 16 events, Casual ordering, save loading, leaderboard submission and list acknowledgement.

These are host-side logic/protocol and APK structure tests. Real-device installation, document-provider interaction, physical Bluetooth controls and live RecompLauncher account synchronization remain untested. No online set approval is claimed.
