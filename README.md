# cupid

A standalone HTML5 player for LÖVE games, built with WebAssembly.

## Overview

cupid is a web-based player that runs LÖVE (Love2D) games in the browser. It loads the LÖVE game engine via WebAssembly, displays a splash screen while the game loads, and provides UI for file selection, saves, and embedded gameplay.

The project consists of:

- **player.html** — Entry point HTML page
- **player.js** — Main player logic (~798 lines)
- **player.css** — UI styling
- **love.wasm** — WebAssembly binary of the LÖVE game engine (~7MB)
- **love.mjs** — ES module that creates the LÖVE game instance
- **game.love** — LÖVE game package (ZIP with specific structure)

## Project Structure

```
cupid-web/
├── index.html          # Entry point HTML
├── player.css          # UI styling
├── player.js           # Main player logic
├── love.mjs            # LÖVE engine ES module entry point
├── love.wasm           # Compiled LÖVE engine (WebAssembly)
└── game.love           # LÖVE game package (ZIP)
```

### Key Files

#### `index.html`

The HTML5 entry point for the Cupid player. Contains:

- `<meta name="love-game">` — Points to the game.love file
- Module preload for love.mjs
- SVG favicon with color palette
- Overlay UI for splash screen, status, progress, and play button
- Toolbar with fullscreen button
- Dialog bar for file operations and messages
- Canvas for game rendering

#### `player.js`

The core Cupid player logic with these major systems:

- **Engine loading** — Fetches love.wasm and instantiates it via `WebAssembly.instantiateStreaming`, with progress tracking
- **Splash screen** — Reads `splash.json` and `splash.png` from the .love file; displays configurable splash before game starts
- **File handling** — Drag-and-drop `.love`/.zip files, file picker, save system using localStorage
- **Embedded mode** — Communicates with embedding page via `postMessage`; supports shortcut messages, screenshots, and save passthrough
- **Canvas fitting** — Handles pixel ratio, scaling modes (`fit`, `integer`, `none`), and window resizing via `MutationObserver`
- **Fullscreen toggle** — F11 button and programmatic fullscreen support
- **Error handling** — Groups LÖVE error lines, displays errors in overlay, supports crash reporting
- **Save system** — 4096-byte save.json limit; stores saves in localStorage (key derived from game URL) or passes to embedded parent page
- **Splash system** — Configurable via `splash.json` with `background`, `duration`, `madeWith`, `pixel` fields
- **JIT configuration** — `?jit=0` parameter runs all Lua in the interpreter for comparison/debugging
- **Callbacks** — `onLoveWindowSize`, `onLoveWindowMode`, `onLoveQuit` from the LÖVE engine

#### `love.mjs`

ES module that creates the LÖVE game instance. Configures:

- Canvas size and pixel ratio
- `instantiateWasm` callback for engine loading
- `print`/`printErr` callbacks for console output
- Window size and pixel ratio handling
- JIT configuration

#### `love.wasm`

Compiled LÖVE game engine WebAssembly module (~7MB). Instantiated on demand with build hash caching.

#### `game.love`

LÖVE game package — a ZIP archive with this structure:

- `love.conf()` — Game configuration (optional)
- `main.lua` — Main game script
- `splash.png` — Optional splash image at the top of the archive
- `splash.json` — Optional splash configuration next to splash.png
- Game assets (images, sounds, etc.)

Splash JSON format:

```json
{
  "image": "splash.png",
  "background": "#1a1c2c",
  "duration": 2,
  "madeWith": true,
  "pixel": false
}
```

- `image` — Splash filename (defaults to `splash.png`)
- `background` — CSS color for overlay background
- `duration` — Seconds to show splash (min 0, max 10, default 1)
- `madeWith` — Whether to show "Runs on Cupid" caption
- `pixel` — Whether to pixel-scale the mark

## Setup

1. **Serve the files** — cupid must be served from a web server (CORS or local file restrictions may block WebAssembly fetch and localStorage).

2. **Replace the game** — Put your `.love` or `.zip` game file as `game.love` in the project root, or serve it at a custom URL.

