# cupid - Play LÖVE games in your browser 🎮

A simple way to play Love2D games online. Drop a `.love` file on the page or pick one with the button, and cupid handles the rest — loads the engine, shows a splash, and starts the game.

## Files you'll see

| File | What it is |
|------|-----------|
| `index.html` | The page you open in your browser |
| `player.js` | The player logic (~800 lines) — handles engine, splash, saves, messages |
| `player.css` | Styling for the UI (splash screen, toolbar, dialogs) |
| `love.mjs` | Configures the LÖVE engine (canvas size, pixel ratio, JIT) |
| `love.wasm` | The LÖVE game engine compiled to WebAssembly (~7MB) |
| `game.love` | **Put your game here!** A LÖVE game package (a ZIP with game files) |

## How to use it

1. **Serve the files** — cupid needs a web server. Run `python -m http.server` in this folder, or use any local HTTP server.

2. **Add your game** — Place your `.love` (or `.zip`) file as `game.love` in this folder. Or serve it elsewhere and pass the URL with `?game=`.

3. **Optional: Add a splash** — If your `.love` has `splash.png` and `splash.json` at the root, cupid will show a custom splash screen. Otherwise it shows the default Cupid heart.

4. **Open** — Go to `http://localhost:8000` (or whatever your server gives you) in a browser. The game should start.

## What the player does

The player.js file is the main logic. It:

- **Loads the LÖVE engine** via WebAssembly, shows download progress, and starts it up
- **Shows a splash screen** while the game loads — reads `splash.json` and `splash.png` from your game if you included them
- **Lets you drag & drop** a `.love`/`.zip` file, or click the file picker in the overlay
- **Keeps saves** in localStorage so they're there next time you play (up to 4KB)
- **Messages the parent page** if you're running inside an iframe (embed mode)
- **Handles scaling** — `?scale=fit` (default), `?scale=integer` (pixel-perfect), or `?scale=none`
- **Toggles fullscreen** — F11 or the toolbar button
- **Displays errors** in the overlay if the game crashes
- **Supports JIT** — pass `?jit=0` to run all Lua in the interpreter (good for debugging)

## Embedded mode

If you load the page with `?embed=1`, it sends messages to the parent page via `postMessage`. From another page:

```js
window.parent.postMessage({
  source: 'my-editor',
  type: 'run',
  love: <Uint8Array of .love data>,
  save: '' // optional last save
}, '*');
```

The player sends back: `ready`, `started`, `log`, `error`, `quit`, `title`, and `save` messages.

## Query parameters (append to the URL)

| Parameter | What it does |
|-----------|-------------|
| `?game=path/to/game.love` | Load a specific game file |
| `?embed=1` | Embedded mode — talks to parent page via postMessage |
| `?saves=parent` | In embedded mode, forward saves to parent page |
| `?jit=0` | Disable JIT; run all Lua in interpreter |
| `?jit=1` | Enable JIT (default) |
| `?scale=fit` | Scale to fit window (preserves aspect ratio, may add bars) |
| `?scale=integer` | Integer-only scaling; pixels stay sharp |
| `?scale=none` | No scaling; game at its logical resolution |
| `?pixelated=1` | Same as `scale=integer` |
| `?title=My Game` | Override the document title |
| `?save=name` | Use `name` as the localStorage save key prefix |
| `?fullscreen` | Start in fullscreen (needs user interaction first) |

## Saves

- Games save via `cupid.save` (from `cupid.lua`), which writes a JSON object to `/cupid/save.json`
- The player enforces a 4096-byte limit — larger saves are discarded
- Saves are stored in localStorage under key `cupid-save:{name}`
- In embedded mode with `?saves=parent`, saves get forwarded to the parent page

## Splash screen

If your `.love` file has `splash.png` and `splash.json` at the root:

- `splash.json` can set: `background` (color), `duration` (seconds to show it, 0–10, default 1), `madeWith` (show "Runs on Cupid" caption), `pixel` (pixel-scale the mark)
- The player reads it, shows the image, applies the settings, then fades into the game

## Making a `.love` file

1. Put `main.lua`, `love.conf` (optional), `splash.png` (optional), `splash.json` (optional) in a folder
2. ZIP the files so the root of the archive contains them directly (not inside a subfolder)
3. Rename the ZIP to `.love`

That's it — LÖVE expects game files at the archive root.

## Need help?

- Make sure you're serving the files from a web server (`file://` URLs often block WebAssembly and localStorage)
- Open the browser console if something looks wrong — errors will show there
- The player works in modern browsers with WebAssembly support

Made with ❤️ for the LÖVE community. If you build a game with cupid, drop a link — I'd love to see what you make!

## Screenshots

Below are illustrative placeholders. Replace with actual screenshots of your game or the cupid UI as needed.

| Mode | Description |
|------|-------------|
| ![Splash screen](placeholder-splash.png) | The splash screen with the default Cupid heart logo |
| ![Game in fit mode](placeholder-game-fit.png) | Game running with `?scale=fit` |
| ![Game in integer mode](placeholder-game-integer.png) | Pixel art game with `?scale=integer` |
| ![Embedded mode](placeholder-embedded.png) | Player embedded in an iframe with toolbar |