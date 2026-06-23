local Audio = require("src.audio")
local EnemyCatalog = require("src.enemy_catalog")
local EnemyEditor = require("src.enemy_editor")
local I18n = require("src.i18n")
local Progression = require("src.progression")
local Settings = require("src.settings")
local Skills = require("src.skills")
local Shaders = require("src.shaders")
local Util = require("src.util")

local Game = {}
Game.__index = Game

local ARENA_WIDTH = 3600
local ARENA_HEIGHT = 2400
local MAX_HEALTH_PICKUPS = 3
local HEALTH_PICKUP_LIFETIME = 42
local DEATH_CINEMATIC_DURATION = 2.35
local OVERDRIVE_LEVEL = 35
local OVERDRIVE_DAMAGE_STEP = 0.08
local OVERDRIVE_HASTE_STEP = 0.04
local OVERDRIVE_VITALITY_HP = 24
local OVERDRIVE_VITALITY_HEAL = 0.30

local colors = {
    background = {0.012, 0.022, 0.042},
    backgroundSoft = {0.027, 0.050, 0.078},
    grid = {0.085, 0.145, 0.205},
    panel = {0.030, 0.052, 0.080},
    panelRaised = {0.050, 0.078, 0.112},
    border = {0.18, 0.29, 0.39},
    white = {0.95, 0.98, 1.00},
    dim = {0.55, 0.66, 0.76},
    green = {0.19, 0.96, 0.60},
    greenSoft = {0.13, 0.62, 0.48},
    red = {1.00, 0.28, 0.39},
    orange = {1.00, 0.48, 0.18},
    amber = {1.00, 0.68, 0.14},
    rose = {1.00, 0.36, 0.55},
    magenta = {0.94, 0.26, 0.62},
    purple = {0.55, 0.28, 0.88},
    violet = {0.78, 0.16, 0.72},
    cyan = {0.22, 0.70, 0.92},
    hostile = {1.00, 0.28, 0.23},
    gem = {0.22, 0.94, 0.80},
    magnet = {1.00, 0.45, 0.78},
    health = {0.96, 0.24, 0.32}
}

local FONT_REGULAR = "assets/fonts/NotoSans-Regular.ttf"
local FONT_BOLD = "assets/fonts/NotoSans-Bold.ttf"
local SETTINGS_TABS = {"tab_audio", "tab_video", "tab_controls", "tab_game"}
local CONTROL_SETTINGS = {
    {id = "up", labelKey = "ctrl_up"},
    {id = "down", labelKey = "ctrl_down"},
    {id = "left", labelKey = "ctrl_left"},
    {id = "right", labelKey = "ctrl_right"},
    {id = "pause", labelKey = "ctrl_pause"},
    {id = "skills", labelKey = "ctrl_skills"},
    {id = "fullscreen", labelKey = "ctrl_fullscreen"}
}
local KEY_NAMES = {
    ["return"] = "enter", ["space"] = "key_space", ["escape"] = "key_escape", ["tab"] = "TAB",
    ["backspace"] = "key_backspace", ["delete"] = "key_delete", ["up"] = "key_up", ["down"] = "key_down",
    ["left"] = "key_left", ["right"] = "key_right", ["lshift"] = "key_lshift", ["rshift"] = "key_rshift",
    ["lctrl"] = "key_lctrl", ["rctrl"] = "key_rctrl", ["f11"] = "F11"
}
local BRANCH_KEYS = {
    ["KÖK"] = "branch_root",
    DAYANIKLILIK = "branch_endurance",
    ["ÇEVİKLİK"] = "branch_agility",
    ["ENERJİ"] = "branch_energy",
    ["CEPHANELİK"] = "branch_arsenal",
    ["ZİRVE"] = "branch_apex",
    ["YILDIZ"] = "branch_stellar"
}

local function copyColor(color, alpha)
    return color[1], color[2], color[3], alpha or color[4] or 1
end

local function pointInside(x, y, area)
    return x >= area.x and x <= area.x + area.w and y >= area.y and y <= area.y + area.h
end

local function removeDead(list)
    for index = #list, 1, -1 do
        if list[index].dead then
            table.remove(list, index)
        end
    end
end

local function countPickups(pickups, kind)
    local count = 0
    for _, pickup in ipairs(pickups) do
        if not pickup.dead and pickup.kind == kind then
            count = count + 1
        end
    end
    return count
end

function Game.new(debugMode)
    local self = setmetatable({}, Game)
    self.debugMode = debugMode
    self.settings = Settings.load()
    self:applyVideoSettings()
    self.enemyCatalog = EnemyCatalog.load()
    self.enemyBlueprints = self.enemyCatalog.blueprints
    self.audio = Audio.new()
    self:applyAudioSettings()
    self.shaders = Shaders.new()
    self.progression = Progression.load()
    self:loadFonts()
    self:buildBackdrop()
    self.enemyEditor = EnemyEditor.new(self.enemyCatalog, self.fonts, colors)
    self.mouseAreas = {}
    self.menuItems = {"menu_start", "menu_mastery", "menu_settings", "menu_enemy_editor", "menu_controls", "menu_quit"}
    self.pauseItems = {"pause_resume", "menu_settings", "pause_restart", "pause_menu"}
    self.overItems = {"over_mastery", "over_restart", "over_menu"}
    self.menuSelection = 1
    self.state = "menu"
    self.masterySelection = 1
    self.masteryReturnState = "menu"
    self.masteryMessage = ""
    self.settingsReturnState = "menu"
    self.settingsTab = 1
    self.settingsSelections = {1, 1, 1, 1}
    self.captureBinding = nil
    self.settingsMessage = ""
    self.visualTime = 0
    self.camera = {x = 0, y = 0}
    self:resetRun()
    return self
end

function Game:loadFonts()
    local scale = love.window.getDPIScale()
    local function newFont(path, size)
        local font = love.graphics.newFont(path, size, "normal", scale)
        font:setFilter("linear", "linear", 8)
        return font
    end
    self.fonts = {
        tiny = newFont(FONT_REGULAR, 12),
        small = newFont(FONT_REGULAR, 14),
        normal = newFont(FONT_REGULAR, 18),
        button = newFont(FONT_BOLD, 18),
        stat = newFont(FONT_BOLD, 22),
        medium = newFont(FONT_BOLD, 29),
        display = newFont(FONT_BOLD, 48),
        title = newFont(FONT_BOLD, 66)
    }
    if self.enemyEditor then self.enemyEditor:setFonts(self.fonts) end
end

function Game:buildBackdrop()
    local random = love.math.newRandomGenerator(682104)
    self.stars = {}
    for index = 1, 96 do
        self.stars[index] = {
            x = random:random(),
            y = random:random(),
            radius = 0.45 + random:random() * 1.75,
            phase = random:random() * math.pi * 2,
            speed = 0.35 + random:random() * 0.75
        }
    end
end

function Game:resetRun()
    self.bonuses = Progression.bonuses(self.progression)
    self.unlocks = Progression.unlocks(self.progression)
    self.overdrive = {
        damage = self.bonuses.overdriveDamageStart or 0,
        haste = self.bonuses.overdriveHasteStart or 0,
        vitality = self.bonuses.overdriveVitalityStart or 0
    }
    local startingHp = 100 + self.bonuses.maxHp + self.overdrive.vitality * OVERDRIVE_VITALITY_HP
    self.player = {
        x = ARENA_WIDTH / 2,
        y = ARENA_HEIGHT / 2,
        r = 19,
        hp = startingHp,
        maxHp = startingHp,
        invulnerable = 0,
        facing = 0
    }
    self.tree = Skills.newTree()
    self.enemies = {}
    self.pendingEnemySpawns = {}
    self.projectiles = {}
    self.hostileProjectiles = {}
    self.gems = {}
    self.pickups = {}
    self.effects = {}
    self.elapsed = 0
    self.score = 0
    self.kills = 0
    self.level = 1
    self.xp = 0
    self.xpNext = 12
    self.pendingLevels = 0
    self.spawnTimer = 0.5
    self.eventSpawnAt = {}
    for _, template in ipairs(self.enemyCatalog:eventBlueprints()) do
        self.eventSpawnAt[template.id] = template.firstSpawn
    end
    self.magnetAt = 32
    self.healthPity = 0
    self.weaponTimers = {
        pulse = 0, volt = 0, lightning = 0, laser = 0, nova = 0, needle = 0,
        disc = 0, cryo = 0, meteor = 0, rift = 0, mine = 0
    }
    self.cards = {}
    self.cardSelection = 1
    self.cardDebug = false
    self.debugFocus = "cards"
    self.activeSelection = 1
    self.pauseSelection = 1
    self.overSelection = 1
    self.lastDt = 0
    self.runReward = 0
    self.runRewardClaimed = false
    self.hurtFlash = 0
    self.recoverDelay = 0
    self.deathCinematic = nil
    self:moveCameraInstant()
end

function Game:startRun()
    self:resetRun()
    self.state = "playing"
end

function Game:openEnemyEditor()
    self.enemyEditor.closeRequested = false
    self.state = "enemy_editor"
end

function Game:resize()
    self:moveCameraInstant()
end

function Game:toggleFullscreen()
    self.settings.fullscreen = not self.settings.fullscreen
    Settings.save(self.settings)
    self:applyVideoSettings()
end

function Game:applyAudioSettings()
    if self.audio then
        self.audio:setVolume(self.settings.masterVolume, self.settings.sfxVolume, self.settings.muted)
    end
end

function Game:applyVideoSettings()
    local resolution = Settings.resolutions[self.settings.resolution]
    love.window.setMode(resolution.width, resolution.height, {
        fullscreen = self.settings.fullscreen,
        fullscreentype = "desktop",
        resizable = true,
        minwidth = 960,
        minheight = 540,
        vsync = self.settings.vsync and 1 or 0
    })
    if self.fonts then
        self:loadFonts()
        self:resize()
    end
end

function Game:focus(focused)
    if not focused and self.settings.autoPause and self.state == "playing" then
        self.state = "paused"
        self.pauseSelection = 1
    end
end

function Game:difficulty()
    local latePressure = self:combatPressure()
    return 1 + self.elapsed / 92 + math.floor(self.elapsed / 60) * 0.12 + latePressure ^ 1.24 * 0.24
end

function Game:latePressure()
    return math.max(0, (self.elapsed - 180) / 60)
end

function Game:combatPressure()
    local pressure = self:latePressure()
    if pressure <= 8 then return pressure end
    return 8 + math.sqrt(pressure - 8) * 2.10
end

function Game:moveCameraInstant()
    local width, height = love.graphics.getDimensions()
    self.camera.x = Util.clamp(self.player.x - width / 2, 0, math.max(0, ARENA_WIDTH - width))
    self.camera.y = Util.clamp(self.player.y - height / 2, 0, math.max(0, ARENA_HEIGHT - height))
end

function Game:updateCamera(dt)
    local width, height = love.graphics.getDimensions()
    local targetX = Util.clamp(self.player.x - width / 2, 0, math.max(0, ARENA_WIDTH - width))
    local targetY = Util.clamp(self.player.y - height / 2, 0, math.max(0, ARENA_HEIGHT - height))
    local factor = math.min(1, dt * 8)
    self.camera.x = Util.lerp(self.camera.x, targetX, factor)
    self.camera.y = Util.lerp(self.camera.y, targetY, factor)
end

function Game:update(dt)
    self.lastDt = dt
    self.visualTime = self.visualTime + dt
    self.hurtFlash = math.max(0, (self.hurtFlash or 0) - dt * 2.25)
    if self.state == "death_cinematic" then
        self:updateDeathCinematic(dt)
        return
    end
    if self.state ~= "playing" then
        return
    end
    dt = math.min(dt, 0.05)
    self.elapsed = self.elapsed + dt
    self.player.invulnerable = math.max(0, self.player.invulnerable - dt)
    self.recoverDelay = math.max(0, (self.recoverDelay or 0) - dt)

    self:updateMovement(dt)
    self:updatePassiveRecovery(dt)
    self:updateSpawning(dt)
    self:updateWeapons(dt)
    self:updateEnemies(dt)
    self:updateProjectiles(dt)
    self:flushEnemySpawns()
    self:updateLoot(dt)
    self:updateEffects(dt)
    self:updateCamera(dt)
end

function Game:updateDeathCinematic(dt)
    local cinematic = self.deathCinematic
    if not cinematic then
        self:finishDeathCinematic()
        return
    end
    cinematic.elapsed = cinematic.elapsed + dt
    local progress = Util.clamp(cinematic.elapsed / cinematic.duration, 0, 1)
    local worldDt = math.min(dt, 0.05) * (0.16 - progress * 0.10)
    self:updateEnemies(worldDt)
    self:updateProjectiles(worldDt)
    self:flushEnemySpawns()
    self:updateEffects(dt)
    self:updateCamera(worldDt)
    if cinematic.elapsed >= cinematic.duration then
        self:finishDeathCinematic()
    end
end

function Game:updateMovement(dt)
    local dx, dy = 0, 0
    if love.keyboard.isDown(self.settings.bindings.left, "left") then dx = dx - 1 end
    if love.keyboard.isDown(self.settings.bindings.right, "right") then dx = dx + 1 end
    if love.keyboard.isDown(self.settings.bindings.up, "up") then dy = dy - 1 end
    if love.keyboard.isDown(self.settings.bindings.down, "down") then dy = dy + 1 end
    dx, dy = Util.normalize(dx, dy)
    local speed = 230 * (1 + Skills.level(self.tree, "stride") * 0.07 + self.bonuses.speed)
    self.player.x = Util.clamp(self.player.x + dx * speed * dt, self.player.r, ARENA_WIDTH - self.player.r)
    self.player.y = Util.clamp(self.player.y + dy * speed * dt, self.player.r, ARENA_HEIGHT - self.player.r)
    if dx ~= 0 or dy ~= 0 then
        self.player.facing = math.atan2(dy, dx)
    end
end

function Game:updatePassiveRecovery(dt)
    local regen = Skills.level(self.tree, "regen")
    if regen <= 0 or self.recoverDelay > 0 or self.player.hp >= self.player.maxHp then
        return
    end
    local healRate = 0.45 + regen * 0.32
    local previous = self.player.hp
    self.player.hp = math.min(self.player.maxHp, self.player.hp + healRate * dt)
    if math.floor(previous) ~= math.floor(self.player.hp) and not self.settings.reduceEffects then
        self.effects[#self.effects + 1] = {
            kind = "healmote",
            x = self.player.x + (love.math.random() * 2 - 1) * self.player.r,
            y = self.player.y + (love.math.random() * 2 - 1) * self.player.r,
            life = 0.45,
            total = 0.45,
            color = Skills.definitions.regen.color
        }
    end
end

function Game:randomSpawnPoint(distance)
    local angle = love.math.random() * math.pi * 2
    local width, height = love.graphics.getDimensions()
    local radius = distance or math.max(width, height) * (0.58 + love.math.random() * 0.14)
    local x = Util.clamp(self.player.x + math.cos(angle) * radius, 30, ARENA_WIDTH - 30)
    local y = Util.clamp(self.player.y + math.sin(angle) * radius, 30, ARENA_HEIGHT - 30)
    return x, y
end

