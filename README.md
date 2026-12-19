# AI in Games - Group 2

A 2D platformer game developed using Godot Engine
for the AI in Games course.

## Project Features

- Single-player mode
- Two-player mode (host / join with a room code, same PC for now)
- 3 levels that unlock one by one, with saved progress
- AI-powered in-game assistant (text and voice)

## Controls

| Key | Action |
|---|---|
| A / D | Move left / right |
| W or Space | Jump |
| S | Flip gravity (only while standing; press again to flip back) |
| Esc | Pause menu (or close the Astro chat) |

The robot button (top right) opens the Astro chat.

## Project Structure

| Folder | Purpose |
|---|---|
| assets/sprites | Characters and game objects |
| assets/tilesets | Tileset artwork |
| assets/audio | Music and sound effects |
| assets/fonts | Game fonts |
| assets/ui | UI graphics and icons |
| scenes | Godot scenes |
| scripts | GDScript files |
| resources | Godot resources |
| addons | Godot plugins |
| models | Local AI models (not committed, see AI setup) |
| knowledge | `game_info.txt`: the facts Astro answers from |
| docs | Project documentation (empty for now) |

## Team Roles

1. UI/UX Designer - Beesan
2. GDScript Developer - Jaber
3. Multiplayer Engineer - Mohammad
4. AI Integration Engineer - Wijdan

## Project Setup

1. Clone the repository.
2. Open Godot Engine **4.7** (the whole team must use the same version).
3. Import the project.godot file.
4. Switch to your assigned branch.
5. Start working on your assigned tasks.

## Game Flow (for developers)

The game starts on the main menu (`scenes/UI/main_menu_part1.tscn`):

Main menu → Single Player → choose astronaut → choose level → play → win screen / game over.

- **Menu scripts** are in `scripts/ui/` (one per screen). Buttons are connected with `MenuUtil.hook()`, which also adds the hover light and sound.
- **`GameState`** (autoload, `scripts/game_state.gd`) holds everything that must survive scene changes: screen paths (`GameState.go_to(...)`), the chosen colour, hearts, the level list, results for the game-over/win screens, volume and level progress.
- **Player colour:** all colours use one scene (`scenes/Characters/player.tscn`); only the sprite changes. Set `GameState.player_color = "blue"` (`"white"`, `"blue"`, `"red"`, `"yellow"`). Sprites are in `resources/player_skins/`.
- **Level progress:** only Level 1 is open at first; finishing a level unlocks the next one. Progress and volume are saved in `%APPDATA%\Godot\app_userdata\AI in Games - Group 2\settings.cfg`. Delete that file to reset.
- **Adding a level:** add its path to `GameState.LEVELS` and set the previous level's `LevelEnd → next_level` to it. The last level's `next_level` is `res://scenes/UI/victory.tscn`.
- **Hazards (kill zones):** an `Area2D` with `scripts/kill_zone.gd` kills the astronaut. Astro's death message comes from the node's name: `Spikes_...`, `Liquid_...`, `Pit_...` (add `Ceiling` for hazards on the ceiling, e.g. `Spikes_Ceiling1`; `Pit_Top` for an upper pit). To write your own message, fill in **Death Reason** in the Inspector.
- **Trap platforms:** an `Area2D` with `scripts/trap_platform.gd`. Pick the **Tile Layer** and list the tile **Cells** (column, row) to remove when the astronaut enters the area. The tiles come back when the level restarts.
- **Music** (autoload `Music`, `scripts/music.gd`): menus play `gravity_turn_calm.mp3`, levels play `space_quest_intro.mp3`, with a crossfade between them. The music gets quieter while Astro talks or the microphone records.
- **Multiplayer:** `NetworkManager` (autoload) opens and joins rooms; `scripts/multiplayer_level.gd` (on every level) adds the second astronaut; each game moves only its own astronaut (`player.gd`). The host decides deaths and level ends and tells both games, so they stay on the same level (`GameState.player_died()` / `player_reached_end()`). It is a race: each level is a round; each player has their own hearts (a death sends only that player back to the start; no hearts left = the other player wins the round). Levels swap in the multiplayer HUD (`scenes/UI/hud_multiplayer.tscn`, P1 = host, P2 = joining player). Flow: Multiplayer → colour → Hosting → pick any level → room code; the other player: Multiplayer → colour → type the code → Join game. Finishing a level shows a "Level complete!" popup with a 3-second countdown (`scenes/UI/level_complete.tscn`). To test: run two game windows (Debug → Customize Run Instances → Enable Multiple Instances, 2), Hosting in one, Join game with the code in the other.
- **Pause** (button or Esc) and the **Astro chat** (AI button) open on top of the level; both are created by `scripts/hud.gd`. In single player they pause the game. In multiplayer the game keeps running (one player can't freeze the other), but the astronaut ignores the keys while a menu is open.
- **Astro's automatic voice** (autoload `AIVoiceFeedback`): after a death Astro says what killed you and a tip (from the AI, or a fixed message if the AI isn't loaded). It also congratulates you when you finish a level or win the game.
- **Astro's knowledge:** Astro only answers from `knowledge/game_info.txt` (one fact per line). When you change the gameplay, update that file too, or Astro gives old answers.

