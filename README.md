# cupid meow

A browser-based player for LÖVE (.love) games. Run Lua2D games instantly in any modern WebAssembly-capable browser — no installation, no download.

## What is cupid meow?

cupid meow is a web app that loads and runs `.love` game archives entirely in the browser. It compiles the LÖVE2D engine to WebAssembly (love.wasm) and provides a user interface for selecting and playing games. No native installation required — drop a .love file onto the page or use the built-in file picker, and the game runs in the canvas.

It's designed for the LÖVE community to share games easily. Developers package their Lua games as .love archives, and anyone with a browser can play them instantly.

## How to play

1. **Start a web server in the cupid meow folder**  
   Open a terminal here and run:  
   ```bash
   python -m http.server
   ```

2. **Open the page**  
   Go to `http://localhost:8000` in your browser.

3. **Load a game**  
   - Drag a `.love` file onto the canvas, or  
   - Click the file picker button and select a `.love` file from your computer.

4. **Play**  
   The game initializes and appears in the canvas. Use the game's own controls (typically arrow keys / WASD for movement, space for jump, etc.).

**Important**: The web server is required. Opening the page with `file://` won't work — WebAssembly sandbox restrictions prevent loading the .love archive directly from the filesystem.

## How it was made

cupid meow is built with web standards and the LÖVE2D engine compiled to WebAssembly:

- **love.wasm** — The LÖVE2D engine compiled to WebAssembly. Handles the game loop, 2D graphics, audio, input, and physics. This is the core runtime that executes the game code.

- **love.mjs** — An ESM JavaScript module that bootstraps the Wasm module. It sets up a virtual file system (MEMFS), instantiates the Wasm binary, and forwards LÖVE event callbacks (draw, update, keypressed, etc.) to the page's canvas and UI.

- **player.js** — Core game runner logic (approximately 798 lines). It manages:
  - Drag-and-drop and the File API for .love selection
  - ZIP parsing to extract games from .love archives (finds the 0x06054b50 signature, traverses the central directory, matches file names, and decompresses entries with deflate)
  - Splash screen rendering from splash.png and splash.json inside the .love
  - Save data persistence via localStorage (per-game, ~4096 byte limit)
  - Audio context resume for browser autoplay policies
  - Fullscreen toggle (F11 or toolbar button)
  - Screenshot capture using canvas to PNG
  - URL parameter handling: `?game=path/to/game.love`, `?embed=1`, `?save=`, `?saves=`
  - PostMessage handoff for embedded (iframe) mode

- **player.css** — Interface styling. Dark theme, accent color #ff3d8b, splash screen, progress bar, file picker, toolbar, and pixelated scaling mode for retro-style games. Also includes responsive design for both regular and embedded (iframe) modes.

- **index.html** — The entry point. Loads player.css, player.js (as a module), and love.mjs. Contains the canvas, overlay UI (splash screen with progress bar, file picker, play button), and toolbar. A `<meta name="love-game">` tag can point to a default .love file so a game starts automatically.

- **.love archive format** — A ZIP file renamed to `.love` where the root directory contains game files directly (main.lua, love.conf, sprites/, assets/, splash.png, splash.json). All game files must be at the ZIP root level — no subfolder wrapper.

- **Web server requirement** — love.wasm makes network requests and MEMFS needs proper MIME handling, so the page must be served via HTTP (`python -m http.server`) rather than `file://` URLs.

- **Sample game.love** — The project includes a demo .love archive for testing. Games like meow-game (a Super Mario-style Lua platformer) can be played by dragging their .love file onto cupid meow, or run natively with `love meow-game/`.

## Project structure

```
cupid-web/
├── README.md        ← This file
├── index.html       ← Entry point
├── love.mjs         ← Wasm bootstrap (ESM module)
├── player.js        ← Core game runner logic
├── player.css       ← Interface styling
├── love.wasm        ← LÖVE2D engine (WebAssembly)
├── game.love        ← Sample .love archive for demo
└── assets/          ← Additional project assets
```

## Playing meow-game in cupid meow

The meow-game project — a Super Mario-style platformer written in Lua with LÖVE2D — can be played in cupid meow:

1. Create a .love file from the meow-game folder (ZIP the contents so the root contains them directly, then rename to .love)
2. Drag the meow-game.love file onto the cupid meow canvas
3. Or run natively: `love meow-game/`

The game features platform jumping, coin collection, enemy stomping, score tracking, background music, and a cat-themed player character.

## Development notes

- cupid meow is designed to be lightweight — no JavaScript framework runtime is required beyond what modern browsers provide.
- The MEMFS virtual filesystem mounts the .love archive at `/game`, with save data stored at `/home/web_user/.local/share/love/cupid/save.json`.
- Audio uses a suspension-resume pattern to work around browser autoplay policies; audio contexts are tracked via `window[name]` wrapping.
- Pixelated scaling can be toggled via the toolbar for retro-style games.
- Error overlay shows engine load failures and crash reports in user-visible form.