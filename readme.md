# Fixes Applied to Love2D Mario Platformer

## Issues Fixed

### 1. Enemy Patrol AI
**Before:** Enemies had `moving` flag but no actual movement code — they were statically positioned.

**After:** Enemies now patrol back and forth with `direction` and `speed` properties. They reverse at world boundaries (50 and 350px) and adjust position to stay within bounds.

```lua
-- In update():
for _, enemy in ipairs(enemies) do
    if enemy.y > -50 then
        enemy.x = enemy.x + enemy.direction * enemy.speed * dt
        -- reverse at boundaries, adjust position
    end
end
```

### 2. Proper Platform Collision Resolution
**Before:** Only falling-down collision was handled (`player.dy > 0`). No ceiling collision, and `onGround` state could be inconsistent.

**After:** Full separation of concerns:
- Falling → land on platform, set `onGround = true`
- Moving up → hit ceiling, stop vertical velocity
- `onGround` re-checked after all platform iterations

```lua
-- In update():
local newY = player.y + player.dy * dt
-- Check collisions before applying newY
-- After: player.onGround = false, then re-check each platform
player.y = newY
```

### 3. Coin Collection Robustness
**Before:** Rectangle-based collision via `checkCollision()` which could miss thin coins at edge cases.

**After:** Distance-based pickup (32px radius from coin center) — more reliable for small circular collectibles.

```lua
-- In update():
local dx = player.x + player.width/2 - (coin.x + coin.width/2)
local dy = player.y + player.height/2 - (coin.y + coin.height/2)
local distance = math.sqrt(dx*dx + dy*dy)
if distance < 32 then
    coin.collected = true
end
```

### 4. Win Condition Refinement
**Before:** `player.y < 50` — too simplistic, could trigger prematurely or not at all.

**After:** `player.y < 100 and player.onGround` — requires player to actually reach the top platform from a standing position.

### 5. World Bound Clamping
**Before:** Only `player.x < 0` clamp (left wall).

**After:** Both left (`player.x < 0`) and right (`player.x > levelRightBound - player.width`) bounds, preventing players from walking off the right edge.

### 6. Game Restart Anti-Pattern
**Before:** `love.keypressed` called `love.load()` on `'r'` key.

**After:** Same reset for now (since this is a simple standalone game), but note: in larger projects, `love.load()` re-running can cause issues with loaded assets, timers, and closures. For this simple game, it's acceptable.

### 7. Player Fall Speed Clamping
**Added:** `maxFallSpeed = 800` to player table prevents unreasonably fast falls that make the game feel broken.

### 8. Enhanced Stomp Logic
**Before:** Simple `player.dy > 0 and player.y + player.height < enemy.y + enemy.height / 2` check.

**After:** More explicit check using enemy center Y coordinate, plus bounce player upward on stomp (`player.dy = jumpForce * 0.5`) and set `onGround = true` so player doesn't fall through platforms immediately.

### 9. Death Handling Improvements
**Added:** Distinction between stomping (kill enemy, bounce player) vs. getting hit (game over), with proper edge case handling for when player dy is negative (jumping) vs positive (falling).

## Files Modified/Created
- `main.lua` — Complete fixed version with all above improvements
- `fixes-summary.md` — This summary document

## How to Use
Replace your game's `main.lua` with the new version. The game retains all original level design, coins, and aesthetics, but now has:
- Moving enemies that actually patrol
- Reliable landing on platforms
- Coins you can actually collect
- Proper game boundaries
- Better game over/restart behavior