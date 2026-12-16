# cupid meow

A browser-based LÖVE game runner that lets you play .love games instantly in your browser — no installation required.

## What is cupid meow?

cupid meow is a web application that runs LÖVE (Love2D) games directly in modern browsers using WebAssembly. It loads `.love` game archives and runs the LÖVE2D engine compiled to Wasm, enabling you to play Lua-based 2D games without installing anything. Just drag a .love file onto the page or use the file picker, and the game starts in the canvas.

The project was created to make LÖVE games easily shareable and playable — anyone with a browser can join in, and developers can ship games as .love archives that "just work" online.

## How to play

1. **Run a web server in the cupid meow folder**  
   Open a terminal in this directory and run:  
   ```bash
   python -m http.server
   ```

2. **Open the page**  
   Go to `http://localhost:8000` in your browser.

3. **Load a game**  
   - Drag a `.love` file onto the canvas, or  
   - Click the file picker button and select a `.love` file from your computer.

4. **Start playing**  
   The game will initialize and appear in the canvas. Use the game's built-in controls (typically arrow keys / WASD, space/jump, etc.).

**Important**: The web server is required — opening the page via `file://` will not work because WebAssembly sandbox restrictions prevent loading the .love archive directly.

## How it was made

cupid meow is built with web technologies and the LÖVE2D framework compiled to WebAssembly:

- **love.wasm** — The LÖVE2D engine compiled to WebAssembly, providing the core game loop, graphics, audio, and input handling.

- **love.mjs** — An ESM JavaScript module that bootstraps the Wasm module. It handles file system setup (MEMFS), wasm binary instantiation, and forwards LÖVE event callbacks (draw, update, keypressed, etc.) to the page's canvas and UI.

- **player.js** — The core game runner logic (≈798 lines). It manages:
  - Drag-and-drop and file-picker API for .love selection
  - ZIP footer parsing (0x06054b50 signature) and central directory traversal to extract game files
  - Deflate decompression of game assets
  - Splash screen rendering from splash.png/splash.json within the .love
  - Save data persistence via localStorage (per-game, ~4096 byte limit)
  - Audio context resume handling for browser autoplay policies
  - Fullscreen toggle (F11 or toolbar button)
  - Screenshot capture and embedded-mode postMessage handoff
  - URL parameter handling: `?game=path/to/game.love`, `?embed=1`, `?save=`, `?saves=`

- **player.css** — Styling for the web interface with a dark theme, accent color #ff3d8b, splash screen, progress bar, file picker, toolbar, and pixelated scaling mode. Includes responsive design for both regular and embedded (iframe) modes.

- **index.html** — The entry point. It loads player.css, player.js (as a module), and love.mjs. The `<meta name="love-game">` tag can point to a default .love file. The body contains the canvas, overlay UI (splash screen with progress bar, file picker, play button), and toolbar.

- **.love archive format** — A ZIP file renamed to `.love` where the root directory contains game files directly (main.lua, love.conf, sprites/, assets/, splash.png, splash.json). The root must not have a subfolder wrapper — all game files sit at the ZIP root level.

- **Web server requirement** — Because love.wasm makes network requests and the MEMFS filesystem needs proper MIME handling, the page must be served via HTTP (`python -m http.server`) rather than `file://` URLs.

- **Sample game.love** — The project includes a demo .love archive for testing. Games like meow-game (a Super Mario-style Lua platformer) can be played by dragging their .love file onto cupid meow, or run natively with `love meow-game/`.

## Project structure

```
cupid-web/
├── README.md          ← This file
├── index.html         ← Entry point
├── love.mjs           ← Wasm bootstrap (ESM module)
├── player.js          ← Core game runner logic
├── player.css         ← Interface styling
├── love.wasm          ← LÖVE2D engine (WebAssembly)
├── game.love          ← Sample .love archive for demo
└── assets/            ← Additional project assets
```

## Playing meow-game in the browser

The meow-game project — a Super Mario-style platformer written in Lua with LÖVE2D — can be enjoyed in cupid meow too:

1. Create a .love file from the meow-game folder (ZIP the contents so the root contains them directly, then rename to .love)
2. Drag the meow-game.love file onto the cupid meow canvas
3. Or run natively: `love meow-game/`

The game features platform jumping, coin collection, enemy stomping, score tracking, background music, and a cat-themed player character.

## Development notes

- cupid meow prioritizes being lightweight and dependency-free for the end-user — no JavaScript framework runtime is required beyond what modern browsers provide.
- The MEMFS virtual filesystem mounts the .love archive at `/game`, with save data stored at `/home/web_user/.local/share/love/cupid/save.json`.
- Audio uses a suspension-resume pattern to work around browser autoplay policies; audio contexts are tracked via `window[name]` wrapping.
- Pixelated scaling can be toggled via the toolbar for retro-style games.
- Error overlay shows engine load failures and crash reports in user-visible form.

Made with ❤️ for the LÖVE community.