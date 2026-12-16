# cupid 🎮

A friendly little website for playing LÖVE games in your browser. Think of it as a standalone HTML5 player for Love2D games — drop in a `.love` file, and it handles the engine, the splash screen, and everything else so you can just play.

## What is this?

cupid takes a LÖVE game (a `.love` file, which is really just a ZIP with game files) and runs it inside a web page. It:

- Loads the LÖVE engine via WebAssembly (fast, no plugins)
- Shows a splash screen while the game loads (with your own `splash.png`/`splash.json` if you want)
- Lets you drag & drop a `.love` file or pick one with a file picker
- Keeps your saves in localStorage so they’re there next time
- Messages the embedding page if you’re running inside an iframe
- Handles scaling, fullscreen, JIT, and all the fiddly browser details so the game just works

The whole thing is about 7MB of WebAssembly + a small JS player. No installation, no account, just open and play.

## Project structure

```
cupid-web/
├── index.html          — The page you open
├── player.css          — Styling for the UI (splash, toolbar, dialogs)
├── player.js           — The ~800-line player logic (engine, saves, splash, messages)
├── love.mjs            — The LÖVE engine config (canvas, pixel ratio, JIT)
├── love.wasm           — The LÖVE engine (~7MB, compiled to WebAssembly)
└── game.love           — Put your game here!
```

## Key files

### `index.html` — The front door

The HTML entry point. It:

- Points `meta name="love-game"` to your game file
- Preloads `love.mjs` so the engine starts downloading right away
- Has an SVG favicon with a little color palette
- Sets up the overlay UI (splash, status bar, progress, play button)
- Includes a toolbar with a fullscreen button
- Loads `player.js` as a module

There’s also a Cloudflare challenge script at the bottom (that `CF$cv$params` thing) — it’s just a precaution some pages run.

### `player.js` — The brain

This is where all the logic lives. The major bits:

- **Engine loading** — Starts fetching `love.wasm` right away, tracks download progress, and instantiates it via `WebAssembly.instantiateStreaming`. If it fails, you get a friendly error message.

- **Splash screen** — Reads `splash.json` from your `.love` (if you included one). It can show a custom background color, your splash image, a "Made with Cupid" caption, and a pixel‑art toggle. After a configurable duration (default 1 second), it fades into the game.

- **File handling** — Drag a `.love`/`.zip` onto the page, or click the file picker in the overlay. The player reads the ZIP, extracts the game data, and starts it.

- **Save system** — Games can save via `cupid.save` (from `cupid.lua`), which writes a single JSON object to `/cupid/save.json`. The player enforces a 4096‑byte limit (larger saves are quietly discarded). Saves are stored in localStorage under a key derived from the game URL or the `?save=` query param. In embedded mode, saves get forwarded to the parent page.

- **Embedded mode** — If you load the page with `?embed=1`, the player sends `postMessage` events to the parent page. Supported message types: `run`, `stop`, `pause`, `focus`, `screenshot`, `shortcut`, `save`, `quit`, `title`, `error`. This lets an editor or web page control the game and receive screenshots/saves.

- **Canvas fitting** — Three scaling modes (`?scale=fit`, `?scale=integer`, `?scale=none`) control how the game fits your window. Pixel ratio is handled automatically so games look sharp on retina displays.

- **Fullscreen** — F11 or the toolbar button. Games can request fullscreen via `love.window.setFullscreen(true)`. Embedded players stay within the iframe.

- **JIT** — Pass `?jit=0` to run all Lua in the interpreter (handy for debugging or comparison). Default is JIT enabled.

- **Callbacks** — The LÖVE engine can call `onLoveWindowSize`, `onLoveWindowMode`, and `onLoveQuit`. The player forwards these as messages if you’re in embedded mode.

### `love.mjs` — Engine config

A tiny ES module that creates the LÖVE game instance. Sets up the canvas, pixel ratio, `print`/`printErr` callbacks (shown in the overlay status), and passes the `instantiateWasm` hook for the engine loading logic.

### `love.wasm` — The LÖVE engine

About 7MB of compiled LÖVE code. Instantiated on demand with build‑hash caching so the browser doesn’t mix a cached WASM with a newer `love.mjs` (or vice versa).

### `game.love` — Your game

A `.love` file is a ZIP archive. The player expects the root of the ZIP to contain:

- `main.lua` — Your main game script (LÖVE will run this)
- `love.conf()` (optional) — Configuration function
- `splash.png` (optional) — Shown as the splash screen if present
- `splash.json` (optional) — JSON next to splash.png with settings:
  - `image` — Splash filename (defaults to `splash.png`)
  - `background` — CSS color for the overlay background
  - `duration` — Seconds to show the splash (0–10, default 1)
  - `madeWith` — Whether to show the "Runs on Cupid" caption
  - `pixel` — Whether to pixel‑scale the Cupid mark
