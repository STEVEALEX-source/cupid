# cupid - Play LÖVE games in your browser

A simple way to play Love2D games online. Drop a .love file on the page or pick one with the button, and cupid handles the rest.

## Files in this folder

- `index.html` - The page you open
- `player.js` - The player logic
- `player.css` - Styling for the UI
- `love.mjs` - Configures the LÖVE engine
- `love.wasm` - The LÖVE engine (WebAssembly, ~7MB)
- `game.love` - **Put your game here!**

## How to play

1. Open a web server in this folder. Run `python -m http.server` and go to `http://localhost:8000`

2. Place your .love (or .zip) game file as `game.love` in this folder. Or serve it elsewhere and use `?game=URL` in the address bar.

3. If your game has `splash.png` and `splash.json` at the root, cupid will show a custom splash. Otherwise it shows the default Cupid heart.

4. The game loads. Use arrow keys or WASD to play. Press F11 for fullscreen.

## Embedding in another page

Add `?embed=1` to the URL. From another page, send messages to cupid:

```js
window.parent.postMessage({
  source: 'my-editor',
  type: 'run',
  love: <your game data>,
  save: '' // optional last save
}, '*');
```

cupid sends back: ready, started, log, error, quit, title, and save messages.

## Query parameters (add to the URL)

- `?game=path/to/game.love` - Load a specific game
- `?embed=1` - Embedded mode
- `?saves=parent` - Forward saves to parent page
- `?jit=0` - Run all Lua in interpreter (no JIT)
- `?jit=1` - Enable JIT (default)
- `?scale=fit` - Scale to fit window (default)
- `?scale=integer` - Pixel-perfect integer scaling
- `?scale=none` - No scaling
- `?pixelated=1` - Same as integer scaling
- `?title=My Game` - Change the window title
- `?save=name` - Use `name` as save key prefix
- `?fullscreen` - Start in fullscreen

## Saves

- Games save via `cupid.save`, which writes a JSON file
- Maximum 4KB - larger saves are discarded
- Saves are stored in your browser (localStorage)
- In embedded mode with `?saves=parent`, saves go to the parent page

## Making a .love file

1. Put `main.lua` and your game files in a folder
2. ZIP the files so the root contains them directly (not inside a subfolder)
3. Rename the ZIP to `.love`

That's it - LÖVE expects game files at the archive root.

## Need help?

- Make sure you're using a web server, not opening `index.html` directly (`file://` often blocks WebAssembly and saves)
- Open the browser console if something looks wrong - errors will show there
- The player works in modern browsers with WebAssembly support

Made with ❤️ for the LÖVE community. If you build a game with cupid, drop a link - I'd love to see what you make!