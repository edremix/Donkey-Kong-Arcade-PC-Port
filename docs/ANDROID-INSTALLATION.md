# Android installation — ROM-free version 1.1.0

Donkey Kong Arcade PC-Port by edremix

Download **DonkeyKong-v1.1.0-android-universal.apk** from the Android GitHub release. Android 10 or later and ARM64 or x86_64 are required. Install the APK using Android's normal package installer; if prompted, allow APK installation for the app you used to download it. No emulator is involved.

This is the first public ROM-free Android app, with package **org.edremix.dkong.arcade**, versionName **1.1.0**, versionCode **1100**. It uses a dedicated release signing key, not the old private build's debug key. It installs alongside the earlier private **org.local.dkong.remake** app and does not overwrite that app or its saves. Future public updates keep this package name and signing key.

On first launch, tap **Select ROM / ROM auswählen**, then select your own supported US **dkong.zip** in Android's system document picker. Keep it zipped. The app copies only your selected document into private app storage, validates all 13 required chip lengths and SHA-256 hashes, and locally converts graphics, palettes, stage tables and music. Unsupported or damaged copies are rejected. No broad storage permission is requested. See ROM-REQUIREMENTS.md for the required set.

Wait for conversion to finish; the title screen then appears. Subsequent launches verify the prepared data and do not ask for your copy again. A validated copy remains in private app storage for rebuilds. Keep a separate backup of your original archive. Uninstalling this public app or clearing its storage removes its imported data and saves.

The APK includes no ROM archive, chips, extracted runtime graphics/layout/music or historical audio samples. The generic arcade icon and procedural footsteps match the public Windows edition. Godot and other applicable notices are bundled under the APK's assets/licenses directory.

Portrait orientation is fixed. Pair a Bluetooth controller in Android Settings before playing; the game consumes ordinary Android controller input and does not scan for Bluetooth devices. Touch controls remain available. See ANDROID-SETUP.md.

Local conversion parity, signing, archive contents, Android manifest, activity compilation and authenticated achievement-channel tests were checked. Installation, the native picker and physical Bluetooth input were not tested on a device: no Android device was attached to the build environment.
