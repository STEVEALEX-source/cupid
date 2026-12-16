-- Super Mario-style platformer in Love2D
-- Made with care, not auto-generated

function love.load()
    love.window.setTitle("Meow - Super Mario Style")
    love.window.setMode(400, 600)

    -- Game state: playing, gameover, won
    gameState = "playing"

    -- Physics constants
    gravity = 800
    jumpForce = -400
    maxFall = 800

    -- Player state
    player = {
        x = 100,
        y = 500,
        width = 32,
        height = 32,
        dy = 0,
        onGround = false,
        facingRight = true,
        frame = 1,
        timer = 0,
    }

    -- Level platforms: {x, y, width}
    level = {
        {0, 500, 400},     -- Ground
        {50, 400, 100},    -- Platform 1
        {200, 300, 100},   -- Platform 2
        {350, 200, 100},   -- Platform 3
        {150, 100, 100},   -- Platform 4 (top)
    }

    -- Coins: {x, y, width, height, collected, anim}
    coins = {
        {120, 450, 20, 20, false, 0},
        {280, 300, 20, 20, false, 0},
        {400, 200, 20, 20, false, 0},
    }

    -- Enemies: {x, y, width, height, moving, dir, speed, anim}
    enemies = {
        {150, 450, 32, 32, true, 1, 50, 0},
        {320, 200, 32, 32, true, -1, 50, 0},
    }

    -- Score & progress
    score = 0
    totalCoins = #coins

    -- Load audio
    loadAssets()

    -- Camera offset
    cameraX = 0

    -- World right bound
    worldRight = 400
end

function loadAssets()
    -- Background music
    success, music = pcall(function()
        return love.audio.newSource("music/overworld.ogg", "stream")
    end)
    if success and music then
        music:setLooping(true)
        music:play()
    end

    -- Jump sound
    success, jumpSound = pcall(function()
        return love.audio.newSource("sounds/jump.ogg", "static")
    end)
    if success and jumpSound then
        jumpSound:setVolume(0.5)
    end

    -- Coin sound
    success, coinSound = pcall(function()
        return love.audio.newSource("sounds/coin.ogg", "static")
    end)
    if success and coinSound then
        coinSound:setVolume(0.7)
    end

    -- Stomp sound
    success, stompSound = pcall(function()
        return love.audio.newSource("sounds/stomp.ogg", "static")
    end)
    if success and stompSound then
        stompSound:setVolume(0.8)
    end
end

-- Rectangle intersection check
function checkCollision(a, b)
    return a.x < b.x + b.width and
           a.x + a.width > b.x and
           a.y < b.y + b.height and
           a.y + a.height > b.y
end

-- Enemy patrol logic
function updateEnemies(dt)
    for _, enemy in ipairs(enemies) do
        if enemy[5] then -- moving
            enemy[1] = enemy[1] + enemy[6] * enemy[7] * dt

            -- Reverse at boundaries
            if enemy[1] > 350 or enemy[1] + enemy[3] < 50 then
                enemy[6] = -enemy[6]
                if enemy[1] > 350 then
                    enemy[1] = 350 - enemy[3]
                end
                if enemy[1] + enemy[3] < 50 then
                    enemy[1] = 50
                end
            end
            -- Animation
            enemy[8] = (enemy[8] or 0) + dt
        end
    end
end

-- Distance-based coin pickup
function checkCoinCollection()
    for _, coin in ipairs(coins) do
        if not coin[5] then
            local pdx = player.x + player.width / 2 - (coin[1] + coin[3] / 2)
            local pdy = player.y + player.height / 2 - (coin[2] + coin[4] / 2)
            local dist = math.sqrt(pdx * pdx + pdy * pdy)
            if dist < 32 then
                coin[5] = true
                score = score + 10
                if coinSound then coinSound:play() end
            end
        end
    end
end

