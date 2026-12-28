# The Rise of Tamilan

A Godot 4 third-person 3D action game inspired by Tamil mythic history and God-of-War-style combat. Play as **Tamilan**, a warrior from **Kumarikandam**, and journey north through dangerous lands to face the powerful guardian **Yail**.

## Story

Kumarikandam has been destroyed. Tamilan rises from the ashes of his homeland and begins a journey north, battling dark forces across multiple chapters. His path leads from the ruined southern shores to the snowy northern citadel, where the final confrontation with Yail awaits.

## Features

- **Third-person action combat**: light/heavy attacks, combo combat, dodge, rage, finisher, and elemental powers.
- **Mythic Tamil-inspired setting**: journey from Kumarikandam northward through themed regions.
- **Chapter-based progression**: multiple chapters with encounters, checkpoints, and a final boss fight.
- **Elemental powers**: unlock and use elemental abilities during progression.
- **Boss encounter**: face Yail in a climactic final battle.
- **Cinematic moments**: intro/ending cutscenes, subtitles, and in-game HUD/tutorial prompts.
- **Health and gameplay UI**: player health/rage HUD, enemy health bars, and level/objective display.
- **Experimental upgrades**: Blender-exported hero model pipeline (`assets/models/tamilan.glb`) and gameplay polish (hitstop, camera shake/FOV punch, threat indicators, Vel throw/return).

## Controls

| Action | Input |
|---|---|
| Move | `W A S D` |
| Camera | Mouse |
| Jump | `Space` |
| Light Attack | Left Mouse Button |
| Heavy Attack | Right Mouse Button |
| Dodge | `Shift` |
| Elemental Power | `Q` |
| Rage | `R` |
| Finisher | `F` |
| Throw/Recall Vel (when unlocked) | `E` |
| Pause/Menu | `Esc` |

## Project Info

- **Engine:** Godot 4.7.2
- **Genre:** 3D Action / Mythic Adventure
- **Platform (development):** Windows
- **Main scene:** `scenes/main.tscn`

## How to Run

### Option 1: Run in Godot (recommended for development)
1. Install **Godot 4.7.2**.
2. Open this project folder in Godot.
3. Open `project.godot`.
4. Press **Play** (F5).

### Option 2: Run with local Godot executable (Windows)
If Godot is installed at the default path used during development:

```bat
run_game.bat
```

Or run manually:

```powershell
C:\Users\BusyBoy\Godot\Godot_v4.7.2-stable_win64.exe --path "D:\the rise of tamil(game)"
```

## Export / Distribution (Windows)

1. In Godot: `Editor > Manage Export Templates` and install templates for Godot 4.7.2.
2. Go to `Project > Export`.
3. Add **Windows Desktop** preset.
4. Export the project.
5. Share the exported `.exe` with its generated data files.

## Repository Structure

```text
assets/      # Audio, models, and game assets
scenes/      # Main scene files
scripts/     # Gameplay, UI, combat, world, and boss logic
shaders/     # Visual shaders (water/skin/effects)
README.md    # Project documentation
run_game.bat # Windows launcher
```

## Development Notes

- This project is an indie prototype made in Godot 4.
- Some visuals and systems are procedural/placeholder and are being improved iteratively.
- The hero supports a Blender GLB drop-in model at `assets/models/tamilan.glb`.

## Credits

- **Game concept & development:** The Rise of Tamilan project
- **Engine:** Godot Engine 4

## License

Add a license before public distribution (for example: MIT for code, and separate licenses for art/audio assets if needed).
