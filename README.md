# cupid meow

A simple way to play LÖVE games in your browser.

## What is cupid meow?

cupid meow is a tiny web app that lets you run LÖVE (.love) games directly in the browser. No installation, no emulator — just drag a .love file onto the page and play. It's built for the LÖVE community to share games easily.

## How to play

1. Start a web server in this folder:
   ```
   python -m http.server
   ```

2. Open `http://localhost:8000` in your browser.

3. Drag a `.love` file onto the canvas, or click the file picker to select one.

4. The game starts — use the arrow keys, WASD, or whatever controls the game uses.

**Important**: You must use a web server (`python -m http.server`). Opening the page directly with `file://` won't work.

## How it was made

cupid meow was written to bring LÖVE games to the web without requiring players to install anything. The core LÖVE2D engine was compiled to WebAssembly (love.wasm), and a small JavaScript wrapper (love.mjs + player.js) handles loading .love archives, setting up the virtual file system, and forwarding game events to the canvas.

The .love format is just a ZIP file with game files at the root level — cupid meow extracts and runs those files in the browser. A sample game.love is included for testing.

The project started because there wasn't a simple, no-setup way to play LÖVE games online. It's kept minimal — just a web page, a Wasm module, and a few hundred lines of JavaScript to make it work.

## Need help?

- Use a web server, not `file://` URLs
- Works in modern browsers with WebAssembly support
- Sample game.love included for testing