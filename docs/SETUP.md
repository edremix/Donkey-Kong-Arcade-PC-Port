# Setup guide

Donkey Kong Arcade PC-Port by edremix

## First launch

Start DonkeyKong.exe from the extracted portable folder (or press Play in RecompLauncher after Easy Setup). Select your own supported dkong.zip on the first standalone launch. Press Enter or a gamepad Start/A/B button. The game supports German and English. Open BILD / VIEW with F7 or Select/Back, then change SPRACHE / LANGUAGE. The choice is saved immediately and is independent of save states. The initial language follows the operating system: German for German systems, English otherwise.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Start | Enter | Start or A/B |
| Move / climb | Arrow keys or WASD | D-pad or left stick |
| Jump | Space | A/B |
| Pause / resume | P or Escape | Start |
| Picture options | F7 or click BILD | Select / Back |
| Controller mapping | F3 | Click GAMEPAD EINRICHTEN on the title screen |
| Rewind | Hold R | Hold LB / L1 |
| Save-state menu | F4 | RB / R1 |
| Save selected slot | F5 | X / Square in the save-state menu |
| Load selected slot | F8 | A / Cross in the save-state menu |
| Next save slot | F6 | Up / down in the save-state menu |
| Fullscreen | F11 | — |
| Sound on / off | M | — |

## Bluetooth and USB gamepads

Pair a Bluetooth controller in Windows Settings before launching the game, or connect a USB controller. Press a button to activate it. Use F3 or GAMEPAD EINRICHTEN (controller setup) to bind left, right, up, down, jump and start/pause. Release each input between steps. The mapping is saved. Disconnecting the active gamepad pauses gameplay; reconnect and press Start to resume. The user has confirmed Bluetooth gamepad operation in the existing game.

## Picture and graphics

Open BILD / VIEW (picture) with F7 or Select/Back. Use up/down to choose a row, A or Enter to change it, and B/Escape to close. Windows supports Original, 4:3, 16:9, 21:9 and 32:9. The playfield keeps its proportions; wider formats add decorative side panels. F11 toggles fullscreen.

Choose Classic for the original pixel textures or HD for contour-smoothed textures and platform light accents. HD processes the existing graphics; it does not replace the characters with new artwork. Picture options are stored independently of save states.

## Rewind and save states

Hold R or LB to rewind up to 20 seconds. Release to continue from that point. There are three persistent save slots. Open F4/RB, select a slot, then save or load using the controls above. Saving replaces the selected slot. Loading pauses the game; press P or Start to continue. Empty, damaged or incompatible slots do not replace the running game. Rewind history is temporary and restarts after loading.

Save states from 0.6 and later remain compatible. From 0.5, only states on the unchanged barrel stage can be loaded. Scores, controller mappings and picture options are not reset by rewind or loading.

## Stages and scope

The US stage order starts with barrels and rivets at L1, followed by barrels/elevators/rivets at L2. Conveyors appear at L3. Returning to the barrel screen is part of progression; the level indicator increases. The game includes all four stage types, music, walking sounds, rewind and three save slots. It is a standalone reimplementation without an emulator. Enemy behavior, timing, cutscenes and some effects differ from the arcade original.

## Data and troubleshooting

User data remains under %APPDATA%\Godot\app_userdata\Donkey Kong – Neuimplementierung. Keep this existing folder name; it preserves compatibility. Uninstalling leaves these saves and settings in place.

If the game will not launch, check OpenGL 3.3 support and the graphics driver. Keep DonkeyKong.exe together with its installed assets folder. Do not launch the asset-free installer executable as a portable game before installation. Close the game before reinstalling or uninstalling. For an unsupported ROM message, see the matching installation guide.




## Recomp Achievements (1.1.0)

The draft set contains 16 original achievements and an end-of-credit highscore board. It needs catalog assignment and approval before public account unlocks work. Rewind and loaded states remain available and mark the launcher session Casual; start a fresh launcher session for Ranked eligibility. Creating or loading a save state marks the session Casual. See ACHIEVEMENTS.md for full details.
