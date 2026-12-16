-- Cupid Meow
-- A Valentine's arcade shooter
-- Coded by hand, with coffee and cat hair

--[[
    Controls:
    WASD or arrow keys to move
    Auto-fires hearts
    Dodge the grumpy enemies
    P = Pause
    ESC = Quit
]]

-- Global stuff
-- Set window before anything else
love.window.setTitle("Cupid Meow")
love.window.setMode(480, 720)

-- Game states: menu, playing, gameover, pause
Gamestate = "menu"

-- Score tracking
score = 0
highScore = 0
combo = 0
maxCombo = 0

-- Load high score from file if it exists
function love.load()
    -- Try to read high score
    local ok, data = pcall(function()
        return cupid.load("highscore.txt")
    end)
    if ok and data then
        highScore = tonumber(data)
    end
    if highScore == nil then
        highScore = 0
    end

    -- Player (Cupid Cat)
    cat = {}
    cat.x = 240
    cat.y = 600
    cat.w = 48
    cat.h = 48
    cat.speed = 300
    cat.shootCooldown = 0
    cat.shootDelay = 0.25
    cat.wingFlap = 0
    cat.invincible = 0
    cat.gotShield = false

    -- Arrows / heart projectiles
    arrows = {}
    arrowSpeed = 500
    arrowW = 16
    arrowH = 24

    -- Enemy pool
    enemies = {}
    enemySpawnTimer = 0
    enemySpawnRate = 1.2
    -- Enemy data: {w, h, hp, speed, pts, color}
    enemyTypes = {
        {36, 36, 1, 80, 50, {1, 0.3, 0.3}},   -- Grumpy
        {44, 44, 2, 50, 100, {1, 0.2, 0.5}},   -- Heartbreaker
        {52, 52, 3, 35, 200, {0.8, 0.1, 0.8}}, -- Loveless
    }

    -- Power-ups dropping from enemies
    powerups = {}
    powerupNames = {
        "rapid", -- faster shooting
        "spread", -- 3-way shot
        "pierce", -- arrows pass through
        "slowmo", -- enemies slow down
        "shield", -- temporary invincibility
    }

    -- Simple particle system for effects
    particles = {}

    -- Background starfield
    bgStars = {}
    for i = 1, 50 do
        table.insert(bgStars, {
            x = math.random(480),
            y = math.random(720),
            speed = math.random(15, 40),
            size = math.random(1, 3),
            alpha = math.random() * 0.5 + 0.3,
        })
    end

    -- Drifting clouds
    clouds = {}
    for i = 1, 6 do
        table.insert(clouds, {
            x = math.random(480),
            y = math.random(720),
            speed = math.random(5, 15),
            scale = math.random() * 0.5 + 0.5,
        })
    end

    -- Power-up timer bars UI
    activePowerups = {}

    -- Screen shake stuff
    shake = {intensity = 0, time = 0}

    -- Fonts -- load these once
    fontLarge = love.graphics.newFont(36)
    fontMed = love.graphics.newFont(22)
    fontSmall = love.graphics.newFont(14)
    fontTiny = love.graphics.newFont(11)

    -- Initialize audio
    initSfx()
end

-- Simple synth-based sound effects
function initSfx()
    sounds = {}

    -- Shoot sound
    local shootBuf = love.sound.newSoundData(44100 * 0.1)
    for i = 0, shootBuf:getSampleCount() - 1 do
        local t = i / 44100
        shootBuf:setSample(i, math.sin(2 * math.pi * (800 + 400 * t) * t) * 0.3 * (1 - t / 0.1))
    end
    sounds.shoot = love.audio.newSource(shootBuf, "static")
    sounds.shoot:setVolume(0.4)

    -- Hit sound
    local hitBuf = love.sound.newSoundData(44100 * 0.15)
    for i = 0, hitBuf:getSampleCount() - 1 do
        local t = i / 44100
        hitBuf:setSample(i, math.sin(2 * math.pi * (300 - 200 * t) * t) * 0.4 * (1 - t / 0.15))
    end
    sounds.hit = love.audio.newSource(hitBuf, "static")
    sounds.hit:setVolume(0.5)

    -- Pop (enemy destroyed)
    local popBuf = love.sound.newSoundData(44100 * 0.2)
    for i = 0, popBuf:getSampleCount() - 1 do
        local t = i / 44100
        popBuf:setSample(i, math.sin(2 * math.pi * (600 - 400 * t) * t) * 0.35 * (1 - t / 0.2))
    end
    sounds.pop = love.audio.newSource(popBuf, "static")
    sounds.pop:setVolume(0.5)

    -- Powerup grab
    local pwrBuf = love.sound.newSoundData(44100 * 0.3)
    for i = 0, pwrBuf:getSampleCount() - 1 do
        local t = i / 44100
        pwrBuf:setSample(i, math.sin(2 * math.pi * (440 + 220 * math.sin(t * 20)) * t) * 0.3 * (1 - t / 0.3))
    end
    sounds.powerup = love.audio.newSource(pwrBuf, "static")
    sounds.powerup:setVolume(0.5)

    -- Game over
    local goBuf = love.sound.newSoundData(44100 * 0.5)
    for i = 0, goBuf:getSampleCount() - 1 do
        local t = i / 44100
        goBuf:setSample(i, math.sin(2 * math.pi * (220 - 100 * t) * t) * 0.4 * (1 - t / 0.5))
    end
    sounds.gameover = love.audio.newSource(goBuf, "static")
    sounds.gameover:setVolume(0.6)
