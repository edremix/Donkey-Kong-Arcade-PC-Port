# Donkey Kong Arcade PC-Port by edremix

<a href="https://recomplauncher.com/game/donkey-kong-arcade-pc-port"><picture><source media="(prefers-color-scheme: dark)" srcset="https://recomplauncher.com/assets/press/launcher/badge-light.svg"><img alt="Get it on RecompLauncher" src="https://recomplauncher.com/assets/press/launcher/badge-dark.svg" height="48"></picture></a>

ROM-free public edition, version 1.1.0. An independent Godot reimplementation, not an emulator.

<a href="https://www.buymeacoffee.com/edremix" target="_blank"><img src="https://cdn.buymeacoffee.com/buttons/v2/default-yellow.png" alt="Buy Me a Coffee" style="height: 60px !important;width: 217px !important;" ></a>

[![ko-fi](https://ko-fi.com/img/githubbutton_sm.svg)](https://ko-fi.com/J3J51IXR7B)

## Download and install

Download the **Windows x64 portable ZIP** from [Releases](https://github.com/edremix/Donkey-Kong-Arcade-PC-Port/releases). Extract it and start `DonkeyKong.exe`, then select your own supported US `dkong.zip`. No installer, administrator access or setup download is required. With RecompLauncher, Easy Setup asks for the same archive and imports it locally. See [RecompLauncher setup and build instructions](docs/RECOMPLAUNCHER.md).

This repository and its release contain **no ROM archives, ROM chips, pre-extracted gameplay graphics/layout tables, pre-rendered game music, character icon artwork or historical sound recordings**. The public app icon is an original generic arcade-cabinet drawing. Walking audio is synthesized by the game. The public Android APK imports the player's copy locally after installation. Previous private Android builds with embedded game assets remain unpublished.

## Android 1.1.0

Download the ROM-free **DonkeyKong-v1.1.0-android-universal.apk** from the [joint Windows and Android v1.1.0 release](https://github.com/edremix/Donkey-Kong-Arcade-PC-Port/releases/tag/v1.1.0). Android 10+, ARM64 or x86_64. Choose your supported US dkong.zip in the system picker on first launch; all conversion happens on the device. Portrait, Bluetooth gamepads, touch controls, rewind and save states are retained. The app includes the same draft Recomp Achievements events; online activation still requires set approval. [Installation](docs/ANDROID-INSTALLATION.md) · [Setup and build](docs/ANDROID-SETUP.md). Device installation/picker/Bluetooth tests were not performed because no Android device was attached.

## Recomp Achievements

Version 1.1.0 integrates the official SDK with 16 original event-based achievements, a one-credit highscore board and now-playing status. The set is a draft pending catalog assignment and team approval; installing the build alone does not publish achievements to player accounts. Rewind, loaded states and debug/demo runs are Casual. A new credit does not restore Ranked eligibility: exit and start a fresh launcher session. See [achievement integration and the complete set](docs/ACHIEVEMENTS.md).

## Features

- All four stage types, controller mapping and Bluetooth/USB gamepad support.
- German/English UI, Classic/HD graphics, proportional Original/4:3/16:9/21:9/32:9 Windows layouts.
- Up to 20 seconds of rewind and three persistent save slots.

## Screenshots

These are actual gameplay captures after a local user-ROM import. They are documentation images, not distributed ROM files or runtime asset packs.

<table>
<tr><th>Barrels — Classic</th><th>Conveyors — Classic</th></tr>
<tr><td><img src="docs/screenshots/01-barrels-classic.png" width="330" alt="Classic barrel stage"></td><td><img src="docs/screenshots/02-conveyors-classic.png" width="330" alt="Classic conveyor stage"></td></tr>
<tr><th>Elevators — Classic</th><th>Rivets — Classic</th></tr>
<tr><td><img src="docs/screenshots/03-elevators-classic.png" width="330" alt="Classic elevator stage"></td><td><img src="docs/screenshots/04-rivets-classic.png" width="330" alt="Classic rivet stage"></td></tr>
</table>

### HD widescreen

![HD widescreen with an undistorted central playfield](docs/screenshots/05-hd-widescreen.png)

### German / English settings

<img src="docs/screenshots/06-language-settings.png" width="330" alt="English picture and language menu">

See the [complete gallery](docs/SCREENSHOTS.md) and [development and improvements](docs/DEVELOPMENT.md) for details on gameplay, level design, audio, controls, graphics, rewind, saves and installer work.

## Quick controls

Arrows/WASD move and climb; Space jumps; Enter starts; P pauses. F7 or gamepad Select opens picture/language settings. F3 maps a controller. Hold R/LB to rewind. F4/RB opens saves; F5 saves, F8 loads, F6 changes slot. Start resumes a loaded game.

## Requirements

Windows 10/11 x64, OpenGL 3.3 and .NET Framework 4.5+. The portable release includes Node.js and its license for offline conversion. See [installation](docs/INSTALLATION.md), [setup](docs/SETUP.md) and [supported ROM hashes](docs/ROM-REQUIREMENTS.md).

## Build

Clone this repository with `git clone --recurse-submodules`, or run `git submodule update --init --recursive` in an existing checkout. The Recomp Achievements SDK is pinned as a submodule; GitHub source ZIPs do not include submodule contents. Godot 4.5.1 with Windows export templates is required. Run scripts/Build-Game.ps1 with your Godot and Windows template paths; the output is build/DonkeyKong.exe. It intentionally cannot play until the user's ROM has been imported into an adjacent assets folder. To create the portable release, run `scripts/Build-Portable.ps1 -NodeRuntime PATH_TO_NODE_EXE -NodeLicense PATH_TO_MATCHING_NODE_LICENSE`. Its ZIP always includes the manifest beside the stable entry point. The legacy installer script remains for reproducing older releases. No ROM is used to build the public artifacts.

For local development only, extract the required chips from your own archive into a private directory and run node installer/import-rom.cjs PRIVATE_CHIP_DIR game. This generates ignored game/assets files. Never commit generated data or your ROM. The export preset excludes generated gameplay assets even after local testing.

Run node scripts/audit-no-rom.cjs before publishing. Generated files, ROMs, keys, build outputs and installed data are ignored by Git. No previous project history is copied into this repository.

## Scope and notices

Enemy AI, exact arcade timing, cutscenes and some effects differ from the original. The project is not affiliated with or endorsed by Nintendo. The credit above identifies this reimplementation's author; it does not claim ownership of the original game. Original game data must be supplied separately. Godot and Node.js licenses accompany the portable release. No license for original game assets is granted by this repository.