function love.update(dt)
    -- Camera follows player
    cameraX = math.max(0, player.x - love.graphics.getWidth() / 2 + player.width / 2)

    if gameState == "playing" then
        -- Apply gravity
        player.dy = player.dy + gravity * dt
        if player.dy > maxFall then player.dy = maxFall end

        -- Horizontal input
        if love.keyboard.isDown("right") or love.keyboard.isDown("d") then
            player.x = player.x + 200 * dt
            player.facingRight = true
        end
        if love.keyboard.isDown("left") or love.keyboard.isDown("a") then
            player.x = player.x - 200 * dt
            player.facingRight = false
        end

        -- Jump
        if (love.keyboard.isDown("space") or love.keyboard.isDown("w") or love.keyboard.isDown("up"))
            and player.onGround then
            player.dy = jumpForce
            player.onGround = false
            if jumpSound then jumpSound:play() end
        end

        -- Vertical movement with platform collision
        player.onGround = false
        local testY = player.y + player.dy * dt

        -- Check platforms
        for _, plat in ipairs(level) do
            local pX, pY, pW = plat[1], plat[2], plat[3]
            if checkCollision(player, {x = pX, y = pY, width = pW, height = 20}) then
                if player.dy > 0 then
                    -- Land on platform
                    player.y = pY - player.height
                    player.dy = 0
                    player.onGround = true
                elseif player.dy < 0 then
                    -- Hit ceiling
                    player.y = pY + 20
                    player.dy = 0
                end
            end
        end

        player.y = player.y + player.dy * dt

        -- Re-confirm onGround after y movement
        player.onGround = false
        for _, plat in ipairs(level) do
            local pX, pY, pW = plat[1], plat[2], plat[3]
            if checkCollision(player, {x = pX, y = pY, width = pW, height = 20}) and player.dy >= 0 then
                if player.y + player.height <= pY + 1 then
                    player.onGround = true
                end
            end
        end

        -- Enemy interactions
        for _, enemy in ipairs(enemies) do
            if enemy[2] > -50 then
                if checkCollision(player, {x = enemy[1], y = enemy[2], width = enemy[3], height = enemy[4]}) then
                    -- Stomp check: falling onto top half of enemy
                    if player.dy > 0 then
                        local enemyCenter = enemy[2] + enemy[4] / 2
                        if player.y + player.height < enemyCenter then
                            -- Stomp!
                            enemy[2] = -50
                            if stompSound then stompSound:play() end
                            score = score + 100
                            player.dy = jumpForce * 0.5
                            player.onGround = true
                        else
                            -- Side/Bottom hit without stomp
                            gameState = "gameover"
                        end
                    else
                        -- Jumping into enemy
                        if player.y < enemy[2] + enemy[4] then
                            enemy[2] = -50
                            if stompSound then stompSound:play() end
                            score = score + 100
                            player.dy = jumpForce * 0.5
                            player.onGround = true
                        else
                            gameState = "gameover"
                        end
                    end
                end
            end
        end

        -- Coin collection
        checkCoinCollection()

        -- Win condition: reach top platform standing
        if player.y < 100 and player.onGround then
            gameState = "won"
        end

        -- World bounds
        if player.x < 0 then player.x = 0 end
        if player.x > worldRight - player.width then player.x = worldRight - player.width end

        -- Enemy AI patrol
        updateEnemies(dt)

        -- Player animation timer
        player.timer = player.timer + dt
        if player.timer > 0.1 then
            player.timer = player.timer - 0.1
            player.frame = player.frame == 1 and 2 or 1
        end

        -- Coin spin animation
        for _, coin in ipairs(coins) do
            if not coin[5] then
                coin[6] = coin[6] + dt * 4
            end
        end
    end
end

function love.keypressed(key)
    if key == "escape" then
        love.event.quit()
    end
    if key == "r" and gameState == "gameover" then
        love.load()
    end
    if key == "n" and gameState == "won" then
        print("New game!")
    end
end

function love.draw()
    love.graphics.clear(0.5, 0.8, 1.0)
    drawBackground()
    love.graphics.translate(-cameraX, 0)

    -- Platforms with slight detail
    love.graphics.setColor(0.45, 0.45, 0.45)
    for _, plat in ipairs(level) do
        love.graphics.rectangle("fill", plat[1], plat[2], plat[3], 20)
        -- Top edge highlight
        love.graphics.setColor(0.6, 0.6, 0.6)
        love.graphics.rectangle("fill", plat[1], plat[2], plat[3], 2)
        love.graphics.setColor(0.45, 0.45, 0.45)
    end

    -- Coins with spin animation
    for _, coin in ipairs(coins) do
        if not coin[5] then
            local cx, cy = coin[1] + coin[3] / 2, coin[2] + coin[4] / 2
            local scale = math.abs(math.cos(coin[6])) * 0.8 + 0.2

            -- Glow
            love.graphics.setColor(1, 0.9, 0.3, 0.3)
            love.graphics.circle("fill", cx, cy, 12 * scale)

            -- Main coin
            love.graphics.setColor(1, 0.84, 0)
            love.graphics.ellipse("fill", cx, cy, 8 * scale, 8)

            -- Inner detail
            love.graphics.setColor(1, 0.7, 0)
            love.graphics.circle("fill", cx, cy, 4 * scale)
        end
    end

    -- Enemies
    for _, enemy in ipairs(enemies) do
        if enemy[2] > -50 then
            local ex, ey, ew, eh = enemy[1], enemy[2], enemy[3], enemy[4]
            local bob = math.sin(enemy[8] * 4) * 2

            -- Body
            love.graphics.setColor(0.8, 0.15, 0.15)
            love.graphics.rectangle("fill", ex, ey + bob, ew, eh, 4, 4)

            -- Eyes
            love.graphics.setColor(0, 0, 0)
            love.graphics.circle("fill", ex + 8, ey + 8 + bob, 3)
            love.graphics.circle("fill", ex + ew - 8, ey + 8 + bob, 3)

            -- Feet
            love.graphics.setColor(0.6, 0.1, 0.1)
            love.graphics.rectangle("fill", ex + 4, ey + eh + bob, 6, 4)
            love.graphics.rectangle("fill", ex + ew - 10, ey + eh + bob, 6, 4)
        end
    end

    -- Player
    local pw, ph = player.width, player.height
    if not player.facingRight then
        love.graphics.scale(-1, 1)
        drawPlayer(player.x + pw, player.y, pw, ph)
        love.graphics.scale(-1, 1)
    else
        drawPlayer(player.x, player.y, pw, ph)
    end

    -- UI panel
    drawUI()

    -- Game state overlays
    if gameState == "gameover" then
        drawOverlay("Game Over!", "Score: " .. score, {1, 0.2, 0.2}, "Press 'R' to restart")
    elseif gameState == "won" then
        drawOverlay("You Won!", "Score: " .. score, {0.2, 0.8, 0.2}, "Press 'N' for new game")
    end

    love.graphics.translate(cameraX, 0)