end

-- Update game state
function love.update(dt)
    -- Screen shake fade-out
    if shake.time > 0 then
        shake.time = shake.time - dt
        shake.intensity = shake.intensity * 0.9
        if shake.time <= 0 then
            shake.intensity = 0
        end
    end

    if Gamestate == "playing" then
        updatePlaying(dt)
    elseif Gamestate == "menu" then
        updateMenu(dt)
    end

    -- Update particles
    updateParticles(dt)
    updateBg(dt)
end

-- Menu state: title screen
function updateMenu(dt)
    -- Animate stars slowly
    for _, star in ipairs(bgStars) do
        star.y = star.y + star.speed * dt * 0.2
        if star.y > 720 then
            star.y = 0
            star.x = math.random(480)
        end
    end

    -- Rotating heart icon pulse
    -- (handled in draw)
end

-- Main gameplay state
function updatePlaying(dt)
    -- Player invi timer
    if cat.invincible > 0 then
        cat.invincible = cat.invincible - dt
        if cat.invincible < 0 then
            cat.invincible = 0
        end
    end

    -- Power-up timers -- drain them
    for name, data in pairs(activePowerups) do
        data.time = data.time - dt
        if data.time <= 0 then
            -- Turn off the power
            activePowerups[name] = nil
            if name == "shield" then
                cat.gotShield = false
            end
        end
    end

    -- Cooldown counter
    if cat.shootCooldown > 0 then
        cat.shootCooldown = cat.shootCooldown - dt
    end

    -- Wing flap animation speed
    cat.wingFlap = cat.wingFlap + dt * 12

    -- Input -- 8-direction movement
    local moveX = 0
    local moveY = 0

    if love.keyboard.isDown("left") or love.keyboard.isDown("a") then
        moveX = moveX - 1
    end
    if love.keyboard.isDown("right") or love.keyboard.isDown("d") then
        moveX = moveX + 1
    end
    if love.keyboard.isDown("up") or love.keyboard.isDown("w") then
        moveY = moveY - 1
    end
    if love.keyboard.isDown("down") or love.keyboard.isDown("s") then
        moveY = moveY + 1
    end

    -- Normalize diagonal movement so you don't go faster
    if moveX ~= 0 and moveY ~= 0 then
        local mult = 0.707 -- 1 / sqrt(2)
        cat.x = cat.x + moveX * mult * cat.speed * dt
        cat.y = cat.y + moveY * mult * cat.speed * dt
    else
        cat.x = cat.x + moveX * cat.speed * dt
        cat.y = cat.y + moveY * cat.speed * dt
    end

    -- Keep cat on screen with some padding
    local pad = cat.w / 2
    if cat.x < pad then cat.x = pad end
    if cat.x > 480 - pad then cat.x = 480 - pad end
    pad = cat.h / 2
    if cat.y < pad then cat.y = pad end
    if cat.y > 720 - pad then cat.y = 720 - pad end

    -- Auto-shoot logic
    -- Fire when cooldown expired, then reset cooldown
    if cat.shootCooldown <= 0 then
        fireArrow()
        -- Powerup: rapid fires faster
        local delay = cat.shootDelay
        if activePowerups.rapid then
            delay = delay * 0.35
        end
        cat.shootCooldown = delay
    end

    -- Update arrows -- move them up the screen
    for i = #arrows, 1, -1 do
        local a = arrows[i]
        a.y = a.y - arrowSpeed * dt

        -- slight horizontal drift based on rotation
        if a.rotation then
            a.x = a.x + a.drift * arrowSpeed * dt
        end

        -- Remove if off screen
        if a.y < -50 or a.x < -50 or a.x > 530 then
            table.remove(arrows, i)
        end
    end

    -- Enemy spawn timer
    enemySpawnTimer = enemySpawnTimer + dt
    -- Powerup: slowmo halves spawn rate
    local spawnRate = enemySpawnRate
    if activePowerups.slowmo then
        spawnRate = spawnRate * 2
    end

    if enemySpawnTimer >= spawnRate then
        spawnEnemy()
        enemySpawnTimer = 0
        -- Gradually make enemies come faster (difficulty ramp)
        if enemySpawnRate > 0.4 then
            enemySpawnRate = enemySpawnRate - 0.008
        end
    end

    -- Update enemies -- move them down
    for i = #enemies, 1, -1 do
        local e = enemies[i]
        local enemySpeed = e.speed
        -- slowmo powerup makes enemies crawl
        if activePowerups.slowmo then
            enemySpeed = enemySpeed * 0.3
        end
        e.y = e.y + enemySpeed * dt
        e.wobble = e.wobble + dt * 5

        -- Off-screen = lose life
        if e.y > 720 + e.h then
            table.remove(enemies, i)
            loseLife()
        end
    end

    -- Power-ups falling down
    for i = #powerups, 1, -1 do
        local p = powerups[i]
        p.y = p.y + 60 * dt
        p.bob = p.bob + dt * 4
        if p.y > 720 + 30 then
            table.remove(powerups, i)
        end
    end

    -- Check collisions (arrows hitting enemies, etc.)
    checkCollisions()