## AI Assistant Setup (needed for Astro)

The AI assistant (Astro) runs locally with the NobodyWho plugin and two LLM models.
These are **not committed** to the repository because they are too large.
Every teammate must install them manually.
The game itself runs without them, but the Astro chat won't start and the death tips use fixed messages.

### 1. Install the NobodyWho plugin

1. Download NobodyWho from the Godot Asset Library (search "NobodyWho")
   or from its GitHub releases: https://github.com/nobodywho-ooo/nobodywho
2. Copy the plugin folder to `addons/nobodywho/`.
3. Check that `addons/nobodywho/nobodywho.gdextension` exists.
4. Restart Godot.

The plugin needs Godot 4.6 or newer.

### 2. Download the models

Put both files in the `models/` folder. The file names must match exactly:

| File | Purpose | Used by |
|---|---|---|
| `models/qwen2.5-0.5b-instruct-q4_k_m.gguf` | Chat model (~490 MB) | `scripts/AIService.gd` |
| `models/user-bge-m3-q8_0.gguf` | Embedding model for RAG (~410 MB) | `scripts/RAGService.gd` |

- **Chat model:** download `qwen2.5-0.5b-instruct-q4_k_m.gguf` from
  https://huggingface.co/Qwen/Qwen2.5-0.5B-Instruct-GGUF
- **Embedding model:** download `user-bge-m3-q8_0.gguf` from
  https://huggingface.co/alela32/USER-bge-m3-Q8_0-GGUF
  (if the downloaded name differs, rename it to `user-bge-m3-q8_0.gguf`).

### 3. Test it

Start a level, press the **AI button** (robot, top right) and ask Astro a question.

- If the embedding model is missing, the output log shows "Embedding Model not found!".
- If the chat model is missing, the chat shows "Astro could not start" and the log shows "Astro will use fallback messages.".

## Voice Setup (talk to Astro)

Astro can listen (speech-to-text) and speak (text-to-speech). Windows only for now.

### 1. Install Python 3.11

The game runs `py -3.11` (see `scripts/SpeechToText.gd`), so it must be **3.11** exactly.
Other Python versions can stay installed next to it.

```
winget install -e --id Python.Python.3.11 --scope user
```

Check: `py --list` must show `-V:3.11`.

### 2. Install Faster Whisper

```
py -3.11 -m pip install faster-whisper==1.2.1
```

### 3. Download the Whisper model once

`scripts/transcribe.py` only uses models already on your PC (`local_files_only=True`),
so it will **not** download `base.en` by itself. Run this once (needs internet, ~150 MB):

```
py -3.11 -c "from faster_whisper import WhisperModel; WhisperModel('base.en', device='cpu', compute_type='int8')"
```

A symlink warning on Windows is normal and can be ignored.

### 4. Microphone and voices

- Windows Settings → Privacy & security → Microphone → turn on
  **"Let desktop apps access your microphone"**.
- Speaking uses the English voices built into Windows (e.g. Microsoft David / Zira). Nothing to install.

### 5. Test it

Open the Astro chat in a level, press **Speak**, ask a question, then press **Stop**.

- If speech is not recognised (the chat says "Sorry, I couldn't hear that"), check steps 1–3:
  test with the game's last recording:
  `py -3.11 scripts/transcribe.py "%APPDATA%\Godot\app_userdata\AI in Games - Group 2\recording.wav"`
  (run it in Command Prompt from the project folder).

## Development Rules

- Use the same Godot version.
- Use the Compatibility renderer.
- Work on your assigned branch.
- Use pull requests to merge changes into main.
- Do not commit AI model files or API keys.
- Coordinate before modifying shared files.

## Branch Naming Convention

role-N/role-name-member-name
