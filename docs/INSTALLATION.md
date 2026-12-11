# Installation guide — portable ROM-free edition (1.0.3)

Donkey Kong Arcade PC-Port by edremix

1. Download DonkeyKong-v1.0.3-Windows-x64.zip from the GitHub release.
2. Extract the entire archive into a folder you can write to. Keep runtime/ and tools/ beside DonkeyKong.exe. No administrator access is required.
3. Start DonkeyKong.exe and select your own supported US dkong.zip. Keep the archive zipped. Required chips are checked by size and SHA-256; see ROM-REQUIREMENTS.md.
4. Conversion runs locally without downloads. Start the same DonkeyKong.exe on subsequent runs.

For RecompLauncher, add the extracted folder as a local build in Developer tools, run Easy Setup, select the same ROM archive and press Play. Read [RECOMPLAUNCHER.md](RECOMPLAUNCHER.md) for paths, troubleshooting and developer commands.

Requirements: Windows 10/11 x64, OpenGL 3.3, .NET Framework 4.5 or later. Keep approximately 650 MB free for conversion and retained game data. Godot and Node.js licenses are included. No ROM or extracted runtime game assets are included.

Standalone data goes to `%APPDATA%/Godot/app_userdata/Donkey Kong – Neuimplementierung`. RecompLauncher stores everything below its supplied data directory. Existing standalone saves are not automatically copied. The portable package does not register Start menu entries or an uninstaller. You may create your own shortcut to DonkeyKong.exe.

Updates replace program files; preserve the managed recompdata directory or your standalone user directory. To remove the game, delete the extracted program folder; delete your user data separately only if you also want to remove saves and imported game data.

Older 1.0.2 releases use a per-user installer. Those setup executables cannot be installed by RecompLauncher; use the portable release instead.