end

-- Fire a single arrow (or triple if spread powerup)
function fireArrow()
    local baseX = cat.x
    local baseY = cat.y - cat.h / 2 - 10

    if activePowerups.spread then
        -- Triple shot
        for _, angle in ipairs({-0.3, 0, 0.3}) do
            table.insert(arrows, {
                x = baseX,
                y = baseY,
                dx = math.sin(angle),
                dy = -1,
                rotation = angle,
                drift = math.cos(angle) * 0.5,
                spin = 4,
                pierce = activePowerups.pierce,
                hits = 0,
            })
        end
    else
        table.insert(arrows, {
            x = baseX,
            y = baseY,
            dx = 0,
            dy = -1,
            rotation = 0,
            drift = 0,
            spin = 3,
            pierce = activePowerups.pierce,
            hits = 0,
        })
    end

    -- Play sound if it exists
    if sounds.shoot then
        sounds.shoot:play()
    end
end

-- Create a new enemy with random type
function spawnEnemy()
    local pick = math.random(#enemyTypes)
    local typ = enemyTypes[pick]
    -- Spawn somewhere across the top
    local ex = math.random(typ[1] / 2, 480 - typ[1] / 2)

    table.insert(enemies, {
        x = ex,
        y = -typ[2],
        w = typ[1],
        h = typ[2],
        hp = typ[3],
        maxHp = typ[3],
        speed = typ[4],
        pts = typ[5],
        color = typ[6],
        wobble = math.random() * math.pi * 2,
        type = pick,
    })
end

-- Drop a powerup rarely when enemy dies
function maybeDropPowerup(ex, ey)
    if math.random() < 0.15 then -- 15% chance
        local ptype = powerupNames[math.random(#powerupNames)]
        table.insert(powerups, {
            x = ex,
            y = ey,
            w = 28,
            h = 28,
            type = ptype,
            color = {1, 0.8, 0.2}, -- default amber
            icon = "+",
            duration = 6,
            bob = 0,
        })
    end
end

-- Collision detection between two rectangles
function checkRectCollide(ax, ay, aw, ah, bx, by, bw, bh)
    return ax < bx + bw and ax + aw > bx and ay < by + bh and ay + ah > by
end

-- Main collision checking
function checkCollisions()
    -- Arrows vs enemies
    for ai = #arrows, 1, -1 do
        local a = arrows[ai]
        for ei = #enemies, 1, -1 do
            local e = enemies[ei]
            -- Arrow hitbox is smaller than full arrow graphic
            local arrowHitX = a.x - 8
            local arrowHitY = a.y - 12
            local arrowHitW = 16
            local arrowHitH = 24

            if checkRectCollide(arrowHitX, arrowHitY, arrowHitW, arrowHitH,
                                e.x - e.w / 2, e.y - e.h / 2, e.w, e.h) then
                -- Take away one HP
                e.hp = e.hp - 1
                -- Particle burst at enemy position
                addHitParticles(e.x, e.y, e.color)
                if sounds.hit then
                    sounds.hit:play()
                end

                -- If not pierce mode, remove arrow after first hit
                if not a.pierce then
                    table.remove(arrows, ai)
                else
                    -- Pierce: keep going, but count hits
                    a.hits = a.hits + 1
                    if a.hits >= 3 then
                        table.remove(arrows, ai)
                    end
                end

                -- Enemy died?
                if e.hp <= 0 then
                    -- Add points with combo multiplier
                    local mult = 1 + combo * 0.1
                    score = score + math.floor(e.pts * mult)
                    combo = combo + 1
                    if combo > maxCombo then
                        maxCombo = combo
                    end

                    -- Visual death explosion
                    addDeathParticles(e.x, e.y, e.color, e.pts)

                    -- Maybe drop a powerup
                    maybeDropPowerup(e.x, e.y)

                    -- Screen shake on kill
                    shakeScreen(3, 0.12)

                    -- Remove enemy from table
                    table.remove(enemies, ei)
                    -- Play pop sound
                    if sounds.pop then
                        sounds.pop:play()
                    end
                end
                -- Only process one enemy per arrow per frame
                break
            end
        end
    end

    -- Player gets hit by enemy -- only if not invincible/shielded
    if cat.invincible <= 0 and not cat.gotShield then
        for _, e in ipairs(enemies) do
        -- Simplified hitbox: cat center minus half size, enemy reduced 70%
            local hit = checkRectCollide(cat.x - cat.w / 2, cat.y - cat.h / 2, cat.w, cat.h,
                                         e.x - e.w * 0.35, e.y - e.h * 0.35, e.w * 0.7, e.h * 0.7)
            if hit then
                loseLife()
                -- Only one hit per frame
                break
            end
        end
    end

    -- Player collects power-up
    for i = #powerups, 1, -1 do
        local p = powerups[i]
        if checkRectCollide(cat.x - cat.w / 2, cat.y - cat.h / 2, cat.w, cat.h,
                            p.x - p.w / 2, p.y - p.h / 2, p.w, p.h) then
            activatePowerup(p.type, p.duration)
            if sounds.powerup then
                sounds.powerup:play()
            end
            addPickupParticles(p.x, p.y, p.color)
            table.remove(powerups, i)
        end
    end
end

-- Activate a power-up effect
function activatePowerup(name, duration)
    activePowerups[name] = {time = duration}

    -- Visual flash of particles around cat
    for i = 1, 15 do
        table.insert(particles, {
            x = cat.x,
            y = cat.y,
            dx = (math.random() - 0.5) * 200,
            dy = (math.random() - 0.5) * 200,
            life = 0.9,
            maxLife = 0.9,
            size = math.random(3, 6),
            color = {1, 1, 1},
        })
    end

    -- Special: shield gives invincibility
    if name == "shield" then
        cat.gotShield = true
        cat.invincible = duration + 1 -- extra buffer
    end
end

-- Lose a life / go to gameover
function loseLife()
    -- If no shield, game over
    if not cat.gotShield then
        Gamestate = "gameover"
        -- Save if new high score
        if score > highScore then
            highScore = score
            local ok = pcall(function()
                return cupid.save("highscore.txt", tostring(highScore))
            end)
            if ok then
                -- saved!
            end
        end
        -- Play gameover sound
        if sounds.gameover then
            sounds.gameover:play()
        end
        -- Strong shake
        shakeScreen(15, 0.5)
    else
        -- Shield breaks, but player survives with brief invincibility
        cat.gotShield = false
        cat.invincible = 2
        if sounds.pop then
            sounds.pop:play()
        end
        shakeScreen(8, 0.3)
    end
    -- Reset combo streak
    combo = 0
end

-- Add hit spark particles
function addHitParticles(x, y, color)
    for i = 1, 6 do
        table.insert(particles, {
            x = x,
            y = y,
            dx = (math.random() - 0.5) * 120,
            dy = (math.random() - 0.5) * 120,
            life = 0.5,
            maxLife = 0.5,
            size = math.random(2, 4),
            color = color,
        })
    end
end

-- Death explosion particles + score popup
function addDeathParticles(x, y, color, pts)
    for i = 1, 20 do
        table.insert(particles, {
            x = x,
            y = y,
            dx = (math.random() - 0.5) * 300,
            dy = (math.random() - 0.5) * 300 - 40,
            life = 1.0,
            maxLife = 1.0,
            size = math.random(3, 7),
            color = color,
            gravity = 250, -- pull downward
        })
    end
    -- Score number floating up
    table.insert(particles, {
        x = x,
        y = y - 10,
        dx = 0,
        dy = -30,
        life = 1.0,
        maxLife = 1.0,
        size = 0, -- start tiny
        color = {1, 1, 1},
        text = "+" .. math.floor(pts * (1 + combo * 0.1)),
    })
end

-- Powerup grab particles
function addPickupParticles(x, y, color)
    for i = 1, 10 do
        table.insert(particles, {
            x = x,
            y = y,
            dx = (math.random() - 0.5) * 150,
            dy = (math.random() - 0.5) * 150,
            life = 0.7,
            maxLife = 0.7,
            size = math.random(3, 6),
            color = color,
        })
    end
end

-- Update all particles (fade out, move)
function updateParticles(dt)
    for i = #particles, 1, -1 do
        local p = particles[i]
        p.x = p.x + p.dx * dt
        p.y = p.y + p.dy * dt
        p.life = p.life - dt
        if p.life <= 0 then
            table.remove(particles, i)
        end
        -- Simple gravity on death particles
        if p.gravity then
            p.dy = p.dy + p.gravity * dt
        end
    end
end

-- Background layer update
function updateBg(dt)
    -- Stars loop
    for _, star in ipairs(bgStars) do
        star.y = star.y + star.speed * dt
        if star.y > 720 then
            star.y = 0
            star.x = math.random(480)
        end
    end

    -- Clouds drift left to right
    for _, cloud in ipairs(clouds) do
        cloud.x = cloud.x + cloud.speed * dt
        if cloud.x > 480 + 100 then
            cloud.x = -100
            cloud.y = math.random(720)
        end
    end
end

-- Screen shake helper
function shakeScreen(intensity, duration)
    shake.intensity = intensity
    shake.time = duration
end

-- Draw everything
function love.draw()
    -- Local offset for shake
    local shakeX = 0
    local shakeY = 0
    if shake.time > 0 then
        shakeX = (math.random() - 0.5) * shake.intensity
        shakeY = (math.random() - 0.5) * shake.intensity
    end
    love.graphics.translate(shakeX, shakeY)

    -- Draw background (stars + clouds)
    drawBg()

    -- Draw game world or menu depending on state
    if Gamestate == "playing" then
        drawPlaying()
    elseif Gamestate == "menu" then
        drawMenu()
    elseif Gamestate == "gameover" then
        -- Draw faint game background
        drawPlayingBg()
        drawGameOver()
    elseif Gamestate == "pause" then
        drawPlaying()
        drawPause()
    end

    -- CRT / Retro scanline effect (final overlay)
    love.graphics.setColor(0, 0, 0, 0.05)
    for i = 0, 720, 2 do
        love.graphics.line(0, i, 480, i)
    end

    -- Slight vignette
    love.graphics.setColor(0, 0, 0, 0.1)
    love.graphics.setLineWidth(20)
    love.graphics.rectangle("line", 0, 0, 480, 720, 40, 40)
    love.graphics.setLineWidth(1)

    -- Translate back
    love.graphics.translate(-shakeX, -shakeY)
end

-- Background: gradient + stars + clouds
function drawBg()
    -- Deep purple-to-pink gradient background
    for y = 0, 720, 4 do
        local t = y / 720
        local r = 0.1 + t * 0.2
        local g = 0.05 + t * 0.1
        local b = 0.2 + t * 0.2
        love.graphics.setColor(r, g, b)
        love.graphics.rectangle("fill", 0, y, 480, 4)
    end

    -- Stars
    for _, star in ipairs(bgStars) do
        love.graphics.setColor(1, 1, 1, star.alpha)
        love.graphics.circle("fill", star.x, star.y, star.size)
    end

    -- Clouds (mostly transparent)
    love.graphics.setColor(1, 0.9, 0.8, 0.15)
    for _, cloud in ipairs(clouds) do
        drawCloudSimple(cloud.x, cloud.y, cloud.scale)
    end
end

function drawCloudSimple(x, y, scale)
    local s = scale * 40
    love.graphics.ellipse("fill", x, y, s, s * 0.6)
    love.graphics.ellipse("fill", x + s * 0.8, y - 10, s * 0.6, s * 0.4)
end

-- Draw the playing field: enemies, arrows, cat, powerups
function drawPlaying()
    -- Draw arrows
    for _, a in ipairs(arrows) do
        drawArrow(a.x, a.y, a.rotation)
    end

    -- Draw enemies
    for _, e in ipairs(enemies) do
        drawEnemy(e)
    end

    -- Draw powerups
    for _, p in ipairs(powerups) do
        drawPowerup(p)
    end

    -- Draw cat (Cupid)
    local alpha = 1
    if cat.invincible > 0 then
        -- Flash invincibility
        alpha = 0.6 + math.sin(love.timer.getTime() * 15) * 0.4
    end
    love.graphics.setColor(1, 1, 1, alpha)
    drawCat(cat.x, cat.y, cat.wingFlap)

    -- Draw HUD / UI
    drawHud()
end

-- Draw arrow (heart-projectile)
function drawArrow(x, y, rot)
    love.graphics.push()
    love.graphics.translate(x, y)
    if rot then
        love.graphics.rotate(rot)
    end

    -- Glow trail (leftover particles idea)
    love.graphics.setColor(1, 0.4, 0.7, 0.2)
    for i = 1, 3 do
        love.graphics.ellipse("fill", -i * 5, 0, 10, 5)
    end

    -- Heart arrow head
    love.graphics.setColor(1, 0.3, 0.6)
    -- Draw two circles for the "lobes" + triangle point
    love.graphics.circle("fill", -7, 0, 6)
    love.graphics.circle("fill", 7, 0, 6)
    love.graphics.polygon("fill", -14, 4, 0, -10, 14, 4)

    -- Shaft feathers
    love.graphics.setColor(0.9, 0.5, 0.7)
    love.graphics.polygon("fill", 16, -3, 24, 0, 16, 3)

    -- Shaft line
    love.graphics.setColor(0.7, 0.4, 0.5)
    love.graphics.line(18, 0, 26, 0)

    love.graphics.pop()
end

-- Draw enemy sprite
function drawEnemy(e)
    love.graphics.push()
    love.graphics.translate(e.x, e.y + math.sin(e.wobble) * 2)

    -- Enemy body - ellipse in their color
    love.graphics.setColor(e.color)
    love.graphics.ellipse("fill", 0, 0, e.w / 2, e.h / 2)

    -- Grumpy face details
    love.graphics.setColor(0.1, 0.1, 0.1) -- dark contrast

    -- Eyebrows (frown)
    love.graphics.setLineWidth(2)
    local browY = -e.h / 5
    love.graphics.line(-e.w / 3, browY, -e.w / 6, browY - e.h / 3)
    love.graphics.line(e.w / 3, browY, e.w / 6, browY - e.h / 3)
    love.graphics.setLineWidth(1)

    -- Eyes
    love.graphics.circle("fill", -e.w / 4, -e.h / 6, 3)
    love.graphics.circle("fill", e.w / 4, -e.h / 6, 3)

    -- Simple mouth / pout
    love.graphics.arc("fill", 0, e.h / 6, e.w / 4, 3.14, 6.28) -- smile... or frown?

    -- HP number if tough enemy
    if e.maxHp > 1 then
        love.graphics.setColor(1, 1, 1)
        love.graphics.setFont(fontTiny)
        love.graphics.print("x" .. e.hp, -e.w / 2 + 5, e.h / 2 - 12)
    end

    love.graphics.pop()
end

-- Draw powerup icon floating down
function drawPowerup(p)
    love.graphics.push()
    love.graphics.translate(p.x, p.y + math.sin(p.bob) * 3)

    -- Glow behind
    love.graphics.setColor(p.color[1], p.color[2], p.color[3], 0.25)
    love.graphics.circle("fill", 0, 0, 22)

    -- Main shape with rounded corners
    love.graphics.setColor(p.color)
    love.graphics.rectangle("fill", -14, -14, 28, 28, 4, 4)

    -- Icon letter/text
    love.graphics.setColor(1, 1, 1)
    love.graphics.setFont(fontMed)
    love.graphics.print(p.icon or "+", -6, 0)

    love.graphics.pop()
end

-- Power-up timer bars on top-right - looks like an arcade status bar
function drawHud()
    local barY = 15

    -- Draw each active powerup with a nice arcade glow
    for name, data in pairs(activePowerups) do
        -- Determine color based on powerup type (Retro neon palette)
        local col = {1, 1, 1}
        if name == "rapid" then
            col = {1, 0.4, 0.2} -- Neon Orange
        elseif name == "spread" then
            col = {0.2, 1, 0.4} -- Neon Green
        elseif name == "pierce" then
            col = {0.4, 0.4, 1} -- Neon Blue
        elseif name == "slowmo" then
            col = {1, 1, 0.2} -- Neon Yellow
        elseif name == "shield" then
            col = {1, 0.5, 1} -- Neon Pink
        end

        local pct = data.time / 8 -- assuming 8s duration
        local barW = 100 * pct

        -- Dark background slot for the bar
        love.graphics.setColor(0, 0, 0, 0.5)
        love.graphics.rectangle("fill", 480 - 115, barY, 105, 14, 2, 2)

        -- The actual pulsing energy bar
        local pulse = 0.8 + math.sin(love.timer.getTime() * 10) * 0.2
        love.graphics.setColor(col[1], col[2], col[3], pulse)
        love.graphics.rectangle("fill", 480 - 112, barY + 2, barW * 0.98, 10, 1, 1)

        -- Label with a tiny bit of shadow for readability
        love.graphics.setColor(0, 0, 0, 0.8)
        love.graphics.setFont(fontTiny)
        love.graphics.print(name:upper(), 480 - 104, barY - 1)
        love.graphics.setColor(1, 1, 1)
        love.graphics.print(name:upper(), 480 - 105, barY - 2)

        barY = barY + 20
    end

    -- Score at top-left: Classic arcade style
    love.graphics.setFont(fontMed)
    love.graphics.setColor(0, 0, 0, 0.5)
    love.graphics.print("SCORE: " .. score, 17, 12) -- shadow
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("SCORE: " .. score, 15, 10)

    -- Combo counter - make it pop!
    if combo > 1 then
        local pop = 1 + math.sin(love.timer.getTime() * 15) * 0.1
        love.graphics.setFont(fontSmall)
        love.graphics.setColor(1, 0.8, 0.2)
        love.graphics.print("COMBO X" .. combo, 15, 40, 0, pop, pop)
    end

    -- Lives / hearts remaining
    for i = 1, 3 do
        local x = 425 + i * 18
        local y = 20
        -- Simple heart icon
        love.graphics.setColor(1, 0.2, 0.4)
        love.graphics.circle("fill", x - 4, y, 5)
        love.graphics.circle("fill", x + 4, y, 5)
        love.graphics.polygon("fill", x - 9, y + 2, x + 9, y + 2, x, y + 10)
    end

    -- Best score on bottom-left, slightly dimmed
    love.graphics.setFont(fontTiny)
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.print("HI-SCORE: " .. highScore, 15, 720 - 25)
end

-- Draw the cat / catbird / cupid cat
function drawCat(x, y, wingAngle, isMenu)
    -- Scale for menu intro
    local scale = 1
    if isMenu then
        scale = 1.5
    end
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(scale, scale)

    -- Floating cat body
    love.graphics.setColor(1, 0.98, 0.95) -- light cream
    -- Body ellipse
    love.graphics.ellipse("fill", 0, 8, 20, 16)

    -- Belly patch
    love.graphics.setColor(1, 0.9, 0.92)
    love.graphics.ellipse("fill", 0, 14, 12, 10)

    -- Ears
    love.graphics.setColor(1, 0.97, 0.95)
    love.graphics.polygon("fill", -14, -12, -6, -26, 2, -12)
    love.graphics.polygon("fill", 14, -12, 6, -26, -2, -12)

    -- Ear insides
    love.graphics.setColor(1, 0.7, 0.75)
    love.graphics.polygon("fill", -12, -10, -7, -20, -3, -10)
    love.graphics.polygon("fill", 12, -10, 7, -20, 3, -10)

    -- Face area
    love.graphics.setColor(0.15, 0.1, 0.13)
    -- Eyes -- if "blinking" code could go here
    love.graphics.setColor(0, 0, 0)
    love.graphics.circle("fill", -7, -2, 3)
    love.graphics.circle("fill", 7, -2, 3)

    -- Pupils -- look direction based on movement
    local pupilOffset = 0
    -- Simple: if moving left, look left, etc.
    -- (omitted for simplicity - just straight ahead)

    -- Nose
    love.graphics.setColor(1, 0.4, 0.55)
    love.graphics.circle("fill", 0, 3, 1.5)

    -- Whiskers -- hand-drawn lines
    love.graphics.setColor(0.4, 0.35, 0.35)
    love.graphics.setLineWidth(1)
    for i = 1, 3 do
        local yOff = i * 2
        love.graphics.line(-8, yOff, -20, yOff - 3)
        love.graphics.line(8, yOff, 20, yOff - 3)
    end
    love.graphics.setLineWidth(1)

    -- Wings (flutter animation)
    local wingY = -6
    if wingAngle then
        wingY = -6 + math.sin(wingAngle * 4) * 5
    end
    love.graphics.setColor(1, 0.9, 1, 0.6)
    love.graphics.ellipse("fill", -26, wingY, 18, 12)
    love.graphics.ellipse("fill", 26, wingY, 18, 12)

    -- Bow on head
    love.graphics.setColor(1, 0.3, 0.5)
    -- Simple bow shape
    love.graphics.rectangle("fill", -18, -30, 8, 6)
    love.graphics.rectangle("fill", 10, -30, 8, 6)
    love.graphics.line(-18, -30, -18, -38)
    love.graphics.line(10, -30, 10, -38)

    -- Tail little arrow
    if not isMenu then
        love.graphics.setColor(1, 0.4, 0.6)
        love.graphics.push()
        love.graphics.translate(20, 12)
        love.graphics.rotate(-0.3)
        love.graphics.ellipse("fill", 0, 0, 5, 8)
        love.graphics.pop()
    end

    love.graphics.pop()
end

-- Title screen drawing - The first impression!
function drawMenu()
    -- Full-screen gradient already drawn in drawBg()

    -- Title text with arcade "glow" effect
    local t = love.timer.getTime()
    local glow = 0.8 + math.sin(t * 3) * 0.2

    love.graphics.setFont(fontLarge)
    love.graphics.setColor(0, 0, 0, 0.5)
    love.graphics.print("CUPID MEOW", 243, 103, 0, 1, 1, 120, 0) -- shadow

    love.graphics.setColor(1, 0.3, 0.6, glow)
    love.graphics.print("CUPID MEOW", 240, 100, 0, 1, 1, 120, 0)

    -- Subtitle that pulses gently
    love.graphics.setFont(fontMed)
    love.graphics.setColor(1, 0.9, 0.95, 0.7 + math.sin(t * 2) * 0.3)
    love.graphics.printf("Spread Love. Shoot Hearts.", 0, 160, 480, "center")

    -- Animated cat in center, floating happily
    local catX = 240
    local catY = 350 + math.sin(t * 1.5) * 10
    drawCat(catX, catY, t * 8, true) -- isMenu=true

    -- Insert coin / Start prompt
    if math.floor(t * 2) % 2 == 0 then
        love.graphics.setFont(fontMed)
        love.graphics.setColor(1, 1, 1)
        love.graphics.printf("PRESS SPACE TO START", 0, 520, 480, "center")
    end

    -- High score line
    love.graphics.setFont(fontSmall)
    love.graphics.setColor(1, 0.8, 0.3)
    love.graphics.printf("ALL-TIME BEST: " .. highScore, 0, 480, 480, "center")

    -- Instructions (Clean & Human)
    love.graphics.setColor(1, 1, 1, 0.6)
    love.graphics.setFont(fontSmall)
    love.graphics.printf("Move with WASD or Arrows\nHearts fire automatically\nAvoid the grumpies!", 0, 580, 480, "center")

    love.graphics.setColor(1, 1, 1, 0.4)
    love.graphics.setFont(fontTiny)
    love.graphics.printf("P = PAUSE   ESC = QUIT", 0, 650, 480, "center")

    -- Tiny dev credit
    love.graphics.setColor(1, 1, 1, 0.3)
    love.graphics.print("Coded with care & coffee", 10, 720 - 20)
end

-- Draw background during gameover/pause
function drawPlayingBg()
    -- Just stars, no cat
    drawBg()
    -- Remove cat drawing interference
end

-- Game over screen
function drawGameOver()
    local w = 480
    local h = 720

    -- Dark overlay
    love.graphics.setColor(0, 0, 0, 0.85)
    love.graphics.rectangle("fill", 0, 0, w, h)

    -- Panel background
    love.graphics.setColor(0.18, 0.1, 0.15, 0.97)
    love.graphics.rectangle("fill", w / 2 - 150, h / 2 - 100, 300, 200, 10, 10)

    -- Panel border
    love.graphics.setColor(1, 0.4, 0.6)
    love.graphics.setLineWidth(2)
    love.graphics.rectangle("line", w / 2 - 150, h / 2 - 100, 300, 200, 10, 10)
    love.graphics.setLineWidth(1)

    -- Game Over title
    love.graphics.setFont(fontLarge)
    love.graphics.setColor(1, 0.4, 0.6)
    love.graphics.print("GAME OVER", 0, h / 2 - 70, 0, 1, 1, w)

    -- Score line
    love.graphics.setFont(fontMed)
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Final Score: " .. score, 0, h / 2 - 20, 0, 1, 1, w)

    -- High score highlight
    if score >= highScore and score > 0 then
        love.graphics.setColor(1, 0.9, 0.2)
        love.graphics.print("NEW HIGH SCORE!", 0, h / 2 + 10, 0, 1, 1, w)
    else
        love.graphics.setColor(1, 1, 1, 0.7)
        love.graphics.print("Best: " .. highScore, 0, h / 2 + 10, 0, 1, 1, w)
    end

    -- Combo info
    love.graphics.setFont(fontSmall)
    love.graphics.setColor(1, 0.8, 0.3)
    love.graphics.print("Max Combo: x" .. maxCombo, 0, h / 2 + 40, 0, 1, 1, w)

    -- Restart instruction
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.print("Press SPACE or click to play again", 0, h / 2 + 80, 0, 1, 1, w)

    -- Controls
    love.graphics.setColor(1, 1, 1, 0.5)
    love.graphics.setFont(fontTiny)
    love.graphics.print("ESC to quit", 0, h / 2 + 110, 0, 1, 1, w)
end

-- Pause overlay
function drawPause()
    local w = 480
    local h = 720

    -- Semi-overlay
    love.graphics.setColor(0, 0, 0, 0.7)
    love.graphics.rectangle("fill", 0, 0, w, h)

    -- Paused text
    love.graphics.setFont(fontLarge)
    love.graphics.setColor(1, 0.9, 0.3)
    love.graphics.print("PAUSED", 0, h / 2 - 20, 0, 1, 1, w)

    -- Resume hint
    love.graphics.setFont(fontSmall)
    love.graphics.setColor(1, 1, 1, 0.8)
    love.graphics.print("Press P to resume", 0, h / 2 + 20, 0, 1, 1, w)
end

-- Input handling
function love.keypressed(key)
    -- Quit
    if key == "escape" then
        if Gamestate == "menu" or Gamestate == "gameover" then
            love.event.quit()
        elseif Gamestate == "pause" then
            Gamestate = "playing"
        end
    end

    -- Pause toggle
    if key == "p" then
        if Gamestate == "playing" then
            Gamestate = "pause"
        elseif Gamestate == "pause" then
            Gamestate = "playing"
        end
    end

    -- Start / restart
    if key == "space" then
        if Gamestate == "menu" then
            startGame()
        elseif Gamestate == "gameover" then
            startGame()
        elseif Gamestate == "pause" then
            Gamestate = "playing"
        end
    end
end

-- Mouse click anywhere starts/restarts
function love.mousepressed(x, y, button)
    if button == 1 then
        if Gamestate == "menu" then
            startGame()
        elseif Gamestate == "gameover" then
            startGame()
        elseif Gamestate == "pause" then
            Gamestate = "playing"
        end
    end
end

-- Actually start / reset a game
function startGame()
    Gamestate = "playing"
    score = 0
    combo = 0
    maxCombo = 0
    cat.x = 240
    cat.y = 600
    cat.shootCooldown = 0
    cat.invincible = 0
    cat.gotShield = false
    arrows = {}
    enemies = {}
    powerups = {}
    particles = {}
    activePowerups = {}
    enemySpawnTimer = 0
    enemySpawnRate = 1.2
    shake.intensity = 0
    shake.time = 0
end