3. **Optional: Configure splash** — Place `splash.png` and optionally `splash.json` at the root of your `.love` archive.

4. **Run** — Open `player.html` in a browser. The game will load automatically if `game.love` is in the same origin. Or pass a game URL via `?game=` query parameter.

## Usage

### Standalone mode

Open `player.html` directly. The player will:

1. Load the LÖVE engine (shows progress)
2. Read the game from `game.love` (or the `?game=` URL)
3. Display the splash screen (if `splash.json`/`splash.png` exist in the .love)
4. Start the game

### Embedded mode

```html
<iframe src="player.html?embed=1"></iframe>
```

Send messages to the player via `postMessage`:

```js
window.parent.postMessage({
  source: 'love-player', // or another source
  type: 'run',
  love: Uint8Array,     // or: { files: { 'main.lua': '...' } }
  save: ''              // optional last save data
}, '*');
```

Supported message types:

- `run` — Start/restart the game
- `stop` — Quit the game (`Module._loveweb_quit()`)
- `pause` — Pause/unpause (`Module._loveweb_set_paused()`)
- `focus` — Focus the canvas
- `screenshot` — Capture game canvas as PNG
- `shortcut` — Pass key presses through (for embedded editors)
- `save` — Receive save data from the game
- `quit` — Game has quit
- `title` — Game changed the window title
- `error` — LÖVE error output

### Query parameters

| Parameter | Description |
|-----------|-------------|
| `?game=path/to/game.love` | Load a specific game file (relative to server root or absolute URL) |
| `?embed=1` | Embedded mode — player communicates via postMessage to parent |
| `?saves=parent` | Pass saves to parent page (embedded mode) |
| `?jit=0` | Disable JIT; run all Lua in interpreter |
| `?jit=1` | Enable JIT (default) |
| `?scale=fit` | Scale mode: `fit` (default), `integer`, or `none` |
| `?pixelated=1` | Force pixelated scaling (same as `scale=integer`) |
| `?title=My Game` | Override the default document title |
| `?save=name` | Use `name` as the save key prefix for localStorage |
| `?fullscreen` | Start in fullscreen (requires user activation) |

## Configuration

### Scaling modes (`?scale`)

- `fit` — Scale game to fill window, preserving aspect ratio (black bars if needed)
- `integer` — Scale by integer factors only; pixels remain sharp
- `none` — No scaling; game drawn at its logical resolution

### Fullscreen

- Press F11 or click the toolbar fullscreen button
- Games can request fullscreen via `love.window.setFullscreen(true)`
- Embedded players never go fullscreen (stays within the iframe)

### Saves

- Games save via `cupid.save` from `cupid.lua`, which writes a single JSON object to `/cupid/save.json`
- The 4096-byte limit is enforced; larger saves are discarded
- Saves are persisted in localStorage under key `cupid-save:{name}` (derived from `?save=` param or game URL)
- In embedded mode with `?saves=parent`, saves are forwarded to the parent page via `postMessage`

### Splash screen

Place `splash.png` and optional `splash.json` at the root of your `.love` archive. The player will:

1. Read `splash.json` for settings
2. Display `splash.png` as the overlay background
3. Apply the `background` color, `duration`, and `madeWith` flag
4. Fade into the game after the duration expires

## Development

### Building / repackaging a .love file

A `.love` file is a ZIP archive. To create one:

1. Place `main.lua`, `love.conf` (optional), `splash.png` (optional), `splash.json` (optional) in a directory
2. ZIP the files (ensure the root contains the files, not a subdirectory wrapper — or structure so the root of the zip contains them)
3. Rename the ZIP to `.love`

The LÖVE framework expects the archive root to contain the game files directly.

### Custom engine config

`love.mjs` can be customized to change canvas size, pixel ratio defaults, or add additional callbacks. The `instantiateWasm` hook can be replaced for custom engine loading logic.

## Browser Support

- Modern browsers with WebAssembly and `fetch` support
- `localStorage` required for save functionality
- `FileReader` required for drag-and-drop file loading
- Pointer events and keyboard handling for canvas interaction

## License

See LICENSE for licensing information.