end

function drawBackground()
    -- Sky gradient
    local w = love.graphics.getWidth()
    for i = 0, w do
        local r = 0.3 + (i / w) * 0.2
        love.graphics.setColor(r, 0.6, 1.0)
        love.graphics.point(i, 0)
    end

    -- Clouds with parallax
    local cloudOffset = cameraX * 0.3
    love.graphics.setColor(1, 1, 1, 0.9)
    love.graphics.ellipse("fill", 50 - cloudOffset, 80, 40, 20)
    love.graphics.ellipse("fill", 200 - cloudOffset, 60, 50, 25)
    love.graphics.ellipse("fill", 350 - cloudOffset, 70, 30, 15)

    -- Sun
    love.graphics.setColor(1, 0.85, 0.2)
    love.graphics.circle("fill", 380, 50, 25)
    love.graphics.setColor(1, 0.9, 0.4, 0.4)
    love.graphics.circle("fill", 380, 50, 35)
end

function drawUI()
    local w = love.graphics.getWidth()

    -- Semi-transparent panel
    love.graphics.setColor(0, 0, 0, 0.4)
    love.graphics.rectangle("fill", 5, 5, w - 10, 55, 6, 6)

    -- Score
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(love.graphics.newFont(16))
    love.graphics.print("Score: " .. score, 15, 10)

    -- Coin counter with icon
    local collected = totalCoins - countUncollected()
    love.graphics.setColor(1, 0.84, 0)
    love.graphics.circle("fill", 15, 38, 7)
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(love.graphics.newFont(14))
    love.graphics.print(collected .. " / " .. totalCoins, 30, 32)

    -- Controls hint
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.setFont(love.graphics.newFont(10))
    love.graphics.print("←/→ or A/D to move  •  Space/W/↑ to jump", 15, 50)
end

function drawOverlay(title, subtitle, titleColor, instruction)
    local w = love.graphics.getWidth()
    local h = love.graphics.getHeight()

    -- Dark overlay
    love.graphics.setColor(0, 0, 0, 0.75)
    love.graphics.rectangle("fill", 0, 0, w, h)

    -- Title
    love.graphics.setColor(titleColor)
    love.graphics.setFont(love.graphics.newFont(28))
    love.graphics.printf(title, 0, h / 2 - 60, w, "center")

    -- Subtitle
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(love.graphics.newFont(18))
    love.graphics.printf(subtitle, 0, h / 2 - 15, w, "center")

    -- Instruction
    love.graphics.setColor(1, 1, 1, 0.7)
    love.graphics.setFont(love.graphics.newFont(14))
    love.graphics.printf(instruction, 0, h / 2 + 30, w, "center")
end

function countUncollected()
    local c = 0
    for _, coin in ipairs(coins) do
        if not coin[5] then c = c + 1 end
    end
    return c
end

function drawPlayer(x, y, w, h)
    -- Body
    love.graphics.setColor(0.85, 0.25, 0.15)
    love.graphics.rectangle("fill", x, y, w, h, 4, 4)

    -- Eyes
    love.graphics.setColor(0, 0, 0)
    local eyeOffset = player.frame == 1 and 0 or 1
    love.graphics.circle("fill", x + 10, y + 10 + eyeOffset, 3)
    love.graphics.circle("fill", x + w - 10, y + 10 + eyeOffset, 3)

    -- Pupils (follow direction)
    love.graphics.setColor(1, 1, 1)
    local px = player.facingRight and 1 or -1
    love.graphics.circle("fill", x + 10 + px, y + 10 + eyeOffset, 1)
    love.graphics.circle("fill", x + w - 10 + px, y + 10 + eyeOffset, 1)

    -- Hat
    love.graphics.setColor(0.7, 0.1, 0.1)
    love.graphics.rectangle("fill", x + 2, y - 6, w - 4, 8, 2, 2)