# Installation guide — Without ROM

Donkey Kong Arcade PC-Port by edremix

## Package

Run DonkeyKong-1.0.2-Setup-Without-ROM.exe. This installer is for Windows 10/11 x64. It installs for the current user and does not require administrator rights. Allow approximately 650 MB of free space during installation. No network connection is used.

## Installation steps

1. Close any running copy of the game.
2. Start the installer.
3. Choose the destination folder. The default is %LOCALAPPDATA%\Programs\edremix\Donkey Kong Arcade. Use an empty folder or an existing installation created by these installers.
4. Click Select ROM and choose your dkong.zip archive. Keep it zipped. The archive must contain the supported US-set chips; filenames and SHA-256 checks must match. Other revisions, damaged archives or renamed unrelated files are rejected. See ROM-REQUIREMENTS.md for the exact required files.
5. Leave Create a desktop shortcut selected if wanted, then click Install.
6. Setup validates the ROM before installation, temporarily extracts only the required chip files, and generates graphics, layouts and music offline. It then integrates a copy of your archive at roms\dkong.zip. Temporary chips and the bundled conversion runtime are removed.
7. Click Finish. Start the game using its Start menu entry or desktop shortcut.

## What is installed

DonkeyKong.exe, the assets folder, roms\dkong.zip, English guides under docs, licenses, Uninstall.exe and an installation-file manifest. The installer does not bundle a ROM archive, chip data or pre-extracted gameplay graphics/layout/music tables. The public edition uses a neutral arcade icon and a synthesized walking sound. No original game artwork or historical recording is embedded.

## Updates and save data

Both editions share the same application folder and save-data location. Reinstall into an existing installer-created folder only while the game is closed. Portable releases should be installed into a separate folder. Scores, bindings and save slots remain in the existing Godot user-data directory and are not part of the ROM import.

## Uninstall

Close the game, then use Windows Installed apps or the Start menu Uninstall shortcut. Only manifest-listed application files and setup-created shortcuts are removed. User saves and settings are retained. Unlisted files added to the install folder are retained; an empty install folder is removed. A small temporary uninstaller helper may remain in the Windows temporary directory for normal system cleanup.

## Problems

If setup fails, read the error, correct the folder or ROM selection, and retry. An unsupported ROM is rejected before application files are committed. Do not use a drive root or a non-empty unrelated folder as the destination. Keep the installed assets directory beside the executable. Windows may display an unknown-publisher notice because this build is unsigned.

## Command-line installation

For an unattended install, use /silent /dir="C:\Path\Donkey Kong Arcade" /rom="C:\Path\dkong.zip". Add /nodesktop to skip the desktop shortcut or /log="C:\Path\setup.log" for a log. Exit code 0 means success; 1 means failure. The /testmode switch is reserved for build verification and skips Start menu/desktop/Installed apps registration.