function Game:spawnEnemy(kind, x, y)
    local base = self.enemyBlueprints[kind]
    if not base or not base.enabled then return end
    local difficulty = self:difficulty()
    local latePressure = self:combatPressure()
    if not x or not y then
        x, y = self:randomSpawnPoint()
    end
    local eliteScale = base.elite and 1 + math.min(self.elapsed, 600) / 260 + math.max(0, self.elapsed - 600) / 560 or 1
    local healthPressure = 1 + latePressure * (base.elite and 0.10 or 0.035)
    local enemy = {
        kind = kind,
        shape = base.shape,
        customPoints = base.customPoints,
        color = base.color,
        x = x,
        y = y,
        r = base.r,
        hp = base.hp * (0.72 + difficulty * 0.28) * eliteScale * healthPressure,
        speed = base.speed * math.min(2.25, 0.93 + difficulty * 0.07 + latePressure * 0.035),
        damage = base.damage * (0.84 + difficulty * 0.16) * (1 + latePressure * 0.045),
        xp = base.xp,
        score = base.score,
        power = base.power * difficulty,
        elite = base.elite,
        gemCount = base.gemCount,
        noPickupDrops = base.noPickupDrops,
        angle = love.math.random() * math.pi * 2,
        contactCooldown = 0,
        orbitCooldown = 0,
        movement = base.movement,
        shootCooldown = base.ranged and math.min(1.7, base.shotInterval * 0.68) or nil,
        shotInterval = base.shotInterval,
        shotVariance = base.shotVariance,
        projectileSpeed = base.projectileSpeed,
        projectileRadius = base.projectileRadius,
        projectileDamage = base.projectileDamage,
        projectileColor = base.projectileColor,
        projectileCount = base.projectileCount,
        projectileSpread = base.projectileSpread,
        shotPitch = base.shotPitch,
        splitKind = base.splitKind,
        splitCount = base.splitCount,
        summonKind = base.summonKind,
        summonCount = base.summonCount,
        summonInterval = base.summonInterval,
        summonCooldown = base.summonKind and base.summonCount > 0
            and base.summonInterval * (0.60 + love.math.random() * 0.30) or nil,
        dashPhase = love.math.random() * 6
    }
    enemy.maxHp = enemy.hp
    self.enemies[#self.enemies + 1] = enemy
end

function Game:queueEnemy(kind, x, y)
    self.pendingEnemySpawns[#self.pendingEnemySpawns + 1] = {kind = kind, x = x, y = y}
end

function Game:flushEnemySpawns()
    for _, pending in ipairs(self.pendingEnemySpawns) do
        self:spawnEnemy(pending.kind, pending.x, pending.y)
    end
    self.pendingEnemySpawns = {}
end

function Game:rollWaveEnemy()
    local candidates = self.enemyCatalog:waveCandidates(self.level, self.elapsed)
    local totalWeight = 0
    for _, template in ipairs(candidates) do totalWeight = totalWeight + template.spawnWeight end
    if totalWeight <= 0 then return nil end
    local roll = love.math.random() * totalWeight
    for _, template in ipairs(candidates) do
        roll = roll - template.spawnWeight
        if roll <= 0 then return template.id end
    end
    return candidates[#candidates].id
end

function Game:updateSpawning(dt)
    self.spawnTimer = self.spawnTimer - dt
    if self.spawnTimer <= 0 then
        local waveCount = 1
        local latePressure = self:latePressure()
        if self.elapsed >= 210 and love.math.random() < math.min(0.36, latePressure * 0.10) then
            waveCount = waveCount + 1
        end
        if self.elapsed >= 420 and love.math.random() < math.min(0.24, (latePressure - 4) * 0.045) then
            waveCount = waveCount + 1
        end
        for _ = 1, waveCount do
            self:spawnEnemy(self:rollWaveEnemy())
        end
        local interval = math.max(0.20, 0.88 - self.elapsed * 0.0033)
        self.spawnTimer = interval / math.min(1.45, self:difficulty() ^ 0.3)
    end
    for _, template in ipairs(self.enemyCatalog:eventBlueprints()) do
        local nextSpawn = self.eventSpawnAt[template.id] or template.firstSpawn
        if self.elapsed >= nextSpawn and self.level >= template.minLevel then
            local x, y
            if template.spawnDistance > 0 then
                x, y = self:randomSpawnPoint(math.min(template.spawnDistance, 260 + self.elapsed))
            end
            self:spawnEnemy(template.id, x, y)
            self.eventSpawnAt[template.id] = nextSpawn
                + math.max(template.minSpawnInterval, template.spawnInterval - self.elapsed * template.intervalDecay)
            if template.elite then self.audio:play("hostile", template.shotPitch or 0.62) end
        end
    end
end

function Game:nearestEnemy(origin, range, ignored)
    local nearest, nearestDistance
    local rangeSquared = (range or 10000) ^ 2
    for _, enemy in ipairs(self.enemies) do
        if not enemy.dead and (not ignored or not ignored[enemy]) then
            local distance = Util.distanceSquared(origin, enemy)
            if distance < rangeSquared and (not nearestDistance or distance < nearestDistance) then
                nearest = enemy
                nearestDistance = distance
            end
        end
    end
    return nearest
end

function Game:randomEnemy()
    local candidates = {}
    for _, enemy in ipairs(self.enemies) do
        if not enemy.dead then
            candidates[#candidates + 1] = enemy
        end
    end
    return #candidates > 0 and candidates[love.math.random(#candidates)] or nil
end

function Game:densestEnemy(radius, skip)
    local best, bestScore
    local radiusSquared = radius * radius
    for _, candidate in ipairs(self.enemies) do
        if not candidate.dead then
            local score = candidate.elite and 2.5 or 1
            for _, enemy in ipairs(self.enemies) do
                if enemy ~= candidate and not enemy.dead and Util.distanceSquared(candidate, enemy) <= radiusSquared then
                    score = score + (enemy.elite and 1.8 or 1)
                end
            end
            if skip and skip > 1 then
                score = score + love.math.random() * 0.35
            end
            if not bestScore or score > bestScore then
                best = candidate
                bestScore = score
            end
        end
    end
    return best
end

function Game:focusFactor()
    local base = math.max(0.50, 1 - Skills.level(self.tree, "focus") * 0.06 - self.bonuses.cooldown)
    return math.max(0.24, base * (1 - self.overdrive.haste))
end

function Game:weaponDamage(amount, bonusKey)
    return amount * (1 + (self.bonuses[bonusKey] or 0))
end

function Game:orbitAngularSpeed(level)
    local speed = 2.7 + math.min(level, 4) * 0.08 + math.max(0, level - 4) * 0.40
    if level >= Skills.definitions.orbit.max then
        speed = speed + 0.42
    end
    return speed + (self.bonuses.orbitSpeed or 0)
end

function Game:spreadOffset(index, step)
    if index == 1 then return 0 end
    local distance = math.ceil((index - 1) / 2) * step
    return index % 2 == 0 and -distance or distance
end

function Game:novaStats(level)
    local deepNova = level >= 4
    local radius = 92 + level * 13 + (deepNova and 22 or 0) + (self.bonuses.novaRadius or 0)
    local damage = self:weaponDamage(13 + level * 6 + (deepNova and 9 + level * 2 or 0), "novaDamage")
    local interval = math.max(deepNova and 0.82 or 1.45, 3.35 - level * 0.17 - (deepNova and 0.62 or 0))
    interval = interval * (1 - math.min(0.35, self.bonuses.novaCooldown or 0))
    return radius, damage, interval
end

function Game:launchProjectile(angle, damage, speed, color, radius, pierce, sound, kind)
    self.projectiles[#self.projectiles + 1] = {
        kind = kind or "pulse",
        x = self.player.x,
        y = self.player.y,
        vx = math.cos(angle) * speed,
        vy = math.sin(angle) * speed,
        r = radius,
        damage = damage,
        pierce = pierce or 1,
        basePierce = pierce or 1,
        ricochets = self.bonuses.ricochet or 0,
        hitTargets = {},
        color = color,
        life = 2.2
    }
    if sound then
        self.audio:play(sound, 0.95 + love.math.random() * 0.10)
    end
end

function Game:updateWeapons(dt)
    for name, value in pairs(self.weaponTimers) do
        self.weaponTimers[name] = value - dt
    end

    local pulse = Skills.level(self.tree, "pulse")
    local target = self:nearestEnemy(self.player, 760)
    if target and self.weaponTimers.pulse <= 0 then
        local angle = Util.angleTo(self.player, target)
        local shots = pulse >= 7 and 3 or pulse >= 4 and 2 or 1
        for index = 1, shots do
            local spread = self:spreadOffset(index, 0.14)
            self:launchProjectile(angle + spread, self:weaponDamage(10 + pulse * 5, "pulseDamage"), 550, Skills.definitions.pulse.color, 6, 1, index == 1 and "shoot", "pulse")
        end
        self.weaponTimers.pulse = math.max(0.30, 0.76 - pulse * 0.055) * self:focusFactor()
    end

    local needle = Skills.level(self.tree, "needle")
    if needle > 0 and target and self.weaponTimers.needle <= 0 then
        self:launchProjectile(Util.angleTo(self.player, target), self:weaponDamage(6 + needle * 3, "needleDamage"), 870, Skills.definitions.needle.color, 4, 1 + math.floor(needle / 2), "needle", "needle")
        self.weaponTimers.needle = math.max(0.14, 0.46 - needle * 0.035) * self:focusFactor()
    end

    local volt = Skills.level(self.tree, "volt")
    if volt > 0 and self.weaponTimers.volt <= 0 then
        self:fireVolt(volt)
        self.weaponTimers.volt = math.max(0.48, 1.45 - volt * 0.09) * self:focusFactor()
    end

    local lightning = Skills.level(self.tree, "lightning")
    if lightning > 0 and self.weaponTimers.lightning <= 0 then
        self:fireLightning(lightning)
        self.weaponTimers.lightning = math.max(1.20, 2.85 - lightning * 0.14) * self:focusFactor()
    end

    local laser = Skills.level(self.tree, "laser")
    if laser > 0 and target and self.weaponTimers.laser <= 0 then
        self:fireLaser(laser, target)
        self.weaponTimers.laser = math.max(0.58, 1.58 - laser * 0.085) * self:focusFactor()
    end

    local disc = Skills.level(self.tree, "disc")
    if disc > 0 and target and self.weaponTimers.disc <= 0 then
        self:fireDisc(disc, target)
        self.weaponTimers.disc = math.max(0.48, 1.34 - disc * 0.07) * self:focusFactor()
    end

    local cryo = Skills.level(self.tree, "cryo")
    if cryo > 0 and target and self.weaponTimers.cryo <= 0 then
        self:fireCryo(cryo, target)
        self.weaponTimers.cryo = math.max(1.25, 2.75 - cryo * 0.13) * self:focusFactor()
    end

    local meteor = Skills.level(self.tree, "meteor")
    if meteor > 0 and self.weaponTimers.meteor <= 0 then
        self:fireMeteor(meteor)
        self.weaponTimers.meteor = math.max(1.55, 3.65 - meteor * 0.16) * self:focusFactor()
    end

    local rift = Skills.level(self.tree, "rift")
    if rift > 0 and self.weaponTimers.rift <= 0 then
        self:fireRift(rift)
        self.weaponTimers.rift = math.max(1.85, 4.10 - rift * 0.18) * self:focusFactor()
    end

    local mine = Skills.level(self.tree, "mine")
    if mine > 0 and self.weaponTimers.mine <= 0 then
        self:fireMine(mine)
        self.weaponTimers.mine = math.max(1.05, 3.20 - mine * 0.16) * self:focusFactor()
    end

    local nova = Skills.level(self.tree, "nova")
    if nova > 0 and self.weaponTimers.nova <= 0 then
        self:fireNova(nova)
    end
    self:updateOrbit(dt)
end

function Game:fireNova(level)
    local radius, damage, interval = self:novaStats(level)
    for _, enemy in ipairs(self.enemies) do
        if not enemy.dead and Util.distanceSquared(self.player, enemy) <= (radius + enemy.r) ^ 2 then
            self:damageEnemy(enemy, damage)
        end
    end
    self.effects[#self.effects + 1] = {
        kind = "nova", x = self.player.x, y = self.player.y, radius = radius,
        life = level >= 4 and 0.56 or 0.38, total = level >= 4 and 0.56 or 0.38,
        color = Skills.definitions.nova.color, seed = love.math.random() * 100,
        intensity = level >= 4 and 1.22 or 0.86
    }
    if level >= 4 then
        self:addImpactEffect(self.player.x, self.player.y, radius * 1.08, Skills.definitions.nova.color, 0.82)
    end
    self.weaponTimers.nova = interval * self:focusFactor()
    self.audio:play("nova", level >= 4 and 0.82 or 0.92)
end

function Game:fireVolt(level)
    local jumps = 1 + math.floor((level + 1) / 2) + (self.bonuses.voltJumps or 0)
    local ignored = {}
    local source = self.player
    for _ = 1, jumps do
        local target = self:nearestEnemy(source, source == self.player and 430 or 170, ignored)
        if not target then
            break
        end
        self:damageEnemy(target, self:weaponDamage(8 + level * 4, "voltDamage"))
        self.effects[#self.effects + 1] = {
            kind = "electric", x = source.x, y = source.y, x2 = target.x, y2 = target.y,
            width = 35, seed = love.math.random() * 100, life = 0.16, total = 0.16, color = Skills.definitions.volt.color
        }
        ignored[target] = true
        source = target
    end
    if next(ignored) then
        self.audio:play("volt", 1.04)
    end
end

function Game:fireLightning(level)
    local strikeCount = (level >= 7 and 3 or level >= 4 and 2 or 1) + (self.bonuses.lightningStrikes or 0)
    local radius = 39 + level * 4 + (self.bonuses.lightningRadius or 0)
    local damage = self:weaponDamage(19 + level * 7, "lightningDamage")
    for _ = 1, strikeCount do
        local anchor = self:randomEnemy() or self.player
        local scatter = anchor == self.player and 250 or math.max(22, 76 - level * 5)
        local x = Util.clamp(anchor.x + (love.math.random() * 2 - 1) * scatter, 30, ARENA_WIDTH - 30)
        local y = Util.clamp(anchor.y + (love.math.random() * 2 - 1) * scatter, 30, ARENA_HEIGHT - 30)
        local strikeTop = {
            x = x + (love.math.random() * 2 - 1) * 55,
            y = math.max(8, y - 245 - love.math.random() * 100)
        }
        for _, enemy in ipairs(self.enemies) do
            local reach = radius + enemy.r
            if not enemy.dead and Util.distanceSquared(enemy, {x = x, y = y}) <= reach * reach then
                self:damageEnemy(enemy, damage)
            end
        end
        self.effects[#self.effects + 1] = {
            kind = "electric", x = strikeTop.x, y = strikeTop.y, x2 = x, y2 = y,
            width = 62, seed = love.math.random() * 100, life = 0.28, total = 0.28,
            color = Skills.definitions.lightning.color
        }
        self.effects[#self.effects + 1] = {
            kind = "ring", x = x, y = y, radius = radius,
            life = 0.23, total = 0.23, color = Skills.definitions.lightning.color
        }
    end
    self.audio:play("lightning", 0.84 + love.math.random() * 0.12)
end

function Game:fireLaser(level, target)
    local rayCount = level >= 7 and 3 or level >= 4 and 2 or 1
    local width = 9 + math.floor(level / 2) + (self.bonuses.laserWidth or 0)
    local damage = self:weaponDamage(16 + level * 6, "laserDamage")
    local baseAngle = Util.angleTo(self.player, target)
    for index = 1, rayCount do
        local offset = self:spreadOffset(index, 16)
        local origin = {
            x = self.player.x - math.sin(baseAngle) * offset,
            y = self.player.y + math.cos(baseAngle) * offset
        }
        local endpoint = {
            x = origin.x + math.cos(baseAngle) * 850,
            y = origin.y + math.sin(baseAngle) * 850
        }
        for _, enemy in ipairs(self.enemies) do
            local hitWidth = enemy.r + width
            if not enemy.dead and Util.distancePointToSegmentSquared(enemy, origin, endpoint) <= hitWidth * hitWidth then
                self:damageEnemy(enemy, damage)
            end
        end
        self.effects[#self.effects + 1] = {
            kind = "laser", x = origin.x, y = origin.y, x2 = endpoint.x, y2 = endpoint.y,
            width = width, life = 0.18, total = 0.18, color = Skills.definitions.laser.color
        }
    end
    self.audio:play("laser", 0.88 + level * 0.025)
end

function Game:fireDisc(level, target)
    local angle = Util.angleTo(self.player, target)
    local count = level >= 7 and 3 or level >= 4 and 2 or 1
    local pierce = 2 + math.floor(level / 2) + (self.bonuses.discPierce or 0)
    for index = 1, count do
        local spread = self:spreadOffset(index, 0.19)
        local projectile = {
            kind = "disc", x = self.player.x, y = self.player.y,
            vx = math.cos(angle + spread) * 420, vy = math.sin(angle + spread) * 420,
            r = 13 + level, damage = self:weaponDamage(13 + level * 5, "discDamage"),
            pierce = pierce, color = Skills.definitions.disc.color,
            basePierce = pierce, ricochets = self.bonuses.ricochet or 0,
            hitTargets = {}, rotation = 0, life = 2.0
        }
        self.projectiles[#self.projectiles + 1] = projectile
    end
    self.audio:play("disc", 0.92 + level * 0.02)
end

function Game:fireCryo(level, target)
    local radius = 64 + level * 9 + (self.bonuses.cryoRadius or 0)
    local duration = 0.7 + level * 0.12 + (self.bonuses.cryoSlow or 0)
    for _, enemy in ipairs(self.enemies) do
        if not enemy.dead and Util.distanceSquared(target, enemy) <= (radius + enemy.r) ^ 2 then
            enemy.slowTimer = math.max(enemy.slowTimer or 0, duration)
            self:damageEnemy(enemy, self:weaponDamage(8 + level * 4, "cryoDamage"))
        end
    end
    self.effects[#self.effects + 1] = {
        kind = "freeze", x = target.x, y = target.y, radius = radius,
        life = 0.42, total = 0.42, color = Skills.definitions.cryo.color
    }
    self.audio:play("cryo", 0.92 + level * 0.02)
end

function Game:fireMeteor(level)
    local count = (level >= 7 and 3 or level >= 4 and 2 or 1) + (self.bonuses.meteorCount or 0)
    local radius = 66 + level * 9 + (self.bonuses.meteorRadius or 0)
    local damage = self:weaponDamage(29 + level * 9, "meteorDamage")
    for _ = 1, count do
        local target = self:randomEnemy()
        if target then
            local x = target.x + (love.math.random() * 2 - 1) * math.max(10, 64 - level * 6)
            local y = target.y + (love.math.random() * 2 - 1) * math.max(10, 64 - level * 6)
            for _, enemy in ipairs(self.enemies) do
                if not enemy.dead and Util.distanceSquared(enemy, {x = x, y = y}) <= (radius + enemy.r) ^ 2 then
                    self:damageEnemy(enemy, damage)
                end
            end
            self.effects[#self.effects + 1] = {
                kind = "meteor", x = x, y = y, radius = radius,
                life = 0.54, total = 0.54, color = Skills.definitions.meteor.color,
                seed = love.math.random() * math.pi * 2
            }
            self.effects[#self.effects + 1] = {
                kind = "meteorCrack", x = x, y = y, radius = radius * 1.18,
                life = 4.2, total = 4.2, color = Skills.definitions.meteor.color,
                seed = love.math.random() * math.pi * 2
            }
            self:addImpactEffect(x, y, radius * 1.42, Skills.definitions.meteor.color, 1.34)
        end
    end
    self.audio:play("meteor", 0.88 + level * 0.015)
end

function Game:fireRift(level)
    local count = (level >= 7 and 2 or 1) + (self.bonuses.riftCount or 0)
    local radius = 78 + level * 10 + (self.bonuses.riftRadius or 0)
    local damage = self:weaponDamage(18 + level * 7, "riftDamage")
    local opened = false
    for index = 1, count do
        local target = self:densestEnemy(190 + level * 8, index)
        if target then
            local x, y = target.x, target.y
            for _, enemy in ipairs(self.enemies) do
                if not enemy.dead then
                    local dx, dy = x - enemy.x, y - enemy.y
                    local distance = math.sqrt(dx * dx + dy * dy)
                    if distance <= radius + enemy.r then
                        enemy.slowTimer = math.max(enemy.slowTimer or 0, 0.45 + level * 0.05)
                        if distance > 0 then
                            local pull = math.max(0, math.min(32, (radius - distance) * 0.22))
                            enemy.x = Util.clamp(enemy.x + dx / distance * pull, enemy.r, ARENA_WIDTH - enemy.r)
                            enemy.y = Util.clamp(enemy.y + dy / distance * pull, enemy.r, ARENA_HEIGHT - enemy.r)
                        end
                        self:damageEnemy(enemy, damage)
                    end
                end
            end
            self.effects[#self.effects + 1] = {
                kind = "rift", x = x, y = y, radius = radius,
                life = 0.72, total = 0.72, color = Skills.definitions.rift.color,
                spin = love.math.random() * math.pi * 2
            }
            opened = true
        end
    end
    if opened then
        self.audio:play("rift", 0.94)
    end
end

function Game:fireMine(level)
    local count = (level >= 7 and 3 or level >= 4 and 2 or 1) + (self.bonuses.mineCount or 0)
    for index = 1, count do
        local angle = self.player.facing + math.pi + (index - (count + 1) / 2) * 0.62
        local distance = 30 + index * 9
        self.projectiles[#self.projectiles + 1] = {
            kind = "mine",
            x = Util.clamp(self.player.x + math.cos(angle) * distance, 18, ARENA_WIDTH - 18),
            y = Util.clamp(self.player.y + math.sin(angle) * distance, 18, ARENA_HEIGHT - 18),
            vx = 0,
            vy = 0,
            r = 12 + level * 0.7,
            damage = self:weaponDamage(20 + level * 6, "mineDamage"),
            blast = 54 + level * 7 + (self.bonuses.mineRadius or 0),
            pierce = 1,
            arming = 0.18,
            age = 0,
            color = Skills.definitions.mine.color,
            life = 5.4
        }
    end
    self.audio:play("mineDrop", 0.96)
end

function Game:updateOrbit(dt)
    local level = Skills.level(self.tree, "orbit")
    if level == 0 then return end
    local count = Skills.orbitCount(level)
    local radius = 58 + level * 3
    for _, enemy in ipairs(self.enemies) do
        enemy.orbitCooldown = math.max(0, (enemy.orbitCooldown or 0) - dt)
        if not enemy.dead and enemy.orbitCooldown <= 0 then
            for index = 1, count do
                local angle = self.elapsed * self:orbitAngularSpeed(level) + index * math.pi * 2 / count
                local orb = {x = self.player.x + math.cos(angle) * radius, y = self.player.y + math.sin(angle) * radius, r = 9}
                if Util.collides(orb, enemy) then
                    self:damageEnemy(enemy, 6 + level * 3 + (self.bonuses.orbitDamage or 0))
                    enemy.orbitCooldown = 0.32
                    break
                end
            end
        end
    end
end

function Game:shootHostile(enemy)
    local angle = Util.angleTo(enemy, self.player)
    local count = enemy.projectileCount or 1
    for index = 1, count do
        local projectileAngle = angle + (index - (count + 1) / 2) * (enemy.projectileSpread or 0)
        self.hostileProjectiles[#self.hostileProjectiles + 1] = {
            x = enemy.x, y = enemy.y,
            vx = math.cos(projectileAngle) * enemy.projectileSpeed,
            vy = math.sin(projectileAngle) * enemy.projectileSpeed,
            r = enemy.projectileRadius, damage = enemy.damage * enemy.projectileDamage, life = 7,
            color = enemy.projectileColor
        }
    end
    self.audio:play("hostile", enemy.shotPitch)
end

function Game:summonMinions(enemy)
    for index = 1, enemy.summonCount do
        local angle = enemy.angle + index * math.pi * 2 / enemy.summonCount + love.math.random() * 0.22
        local radius = enemy.r + 28
        local x = Util.clamp(enemy.x + math.cos(angle) * radius, 18, ARENA_WIDTH - 18)
        local y = Util.clamp(enemy.y + math.sin(angle) * radius, 18, ARENA_HEIGHT - 18)
        self:queueEnemy(enemy.summonKind, x, y)
    end
    self.effects[#self.effects + 1] = {
        kind = "ring", x = enemy.x, y = enemy.y, radius = enemy.r + 54,
        life = 0.36, total = 0.36, color = enemy.color
    }
    self.audio:play("hostile", 0.40)
end

function Game:splitEnemy(enemy)
    for index = 1, enemy.splitCount do
        local angle = index * math.pi * 2 / enemy.splitCount + love.math.random() * 0.35
        local radius = enemy.r + 10
        local x = Util.clamp(enemy.x + math.cos(angle) * radius, 14, ARENA_WIDTH - 14)
        local y = Util.clamp(enemy.y + math.sin(angle) * radius, 14, ARENA_HEIGHT - 14)
        self:queueEnemy(enemy.splitKind, x, y)
    end
    self.effects[#self.effects + 1] = {
        kind = "ring", x = enemy.x, y = enemy.y, radius = enemy.r + 26,
        life = 0.25, total = 0.25, color = enemy.color
    }
end

function Game:updateEnemies(dt)
    for _, enemy in ipairs(self.enemies) do
        if not enemy.dead then
            enemy.hitFlash = math.max(0, (enemy.hitFlash or 0) - dt * 5.8)
            enemy.contactCooldown = math.max(0, enemy.contactCooldown - dt)
            enemy.slowTimer = math.max(0, (enemy.slowTimer or 0) - dt)
            local dx, dy = self.player.x - enemy.x, self.player.y - enemy.y
            local nx, ny = Util.normalize(dx, dy)
            if enemy.movement ~= "static" then
                local speed = enemy.speed * (enemy.slowTimer > 0 and 0.54 or 1)
                if enemy.movement == "dash" then
                    speed = speed * (0.75 + math.max(0, math.sin(self.elapsed * 4 + enemy.dashPhase)) * 0.75)
                end
                enemy.x = enemy.x + nx * speed * dt
                enemy.y = enemy.y + ny * speed * dt
                enemy.angle = math.atan2(ny, nx)
            end
            if enemy.shootCooldown then
                enemy.shootCooldown = enemy.shootCooldown - dt
                local distance = Util.length(dx, dy)
                if enemy.shootCooldown <= 0 and distance < 670 then
                    self:shootHostile(enemy)
                    enemy.shootCooldown = enemy.shotInterval + love.math.random() * enemy.shotVariance
                end
            end
            if enemy.summonCooldown then
                enemy.summonCooldown = enemy.summonCooldown - dt
                if enemy.summonCooldown <= 0 then
                    self:summonMinions(enemy)
                    local summonRate = math.min(1.65, 1 + self:latePressure() * 0.06)
                    enemy.summonCooldown = enemy.summonInterval * (0.86 + love.math.random() * 0.27) / summonRate
                end
            end
            if enemy.contactCooldown <= 0 and Util.collides(enemy, self.player) then
                self:hurtPlayer(enemy.damage)
                enemy.contactCooldown = 0.65
            end
        end
    end
    removeDead(self.enemies)
end

function Game:updateProjectiles(dt)
    for _, projectile in ipairs(self.projectiles) do
        projectile.age = (projectile.age or 0) + dt
        if projectile.kind ~= "mine" then
            projectile.x = projectile.x + projectile.vx * dt
            projectile.y = projectile.y + projectile.vy * dt
        end
        projectile.life = projectile.life - dt
        projectile.rotation = (projectile.rotation or 0) + dt * 13
        if projectile.kind == "mine" then
            if projectile.life <= 0 then
                self:explodeMine(projectile)
            elseif projectile.age >= projectile.arming then
                for _, enemy in ipairs(self.enemies) do
                    if not projectile.dead and not enemy.dead and Util.collides(projectile, enemy, 4) then
                        self:explodeMine(projectile)
                    end
                end
            end
        else
            if projectile.life <= 0 then projectile.dead = true end
            for _, enemy in ipairs(self.enemies) do
                local alreadyHit = projectile.hitTargets and projectile.hitTargets[enemy]
                if not projectile.dead and not enemy.dead and not alreadyHit and Util.collides(projectile, enemy) then
                    projectile.hitTargets = projectile.hitTargets or {}
                    projectile.hitTargets[enemy] = true
                    self:damageEnemy(enemy, projectile.damage, projectile.kind)
                    projectile.pierce = projectile.pierce - 1
                    if projectile.pierce <= 0 and not self:ricochetProjectile(projectile, enemy) then
                        projectile.dead = true
                    end
                end
            end
        end
    end
    for _, projectile in ipairs(self.hostileProjectiles) do
        projectile.x = projectile.x + projectile.vx * dt
        projectile.y = projectile.y + projectile.vy * dt
        projectile.life = projectile.life - dt
        if projectile.life <= 0 then projectile.dead = true end
        if not projectile.dead and Util.collides(projectile, self.player) then
            self:hurtPlayer(projectile.damage)
            projectile.dead = true
        end
    end
    removeDead(self.projectiles)
    removeDead(self.hostileProjectiles)
end

function Game:ricochetProjectile(projectile, source)
    if (projectile.ricochets or 0) <= 0
        or (projectile.kind ~= "pulse" and projectile.kind ~= "needle" and projectile.kind ~= "disc") then
        return false
    end
    local target = self:nearestEnemy(source, 270, projectile.hitTargets)
    if not target then
        return false
    end
    local speed = Util.length(projectile.vx, projectile.vy)
    local angle = Util.angleTo(source, target)
    projectile.x = source.x + math.cos(angle) * (source.r + projectile.r + 3)
    projectile.y = source.y + math.sin(angle) * (source.r + projectile.r + 3)
    projectile.vx = math.cos(angle) * speed
    projectile.vy = math.sin(angle) * speed
    projectile.pierce = projectile.basePierce or 1
    projectile.ricochets = projectile.ricochets - 1
    projectile.life = math.max(projectile.life, 0.42)
    self.effects[#self.effects + 1] = {
        kind = "line", x = source.x, y = source.y, x2 = target.x, y2 = target.y,
        life = 0.16, total = 0.16, color = projectile.color
    }
    return true
end

function Game:explodeMine(mine)
    if mine.dead then return end
    mine.dead = true
    for _, enemy in ipairs(self.enemies) do
        if not enemy.dead and Util.distanceSquared(mine, enemy) <= (mine.blast + enemy.r) ^ 2 then
            self:damageEnemy(enemy, mine.damage)
        end
    end
    self.effects[#self.effects + 1] = {
        kind = "mineExplosion", x = mine.x, y = mine.y, radius = mine.blast,
        life = 0.30, total = 0.30, color = mine.color
    }
    self:addImpactEffect(mine.x, mine.y, mine.blast * 1.35, mine.color, 1.10)
    self.audio:play("mineBlast", 0.96)
end

function Game:damageEnemy(enemy, damage, sourceKind)
    if enemy.dead then return end
    damage = damage * (1 + self.bonuses.damage + self.overdrive.damage)
    enemy.hp = enemy.hp - damage
    enemy.hitFlash = 1
    self.effects[#self.effects + 1] = {kind = "spark", x = enemy.x, y = enemy.y, life = 0.12, total = 0.12, color = enemy.color}
    self:addImpactEffect(enemy.x, enemy.y, math.max(32, enemy.r * 2.4), enemy.color, enemy.elite and 1.15 or 0.82)
    if enemy.hp <= 0 then
        enemy.dead = true
        self.kills = self.kills + 1
        self.score = self.score + math.floor(enemy.score * self:difficulty())
        if enemy.splitKind then
            self:splitEnemy(enemy)
        end
        if sourceKind ~= "deathShard" then
            self:spawnDeathShards(enemy)
        end
        local gemCount = enemy.gemCount or 1
        for index = 1, gemCount do
            local angle = love.math.random() * math.pi * 2
            self.gems[#self.gems + 1] = {
                x = enemy.x + math.cos(angle) * index * 5,
                y = enemy.y + math.sin(angle) * index * 5,
                r = 7,
                value = enemy.xp / gemCount
            }
        end
        if not enemy.noPickupDrops and self.elapsed >= self.magnetAt then
            self.pickups[#self.pickups + 1] = {kind = "magnet", x = enemy.x, y = enemy.y, r = 15, phase = 0}
            self.magnetAt = self.elapsed + 34 + love.math.random() * 18
        end
        local missingHealth = 1 - self.player.hp / self.player.maxHp
        local hasRoomForHealth = countPickups(self.pickups, "health") < MAX_HEALTH_PICKUPS
        local healthDrop = false
        if not enemy.noPickupDrops and missingHealth >= 0.05 and hasRoomForHealth then
            self.healthPity = self.healthPity + 1
            local healthChance = 0.008 + math.min(0.12, self.healthPity * 0.003) + missingHealth * 0.11
            healthDrop = love.math.random() < healthChance
            if enemy.elite and missingHealth >= 0.45 then
                healthDrop = true
            end
        end
        if healthDrop then
            self.pickups[#self.pickups + 1] = {
                kind = "health", x = enemy.x + 12, y = enemy.y - 8, r = 14, phase = 0,
                value = math.floor(14 + math.min(12, self.elapsed / 35)),
                remaining = HEALTH_PICKUP_LIFETIME
            }
            self.healthPity = 0
        end
        for _ = 1, 7 do
            local angle = love.math.random() * math.pi * 2
            self.effects[#self.effects + 1] = {
                kind = "particle", x = enemy.x, y = enemy.y,
                vx = math.cos(angle) * love.math.random(45, 125),
                vy = math.sin(angle) * love.math.random(45, 125),
                life = 0.34, total = 0.34, color = enemy.color
            }
        end
        self:addImpactEffect(enemy.x, enemy.y, math.max(58, enemy.r * 3.2), enemy.color, enemy.elite and 1.6 or 1.1)
        self.audio:play("hit", enemy.elite and 0.55 or 0.86 + love.math.random() * 0.25)
    end
end

function Game:spawnDeathShards(enemy)
    local count = self.bonuses.deathShards or 0
    if count <= 0 then return end
    for _ = 1, count do
        local angle = love.math.random() * math.pi * 2
        local speed = love.math.random(230, 360)
        self.projectiles[#self.projectiles + 1] = {
            kind = "deathShard",
            x = enemy.x,
            y = enemy.y,
            vx = math.cos(angle) * speed,
            vy = math.sin(angle) * speed,
            r = 4,
            damage = 7 + (self.bonuses.deathShardDamage or 0),
            pierce = 1,
            basePierce = 1,
            ricochets = 0,
            hitTargets = {},
            color = colors.orange,
            life = 0.42
        }
    end
    self.effects[#self.effects + 1] = {
        kind = "shardBurst", x = enemy.x, y = enemy.y, radius = 42,
        life = 0.20, total = 0.20, color = colors.orange
    }
end

function Game:hurtPlayer(damage)
    if self.player.invulnerable > 0 or self.state ~= "playing" then
        return
    end
    local guard = Skills.level(self.tree, "guard")
    damage = damage * (1 - math.min(0.62, guard * 0.05 + self.bonuses.armor))
    self.player.hp = self.player.hp - damage
    self.player.invulnerable = 0.58
    self.recoverDelay = 3.2
    self.hurtFlash = math.min(1, (self.hurtFlash or 0) + 0.68)
    self.effects[#self.effects + 1] = {
        kind = "ring", x = self.player.x, y = self.player.y, radius = 38,
        life = 0.22, total = 0.22, color = colors.red
    }
    self:addImpactEffect(self.player.x, self.player.y, 96, colors.red, 1.35, true)
    local thorns = Skills.level(self.tree, "thorns")
    if thorns > 0 then
        local radius = 72 + thorns * 5
        local thornsDamage = 6 + thorns * 4
        for _, enemy in ipairs(self.enemies) do
            if not enemy.dead and Util.distanceSquared(self.player, enemy) <= (radius + enemy.r) ^ 2 then
                self:damageEnemy(enemy, thornsDamage)
            end
        end
        self.effects[#self.effects + 1] = {
            kind = "ring", x = self.player.x, y = self.player.y, radius = radius,
            life = 0.24, total = 0.24, color = Skills.definitions.thorns.color
        }
    end
    self.audio:play("hurt")
    if self.player.hp <= 0 then
        self.player.hp = 0
        self:startDeathCinematic()
    end
end

function Game:startDeathCinematic()
    if self.state == "death_cinematic" or self.state == "gameover" then return end
    local x, y = self.player.x, self.player.y
    self.state = "death_cinematic"
    self.overSelection = 1
    self.hurtFlash = 1
    self.deathCinematic = {
        elapsed = 0,
        duration = DEATH_CINEMATIC_DURATION,
        x = x,
        y = y,
        seed = love.math.random() * math.pi * 2
    }
    self.effects[#self.effects + 1] = {
        kind = "deathExplosion", x = x, y = y, radius = 260,
        life = DEATH_CINEMATIC_DURATION, total = DEATH_CINEMATIC_DURATION,
        color = colors.green, seed = self.deathCinematic.seed
    }
    local particleCount = self.settings.reduceEffects and 18 or 38
    for index = 1, particleCount do
        local angle = index * math.pi * 2 / particleCount + love.math.random() * 0.22
        local speed = love.math.random(145, 430)
        self.effects[#self.effects + 1] = {
            kind = "deathParticle", x = x, y = y,
            vx = math.cos(angle) * speed, vy = math.sin(angle) * speed,
            rotation = angle, spin = (love.math.random() * 2 - 1) * 9,
            size = love.math.random(4, 11),
            life = 0.85 + love.math.random() * 1.15, total = 2.0,
            color = index % 4 == 0 and colors.white or index % 3 == 0 and colors.amber or colors.green
        }
    end
    self:addImpactEffect(x, y, 310, colors.green, 2.4, true)
    self.audio:play("deathBlast")
end

function Game:finishDeathCinematic()
    self.state = "gameover"
    self.deathCinematic = nil
    self.overSelection = 1
    if not self.runRewardClaimed then
        self.runReward = Progression.award(self.progression, self.score, self.elapsed, self.level)
        self.runRewardClaimed = true
    end
    self.audio:play("gameover")
end

function Game:updateLoot(dt)
    local pickupRadius = 82 + Skills.level(self.tree, "fortune") * 18 + self.bonuses.pickup
    for _, gem in ipairs(self.gems) do
        local dx, dy, distance = Util.normalize(self.player.x - gem.x, self.player.y - gem.y)
        if distance < pickupRadius then
            local velocity = 300 + (pickupRadius - distance) * 5
            gem.x = gem.x + dx * velocity * dt
            gem.y = gem.y + dy * velocity * dt
        end
        if Util.collides(gem, self.player, 3) then
            gem.dead = true
            self:gainXP(gem.value)
        end
    end
    removeDead(self.gems)
    for _, pickup in ipairs(self.pickups) do
        pickup.phase = pickup.phase + dt
        if pickup.kind == "health" then
            pickup.remaining = (pickup.remaining or HEALTH_PICKUP_LIFETIME) - dt
            if pickup.remaining <= 0 then
                pickup.dead = true
            end
        end
        local canCollect = pickup.kind ~= "health" or self.player.hp < self.player.maxHp
        if not pickup.dead and canCollect and Util.collides(pickup, self.player, 5) then
            pickup.dead = true
            if pickup.kind == "magnet" then
                local value = 0
                for _, gem in ipairs(self.gems) do
                    value = value + gem.value
                    gem.dead = true
                end
                self:gainXP(value)
                self.audio:play("magnet")
                self.effects[#self.effects + 1] = {
                    kind = "ring", x = self.player.x, y = self.player.y, radius = 420,
                    life = 0.42, total = 0.42, color = colors.magnet
                }
            elseif pickup.kind == "health" then
                self.player.hp = math.min(self.player.maxHp, self.player.hp + pickup.value * (1 + self.bonuses.heal))
                self.audio:play("heal")
                self.effects[#self.effects + 1] = {
                    kind = "ring", x = self.player.x, y = self.player.y, radius = 46,
                    life = 0.34, total = 0.34, color = colors.health
                }
            end
        end
    end
    removeDead(self.gems)
    removeDead(self.pickups)
end

function Game:gainXP(value)
    local bonus = 1 + Skills.level(self.tree, "fortune") * 0.04 + self.bonuses.xp
    self.xp = self.xp + value * bonus
    while self.xp >= self.xpNext do
        self.xp = self.xp - self.xpNext
        self.level = self.level + 1
        self.xpNext = math.floor(10 + self.level * 5.2 + self.level ^ 1.16)
        self.pendingLevels = self.pendingLevels + 1
    end
    if self.pendingLevels > 0 and self.state == "playing" then
        self:openCards(false)
        self.audio:play("level")
    elseif value > 0.1 then
        self.audio:play("xp", 0.95 + love.math.random() * 0.12)
    end
end

function Game:addImpactEffect(x, y, radius, color, intensity, important)
    if self.settings.reduceEffects and not important then
        return
    end
    if #self.effects > 240 and not important then
        return
    end
    local scale = self.settings.reduceEffects and 0.62 or 1
    self.effects[#self.effects + 1] = {
        kind = "impact",
        x = x,
        y = y,
        radius = radius * scale,
        life = 0.18 * scale,
        total = 0.18 * scale,
        color = color,
        intensity = (intensity or 1) * scale,
        seed = love.math.random() * 100
    }
end

function Game:updateEffects(dt)
    for _, effect in ipairs(self.effects) do
        effect.life = effect.life - dt
        if effect.kind == "particle" or effect.kind == "deathParticle" then
            effect.x = effect.x + effect.vx * dt
            effect.y = effect.y + effect.vy * dt
            local drag = effect.kind == "deathParticle" and 1.45 or 4
            effect.vx = effect.vx * math.max(0, 1 - dt * drag)
            effect.vy = effect.vy * math.max(0, 1 - dt * drag)
            effect.rotation = (effect.rotation or 0) + (effect.spin or 0) * dt
        end
        effect.dead = effect.life <= 0
    end
    removeDead(self.effects)
end

function Game:openCards(debugCards)
    self.state = "cards"
    self.cardDebug = debugCards
    self.debugFocus = "cards"
    self.cardSelection = 1
    self.activeSelection = 1
    self.cards = Skills.cards(self.tree, 3, self.unlocks)
    self:addOverdriveCards()
    self:localizeCards()
    self:ensureCardsAvailable()
end

function Game:rerollCards()
    self.cards = Skills.cards(self.tree, 3, self.unlocks)
    self:addOverdriveCards()
    self:localizeCards()
    self:ensureCardsAvailable()
    self.cardSelection = Util.clamp(self.cardSelection, 1, math.max(1, #self.cards))
    self.audio:play("select", 1.18)
end

function Game:overdriveCards()
    return {
        {
            id = "overdrive_damage", level = math.floor(self.overdrive.damage / OVERDRIVE_DAMAGE_STEP + 1.5), kind = "passive",
            label = self:t("overdrive_damage_label"), description = self:t("overdrive_damage_description", 8),
            color = colors.orange
        },
        {
            id = "overdrive_haste", level = math.floor(self.overdrive.haste / OVERDRIVE_HASTE_STEP + 1.5), kind = "passive",
            label = self:t("overdrive_haste_label"), description = self:t("overdrive_haste_description", 4),
            color = colors.cyan
        },
        {
            id = "overdrive_vitality", level = self.overdrive.vitality + 1, kind = "passive",
            label = self:t("overdrive_vitality_label"), description = self:t("overdrive_vitality_description", OVERDRIVE_VITALITY_HP, math.floor(OVERDRIVE_VITALITY_HEAL * 100)),
            color = colors.green
        }
    }
end

function Game:addOverdriveCards()
    if self.level < OVERDRIVE_LEVEL then return end
    local overdrives = self:overdriveCards()
    if #self.cards == 0 then
        self.cards = overdrives
        return
    end
    local card = overdrives[((self.level - OVERDRIVE_LEVEL) % #overdrives) + 1]
    if #self.cards >= 3 then
        self.cards[3] = card
    else
        self.cards[#self.cards + 1] = card
    end
end

function Game:applyOverdriveCard(card)
    if card.id == "overdrive_damage" then
        self.overdrive.damage = self.overdrive.damage + OVERDRIVE_DAMAGE_STEP
    elseif card.id == "overdrive_haste" then
        self.overdrive.haste = self.overdrive.haste + OVERDRIVE_HASTE_STEP
    elseif card.id == "overdrive_vitality" then
        self.overdrive.vitality = self.overdrive.vitality + 1
        self.player.maxHp = self.player.maxHp + OVERDRIVE_VITALITY_HP
        self.player.hp = math.min(self.player.maxHp, self.player.hp + OVERDRIVE_VITALITY_HP + self.player.maxHp * OVERDRIVE_VITALITY_HEAL)
    else
        return false
    end
    self.audio:play("level", 1.24)
    return true
end

function Game:completeCardSelection()
    if self.cardDebug then
        self:rerollCards()
        return
    end
    self.pendingLevels = math.max(0, self.pendingLevels - 1)
    if self.pendingLevels > 0 then
        self:rerollCards()
    else
        self.state = "playing"
    end
end

function Game:ensureCardsAvailable()
    if #self.cards == 0 then
        self.cards = {{
            id = "restore", level = 1, kind = "passive", label = self:t("restore_label"),
            description = self:t("restore_description"),
            color = colors.green
        }}
    end
end

function Game:applySelectedCard()
    local card = self.cards[self.cardSelection]
    if not card then return end
    if card.id == "restore" then
        self.player.hp = math.min(self.player.maxHp, self.player.hp + self.player.maxHp * 0.35)
        self.audio:play("magnet", 1.15)
        self:completeCardSelection()
        return
    end
    if card.id:match("^overdrive_") then
        if self:applyOverdriveCard(card) then self:completeCardSelection() end
        return
    end
    local previousMax = self.player.maxHp
    local applied, level = Skills.apply(self.tree, card.id)
    if not applied then return end
    if card.id == "vigor" then
        self.player.maxHp = 100 + self.bonuses.maxHp + level * 12 + self.overdrive.vitality * OVERDRIVE_VITALITY_HP
        self.player.hp = math.min(self.player.maxHp, self.player.hp + (self.player.maxHp - previousMax) + 5 + level * 3)
    end
    self.audio:play("select", Skills.definitions[card.id].evolved[level] and 1.45 or 1.0)
    self:completeCardSelection()
end

function Game:removeDebugActive()
    local active = Skills.owned(self.tree, "active")
    local selected = active[self.activeSelection]
    if selected and selected.id ~= "pulse" then
        self.tree[selected.id] = nil
        self.activeSelection = Util.clamp(self.activeSelection, 1, math.max(1, #active - 1))
        self:rerollCards()
    end
end

function Game:openMastery(returnState)
    self.state = "mastery"
    self.masteryReturnState = returnState or "menu"
    self.masteryMessage = ""
end

function Game:purchaseMasteryNode()
    local node = Progression.nodes[self.masterySelection]
    local purchased = Progression.purchase(self.progression, node.id)
    if purchased then
        self.unlocks = Progression.unlocks(self.progression)
        self.bonuses = Progression.bonuses(self.progression)
        self.masteryMessage = self:t("mastery_unlocked", self:nodeName(node))
        self.audio:play("level", 1.18)
    else
        self.masteryMessage = self:masteryUnavailableReason(node)
        self.audio:play("select", 0.72)
    end
end

function Game:t(key, ...)
    return I18n.t(self.settings.language, key, ...)
end

function Game:translateOr(key, fallback)
    local text = self:t(key)
    return text == key and fallback or text
end

function Game:keyName(key)
    local labelKey = KEY_NAMES[key]
    if labelKey then
        return self:t(labelKey)
    end
    return string.upper(key)
end

function Game:nodeName(node)
    return self:translateOr("node_" .. node.id .. "_name", node.name)
end

function Game:nodeDescription(node)
    return self:translateOr("node_" .. node.id .. "_desc", node.description)
end

function Game:nodeBranch(node)
    local branchKey = BRANCH_KEYS[node.branch]
    return branchKey and self:t(branchKey) or node.branch
end

function Game:masteryUnavailableReason(node)
    if self.progression.owned[node.id] then
        return self:t("mastery_owned")
    end
    for _, requiredId in ipairs(node.requires or {}) do
        if not self.progression.owned[requiredId] then
            local required = Progression.node(requiredId)
            return self:t("mastery_prereq", required and self:nodeName(required) or requiredId)
        end
    end
    if self.progression.currency < node.cost then
        return self:t("mastery_insufficient")
    end
    return self:t("mastery_missing")
end

function Game:skillName(id, level)
    local definition = Skills.definitions[id]
    local result = self:translateOr("skill_" .. id .. "_name", definition.name)
    for _, threshold in ipairs({4, 7}) do
        if level >= threshold and definition.evolved[threshold] then
            result = self:translateOr("skill_" .. id .. "_evo" .. threshold, definition.evolved[threshold])
        end
    end
    return result
end

function Game:skillDescription(id, level)
    if id == "pulse" then
        return self:t("skill_pulse_desc", 10 + level * 5, math.max(0.30, 0.76 - level * 0.055))
    elseif id == "volt" then
        return self:t("skill_volt_desc", 1 + math.floor((level + 1) / 2), 8 + level * 4)
    elseif id == "lightning" then
        local strikes = level >= 7 and 3 or level >= 4 and 2 or 1
        return self:t("skill_lightning_desc", strikes, 19 + level * 7)
    elseif id == "laser" then
        return self:t("skill_laser_desc", 16 + level * 6)
    elseif id == "orbit" then
        return self:t("skill_orbit_desc", Skills.orbitCount(level), 6 + level * 3)
    elseif id == "nova" then
        local radius, damage = self:novaStats(level)
        return self:t("skill_nova_desc", radius, damage)
    elseif id == "needle" then
        return self:t("skill_needle_desc", 6 + level * 3, 1 + math.floor(level / 2))
    elseif id == "disc" then
        return self:t("skill_disc_desc", 13 + level * 5, 2 + math.floor(level / 2))
    elseif id == "cryo" then
        return self:t("skill_cryo_desc", 8 + level * 4, 0.7 + level * 0.12)
    elseif id == "meteor" then
        local count = level >= 7 and 3 or level >= 4 and 2 or 1
        return self:t("skill_meteor_desc", count, 29 + level * 9)
    elseif id == "rift" then
        local count = level >= 7 and 2 or 1
        return self:t("skill_rift_desc", count, 78 + level * 10, 18 + level * 7)
    elseif id == "mine" then
        local count = level >= 7 and 3 or level >= 4 and 2 or 1
        return self:t("skill_mine_desc", count, 54 + level * 7, 20 + level * 6)
    elseif id == "vigor" then
        return self:t("skill_vigor_desc", level * 12, 5 + level * 3)
    elseif id == "stride" or id == "overdrive_haste" then
        return self:t("skill_stride_desc", level * 7)
    elseif id == "focus" or id == "overdrive_damage" then
        return self:t("skill_focus_desc", level * 6)
    elseif id == "guard" then
        return self:t("skill_guard_desc", math.min(40, level * 5))
    elseif id == "thorns" then
        return self:t("skill_thorns_desc", 6 + level * 4)
    elseif id == "regen" then
        return self:t("skill_regen_desc", 0.45 + level * 0.32)
    elseif id == "fortune" then
        return self:t("skill_fortune_desc", level * 18, level * 4)
    end
    return Skills.definitions[id].description(level)
end

function Game:skillCardLabel(id, nextLevel)
    local definition = Skills.definitions[id]
    local prefix = nextLevel == 1 and self:t("card_new") or self:t("card_upgrade")
    if definition.evolved[nextLevel] then
        prefix = self:t("card_evolve")
    end
    return prefix .. " - " .. self:skillName(id, nextLevel)
end

function Game:localizeCards()
    for _, card in ipairs(self.cards) do
        if Skills.definitions[card.id] then
            card.label = self:skillCardLabel(card.id, card.level)
            card.description = self:skillDescription(card.id, card.level)
        end
    end
end

function Game:isActionKey(action, key)
    return self.settings.bindings[action] == key
end

function Game:openSettings(returnState)
    self.settingsReturnState = returnState or "menu"
    self.settingsTab = 1
    self.captureBinding = nil
    self.settingsMessage = ""
    self.state = "settings"
end

function Game:settingsRows()
    if self.settingsTab == 1 then
        return {
            {id = "masterVolume", labelKey = "setting_master_volume", kind = "volume"},
            {id = "sfxVolume", labelKey = "setting_sfx_volume", kind = "volume"},
            {id = "muted", labelKey = "setting_sound_on", kind = "toggle", inverted = true}
        }
    elseif self.settingsTab == 2 then
        return {
            {id = "fullscreen", labelKey = "setting_screen_mode", kind = "fullscreen"},
            {id = "resolution", labelKey = "setting_resolution", kind = "resolution"},
            {id = "vsync", labelKey = "setting_vsync", kind = "toggle"},
            {id = "reduceEffects", labelKey = "setting_reduce_effects", kind = "toggle"}
        }
    elseif self.settingsTab == 3 then
        local rows = {}
        for _, binding in ipairs(CONTROL_SETTINGS) do
            rows[#rows + 1] = {id = binding.id, labelKey = binding.labelKey, kind = "binding"}
        end
        rows[#rows + 1] = {id = "resetBindings", labelKey = "setting_reset_bindings", kind = "action"}
        return rows
    end
    return {
        {id = "language", labelKey = "setting_language", kind = "language"},
        {id = "showHud", labelKey = "setting_show_hud", kind = "toggle"},
        {id = "showHints", labelKey = "setting_show_hints", kind = "toggle"},
        {id = "autoPause", labelKey = "setting_auto_pause", kind = "toggle"},
        {id = "resetAll", labelKey = "setting_reset_all", kind = "action"}
    }
end

function Game:settingChecked(row)
    local checked = self.settings[row.id]
    if row.inverted then
        checked = not checked
    end
    return checked
end

function Game:settingValue(row)
    if row.kind == "volume" then
        return string.format("%%%d", self.settings[row.id])
    elseif row.kind == "toggle" then
        return self:settingChecked(row) and self:t("on") or self:t("off")
    elseif row.kind == "fullscreen" then
        return self.settings.fullscreen and self:t("fullscreen_mode") or self:t("windowed_mode")
    elseif row.kind == "resolution" then
        return Settings.resolutions[self.settings.resolution].label
    elseif row.kind == "language" then
        return I18n.label(self.settings.language)
    elseif row.kind == "binding" then
        return self:keyName(self.settings.bindings[row.id])
    end
    return self:t("enter")
end

function Game:saveSettings(playSound)
    Settings.save(self.settings)
    self:applyAudioSettings()
    if playSound then
        self.audio:play("select", 1.05)
    end
end

function Game:adjustSetting(direction)
    local rows = self:settingsRows()
    local row = rows[self.settingsSelections[self.settingsTab]]
    if not row or row.kind == "binding" or row.kind == "action" then return end
    if row.kind == "volume" then
        self.settings[row.id] = Util.clamp(self.settings[row.id] + direction * 5, 0, 100)
        self:saveSettings(true)
    elseif row.kind == "toggle" then
        self.settings[row.id] = not self.settings[row.id]
        self:saveSettings(true)
        if row.id == "vsync" then
            self:applyVideoSettings()
        end
    elseif row.kind == "fullscreen" then
        self:toggleFullscreen()
        self.audio:play("select")
    elseif row.kind == "resolution" then
        if self.settings.fullscreen then
            self.settingsMessage = self:t("msg_resolution_windowed")
            return
        end
        self.settings.resolution = self.settings.resolution + direction
        if self.settings.resolution < 1 then self.settings.resolution = #Settings.resolutions end
        if self.settings.resolution > #Settings.resolutions then self.settings.resolution = 1 end
        Settings.save(self.settings)
        self:applyVideoSettings()
        self.audio:play("select")
    elseif row.kind == "language" then
        self.settings.language = I18n.next(self.settings.language, direction)
        self:saveSettings(true)
    end
end

function Game:resetBindings()
    self.settings.bindings = Settings.defaults().bindings
    self:saveSettings(true)
    self.settingsMessage = self:t("msg_bindings_reset")
end

function Game:resetAllSettings()
    self.settings = Settings.defaults()
    Settings.save(self.settings)
    self:applyAudioSettings()
    self:applyVideoSettings()
    self.settingsMessage = self:t("msg_all_reset")
    self.audio:play("select")
end

function Game:assignBinding(action, key)
    local function validFullscreenKey(candidate)
        local number = tonumber(candidate:match("^f(%d+)$"))
        return number and number >= 1 and number <= 12
    end
    if action == "fullscreen" and not validFullscreenKey(key) then
        self.settingsMessage = self:t("msg_fullscreen_key")
        return false
    end
    local previous = self.settings.bindings[action]
    for otherAction, otherKey in pairs(self.settings.bindings) do
        if otherAction ~= action and otherKey == key then
            if otherAction == "fullscreen" and not validFullscreenKey(previous) then
                self.settingsMessage = self:t("msg_fullscreen_first")
                return false
            end
            self.settings.bindings[otherAction] = previous
        end
    end
    self.settings.bindings[action] = key
    self:saveSettings(true)
    self.settingsMessage = self:t("msg_key_assigned", self:keyName(key))
    return true
end

function Game:handleSettingsKey(key)
    if self.captureBinding then
        if key == "escape" or key == "backspace" then
            self.captureBinding = nil
            self.settingsMessage = self:t("msg_binding_cancelled")
        elseif self:assignBinding(self.captureBinding, key) then
            self.captureBinding = nil
        end
        return
    end
    if key == "escape" or key == "backspace" then
        self.state = self.settingsReturnState
    elseif key == "q" or key == "pageup" then
        self.settingsTab = self.settingsTab == 1 and #SETTINGS_TABS or self.settingsTab - 1
        self.settingsMessage = ""
    elseif key == "e" or key == "tab" or key == "pagedown" then
        self.settingsTab = self.settingsTab == #SETTINGS_TABS and 1 or self.settingsTab + 1
        self.settingsMessage = ""
    elseif key == "up" or key == "w" then
        local rows = self:settingsRows()
        local selected = self.settingsSelections[self.settingsTab]
        self.settingsSelections[self.settingsTab] = selected == 1 and #rows or selected - 1
    elseif key == "down" or key == "s" then
        local rows = self:settingsRows()
        local selected = self.settingsSelections[self.settingsTab]
        self.settingsSelections[self.settingsTab] = selected == #rows and 1 or selected + 1
    elseif key == "left" or key == "a" then
        self:adjustSetting(-1)
    elseif key == "right" or key == "d" then
        self:adjustSetting(1)
    elseif key == "return" or key == "space" then
        self:activateSettingSelection()
    end
end

function Game:closeEnemyEditorIfRequested()
    if not self.enemyEditor.closeRequested then return end
    self.enemyEditor.closeRequested = false
    self.enemyBlueprints = self.enemyCatalog.blueprints
    love.keyboard.setTextInput(false)
    self.state = "menu"
end

function Game:activateMenuSelection()
    local item = self.menuItems[self.menuSelection]
    if item == "menu_start" then
        self:startRun()
    elseif item == "menu_mastery" then
        self:openMastery("menu")
    elseif item == "menu_settings" then
        self:openSettings("menu")
    elseif item == "menu_enemy_editor" then
        self:openEnemyEditor()
    elseif item == "menu_controls" then
        self.state = "help"
    else
        love.event.quit()
    end
    self.audio:play("select")
end

function Game:activatePauseSelection()
    if self.pauseSelection == 1 then
        self.state = "playing"
    elseif self.pauseSelection == 2 then
        self:openSettings("paused")
    elseif self.pauseSelection == 3 then
        self:startRun()
    else
        self.state = "menu"
    end
    self.audio:play("select")
end

function Game:activateOverSelection()
    if self.overSelection == 1 then
        self:openMastery("gameover")
    elseif self.overSelection == 2 then
        self:startRun()
    else
        self.state = "menu"
    end
    self.audio:play("select")
end

function Game:activateSettingSelection()
    local row = self:settingsRows()[self.settingsSelections[self.settingsTab]]
    if not row then return end
    if row.kind == "binding" then
        self.captureBinding = row.id
        self.settingsMessage = self:t("msg_press_new_key")
    elseif row.id == "resetBindings" then
        self:resetBindings()
    elseif row.id == "resetAll" then
        self:resetAllSettings()
    else
        self:adjustSetting(1)
    end
end

function Game:hoverMouseArea(area)
    if area.action == "menu" then
        self.menuSelection = area.payload
    elseif area.action == "pause" then
        self.pauseSelection = area.payload
    elseif area.action == "gameover" then
        self.overSelection = area.payload
    elseif area.action == "settings_row" or area.action == "settings_adjust" then
        self.settingsSelections[self.settingsTab] = area.payload.index
    elseif area.action == "mastery_node" then
        self.masterySelection = area.payload
        self.masteryMessage = ""
    elseif area.action == "card" then
        self.debugFocus = "cards"
        self.cardSelection = area.payload
    elseif area.action == "debug_active" then
        self.debugFocus = "active"
        self.activeSelection = area.payload
    end
end

function Game:addMouseArea(action, x, y, width, height, payload)
    local area = {action = action, x = x, y = y, w = width, h = height, payload = payload}
    self.mouseAreas[#self.mouseAreas + 1] = area
    local mouseX, mouseY = love.mouse.getPosition()
    if pointInside(mouseX, mouseY, area) then self:hoverMouseArea(area) end
end

function Game:activateMouseArea(area, button)
    self:hoverMouseArea(area)
    if area.action == "menu" then
        self:activateMenuSelection()
    elseif area.action == "pause" then
        self:activatePauseSelection()
    elseif area.action == "gameover" then
        self:activateOverSelection()
    elseif area.action == "settings_tab" then
        self.settingsTab = area.payload
        self.settingsMessage = ""
    elseif area.action == "settings_row" then
        self:activateSettingSelection()
    elseif area.action == "settings_adjust" then
        self:adjustSetting(area.payload.direction)
    elseif area.action == "settings_back" then
        self.state = self.settingsReturnState
    elseif area.action == "help_back" then
        self.state = "menu"
    elseif area.action == "mastery_node" then
        self.masterySelection = area.payload
        self.masteryMessage = ""
    elseif area.action == "mastery_buy" then
        self:purchaseMasteryNode()
    elseif area.action == "mastery_back" then
        self.state = self.masteryReturnState
    elseif area.action == "tree_close" then
        self.state = "playing"
    elseif area.action == "card" then
        self:applySelectedCard()
    elseif area.action == "debug_active" and button ~= 1 then
        self:removeDebugActive()
    end
end

function Game:keypressed(key, _, isrepeat)
    if self.state == "enemy_editor" then
        self.enemyEditor:keypressed(key)
        self:closeEnemyEditorIfRequested()
        return
    end
    if self.state == "settings" and not isrepeat then
        self:handleSettingsKey(key)
        return
    end
    if self:isActionKey("fullscreen", key) and not isrepeat then
        self:toggleFullscreen()
        return
    end
    if isrepeat then return end
    if self.state == "menu" then
        if key == "up" or key == "w" then
            self.menuSelection = self.menuSelection == 1 and #self.menuItems or self.menuSelection - 1
        elseif key == "down" or key == "s" then
            self.menuSelection = self.menuSelection == #self.menuItems and 1 or self.menuSelection + 1
        elseif key == "return" or key == "space" then
            self:activateMenuSelection()
        end
        return
    end

    if self.state == "help" then
        if key == "escape" or key == "return" or key == "backspace" then
            self.state = "menu"
        end
        return
    end

    if self.state == "mastery" then
        if key == "escape" or key == "backspace" then
            self.state = self.masteryReturnState
        elseif key == "left" or key == "a" or key == "right" or key == "d"
            or key == "up" or key == "w" or key == "down" or key == "s" then
            local direction = key == "a" and "left" or key == "d" and "right"
                or key == "w" and "up" or key == "s" and "down" or key
            self.masterySelection = Progression.navigate(self.masterySelection, direction, self.progression)
            self.masteryMessage = ""
        elseif key == "return" or key == "space" then
            self:purchaseMasteryNode()
        end
        return
    end

    if self.state == "playing" then
        if self:isActionKey("pause", key) then
            self.state = "paused"
            self.pauseSelection = 1
        elseif self:isActionKey("skills", key) then
            self.state = "tree"
        elseif self.debugMode and key == "space"
            and (love.keyboard.isDown("lctrl") or love.keyboard.isDown("rctrl")) then
            self:openCards(true)
        end
        return
    end

    if self.state == "tree" then
        if key == "escape" or self:isActionKey("skills", key) then
            self.state = "playing"
        end
        return
    end

    if self.state == "paused" then
        if key == "escape" or self:isActionKey("pause", key) then
            self.state = "playing"
        elseif key == "up" or key == "w" then
            self.pauseSelection = self.pauseSelection == 1 and #self.pauseItems or self.pauseSelection - 1
        elseif key == "down" or key == "s" then
            self.pauseSelection = self.pauseSelection == #self.pauseItems and 1 or self.pauseSelection + 1
        elseif key == "return" or key == "space" then
            self:activatePauseSelection()
        end
        return
    end

    if self.state == "gameover" then
        if key == "up" or key == "w" then
            self.overSelection = self.overSelection == 1 and #self.overItems or self.overSelection - 1
        elseif key == "down" or key == "s" then
            self.overSelection = self.overSelection == #self.overItems and 1 or self.overSelection + 1
        elseif key == "return" or key == "space" then
            self:activateOverSelection()
        end
        return
    end

    if self.state == "cards" then
        if self.cardDebug and key == "escape" then
            self.state = "playing"
        elseif self.cardDebug and key == "tab" then
            self.debugFocus = self.debugFocus == "cards" and "active" or "cards"
        elseif self.cardDebug and key == "r" then
            self:rerollCards()
        elseif self.cardDebug and self.debugFocus == "active" then
            local count = math.max(1, #Skills.owned(self.tree, "active"))
            if key == "up" or key == "w" then
                self.activeSelection = self.activeSelection == 1 and count or self.activeSelection - 1
            elseif key == "down" or key == "s" then
                self.activeSelection = self.activeSelection == count and 1 or self.activeSelection + 1
            elseif key == "delete" or key == "backspace" then
                self:removeDebugActive()
            end
        elseif key == "left" or key == "a" or key == "up" or key == "w" then
            self.cardSelection = self.cardSelection == 1 and #self.cards or self.cardSelection - 1
        elseif key == "right" or key == "d" or key == "down" or key == "s" then
            self.cardSelection = self.cardSelection == #self.cards and 1 or self.cardSelection + 1
        elseif key == "return" or key == "space" then
            self:applySelectedCard()
        end
    end
end

function Game:mousepressed(x, y, button)
    if self.state == "enemy_editor" then
        self.enemyEditor:mousepressed(x, y, button)
        self:closeEnemyEditorIfRequested()
        return
    end
    for index = #self.mouseAreas, 1, -1 do
        local area = self.mouseAreas[index]
        if pointInside(x, y, area) then
            self:activateMouseArea(area, button)
            return
        end
    end
end

function Game:mousereleased(x, y, button)
    if self.state == "enemy_editor" then self.enemyEditor:mousereleased(x, y, button) end
end

function Game:mousemoved(x, y)
    if self.state == "enemy_editor" then
        self.enemyEditor:mousemoved(x, y)
        return
    end
    for index = #self.mouseAreas, 1, -1 do
        local area = self.mouseAreas[index]
        if pointInside(x, y, area) then
            self:hoverMouseArea(area)
            return
        end
    end
end

function Game:wheelmoved(x, y)
    if self.state == "enemy_editor" then self.enemyEditor:wheelmoved(x, y) end
end

function Game:textinput(text)
    if self.state == "enemy_editor" then self.enemyEditor:textinput(text) end
end

function Game:panel(x, y, width, height, radius, highlight)
    radius = radius or 10
    love.graphics.setColor(0.00, 0.01, 0.02, 0.34)
    love.graphics.rectangle("fill", x + 3, y + 7, width, height, radius, radius)
    love.graphics.setColor(copyColor(highlight or colors.panel, 0.92))
    love.graphics.rectangle("fill", x, y, width, height, radius, radius)
    love.graphics.setColor(copyColor(colors.border, 0.56))
    love.graphics.setLineWidth(1)
    love.graphics.rectangle("line", x, y, width, height, radius, radius)
    love.graphics.setColor(1, 1, 1, 0.035)
    love.graphics.line(x + radius, y + 1, x + width - radius, y + 1)
end

function Game:glow(x, y, radius, color, alpha)
    if self.settings and self.settings.reduceEffects then
        return
    end
    alpha = alpha or 0.12
    for layer = 4, 1, -1 do
        love.graphics.setColor(copyColor(color, alpha * (5 - layer) / 4))
        love.graphics.circle("fill", x, y, radius * (0.62 + layer * 0.43))
    end
end

function Game:badge(text, x, y, width, color)
    love.graphics.setColor(copyColor(color, 0.13))
    love.graphics.rectangle("fill", x, y, width, 27, 14, 14)
    love.graphics.setColor(copyColor(color, 0.42))
    love.graphics.rectangle("line", x, y, width, 27, 14, 14)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(color))
    love.graphics.printf(text, x, y + 4, width, "center")
end

function Game:drawButton(text, x, y, width, height, selected)
    local label = self:t(text)
    local color = selected and colors.green or colors.white
    if selected then
        love.graphics.setColor(copyColor(colors.green, 0.10))
        love.graphics.rectangle("fill", x - 4, y - 4, width + 8, height + 8, 12, 12)
    end
    love.graphics.setColor(copyColor(selected and colors.green or colors.panelRaised, selected and 0.19 or 0.73))
    love.graphics.rectangle("fill", x, y, width, height, 9, 9)
    love.graphics.setColor(copyColor(selected and colors.green or colors.border, selected and 0.76 or 0.58))
    love.graphics.setLineWidth(selected and 2 or 1)
    love.graphics.rectangle("line", x, y, width, height, 9, 9)
    love.graphics.setLineWidth(1)
    love.graphics.setFont(self.fonts.button)
    love.graphics.setColor(copyColor(color))
    love.graphics.print(selected and "›" or "", x + 16, y + 10)
    love.graphics.print(label, x + 38, y + 10)
end

function Game:drawScreenTitle(kicker, title, subtitle, x, y)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.print(kicker, x, y)
    love.graphics.setFont(self.fonts.medium)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.print(title, x, y + 26)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.print(subtitle, x, y + 68)
end

function Game:drawVignette()
    local width, height = love.graphics.getDimensions()
    for layer = 1, 7 do
        local alpha = 0.012 + layer * 0.012
        local inset = (layer - 1) * 12
        love.graphics.setColor(0, 0, 0, alpha)
        love.graphics.setLineWidth(25)
        love.graphics.rectangle("line", inset, inset, width - inset * 2, height - inset * 2, 18, 18)
    end
    love.graphics.setLineWidth(1)
end

function Game:drawHurtOverlay()
    local flash = self.hurtFlash or 0
    if flash <= 0.01 then
        return
    end
    local width, height = love.graphics.getDimensions()
    local shader = self.shaders.hurtOverlay
    shader:send("opacity", math.min(0.72, flash) * (self.settings.reduceEffects and 0.55 or 1))
    shader:send("elapsed", self.visualTime)
    love.graphics.setShader(shader)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.shaders.pixel, 0, 0, 0, width, height)
    love.graphics.setShader()
end

function Game:drawDeathCinematicOverlay()
    local cinematic = self.deathCinematic
    if self.state ~= "death_cinematic" or not cinematic then return end
    local width, height = love.graphics.getDimensions()
    local progress = Util.clamp(cinematic.elapsed / cinematic.duration, 0, 1)
    local flash = math.max(0, 1 - progress / 0.18)
    if flash > 0 then
        love.graphics.setColor(0.76, 1.00, 0.88, flash * 0.34)
        love.graphics.rectangle("fill", 0, 0, width, height)
    end
    local fade = Util.clamp((progress - 0.62) / 0.38, 0, 1)
    if fade > 0 then
        love.graphics.setColor(0.005, 0.012, 0.021, fade * 0.48)
        love.graphics.rectangle("fill", 0, 0, width, height)
    end
end

function Game:draw()
    love.graphics.clear(copyColor(colors.background))
    self.mouseAreas = {}
    if self.state == "menu" or self.state == "help" or self.state == "mastery" or self.state == "enemy_editor"
        or (self.state == "settings" and self.settingsReturnState == "menu") then
        self:drawMenuBackdrop()
    else
        self:drawWorld()
        self:drawVignette()
        if self.settings.showHud and self.state ~= "death_cinematic" then
            self:drawHud()
        end
        self:drawHurtOverlay()
        self:drawDeathCinematicOverlay()
    end

    if self.state == "menu" then
        self:drawMenu()
    elseif self.state == "help" then
        self:drawHelp()
    elseif self.state == "mastery" then
        self:drawMastery()
    elseif self.state == "settings" then
        self:drawSettings()
    elseif self.state == "paused" then
        self:drawPause()
    elseif self.state == "tree" then
        self:drawTreeOverlay()
    elseif self.state == "cards" then
        self:drawCards()
    elseif self.state == "gameover" then
        self:drawGameOver()
    elseif self.state == "enemy_editor" then
        self.enemyEditor:draw(self.settings.language)
    end

    if self.debugMode and self.state ~= "mastery" then
        self:drawDebug()
    end
end

function Game:drawMenuBackdrop()
    local width, height = love.graphics.getDimensions()
    for band = 1, 18 do
        local y = (band - 1) * height / 18
        local intensity = 0.022 + (band / 18) * 0.026
        love.graphics.setColor(colors.backgroundSoft[1], colors.backgroundSoft[2], colors.backgroundSoft[3], intensity)
        love.graphics.rectangle("fill", 0, y, width, height / 18 + 1)
    end

    for _, star in ipairs(self.stars) do
        local pulse = 0.35 + (math.sin(self.visualTime * star.speed + star.phase) + 1) * 0.22
        love.graphics.setColor(0.66, 0.84, 0.94, pulse)
        love.graphics.circle("fill", star.x * width, star.y * height, star.radius)
    end
    love.graphics.setColor(copyColor(colors.grid, 0.28))
    for x = -height, width + height, 58 do
        love.graphics.line(x, height * 0.36, x - height * 0.38, height)
    end
    for index = 1, 7 do
        local y = height * 0.43 + (index / 7) ^ 1.75 * height * 0.57
        love.graphics.line(0, y, width, y)
    end

    local cx, cy = width * 0.76, height * 0.48
    local breathe = 1 + math.sin(self.visualTime * 1.7) * 0.025
    self:glow(cx, cy, math.min(width, height) * 0.21, colors.green, 0.035)
    love.graphics.setColor(copyColor(colors.green, 0.055))
    love.graphics.circle("fill", cx, cy, math.min(width, height) * 0.28)
    love.graphics.setColor(copyColor(colors.green, 0.18))
    love.graphics.setLineWidth(1)
    love.graphics.circle("line", cx, cy, math.min(width, height) * 0.29)
    love.graphics.circle("line", cx, cy, math.min(width, height) * 0.35)
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.circle("fill", cx, cy, 38 * breathe)
    love.graphics.setColor(colors.background[1], colors.background[2], colors.background[3], 1)
    love.graphics.setLineWidth(7)
    love.graphics.circle("line", cx, cy, 38 * breathe)
    love.graphics.setColor(copyColor(colors.white, 0.85))
    love.graphics.circle("fill", cx + 13, cy - 5, 4)

    love.graphics.setColor(copyColor(colors.orange, 0.75))
    Util.drawPolygon("triangle", cx + 148, cy + 42, 16, self.visualTime * 0.7)
    love.graphics.setColor(copyColor(colors.magenta, 0.62))
    Util.drawPolygon("diamond", cx - 114, cy - 135, 13, self.visualTime * -0.45)
    love.graphics.setColor(copyColor(colors.cyan, 0.70))
    Util.drawOutlinedPolygon("hexagon", cx - 156, cy + 99, 19, self.visualTime * 0.32, 2)
    love.graphics.setLineWidth(1)
end

function Game:drawWorld()
    local width, height = love.graphics.getDimensions()
    love.graphics.push()
    love.graphics.translate(-self.camera.x, -self.camera.y)
    local left, top = self.camera.x, self.camera.y
    love.graphics.setColor(copyColor(colors.grid, 0.30))
    for x = math.floor(left / 64) * 64, left + width + 64, 64 do
        love.graphics.line(x, top, x, top + height)
    end
    for y = math.floor(top / 64) * 64, top + height + 64, 64 do
        love.graphics.line(left, y, left + width, y)
    end
    love.graphics.setColor(copyColor(colors.grid, 0.42))
    for x = math.floor(left / 256) * 256, left + width + 256, 256 do
        love.graphics.line(x, top, x, top + height)
    end
    for y = math.floor(top / 256) * 256, top + height + 256, 256 do
        love.graphics.line(left, y, left + width, y)
    end
    love.graphics.setColor(0.18, 0.28, 0.38, 0.80)
    love.graphics.setLineWidth(3)
    love.graphics.rectangle("line", 2, 2, ARENA_WIDTH - 4, ARENA_HEIGHT - 4, 8, 8)
    love.graphics.setLineWidth(1)

    self:drawGroundEffects()
    for _, gem in ipairs(self.gems) do
        love.graphics.setColor(copyColor(colors.gem, 0.12))
        love.graphics.circle("fill", gem.x, gem.y, gem.r * 2.5)
        love.graphics.setColor(copyColor(colors.gem))
        Util.drawPolygon("diamond", gem.x, gem.y, gem.r, math.pi / 4)
    end
    for _, pickup in ipairs(self.pickups) do
        local pulse = 1 + math.sin(pickup.phase * 6) * 0.12
        if pickup.kind == "health" then
            love.graphics.setColor(copyColor(colors.health, 0.22))
            love.graphics.circle("fill", pickup.x, pickup.y, pickup.r * 1.9 * pulse)
            love.graphics.setColor(copyColor(colors.health))
            love.graphics.rectangle("fill", pickup.x - 5, pickup.y - pickup.r, 10, pickup.r * 2, 3, 3)
            love.graphics.rectangle("fill", pickup.x - pickup.r, pickup.y - 5, pickup.r * 2, 10, 3, 3)
            love.graphics.setColor(copyColor(colors.white, 0.65))
            love.graphics.rectangle("fill", pickup.x - 3, pickup.y - 10, 6, 8, 2, 2)
        else
            love.graphics.setColor(copyColor(colors.magnet, 0.24))
            love.graphics.circle("fill", pickup.x, pickup.y, pickup.r * 1.9 * pulse)
            love.graphics.setColor(copyColor(colors.magnet))
            love.graphics.setLineWidth(4)
            love.graphics.arc("line", "open", pickup.x, pickup.y, pickup.r, -math.pi * 0.1, math.pi * 1.1)
            love.graphics.line(pickup.x + pickup.r * 0.95, pickup.y - 3, pickup.x + pickup.r * 0.95, pickup.y + 7)
            love.graphics.line(pickup.x - pickup.r * 0.95, pickup.y - 3, pickup.x - pickup.r * 0.95, pickup.y + 7)
            love.graphics.setLineWidth(1)
        end
    end
    for _, projectile in ipairs(self.projectiles) do
        love.graphics.setColor(copyColor(projectile.color))
        if projectile.kind == "mine" then
            local armed = projectile.age >= projectile.arming
            local pulse = 1 + math.sin((projectile.age or 0) * (armed and 9 or 4)) * 0.10
            love.graphics.setColor(copyColor(projectile.color, armed and 0.18 or 0.08))
            love.graphics.circle("fill", projectile.x, projectile.y, projectile.blast * 0.42 * pulse)
            love.graphics.setColor(copyColor(projectile.color, armed and 0.90 or 0.42))
            Util.drawPolygon("diamond", projectile.x, projectile.y, projectile.r * pulse, (projectile.rotation or 0) * 0.45)
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", projectile.x, projectile.y, projectile.r * 1.75 * pulse)
            love.graphics.setLineWidth(1)
        elseif projectile.kind == "deathShard" then
            love.graphics.setColor(copyColor(projectile.color, 0.32))
            love.graphics.circle("fill", projectile.x, projectile.y, projectile.r * 2.4)
            love.graphics.setColor(copyColor(projectile.color))
            Util.drawPolygon("triangle", projectile.x, projectile.y, projectile.r * 1.7, projectile.rotation)
        elseif projectile.kind == "disc" then
            Util.drawPolygon("hexagon", projectile.x, projectile.y, projectile.r, projectile.rotation)
            love.graphics.setColor(1.00, 0.95, 0.72)
            Util.drawOutlinedPolygon("hexagon", projectile.x, projectile.y, projectile.r, projectile.rotation, 2)
        else
            love.graphics.circle("fill", projectile.x, projectile.y, projectile.r)
        end
    end
    for _, projectile in ipairs(self.hostileProjectiles) do
        love.graphics.setColor(copyColor(projectile.color, 0.27))
        love.graphics.circle("fill", projectile.x, projectile.y, projectile.r * 1.75)
        love.graphics.setColor(copyColor(projectile.color))
        love.graphics.circle("fill", projectile.x, projectile.y, projectile.r)
    end
    self:drawEnemies()
    self:drawPlayer()
    self:drawEffects()
    love.graphics.pop()
end

function Game:drawGroundEffects()
    for _, effect in ipairs(self.effects) do
        if effect.kind == "meteorCrack" then
            local alpha = math.max(0, effect.life / effect.total)
            local fadeIn = math.min(1, (1 - alpha) * 12)
            local opacity = alpha * fadeIn
            love.graphics.setColor(0.07, 0.02, 0.02, opacity * 0.74)
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * 0.50)
            love.graphics.setColor(copyColor(effect.color, opacity * 0.42))
            love.graphics.setLineWidth(2)
            love.graphics.circle("line", effect.x, effect.y, effect.radius * 0.46)
            for branch = 1, 11 do
                local angle = effect.seed + branch * math.pi * 2 / 11
                local bend = math.sin(effect.seed * 3 + branch * 7.13) * 0.20
                local middle = effect.radius * (0.40 + (branch % 3) * 0.08)
                local outer = effect.radius * (0.72 + (branch % 4) * 0.07)
                local x1 = effect.x + math.cos(angle) * effect.radius * 0.12
                local y1 = effect.y + math.sin(angle) * effect.radius * 0.12
                local x2 = effect.x + math.cos(angle + bend) * middle
                local y2 = effect.y + math.sin(angle + bend) * middle
                local x3 = effect.x + math.cos(angle - bend * 0.55) * outer
                local y3 = effect.y + math.sin(angle - bend * 0.55) * outer
                love.graphics.line(x1, y1, x2, y2, x3, y3)
                if branch % 2 == 0 then
                    local fork = angle + bend + (branch % 4 == 0 and 0.34 or -0.34)
                    love.graphics.line(x2, y2, x2 + math.cos(fork) * effect.radius * 0.25, y2 + math.sin(fork) * effect.radius * 0.25)
                end
            end
            love.graphics.setLineWidth(1)
        end
    end
end

function Game:drawEnemies()
    for _, enemy in ipairs(self.enemies) do
        if enemy.elite then
            self:glow(enemy.x, enemy.y, enemy.r + 10, enemy.color, 0.055)
        elseif enemy.movement == "static" then
            love.graphics.setColor(copyColor(enemy.color, 0.12))
            love.graphics.circle("fill", enemy.x, enemy.y, enemy.r + 12)
        end
        if enemy.slowTimer and enemy.slowTimer > 0 then
            love.graphics.setColor(copyColor(Skills.definitions.cryo.color, 0.24))
            love.graphics.circle("fill", enemy.x, enemy.y, enemy.r + 8)
        end
        love.graphics.setColor(copyColor(enemy.color, 0.95))
        Util.drawPolygon(enemy.shape, enemy.x, enemy.y, enemy.r, enemy.angle + math.pi / 2, enemy.customPoints)
        if enemy.hitFlash and enemy.hitFlash > 0 then
            local flash = math.min(1, enemy.hitFlash)
            love.graphics.setColor(1, 1, 1, 0.28 * flash)
            Util.drawPolygon(enemy.shape, enemy.x, enemy.y, enemy.r * (1 + flash * 0.10), enemy.angle + math.pi / 2, enemy.customPoints)
            love.graphics.setColor(copyColor(enemy.color, 0.48 * flash))
            love.graphics.setLineWidth(2)
            Util.drawOutlinedPolygon(enemy.shape, enemy.x, enemy.y, enemy.r * (1.18 + flash * 0.16), enemy.angle + math.pi / 2, 2, enemy.customPoints)
            love.graphics.setLineWidth(1)
        end
        if enemy.summonKind then
            local pulse = 0.80 + math.sin(self.elapsed * 4) * 0.10
            love.graphics.setColor(copyColor(colors.rose, 0.82))
            love.graphics.setLineWidth(3)
            love.graphics.circle("line", enemy.x, enemy.y, enemy.r * pulse)
            love.graphics.setLineWidth(1)
        elseif enemy.splitKind then
            love.graphics.setColor(copyColor(colors.white, 0.52))
            love.graphics.setLineWidth(2)
            love.graphics.line(enemy.x - enemy.r * 0.45, enemy.y, enemy.x + enemy.r * 0.45, enemy.y)
            love.graphics.setLineWidth(1)
        end
        love.graphics.setColor(0.07, 0.08, 0.12)
        Util.drawOutlinedPolygon(enemy.shape, enemy.x, enemy.y, enemy.r, enemy.angle + math.pi / 2, enemy.elite and 5 or 3, enemy.customPoints)
        if enemy.elite or enemy.movement == "static" or enemy.hp < enemy.maxHp then
            local width = enemy.r * 2.3
            love.graphics.setColor(0.12, 0.12, 0.15, 0.9)
            love.graphics.rectangle("fill", enemy.x - width / 2, enemy.y - enemy.r - 13, width, 5, 2, 2)
            love.graphics.setColor(copyColor(enemy.color))
            love.graphics.rectangle("fill", enemy.x - width / 2, enemy.y - enemy.r - 13, width * math.max(0, enemy.hp / enemy.maxHp), 5, 2, 2)
        end
        if enemy.movement == "static" and enemy.shootCooldown then
            local angle = Util.angleTo(enemy, self.player)
            love.graphics.setColor(0.75, 0.94, 1.00)
            love.graphics.setLineWidth(5)
            love.graphics.line(enemy.x, enemy.y, enemy.x + math.cos(angle) * 27, enemy.y + math.sin(angle) * 27)
            love.graphics.setLineWidth(1)
        end
    end
end

function Game:drawPlayer()
    if self.state == "death_cinematic" and self.deathCinematic and self.deathCinematic.elapsed > 0.24 then
        return
    end
    local orbitLevel = Skills.level(self.tree, "orbit")
    if orbitLevel > 0 then
        local count = Skills.orbitCount(orbitLevel)
        local radius = 58 + orbitLevel * 3
        love.graphics.setColor(copyColor(Skills.definitions.orbit.color, 0.16))
        love.graphics.circle("line", self.player.x, self.player.y, radius)
        for index = 1, count do
            local angle = self.elapsed * self:orbitAngularSpeed(orbitLevel) + index * math.pi * 2 / count
            love.graphics.setColor(copyColor(Skills.definitions.orbit.color))
            love.graphics.circle("fill", self.player.x + math.cos(angle) * radius, self.player.y + math.sin(angle) * radius, 9)
        end
    end
    local blink = self.player.invulnerable > 0 and (math.floor(self.player.invulnerable * 18) % 2 == 0)
    self:glow(self.player.x, self.player.y, self.player.r + 7, colors.green, blink and 0.038 or 0.065)
    love.graphics.setColor(copyColor(colors.green, blink and 0.38 or 1))
    love.graphics.circle("fill", self.player.x, self.player.y, self.player.r)
    love.graphics.setColor(0.02, 0.10, 0.06, blink and 0.45 or 1)
    love.graphics.setLineWidth(6)
    love.graphics.circle("line", self.player.x, self.player.y, self.player.r)
    love.graphics.setLineWidth(1)
    love.graphics.setColor(0.88, 1.00, 0.91, blink and 0.42 or 1)
    love.graphics.circle("fill", self.player.x + math.cos(self.player.facing) * 8, self.player.y + math.sin(self.player.facing) * 8, 3)
end

function Game:drawElectricSegment(effect, alpha)
    local dx = effect.x2 - effect.x
    local dy = effect.y2 - effect.y
    local length = Util.length(dx, dy)
    if length <= 0 then return end
    local shader = self.shaders.electric
    shader:send("elapsed", love.timer.getTime())
    shader:send("seed", effect.seed)
    shader:send("opacity", alpha)
    shader:send("tint", effect.color)
    love.graphics.push()
    love.graphics.translate(effect.x, effect.y)
    love.graphics.rotate(math.atan2(dy, dx))
    love.graphics.setShader(shader)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.shaders.pixel, 0, -effect.width / 2, 0, length, effect.width)
    love.graphics.setShader()
    love.graphics.pop()
    love.graphics.setColor(copyColor(effect.color, alpha * 0.82))
    love.graphics.circle("fill", effect.x2, effect.y2, math.max(3, effect.width * 0.09))
end

function Game:drawImpactEffect(effect, alpha)
    local shader = self.shaders.impact
    local progress = 1 - alpha
    shader:send("progress", progress)
    shader:send("opacity", alpha * (effect.intensity or 1))
    shader:send("seed", effect.seed or 0)
    shader:send("tint", effect.color)
    love.graphics.setShader(shader)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(
        self.shaders.pixel,
        effect.x - effect.radius,
        effect.y - effect.radius,
        0,
        effect.radius * 2,
        effect.radius * 2
    )
    love.graphics.setShader()
end

function Game:drawNovaEffect(effect, alpha)
    local shader = self.shaders.nova
    shader:send("progress", 1 - alpha)
    shader:send("opacity", alpha * (effect.intensity or 1))
    shader:send("elapsed", self.visualTime)
    shader:send("seed", effect.seed or 0)
    shader:send("tint", effect.color)
    love.graphics.setShader(shader)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(
        self.shaders.pixel,
        effect.x - effect.radius,
        effect.y - effect.radius,
        0,
        effect.radius * 2,
        effect.radius * 2
    )
    love.graphics.setShader()
end

function Game:drawEffects()
    for _, effect in ipairs(self.effects) do
        local alpha = math.max(0, effect.life / effect.total)
        if self.settings.reduceEffects and (effect.kind == "particle" or effect.kind == "spark") then
            alpha = alpha * 0.28
        end
        love.graphics.setColor(copyColor(effect.color, alpha))
        if effect.kind == "deathExplosion" then
            local progress = 1 - alpha
            local flash = math.max(0, 1 - progress * 5.6)
            self:glow(effect.x, effect.y, effect.radius * (0.30 + progress * 0.72), effect.color, 0.16 * alpha)
            love.graphics.setColor(0.90, 1.00, 0.94, flash * 0.96)
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * (0.10 + progress * 0.20))
            love.graphics.setLineWidth(5)
            for ring = 1, 4 do
                local delay = (ring - 1) * 0.10
                local ringProgress = Util.clamp((progress - delay) / (1 - delay), 0, 1)
                love.graphics.setColor(copyColor(ring % 2 == 0 and colors.amber or effect.color, alpha * (0.70 - ring * 0.09)))
                love.graphics.circle("line", effect.x, effect.y, effect.radius * (0.12 + ringProgress * (0.48 + ring * 0.16)))
            end
            love.graphics.setLineWidth(3)
            for index = 1, 16 do
                local angle = effect.seed + index * math.pi / 8
                local inner = effect.radius * (0.06 + progress * 0.18)
                local outer = effect.radius * (0.30 + progress * (0.88 + (index % 3) * 0.12))
                love.graphics.setColor(copyColor(index % 3 == 0 and colors.amber or colors.green, alpha * 0.72))
                love.graphics.line(
                    effect.x + math.cos(angle) * inner,
                    effect.y + math.sin(angle) * inner,
                    effect.x + math.cos(angle) * outer,
                    effect.y + math.sin(angle) * outer
                )
            end
            love.graphics.setLineWidth(1)
        elseif effect.kind == "ring" then
            local expansion = 1 + (1 - alpha) * 0.20
            love.graphics.setLineWidth(4)
            love.graphics.circle("line", effect.x, effect.y, effect.radius * expansion)
            love.graphics.setLineWidth(1)
        elseif effect.kind == "impact" then
            self:drawImpactEffect(effect, alpha)
        elseif effect.kind == "nova" then
            self:drawNovaEffect(effect, alpha)
        elseif effect.kind == "electric" then
            self:drawElectricSegment(effect, alpha)
        elseif effect.kind == "laser" then
            love.graphics.setColor(copyColor(effect.color, alpha * 0.20))
            love.graphics.setLineWidth(effect.width * 4.4)
            love.graphics.line(effect.x, effect.y, effect.x2, effect.y2)
            love.graphics.setColor(copyColor(effect.color, alpha * 0.72))
            love.graphics.setLineWidth(effect.width * 1.8)
            love.graphics.line(effect.x, effect.y, effect.x2, effect.y2)
            love.graphics.setColor(1, 0.92, 0.95, alpha)
            love.graphics.setLineWidth(math.max(2, effect.width * 0.42))
            love.graphics.line(effect.x, effect.y, effect.x2, effect.y2)
            love.graphics.setLineWidth(1)
        elseif effect.kind == "freeze" then
            local expansion = 1 + (1 - alpha) * 0.10
            love.graphics.setColor(copyColor(effect.color, alpha * 0.15))
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * expansion)
            love.graphics.setColor(copyColor(effect.color, alpha))
            love.graphics.setLineWidth(3)
            love.graphics.circle("line", effect.x, effect.y, effect.radius * expansion)
            for index = 1, 6 do
                local angle = index * math.pi / 3
                love.graphics.line(effect.x, effect.y, effect.x + math.cos(angle) * effect.radius, effect.y + math.sin(angle) * effect.radius)
            end
            love.graphics.setLineWidth(1)
        elseif effect.kind == "meteor" then
            local progress = 1 - alpha
            local expansion = 0.62 + progress * 0.82
            love.graphics.setColor(copyColor(effect.color, alpha * 0.28))
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * expansion)
            love.graphics.setColor(copyColor(effect.color, alpha))
            love.graphics.setLineWidth(5)
            love.graphics.circle("line", effect.x, effect.y, effect.radius * expansion)
            love.graphics.setColor(1.00, 0.88, 0.66, alpha * 0.92)
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * math.max(0.10, 0.34 - progress * 0.20))
            love.graphics.setColor(copyColor(effect.color, alpha * 0.90))
            for index = 1, 8 do
                local angle = effect.seed + index * math.pi / 4
                love.graphics.line(
                    effect.x + math.cos(angle) * effect.radius * 0.22,
                    effect.y + math.sin(angle) * effect.radius * 0.22,
                    effect.x + math.cos(angle) * effect.radius * expansion,
                    effect.y + math.sin(angle) * effect.radius * expansion
                )
            end
            love.graphics.setLineWidth(1)
        elseif effect.kind == "rift" then
            local progress = 1 - alpha
            local spin = (effect.spin or 0) + progress * 5.6
            love.graphics.setColor(copyColor(effect.color, alpha * 0.18))
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * (0.72 + progress * 0.18))
            love.graphics.setColor(copyColor(effect.color, alpha * 0.82))
            love.graphics.setLineWidth(3)
            for index = 1, 4 do
                local radius = effect.radius * (0.20 + index * 0.16 + progress * 0.08)
                love.graphics.arc("line", "open", effect.x, effect.y, radius, spin + index * 0.70, spin + index * 0.70 + math.pi * 1.16)
            end
            love.graphics.setLineWidth(1)
            love.graphics.setColor(0.95, 0.86, 1.00, alpha * 0.72)
            love.graphics.circle("fill", effect.x, effect.y, math.max(5, effect.radius * 0.06 * alpha))
        elseif effect.kind == "mineExplosion" then
            local expansion = 0.45 + (1 - alpha) * 0.75
            love.graphics.setColor(copyColor(effect.color, alpha * 0.20))
            love.graphics.circle("fill", effect.x, effect.y, effect.radius * expansion)
            love.graphics.setColor(copyColor(effect.color, alpha))
            love.graphics.setLineWidth(4)
            love.graphics.circle("line", effect.x, effect.y, effect.radius * expansion)
            for index = 1, 8 do
                local angle = index * math.pi / 4 + (1 - alpha) * 0.45
                love.graphics.line(effect.x, effect.y, effect.x + math.cos(angle) * effect.radius * expansion, effect.y + math.sin(angle) * effect.radius * expansion)
            end
            love.graphics.setLineWidth(1)
        elseif effect.kind == "shardBurst" then
            local expansion = 0.35 + (1 - alpha) * 0.82
            love.graphics.setColor(copyColor(effect.color, alpha))
            love.graphics.setLineWidth(3)
            for index = 1, 10 do
                local angle = index * math.pi * 0.2
                love.graphics.line(
                    effect.x + math.cos(angle) * effect.radius * expansion * 0.32,
                    effect.y + math.sin(angle) * effect.radius * expansion * 0.32,
                    effect.x + math.cos(angle) * effect.radius * expansion,
                    effect.y + math.sin(angle) * effect.radius * expansion
                )
            end
            love.graphics.setLineWidth(1)
        elseif effect.kind == "line" then
            love.graphics.setLineWidth(3)
            love.graphics.line(effect.x, effect.y, effect.x2, effect.y2)
            love.graphics.setLineWidth(1)
        elseif effect.kind == "spark" then
            love.graphics.circle("line", effect.x, effect.y, 12 * (2 - alpha))
        elseif effect.kind == "healmote" then
            love.graphics.setColor(copyColor(effect.color, alpha * 0.55))
            love.graphics.circle("fill", effect.x, effect.y - (1 - alpha) * 24, 4 + alpha * 3)
        elseif effect.kind == "particle" then
            love.graphics.circle("fill", effect.x, effect.y, 3 + alpha * 3)
        elseif effect.kind == "deathParticle" then
            love.graphics.setColor(copyColor(effect.color, alpha * 0.22))
            love.graphics.circle("fill", effect.x, effect.y, effect.size * 2.4)
            love.graphics.setColor(copyColor(effect.color, alpha))
            Util.drawPolygon("diamond", effect.x, effect.y, effect.size, effect.rotation)
        end
    end
end

function Game:bar(x, y, width, height, value, color)
    love.graphics.setColor(0.07, 0.11, 0.16, 0.96)
    love.graphics.rectangle("fill", x, y, width, height, height / 2, height / 2)
    love.graphics.setColor(copyColor(color))
    love.graphics.rectangle("fill", x, y, width * Util.clamp(value, 0, 1), height, height / 2, height / 2)
    love.graphics.setColor(1, 1, 1, 0.14)
    love.graphics.line(x + 3, y + 2, x + width * Util.clamp(value, 0, 1) - 3, y + 2)
end

function Game:drawHud()
    local width, height = love.graphics.getDimensions()
    self:panel(18, 18, 293, 88, 13)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.print(self:t("hud_health"), 34, 32)
    love.graphics.print(self:t("hud_xp"), 34, 70)
    self:bar(103, 35, 189, 11, self.player.hp / self.player.maxHp, colors.red)
    self:bar(103, 73, 189, 8, self.xp / self.xpNext, colors.gem)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(string.format("%d / %d", math.ceil(self.player.hp), self.player.maxHp), 103, 49, 189, "right")

    self:panel(width / 2 - 93, 18, 186, 71, 13)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.printf(self:t("hud_survive"), width / 2 - 93, 30, 186, "center")
    love.graphics.setFont(self.fonts.stat)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(Util.formatTime(self.elapsed), width / 2 - 93, 45, 186, "center")

    self:panel(width - 244, 18, 226, 88, 13)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.print(self:t("hud_score"), width - 225, 32)
    love.graphics.print(self:t("hud_level"), width - 225, 69)
    love.graphics.setFont(self.fonts.stat)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(tostring(self.score), width - 138, 26, 103, "right")
    love.graphics.setFont(self.fonts.normal)
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.printf(tostring(self.level), width - 138, 66, 103, "right")

    if self.settings.showHints then
        love.graphics.setFont(self.fonts.small)
        love.graphics.setColor(copyColor(colors.dim))
        love.graphics.print(self:t("hud_hints",
            self:keyName(self.settings.bindings.skills),
            self:keyName(self.settings.bindings.pause),
            self:keyName(self.settings.bindings.fullscreen)), 24, height - 31)
    end
    local actives = Skills.owned(self.tree, "active")
    local gap = 8
    local skillWidth = math.min(137, (width - 70 - math.max(0, #actives - 1) * gap) / math.max(1, #actives))
    local totalWidth = #actives * skillWidth + math.max(0, #actives - 1) * gap
    local x = (width - totalWidth) / 2
    for _, skill in ipairs(actives) do
        love.graphics.setColor(copyColor(colors.panel, 0.90))
        love.graphics.rectangle("fill", x, height - 73, skillWidth, 32, 16, 16)
        love.graphics.setColor(copyColor(skill.definition.color, 0.18))
        love.graphics.rectangle("fill", x + 3, height - 70, skillWidth - 6, 26, 13, 13)
        love.graphics.setColor(copyColor(skill.definition.color))
        love.graphics.setFont(self.fonts.small)
        love.graphics.printf(self:skillName(skill.id, skill.level) .. "  " .. skill.level, x + 5, height - 65, skillWidth - 10, "center")
        x = x + skillWidth + gap
    end
end

function Game:overlay()
    love.graphics.setColor(0.006, 0.013, 0.026, 0.83)
    love.graphics.rectangle("fill", 0, 0, love.graphics.getDimensions())
    self:drawVignette()
end

function Game:drawMenu()
    local width, height = love.graphics.getDimensions()
    local left = width * 0.085
    local compact = height < 650
    local titleY = compact and height * 0.13 or height * 0.195
    local titleGap = compact and 53 or 68
    local titleFont = compact and self.fonts.display or self.fonts.title
    local panelY = compact and height * 0.40 or height * 0.48
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.print(self:t("menu_kicker"), left, compact and height * 0.08 or height * 0.155)
    love.graphics.setFont(titleFont)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.print("GEOMETRIC", left - 3, titleY)
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.print("SURVIVOR", left - 3, titleY + titleGap)
    love.graphics.setFont(self.fonts.normal)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.print(self:t("menu_tagline"), left, titleY + titleGap * 2 + 8)

    local itemGap = compact and 43 or 49
    local menuHeight = 28 + #self.menuItems * itemGap
    self:panel(left - 10, panelY, 340, menuHeight, 15)
    for index, item in ipairs(self.menuItems) do
        local y = panelY + 17 + (index - 1) * itemGap
        local selected = index == self.menuSelection
        self:drawButton(item, left + 6, y, 308, compact and 36 or 42, selected)
        self:addMouseArea("menu", left + 2, y - 4, 316, compact and 40 or 46, index)
    end
    self:badge(self:t("currency") .. "  " .. math.floor(self.progression.currency), width - 295, 32, 220, colors.green)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.print(self:t("menu_footer", self:keyName(self.settings.bindings.fullscreen)), left, height - 37)
end

function Game:drawSettings()
    local width, height = love.graphics.getDimensions()
    local compact = height < 650
    if self.settingsReturnState ~= "menu" then
        self:overlay()
    else
        love.graphics.setColor(0.006, 0.014, 0.027, 0.48)
        love.graphics.rectangle("fill", 0, 0, width, height)
    end
    local x = math.max(32, width * 0.14)
    local panelWidth = math.min(860, width - x * 2)
    self:drawScreenTitle(self:t("settings_kicker"), self:t("settings_title"), self:t("settings_subtitle"), x, compact and 13 or 36)

    local tabY = compact and 102 or 132
    local tabGap = 8
    local tabWidth = (panelWidth - tabGap * (#SETTINGS_TABS - 1)) / #SETTINGS_TABS
    for index, titleKey in ipairs(SETTINGS_TABS) do
        local selected = index == self.settingsTab
        local tabX = x + (index - 1) * (tabWidth + tabGap)
        love.graphics.setColor(copyColor(selected and colors.green or colors.panelRaised, selected and 0.22 or 0.82))
        love.graphics.rectangle("fill", tabX, tabY, tabWidth, 38, 8, 8)
        love.graphics.setColor(copyColor(selected and colors.green or colors.border, selected and 0.88 or 0.60))
        love.graphics.rectangle("line", tabX, tabY, tabWidth, 38, 8, 8)
        love.graphics.setFont(self.fonts.button)
        love.graphics.setColor(copyColor(selected and colors.green or colors.white))
        love.graphics.printf(self:t(titleKey), tabX, tabY + 9, tabWidth, "center")
        self:addMouseArea("settings_tab", tabX, tabY, tabWidth, 38, index)
    end

    local rows = self:settingsRows()
    local selectedRow = self.settingsSelections[self.settingsTab]
    local rowTop = compact and 153 or 193
    local rowHeight = compact and 36 or 47
    self:panel(x, rowTop - 14, panelWidth, #rows * rowHeight + 28, 13)
    for index, row in ipairs(rows) do
        local rowY = rowTop + (index - 1) * rowHeight
        local selected = index == selectedRow
        local disabled = row.id == "resolution" and self.settings.fullscreen
        love.graphics.setColor(copyColor(selected and colors.green or colors.panelRaised, selected and 0.12 or 0.40))
        love.graphics.rectangle("fill", x + 14, rowY, panelWidth - 28, rowHeight - 7, 7, 7)
        love.graphics.setColor(copyColor(selected and colors.green or colors.border, selected and 0.55 or 0.36))
        love.graphics.rectangle("line", x + 14, rowY, panelWidth - 28, rowHeight - 7, 7, 7)
        love.graphics.setFont(self.fonts.normal)
        love.graphics.setColor(copyColor(disabled and colors.dim or colors.white, disabled and 0.55 or 1))
        love.graphics.print(self:t(row.labelKey), x + 31, rowY + (compact and 5 or 9))
        love.graphics.setFont(self.fonts.button)
        love.graphics.setColor(copyColor(selected and colors.green or disabled and colors.dim or colors.cyan, disabled and 0.55 or 1))
        local valueRight = x + panelWidth - 47
        if row.kind == "toggle" then
            local checked = self:settingChecked(row)
            local size = compact and 19 or 22
            local boxX = valueRight - size
            local boxY = rowY + (rowHeight - 7 - size) / 2
            love.graphics.printf(self:settingValue(row), x + panelWidth - 265, rowY + (compact and 5 or 9), 170, "right")
            love.graphics.setColor(copyColor(checked and colors.green or colors.border, checked and 0.92 or 0.68))
            love.graphics.setLineWidth(2)
            love.graphics.rectangle("line", boxX, boxY, size, size, 4, 4)
            if checked then
                love.graphics.line(boxX + 4, boxY + size * 0.53, boxX + size * 0.43, boxY + size - 5, boxX + size - 4, boxY + 4)
            end
            love.graphics.setLineWidth(1)
        else
            love.graphics.printf(self:settingValue(row), x + panelWidth - 265, rowY + (compact and 5 or 9), 218, "right")
        end
        self:addMouseArea("settings_row", x + 14, rowY, panelWidth - 28, rowHeight - 7, {index = index})
        if row.kind ~= "binding" and row.kind ~= "action" then
            love.graphics.setFont(self.fonts.button)
            love.graphics.setColor(copyColor(selected and colors.green or colors.dim))
            love.graphics.printf("<", x + panelWidth - 294, rowY + (compact and 5 or 9), 24, "center")
            love.graphics.printf(">", x + panelWidth - 35, rowY + (compact and 5 or 9), 24, "center")
            self:addMouseArea("settings_adjust", x + panelWidth - 294, rowY, 28, rowHeight - 7, {index = index, direction = -1})
            self:addMouseArea("settings_adjust", x + panelWidth - 39, rowY, 28, rowHeight - 7, {index = index, direction = 1})
        end
    end

    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.green))
    if self.captureBinding then
        love.graphics.printf(self:t("msg_binding_prompt", self:t(rows[selectedRow].labelKey)), x, height - (compact and 65 or 82), panelWidth, "center")
    else
        love.graphics.printf(self.settingsMessage, x, height - (compact and 65 or 82), panelWidth, "center")
    end
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.printf(self:t("settings_footer"), x, height - 43, panelWidth, "center")
    self:addMouseArea("settings_back", x, height - 50, panelWidth, 28)
end

local branchColors = {
    ["KÖK"] = colors.green,
    DAYANIKLILIK = colors.red,
    ["ÇEVİKLİK"] = colors.gem,
    ["ENERJİ"] = colors.cyan,
    ["CEPHANELİK"] = colors.orange,
    ["ZİRVE"] = {1.00, 0.88, 0.35},
    ["YILDIZ"] = {0.72, 0.50, 1.00}
}

function Game:masteryPosition(node, graphWidth, height)
    local compact = height < 650
    local nodeWidth = compact and 28 or 34
    local nodeHeight = nodeWidth
    local top = compact and 124 or 132
    local bottom = compact and 47 or 58
    local step = (height - top - bottom - nodeHeight) / math.max(1, Progression.maxRow(self.progression) - 1)
    local x = 30 + node.x * (graphWidth - nodeWidth - 44)
    local y = top + (node.y - 1) * step
    return x, y, nodeWidth, nodeHeight
end

function Game:masteryIcon(node)
    if node.branch == "ZİRVE" or node.branch == "YILDIZ" then return "*" end
    if node.unlock then return node.unlock:sub(1, 1):upper() end
    local effects = node.effects or {}
    if effects.pulseDamage then return "P" end
    if effects.voltJumps or effects.voltDamage then return "V" end
    if effects.laserDamage or effects.laserWidth then return "L" end
    if effects.novaRadius or effects.novaDamage then return "N" end
    if effects.orbitSpeed or effects.orbitDamage then return "O" end
    if effects.discPierce or effects.discDamage then return "D" end
    if effects.meteorCount or effects.meteorDamage then return "M" end
    if effects.riftRadius or effects.riftDamage then return "R" end
    if effects.mineCount or effects.mineDamage then return "X" end
    if effects.ricochet then return "S" end
    if effects.deathShards then return "F" end
    if effects.maxHp or effects.armor or effects.heal then return "+" end
    if effects.speed or effects.pickup or effects.xp then return ">" end
    if effects.cooldown then return "T" end
    if effects.damage then return "A" end
    return "C"
end

function Game:drawMasteryLink(fromNode, toNode, graphWidth, height, completed)
    local x, y, nodeWidth, nodeHeight = self:masteryPosition(toNode, graphWidth, height)
    local rx, ry, requiredWidth, requiredHeight = self:masteryPosition(fromNode, graphWidth, height)
    local x1, y1 = rx + requiredWidth / 2, ry + requiredHeight / 2
    local x2, y2 = x + nodeWidth / 2, y + nodeHeight / 2
    local bend = math.max(18, math.abs(y2 - y1) * 0.35)
    local points = {}
    for index = 0, 18 do
        local t = index / 18
        local inverse = 1 - t
        points[#points + 1] = inverse ^ 3 * x1 + 3 * inverse ^ 2 * t * x1 + 3 * inverse * t ^ 2 * x2 + t ^ 3 * x2
        points[#points + 1] = inverse ^ 3 * y1 + 3 * inverse ^ 2 * t * (y1 + bend) + 3 * inverse * t ^ 2 * (y2 - bend) + t ^ 3 * y2
    end
    love.graphics.setColor(0.005, 0.012, 0.022, 0.78)
    love.graphics.setLineWidth(completed and 6 or 4)
    love.graphics.line(points)
    love.graphics.setColor(copyColor(completed and branchColors[toNode.branch] or colors.grid, completed and 0.62 or 0.55))
    love.graphics.setLineWidth(completed and 3 or 1.5)
    love.graphics.line(points)
end

function Game:drawMastery()
    local width, height = love.graphics.getDimensions()
    love.graphics.setColor(0.006, 0.014, 0.027, 0.73)
    love.graphics.rectangle("fill", 0, 0, width, height)
    local graphWidth = width * 0.73
    self:drawScreenTitle(self:t("mastery_kicker"), self:t("mastery_title"), self:t("mastery_subtitle"), 28, 15)
    self:badge(self:t("currency") .. "  " .. math.floor(self.progression.currency), graphWidth - 230, 28, 212, colors.green)

    love.graphics.setFont(self.fonts.tiny)
    local branchLabels = {
        {id = "DAYANIKLILIK", x = 0.06},
        {id = "ÇEVİKLİK", x = 0.22},
        {id = "ENERJİ", x = 0.52},
        {id = "CEPHANELİK", x = 0.78}
    }
    if self.progression.owned.synthesis then
        branchLabels[#branchLabels + 1] = {id = "YILDIZ", x = 0.52}
    end
    for _, branch in ipairs(branchLabels) do
        local color = branchColors[branch.id]
        local x = 30 + branch.x * (graphWidth - 88)
        love.graphics.setColor(copyColor(color, 0.055))
        love.graphics.rectangle("fill", x - 34, height * 0.16, 120, height * 0.74, 60, 60)
        love.graphics.setColor(copyColor(color, 0.28))
        love.graphics.printf(self:t(BRANCH_KEYS[branch.id]), x - 32, height * 0.16 + 8, 116, "center")
    end

    for _, node in ipairs(Progression.nodes) do
        if Progression.isVisible(self.progression, node) then
        for _, requiredId in ipairs(node.requires or {}) do
            local required = Progression.node(requiredId)
            if required and Progression.isVisible(self.progression, required) then
                self:drawMasteryLink(required, node, graphWidth, height, self.progression.owned[requiredId])
            end
        end
        end
    end
    love.graphics.setLineWidth(1)

    for _, entry in ipairs(Progression.visibleNodeEntries(self.progression)) do
        local index, node = entry.index, entry.node
        local x, y, nodeWidth, nodeHeight = self:masteryPosition(node, graphWidth, height)
        local selected = index == self.masterySelection
        local owned = self.progression.owned[node.id]
        local available = Progression.available(self.progression, node)
        local color = branchColors[node.branch] or colors.green
        local cx, cy = x + nodeWidth / 2, y + nodeHeight / 2
        if selected then
            love.graphics.setColor(copyColor(color, 0.13))
            love.graphics.circle("fill", cx, cy, nodeWidth * 0.92)
            love.graphics.setColor(copyColor(color, 0.20 + 0.08 * math.sin(self.visualTime * 4)))
            love.graphics.circle("line", cx, cy, nodeWidth * 1.18)
        end
        love.graphics.setColor(copyColor(color, owned and 0.30 or available and 0.18 or 0.055))
        love.graphics.circle("fill", cx, cy, nodeWidth * 0.50)
        love.graphics.setColor(0.010, 0.020, 0.036, 0.72)
        love.graphics.circle("fill", cx, cy, nodeWidth * 0.34)
        love.graphics.setColor(copyColor(selected and color or owned and color or colors.grid))
        love.graphics.setLineWidth(selected and 3 or owned and 2 or 1)
        love.graphics.circle("line", cx, cy, nodeWidth * 0.50)
        love.graphics.setLineWidth(1)
        love.graphics.setFont(self.fonts.small)
        love.graphics.setColor(copyColor(owned and color or colors.white))
        love.graphics.printf(self:masteryIcon(node), x - 2, y + nodeHeight * 0.23, nodeWidth + 4, "center")
        if selected or available or owned then
            love.graphics.setFont(self.fonts.tiny)
            love.graphics.setColor(copyColor(owned and color or available and colors.white or colors.dim, selected and 1 or 0.82))
            love.graphics.printf(owned and self:t("mastery_owned") or tostring(node.cost), x - 16, y + nodeHeight + 1, nodeWidth + 32, "center")
        end
        self:addMouseArea("mastery_node", x, y, nodeWidth, nodeHeight, index)
    end

    local panelX = graphWidth + 16
    local node = Progression.nodes[self.masterySelection]
    if not Progression.isVisible(self.progression, node) then
        local entries = Progression.visibleNodeEntries(self.progression)
        self.masterySelection = entries[1] and entries[1].index or 1
        node = Progression.nodes[self.masterySelection]
    end
    local available = Progression.available(self.progression, node)
    local color = branchColors[node.branch] or colors.green
    self:panel(panelX, 76, width - panelX - 19, height - 104, 12)
    love.graphics.setFont(self.fonts.normal)
    love.graphics.setColor(copyColor(color))
    love.graphics.printf(self:nodeBranch(node), panelX + 14, 96, width - panelX - 47, "left")
    love.graphics.setFont(self.fonts.medium)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(self:nodeName(node), panelX + 14, 128, width - panelX - 47, "left")
    love.graphics.setFont(self.fonts.normal)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.printf(self:nodeDescription(node), panelX + 14, 182, width - panelX - 47, "left")
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.print(self:t("mastery_cost", node.cost), panelX + 14, 253)
    love.graphics.print(self:t("mastery_balance", math.floor(self.progression.currency)), panelX + 14, 281)
    local visibleEntries = Progression.visibleNodeEntries(self.progression)
    love.graphics.print(self:t("mastery_progress", Progression.countOwned(self.progression, visibleEntries), #visibleEntries), panelX + 14, 309)
    love.graphics.setFont(self.fonts.small)
    if self.progression.owned[node.id] then
        love.graphics.setColor(copyColor(color))
        love.graphics.printf(self:t("mastery_node_owned"), panelX + 14, 348, width - panelX - 47, "left")
    elseif available then
        love.graphics.setColor(copyColor(colors.green))
        love.graphics.printf(self:t("mastery_buy"), panelX + 14, 348, width - panelX - 47, "left")
    else
        love.graphics.setColor(copyColor(colors.orange))
        love.graphics.printf(self:masteryUnavailableReason(node), panelX + 14, 348, width - panelX - 47, "left")
    end
    if height >= 650 then
        love.graphics.setColor(copyColor(colors.dim))
        love.graphics.printf(self:t("mastery_long_goal"), panelX + 14, height - 184, width - panelX - 47, "left")
    end
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.printf(self.masteryMessage, panelX + 14, height - 96, width - panelX - 47, "left")
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(self:t("mastery_footer"), 25, height - 35, graphWidth, "left")
    self:addMouseArea("mastery_buy", panelX + 10, 336, width - panelX - 35, 45)
    self:addMouseArea("mastery_back", 20, height - 43, graphWidth, 32)
end

function Game:drawHelp()
    local width, height = love.graphics.getDimensions()
    local x = width * 0.12
    self:drawScreenTitle(self:t("help_kicker"), self:t("help_title"), self:t("help_subtitle"), x, height * 0.105)
    self:panel(x - 18, height * 0.275, width * 0.76, height * 0.58, 16)
    local lines = {
        self:t("help_move", self:keyName(self.settings.bindings.up), self:keyName(self.settings.bindings.left), self:keyName(self.settings.bindings.down), self:keyName(self.settings.bindings.right)),
        self:t("help_skills", self:keyName(self.settings.bindings.skills)),
        self:t("help_pause", self:keyName(self.settings.bindings.pause)),
        self:t("help_fullscreen", self:keyName(self.settings.bindings.fullscreen)),
        self:t("help_menu"),
        "",
        self:t("help_auto"),
        self:t("help_level"),
        self:t("help_mastery"),
        self:t("help_loot")
    }
    love.graphics.setFont(self.fonts.normal)
    for index, line in ipairs(lines) do
        love.graphics.setColor(copyColor(index <= 5 and colors.white or colors.dim))
        love.graphics.print(line, x + 18, height * 0.286 + index * 34)
    end
    if self.debugMode then
        love.graphics.setColor(copyColor(colors.cyan))
        love.graphics.print(self:t("help_debug"), x + 18, height - 91)
    end
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.print(self:t("help_back"), x, height - 35)
    self:addMouseArea("help_back", x - 8, height - 45, 230, 34)
end

function Game:drawPause()
    local width, height = love.graphics.getDimensions()
    self:overlay()
    local panelWidth, panelHeight = 392, 354
    local x, y = width / 2 - panelWidth / 2, height / 2 - panelHeight / 2
    self:panel(x, y, panelWidth, panelHeight, 18)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.printf(self:t("pause_kicker"), x, y + 26, panelWidth, "center")
    love.graphics.setFont(self.fonts.display)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(self:t("pause_title"), x, y + 49, panelWidth, "center")
    for index, item in ipairs(self.pauseItems) do
        local buttonY = y + 142 + (index - 1) * 48
        local selected = index == self.pauseSelection
        self:drawButton(item, x + 34, buttonY, panelWidth - 68, 40, selected)
        self:addMouseArea("pause", x + 30, buttonY - 4, panelWidth - 60, 44, index)
    end
end

function Game:drawTreeList(x, y, width, compact)
    love.graphics.setFont(self.fonts.small)
    local rowHeight = compact and 28 or 34
    for _, id in ipairs(Skills.order) do
        local definition = Skills.definitions[id]
        local level = Skills.level(self.tree, id)
        local filled = level > 0
        love.graphics.setColor(copyColor(definition.color, filled and 0.18 or 0.045))
        love.graphics.rectangle("fill", x, y, width, rowHeight - 5, 5, 5)
        love.graphics.setColor(copyColor(filled and definition.color or colors.dim))
        local text = filled
            and (self:skillName(id, level) .. "  " .. self:t("level_abbr") .. level)
            or (self:skillName(id, 0) .. "  " .. self:t("locked"))
        love.graphics.print(text, x + 9, y + 6)
        if filled then
            for marker = 1, definition.max do
                love.graphics.setColor(copyColor(marker <= level and definition.color or colors.grid))
                love.graphics.rectangle("fill", x + width - 71 + marker * 7, y + 11, 5, 8, 1, 1)
            end
        end
        y = y + rowHeight
    end
end

function Game:drawTreeOverlay()
    local width, height = love.graphics.getDimensions()
    self:overlay()
    self:drawScreenTitle(self:t("tree_kicker"), self:t("tree_title"), self:t("tree_subtitle"), width * 0.08, height * 0.065)
    local columnWidth = math.min(380, width * 0.36)
    local panelY = height * 0.20 - 38
    local panelHeight = height - panelY - 47
    self:panel(width * 0.08 - 15, panelY, columnWidth + 30, panelHeight, 14)
    self:panel(width * 0.52 - 15, panelY, columnWidth + 30, panelHeight, 14)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.print(self:t("tree_active"), width * 0.08, height * 0.20 - 18)
    love.graphics.print(self:t("tree_passive"), width * 0.52, height * 0.20 - 18)
    local activeY, passiveY = height * 0.20 + 13, height * 0.20 + 13
    local activeCount = #Skills.owned(self.tree, "active")
    local passiveCount = #Skills.owned(self.tree, "passive")
    for _, id in ipairs(Skills.order) do
        local definition = Skills.definitions[id]
        if definition.kind == "active" and Skills.level(self.tree, id) == 0 then activeCount = activeCount + 1 end
        if definition.kind == "passive" and Skills.level(self.tree, id) == 0 then passiveCount = passiveCount + 1 end
    end
    local rowHeight = math.min(54, (height - 57 - activeY) / math.max(activeCount, passiveCount))
    love.graphics.setFont(self.fonts.small)
    for _, id in ipairs(Skills.order) do
        local definition = Skills.definitions[id]
        local level = Skills.level(self.tree, id)
        local x = definition.kind == "active" and width * 0.08 or width * 0.52
        local y = definition.kind == "active" and activeY or passiveY
        love.graphics.setColor(copyColor(definition.color, level > 0 and 0.17 or 0.04))
        love.graphics.rectangle("fill", x, y, columnWidth, rowHeight - 7, 7, 7)
        love.graphics.setColor(copyColor(level > 0 and definition.color or colors.dim))
        love.graphics.print(level > 0
            and (self:skillName(id, level) .. "  " .. self:t("level_abbr") .. level)
            or (self:skillName(id, 0) .. "  " .. self:t("locked")), x + 12, y + 7)
        love.graphics.setColor(copyColor(colors.dim))
        local lockedText = definition.requiresNode and not self.unlocks[definition.requiresNode]
            and self:t("tree_unlock_mastery") or self:t(definition.kind == "active" and "kind_active" or "kind_passive")
        if rowHeight >= 43 then
            love.graphics.print(level > 0 and self:skillDescription(id, level) or lockedText, x + 12, y + 25)
        end
        if definition.kind == "active" then activeY = activeY + rowHeight else passiveY = passiveY + rowHeight end
    end
    love.graphics.setColor(copyColor(colors.green))
    love.graphics.print(self:t("tree_return"), width * 0.08, height - 35)
    self:addMouseArea("tree_close", width * 0.08 - 8, height - 44, 230, 34)
end

function Game:drawCardSkillIcon(card, x, y, size)
    local id = card.id
    local color = card.color or colors.green
    local time = self.visualTime + (card.level or 1) * 0.31
    local pulse = 1 + math.sin(time * 4.4) * 0.08
    local rotation = time * 1.35
    local radius = size * 0.5

    love.graphics.setColor(copyColor(color, 0.13))
    love.graphics.circle("fill", x, y, radius * 1.05 * pulse)
    love.graphics.setColor(copyColor(color, 0.34))
    love.graphics.setLineWidth(2)
    love.graphics.circle("line", x, y, radius * (0.86 + math.sin(time * 2.1) * 0.06))

    if id == "pulse" then
        love.graphics.setColor(copyColor(color, 0.92))
        love.graphics.circle("fill", x, y, radius * 0.23 * pulse)
        love.graphics.setLineWidth(3)
        for index = 1, 6 do
            local angle = rotation + index * math.pi / 3
            love.graphics.line(x + math.cos(angle) * radius * 0.38, y + math.sin(angle) * radius * 0.38,
                x + math.cos(angle) * radius * 0.80, y + math.sin(angle) * radius * 0.80)
        end
    elseif id == "volt" or id == "lightning" then
        love.graphics.setColor(copyColor(color, 0.95))
        love.graphics.setLineWidth(4)
        local zig = {
            x - radius * 0.38, y - radius * 0.55,
            x + radius * 0.02, y - radius * 0.10,
            x - radius * 0.10, y - radius * 0.10,
            x + radius * 0.34, y + radius * 0.54
        }
        love.graphics.line(zig)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", x + math.sin(time * 8) * 4, y, radius * 0.63)
    elseif id == "laser" then
        love.graphics.setColor(copyColor(color, 0.32))
        love.graphics.setLineWidth(9)
        love.graphics.line(x - radius * 0.82, y + radius * 0.28, x + radius * 0.82, y - radius * 0.28)
        love.graphics.setColor(1, 0.95, 0.98, 0.90)
        love.graphics.setLineWidth(3)
        love.graphics.line(x - radius * 0.78, y + radius * 0.26, x + radius * 0.78, y - radius * 0.26)
    elseif id == "orbit" then
        love.graphics.setColor(copyColor(color, 0.70))
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", x, y, radius * 0.66)
        for index = 1, 4 do
            local angle = rotation * 1.4 + index * math.pi * 2 / 4
            love.graphics.circle("fill", x + math.cos(angle) * radius * 0.66, y + math.sin(angle) * radius * 0.66, radius * 0.12)
        end
    elseif id == "nova" then
        love.graphics.setColor(copyColor(color, 0.78))
        love.graphics.circle("fill", x, y, radius * 0.26)
        love.graphics.setLineWidth(3)
        for index = 1, 3 do
            love.graphics.circle("line", x, y, radius * (0.30 + index * 0.17 + math.sin(time * 3 + index) * 0.03))
        end
    elseif id == "needle" then
        love.graphics.setColor(copyColor(color, 0.92))
        love.graphics.push()
        love.graphics.translate(x, y)
        love.graphics.rotate(-0.72 + math.sin(time * 3) * 0.14)
        love.graphics.polygon("fill", -radius * 0.12, radius * 0.56, radius * 0.12, radius * 0.56, radius * 0.05, -radius * 0.70, -radius * 0.05, -radius * 0.70)
        love.graphics.pop()
    elseif id == "disc" then
        love.graphics.setColor(copyColor(color, 0.86))
        Util.drawPolygon("hexagon", x, y, radius * 0.50 * pulse, rotation)
        love.graphics.setColor(1.00, 0.95, 0.72, 0.78)
        Util.drawOutlinedPolygon("hexagon", x, y, radius * 0.50 * pulse, rotation, 2)
    elseif id == "cryo" then
        love.graphics.setColor(copyColor(color, 0.82))
        love.graphics.setLineWidth(3)
        for index = 1, 6 do
            local angle = index * math.pi / 3 + math.sin(time) * 0.08
            love.graphics.line(x, y, x + math.cos(angle) * radius * 0.66, y + math.sin(angle) * radius * 0.66)
        end
        love.graphics.circle("line", x, y, radius * 0.36)
    elseif id == "meteor" then
        love.graphics.setColor(copyColor(color, 0.35))
        love.graphics.setLineWidth(6)
        love.graphics.line(x - radius * 0.50, y - radius * 0.58, x + radius * 0.18, y + radius * 0.08)
        love.graphics.setColor(copyColor(color, 0.92))
        love.graphics.circle("fill", x + radius * 0.20, y + radius * 0.13, radius * 0.26 * pulse)
    elseif id == "rift" then
        love.graphics.setColor(copyColor(color, 0.85))
        love.graphics.setLineWidth(3)
        for index = 1, 4 do
            local arcRadius = radius * (0.18 + index * 0.12)
            love.graphics.arc("line", "open", x, y, arcRadius, rotation + index * 0.8, rotation + index * 0.8 + math.pi * 1.1)
        end
        love.graphics.circle("fill", x, y, radius * 0.12 * pulse)
    elseif id == "mine" then
        love.graphics.setColor(copyColor(color, 0.88))
        Util.drawPolygon("diamond", x, y, radius * 0.38 * pulse, rotation * 0.55)
        love.graphics.setLineWidth(2)
        love.graphics.circle("line", x, y, radius * (0.58 + math.sin(time * 5) * 0.07))
    elseif id == "vigor" or id == "regen" or id == "restore" or id == "overdrive_vitality" then
        love.graphics.setColor(copyColor(color, 0.90))
        love.graphics.rectangle("fill", x - radius * 0.14, y - radius * 0.58, radius * 0.28, radius * 1.16, 4, 4)
        love.graphics.rectangle("fill", x - radius * 0.58, y - radius * 0.14, radius * 1.16, radius * 0.28, 4, 4)
        if id == "regen" then
            love.graphics.setLineWidth(2)
            love.graphics.arc("line", "open", x, y, radius * 0.76, rotation, rotation + math.pi * 1.35)
        end
    elseif id == "stride" then
        love.graphics.setColor(copyColor(color, 0.90))
        love.graphics.setLineWidth(3)
        for index = 1, 3 do
            local offset = (index - 2) * radius * 0.22
            love.graphics.line(x - radius * 0.55, y + offset, x + radius * 0.42, y + offset - radius * 0.18)
            love.graphics.line(x + radius * 0.42, y + offset - radius * 0.18, x + radius * 0.18, y + offset - radius * 0.38)
        end
    elseif id == "focus" then
        love.graphics.setColor(copyColor(color, 0.86))
        love.graphics.setLineWidth(3)
        love.graphics.circle("line", x, y, radius * 0.58)
        love.graphics.circle("line", x, y, radius * 0.25)
        love.graphics.line(x - radius * 0.74, y, x + radius * 0.74, y)
        love.graphics.line(x, y - radius * 0.74, x, y + radius * 0.74)
    elseif id == "guard" then
        love.graphics.setColor(copyColor(color, 0.82))
        love.graphics.push()
        love.graphics.translate(x, y + radius * 0.03)
        love.graphics.rotate(math.sin(time * 2) * 0.08)
        love.graphics.polygon("fill", 0, -radius * 0.62, radius * 0.46, -radius * 0.30, radius * 0.34, radius * 0.46, 0, radius * 0.68, -radius * 0.34, radius * 0.46, -radius * 0.46, -radius * 0.30)
        love.graphics.pop()
    elseif id == "thorns" then
        love.graphics.setColor(copyColor(color, 0.88))
        for index = 1, 8 do
            local angle = rotation * 0.35 + index * math.pi / 4
            love.graphics.polygon("fill",
                x + math.cos(angle) * radius * 0.22, y + math.sin(angle) * radius * 0.22,
                x + math.cos(angle - 0.13) * radius * 0.78, y + math.sin(angle - 0.13) * radius * 0.78,
                x + math.cos(angle + 0.13) * radius * 0.78, y + math.sin(angle + 0.13) * radius * 0.78)
        end
    elseif id == "fortune" then
        love.graphics.setColor(copyColor(color, 0.90))
        Util.drawPolygon("diamond", x, y, radius * 0.46 * pulse, rotation * 0.45)
        love.graphics.setColor(1, 1, 1, 0.50)
        love.graphics.circle("fill", x + radius * 0.15, y - radius * 0.18, radius * 0.08)
    else
        love.graphics.setColor(copyColor(color, 0.88))
        love.graphics.circle("fill", x, y, radius * 0.38 * pulse)
    end

    love.graphics.setLineWidth(1)
end

function Game:drawCards()
    local width, height = love.graphics.getDimensions()
    self:overlay()
    local accent = self.cardDebug and colors.cyan or colors.green
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(accent))
    love.graphics.printf(self:t(self.cardDebug and "card_debug_kicker" or "card_level_kicker"), 0, 38, width, "center")
    love.graphics.setFont(self.fonts.display)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(self:t(self.cardDebug and "card_debug_title" or "card_level_title"), 0, 62, width, "center")
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.dim))
    local instructions = self:t(self.cardDebug and "card_debug_instructions" or "card_level_instructions")
    love.graphics.printf(instructions, 0, 118, width, "center")

    local panelWidth = self.cardDebug and math.min(255, width * 0.23) or 0
    local cardAreaWidth = width - panelWidth - 64
    local gap = 15
    local cardWidth = math.min(267, (cardAreaWidth - gap * 2) / 3)
    local totalWidth = cardWidth * #self.cards + gap * (#self.cards - 1)
    local startX = 32 + (cardAreaWidth - totalWidth) / 2
    local y = height * 0.255
    for index, card in ipairs(self.cards) do
        local x = startX + (index - 1) * (cardWidth + gap)
        local selected = self.debugFocus == "cards" and index == self.cardSelection
        if selected then
            love.graphics.setColor(copyColor(card.color, 0.09))
            love.graphics.rectangle("fill", x - 7, y - 7, cardWidth + 14, 302, 17, 17)
        end
        self:panel(x, y, cardWidth, 288, 13, colors.panelRaised)
        love.graphics.setColor(copyColor(card.color, selected and 0.20 or 0.10))
        love.graphics.rectangle("fill", x, y, cardWidth, 68, 13, 13)
        love.graphics.setColor(copyColor(selected and card.color or colors.grid))
        love.graphics.setLineWidth(selected and 3 or 2)
        love.graphics.rectangle("line", x, y, cardWidth, 288, 13, 13)
        love.graphics.setLineWidth(1)
        love.graphics.setColor(copyColor(card.color, 0.20))
        love.graphics.circle("fill", x + cardWidth - 42, y + 39, 21)
        self:drawCardSkillIcon(card, x + cardWidth * 0.52, y + 36, math.min(52, cardWidth * 0.25))
        love.graphics.setColor(copyColor(card.color))
        love.graphics.setFont(self.fonts.button)
        love.graphics.printf(tostring(card.level), x + cardWidth - 62, y + 27, 40, "center")
        love.graphics.setFont(self.fonts.small)
        love.graphics.setColor(copyColor(card.color))
        love.graphics.print(self:t(card.kind == "active" and "kind_active" or "kind_passive"), x + 17, y + 25)
        love.graphics.setFont(self.fonts.button)
        love.graphics.setColor(copyColor(colors.white))
        love.graphics.printf(card.label, x + 18, y + 93, cardWidth - 36, "left")
        love.graphics.setFont(self.fonts.small)
        love.graphics.setColor(copyColor(colors.dim))
        love.graphics.printf(card.description, x + 18, y + 152, cardWidth - 36, "left")
        if selected then
            love.graphics.setColor(copyColor(card.color))
            love.graphics.printf(self:t("card_select"), x + 18, y + 246, cardWidth - 36, "center")
        end
        self:addMouseArea("card", x, y, cardWidth, 288, index)
    end
    if self.cardDebug then
        local x = width - panelWidth - 24
        love.graphics.setFont(self.fonts.normal)
        love.graphics.setColor(copyColor(self.debugFocus == "active" and colors.cyan or colors.white))
        love.graphics.print(self:t("card_active_title"), x, y - 34)
        local active = Skills.owned(self.tree, "active")
        local rowHeight = 33
        love.graphics.setFont(self.fonts.small)
        for index, skill in ipairs(active) do
            local selected = self.debugFocus == "active" and index == self.activeSelection
            love.graphics.setColor(copyColor(skill.definition.color, selected and 0.24 or 0.10))
            love.graphics.rectangle("fill", x, y + (index - 1) * rowHeight, panelWidth, rowHeight - 5, 5, 5)
            love.graphics.setColor(copyColor(selected and skill.definition.color or colors.white))
            love.graphics.print((selected and "> " or "") .. self:skillName(skill.id, skill.level) .. " " .. self:t("level_abbr") .. skill.level, x + 9, y + 6 + (index - 1) * rowHeight)
            self:addMouseArea("debug_active", x, y + (index - 1) * rowHeight, panelWidth, rowHeight - 5, index)
        end
        love.graphics.setColor(copyColor(colors.dim))
        love.graphics.printf(self:t("card_pulse_locked"), x, y + #active * rowHeight + 9, panelWidth, "left")
    else
        love.graphics.setFont(self.fonts.small)
        love.graphics.setColor(copyColor(colors.dim))
        love.graphics.printf(self:t("card_footer"), 30, height - 41, width - 60, "center")
    end
end

function Game:drawGameOver()
    local width, height = love.graphics.getDimensions()
    self:overlay()
    local panelWidth, panelHeight = 602, 442
    local x, y = width / 2 - panelWidth / 2, height / 2 - panelHeight / 2
    self:panel(x, y, panelWidth, panelHeight, 20)
    self:glow(width / 2, y + 52, 44, colors.red, 0.035)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(colors.red))
    love.graphics.printf(self:t("gameover_kicker"), x, y + 34, panelWidth, "center")
    love.graphics.setFont(self.fonts.display)
    love.graphics.setColor(copyColor(colors.red))
    love.graphics.printf(self:t("gameover_title"), x, y + 56, panelWidth, "center")
    self:panel(x + 42, y + 129, panelWidth - 84, 79, 12, colors.panelRaised)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(colors.dim))
    love.graphics.printf(self:t("gameover_duration"), x + 52, y + 145, 115, "center")
    love.graphics.printf(self:t("hud_level"), x + 175, y + 145, 115, "center")
    love.graphics.printf(self:t("hud_score"), x + 298, y + 145, 115, "center")
    love.graphics.printf(self:t("gameover_kills"), x + 421, y + 145, 115, "center")
    love.graphics.setFont(self.fonts.normal)
    love.graphics.setColor(copyColor(colors.white))
    love.graphics.printf(Util.formatTime(self.elapsed), x + 52, y + 170, 115, "center")
    love.graphics.printf(tostring(self.level), x + 175, y + 170, 115, "center")
    love.graphics.printf(tostring(self.score), x + 298, y + 170, 115, "center")
    love.graphics.printf(tostring(self.kills), x + 421, y + 170, 115, "center")
    self:badge(self:t("gameover_reward", self.runReward, math.floor(self.progression.currency)), x + 132, y + 222, 338, colors.green)
    for index, item in ipairs(self.overItems) do
        local buttonY = y + 272 + (index - 1) * 48
        local selected = index == self.overSelection
        self:drawButton(item, x + 134, buttonY, 334, 40, selected)
        self:addMouseArea("gameover", x + 130, buttonY - 4, 342, 44, index)
    end
end

function Game:drawDebug()
    local width, height = love.graphics.getDimensions()
    local counts = {
        triangle = 0, square = 0, diamond = 0, boss = 0, turret = 0, brute = 0, titan = 0,
        splitter = 0, shard = 0, spawnling = 0
    }
    local threat, hp = 0, 0
    for _, enemy in ipairs(self.enemies) do
        counts[enemy.kind] = (counts[enemy.kind] or 0) + 1
        threat = threat + enemy.power
        hp = hp + enemy.hp
    end
    local lines = {
        string.format("DEBUG   FPS %d   dt %.2fms", love.timer.getFPS(), self.lastDt * 1000),
        string.format("süre %s   zorluk %.2f   baskı %.2f   skor %d", Util.formatTime(self.elapsed), self:difficulty(), self:latePressure(), self.score),
        string.format("düşman %d   toplam HP %.0f   güç %.1f", #self.enemies, hp, threat),
        string.format("üçgen %d  kare %d  elmas %d  boss %d  turret %d", counts.triangle, counts.square, counts.diamond, counts.boss, counts.turret),
        string.format("ağır %d  titan %d  sahadaki can %d/%d", counts.brute, counts.titan, countPickups(self.pickups, "health"), MAX_HEALTH_PICKUPS),
        string.format("bölünen %d  parça %d  yavru %d", counts.splitter, counts.shard, counts.spawnling),
        string.format("mermi D:%d  O:%d   xp:%d  loot:%d  efekt:%d", #self.hostileProjectiles, #self.projectiles, #self.gems, #self.pickups, #self.effects),
        string.format("aşırı yük  hasar:%d  tempo:%d  can:%d",
            math.floor(self.overdrive.damage / OVERDRIVE_DAMAGE_STEP + 0.5), math.floor(self.overdrive.haste / OVERDRIVE_HASTE_STEP + 0.5), self.overdrive.vitality),
        "CTRL+SPACE: kart/aktif yönetimi"
    }
    love.graphics.setFont(self.fonts.tiny)
    local panelWidth, panelHeight = 350, #lines * 19 + 17
    local x, y = width - panelWidth - 12, height - panelHeight - 12
    self:panel(x, y, panelWidth, panelHeight, 9)
    love.graphics.setColor(copyColor(colors.cyan))
    love.graphics.rectangle("line", x, y, panelWidth, panelHeight, 9, 9)
    for index, line in ipairs(lines) do
        love.graphics.setColor(copyColor(index == 1 and colors.cyan or colors.white))
        love.graphics.print(line, x + 12, y + 8 + index * 19 - 19)
    end
end

return Game
