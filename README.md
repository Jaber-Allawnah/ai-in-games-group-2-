# AI in Games - Group 2

A 2D platformer game developed using Godot Engine
for the AI in Games course.

## Project Features

- Single-player mode
- Two-player mode
- AI-powered in-game assistant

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
| models | Local AI models |
| docs | Project documentation |

## Team Roles

1. UI/UX Designer - Beesan
2. GDScript Developer - Jaber
3. Multiplayer Engineer - Mohammad
4. AI Integration Engineer - Wijdan

## Project Setup

1. Clone the repository.
2. Open Godot Engine.
3. Import the project.godot file.
4. Switch to your assigned branch.
5. Start working on your assigned tasks.

## Player Colour

All colours use one player scene (`scenes/Characters/player.tscn`), so movement and death are the same for everyone.
Only the sprite changes.

To choose the colour (e.g. from the main menu colour picker), set it before loading a level:

```gdscript
GameState.player_color = "blue"   # "white", "blue", "red" or "yellow"
get_tree().change_scene_to_file("res://scenes/Levels/level1.tscn")
```

- `GameState` is an autoload (`scripts/game_state.gd`); the choice stays across levels and restarts.
- The list of valid colours is `GameState.PLAYER_COLORS`. Default: `"white"`.
- Sprites per colour are in `resources/player_skins/`.

## AI Assistant Setup (required)

The AI assistant (Astro) runs locally with the NobodyWho plugin and two LLM models.
These are **not committed** to the repository because they are too large.
Every teammate must install them manually.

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

Run `scenes/ai_test.tscn` and ask Astro a question.

- If the embedding model is missing, the output log shows "Embedding Model not found!".
- If the chat model is missing, Astro does not answer (no error is printed).

## Development Rules

- Use the same Godot version.
- Use the Compatibility renderer.
- Work on your assigned branch.
- Use pull requests to merge changes into main.
- Do not commit AI model files or API keys.
- Coordinate before modifying shared files.

## Branch Naming Convention

role-N/role-name-member-name