- Game assets (images, sounds, fonts, etc.)

To make one: put your files in a folder, ZIP it so the root of the archive contains them (not inside a subfolder), and rename the ZIP to `.love`.

## Setup

1. **Serve it** — cupid needs to be served from a web server. Local file URLs (`file://`) may block WebAssembly fetch and localStorage. A simple `python -m http.server` or `npx serve` works.

2. **Add your game** — Place your `.love` (or `.zip`) file in the project root as `game.love`, or serve it at a custom URL and pass it via `?game=` query parameter.

3. **Optional: Add a splash** — Include `splash.png` and `splash.json` at the root of your `.love` if you want a custom splash screen instead of the default Cupid heart.

4. **Open** — Load `player.html` in a browser. The engine downloads, the splash shows (if you have one), and the game starts.

## Usage

### Standalone

Just open `player.html`. If `game.love` is in the same origin, it loads automatically. Otherwise pass `?game=path/to/game.love`.

### Embedded

```html
<iframe src="player.html?embed=1"></iframe>
```

From the embedding page:

```js
window.parent.postMessage({
  source: 'my-editor',
  type: 'run',
  love: <Uint8Array of .love data>,
  save: '' // optional last save
}, '*');
```

The player will send back `ready`, `started`, `log`, `error`, `quit`, `title`, and `save` messages.

### Query parameters

| Parameter | What it does |
|-----------|-------------|
| `?game=path/to/game.love` | Load a specific game file |
| `?embed=1` | Embedded mode — communicates via postMessage |
| `?saves=parent` | In embedded mode, forward saves to parent page |
| `?jit=0` | Disable JIT; run all Lua in interpreter |
| `?jit=1` | Enable JIT (default) |
| `?scale=fit` | Scale to fit window (preserves aspect ratio) |
| `?scale=integer` | Integer‑only scaling; pixels stay sharp |
| `?scale=none` | No scaling; game at its logical resolution |
| `?pixelated=1` | Alias for `scale=integer` |
| `?title=My Game` | Override the document title |
| `?save=name` | Use `name` as the localStorage save key prefix |
| `?fullscreen` | Start in fullscreen (needs user activation first) |
| `?embed=1` | Embedded mode |

### Saves

- Games save via `cupid.save` from `cupid.lua`, writing a single JSON object to `/cupid/save.json`
- 4096‑byte limit enforced; larger saves are discarded
- Persisted in localStorage under `cupid-save:{name}`
- In embedded mode with `?saves=parent`, forwarded to the parent page

### Splash screen

Pop your `splash.png` and optional `splash.json` into the root of your `.love`. The player will:

1. Read `splash.json` for settings
2. Show `splash.png` as the overlay background
3. Apply the background color, duration, and "Made with Cupid" flag
4. Fade into the game after the duration

### Fullscreen

- Press F11 or click the toolbar fullscreen button
- Games can call `love.window.setFullscreen(true)` 
- Embedded players stay within the iframe (browsers won’t fullscreen an iframe automatically)

## Development

### Building / repackaging a `.love` file

1. Place `main.lua`, `love.conf` (optional), `splash.png` (optional), `splash.json` (optional) in a directory
2. ZIP the files so the archive root contains them directly (not inside a subfolder)
3. Rename the ZIP to `.love`

The LÖVE framework expects game files at the archive root.

### Custom engine config

`love.mjs` can be customized to change canvas size, pixel ratio defaults, or add callbacks. The `instantiateWasm` hook can be replaced for custom engine loading logic.

## Browser support

- Modern browsers with WebAssembly and `fetch`
- `localStorage` needed for saves
- `FileReader` needed for drag‑and‑drop
- Pointer events and keyboard handling for canvas interaction

---

Made with ❤️ for the LÖVE community. If you build a game with cupid, drop me a link — I’d love to see what you make!

## Screenshots

Below are illustrative screenshots of the cupid player in action. Replace these with actual game screenshots or UI renders as needed.

| Mode | Description |
|------|-------------|
| ![Splash screen showing the Cupid heart overlay](placeholder-splash.png) | The splash screen with the default Cupid heart logo, waiting to fade into the game |
| ![Game running in fit scaling mode](placeholder-game-fit.png) | A LÖVE game running with `?scale=fit`, scaled to fill the window while preserving aspect ratio |
| ![Game running in integer scaling mode](placeholder-game-integer.png) | A pixel art game with `?scale=integer`, showing sharp pixel‑perfect scaling |
| ![Embedded mode with toolbar](placeholder-embedded.png) | The player embedded in an iframe, showing the toolbar and overlay UI |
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