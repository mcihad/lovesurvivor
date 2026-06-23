local defaults = require("data.enemies")

local EnemyCatalog = {}
EnemyCatalog.__index = EnemyCatalog

EnemyCatalog.saveFile = "enemy_designs.lua"
EnemyCatalog.shapes = {"triangle", "square", "diamond", "hexagon", "octagon", "circle", "custom"}
EnemyCatalog.movements = {"chase", "dash", "static"}
EnemyCatalog.spawnModes = {"wave", "event", "child"}

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do
        result[key] = copy(item)
    end
    return result
end

local function clamp(value, low, high, fallback)
    return math.max(low, math.min(high, tonumber(value) or fallback or low))
end

local function oneOf(value, options, fallback)
    for _, option in ipairs(options) do
        if value == option then return value end
    end
    return fallback or options[1]
end

local function color(value, fallback)
    value = type(value) == "table" and value or fallback
    return {
        clamp(value and value[1], 0, 1, fallback[1]),
        clamp(value and value[2], 0, 1, fallback[2]),
        clamp(value and value[3], 0, 1, fallback[3])
    }
end

local function integer(value, low, high, fallback)
    return math.floor(clamp(value, low, high, fallback) + 0.5)
end

local function rounded(value)
    return math.floor(value + 0.5)
end

local function generator(seed)
    if seed and type(seed) ~= "number" then return seed end
    return love.math.newRandomGenerator(seed or love.math.random(1, 2147483646))
end

local function between(random, low, high)
    return low + (high - low) * random:random()
end

local palettes = {
    {0.30, 0.86, 0.72},
    {0.98, 0.43, 0.31},
    {0.74, 0.40, 0.96},
    {0.96, 0.72, 0.26},
    {0.28, 0.66, 0.98},
    {0.94, 0.33, 0.57}
}

local archetypes = {
    {name = "Runner", hp = 0.56, speed = 1.48, damage = 0.88, radius = 0.78, movement = "dash"},
    {name = "Brute", hp = 1.62, speed = 0.62, damage = 1.34, radius = 1.34, movement = "chase"},
    {name = "Hunter", hp = 0.92, speed = 1.18, damage = 1.06, radius = 0.94, movement = "chase"},
    {name = "Gunner", hp = 0.82, speed = 0.82, damage = 0.88, radius = 0.98, movement = "static", ranged = true},
    {name = "Juggernaut", hp = 2.10, speed = 0.52, damage = 1.56, radius = 1.58, movement = "chase", elite = true}
}

local function customPoints(value)
    local result = {}
    for _, point in ipairs(type(value) == "table" and value or {}) do
        if type(point) == "table" and #result < 64 then
            result[#result + 1] = {
                x = clamp(point.x or point[1], -1, 1, 0),
                y = clamp(point.y or point[2], -1, 1, 0)
            }
        end
    end
    return result
end

function EnemyCatalog.randomShape(seed, pointCount)
    local random = generator(seed)
    local count = integer(pointCount or random:random(7, 13), 5, 24, 9)
    local harmonic = random:random(2, 5)
    local phase = between(random, 0, math.pi * 2)
    local wobble = between(random, 0.10, 0.24)
    local points = {}
    for index = 1, count do
        local angle = -math.pi / 2 + (index - 1) * math.pi * 2 / count
        local noise = between(random, -0.10, 0.10)
        local radius = clamp(0.78 + math.sin(angle * harmonic + phase) * wobble + noise, 0.46, 0.98)
        points[#points + 1] = {
            x = math.cos(angle) * radius,
            y = math.sin(angle) * radius
        }
    end
    return points
end

function EnemyCatalog.threatRating(template)
    local hp = tonumber(template.hp) or 1
    local radius = tonumber(template.r) or 6
    local speed = tonumber(template.speed) or 0
    local damage = tonumber(template.damage) or 0
    local durability = hp / 58 + radius / 15 + (template.elite and 5 or 0)
    local pressure = damage / 6 + speed / 92
    local ranged = 0
    if template.ranged then
        local interval = math.max(0.1, tonumber(template.shotInterval) or 2)
        local count = tonumber(template.projectileCount) or 1
        local multiplier = tonumber(template.projectileDamage) or 0.8
        ranged = count * multiplier * damage / interval / 9 + (tonumber(template.projectileSpeed) or 140) / 260
    end
    local support = (tonumber(template.splitCount) or 0) * 0.48 + (tonumber(template.summonCount) or 0) * 0.72
    return math.max(1, durability * 0.60 + pressure * 0.84 + ranged + support)
end

function EnemyCatalog.recommendedLevel(template)
    return integer(EnemyCatalog.threatRating(template) * 0.86, 1, 200, 1)
end

local function normalize(template, fallback)
    fallback = fallback or {}
    local result = copy(fallback)
    for key, value in pairs(template or {}) do result[key] = copy(value) end
    result.id = tostring(result.id or ""):gsub("[^%w_%-]", "_"):sub(1, 40)
    if result.id == "" then return nil end
    result.name = tostring(result.name or result.id):sub(1, 48)
    result.enabled = result.enabled ~= false
    result.custom = result.custom == true
    result.shape = oneOf(result.shape, EnemyCatalog.shapes, "circle")
    result.customPoints = customPoints(result.customPoints)
    result.color = color(result.color, {0.92, 0.30, 0.42})
    result.r = integer(result.r, 6, 110, 16)
    result.hp = clamp(result.hp, 1, 10000, 30)
    result.speed = clamp(result.speed, 0, 420, 80)
    result.damage = clamp(result.damage, 0, 250, 12)
    result.xp = clamp(result.xp, 0, 1000, 2)
    result.score = clamp(result.score, 0, 100000, result.xp * 12)
    result.power = clamp(result.power, 0, 500, 1)
    result.elite = result.elite == true
    result.gemCount = integer(result.gemCount, 0, 50, math.max(1, math.min(12, result.xp)))
    result.noPickupDrops = result.noPickupDrops == true
    result.movement = oneOf(result.movement, EnemyCatalog.movements, "chase")
    result.spawnMode = oneOf(result.spawnMode, EnemyCatalog.spawnModes, "wave")
    result.minLevel = integer(result.minLevel, 1, 200, 1)
    result.minTime = clamp(result.minTime, 0, 3600, 0)
    result.spawnWeight = clamp(result.spawnWeight, 0, 1000, 10)
    result.firstSpawn = clamp(result.firstSpawn, 0, 3600, 60)
    result.spawnInterval = clamp(result.spawnInterval, 1, 1200, 60)
    result.minSpawnInterval = clamp(result.minSpawnInterval, 1, result.spawnInterval, math.min(30, result.spawnInterval))
    result.intervalDecay = clamp(result.intervalDecay, 0, 2, 0)
    result.spawnDistance = clamp(result.spawnDistance, 0, 1600, 0)
    result.ranged = result.ranged == true
    result.shotInterval = clamp(result.shotInterval, 0.1, 60, 2)
    result.shotVariance = clamp(result.shotVariance, 0, 10, 0.4)
    result.projectileSpeed = clamp(result.projectileSpeed, 10, 800, 140)
    result.projectileRadius = clamp(result.projectileRadius, 2, 40, 7)
    result.projectileDamage = clamp(result.projectileDamage, 0, 5, 0.8)
    result.projectileColor = color(result.projectileColor, result.color)
    result.projectileCount = integer(result.projectileCount, 1, 12, 1)
    result.projectileSpread = clamp(result.projectileSpread, 0, 2, 0)
    result.shotPitch = clamp(result.shotPitch, 0.1, 3, 1)
    result.splitKind = result.splitKind ~= "" and result.splitKind or nil
    result.splitCount = integer(result.splitCount, 0, 16, 0)
    result.summonKind = result.summonKind ~= "" and result.summonKind or nil
    result.summonCount = integer(result.summonCount, 0, 20, 0)
    result.summonInterval = clamp(result.summonInterval, 0.5, 120, 8)
    return result
end

local function serialize(value, indent)
    indent = indent or ""
    local valueType = type(value)
    if valueType == "string" then return string.format("%q", value) end
    if valueType == "number" or valueType == "boolean" then return tostring(value) end
    if valueType ~= "table" then return "nil" end
    local lines = {"{"}
    local nextIndent = indent .. "    "
    local numeric = true
    for key in pairs(value) do
        if type(key) ~= "number" then numeric = false break end
    end
    if numeric then
        for _, item in ipairs(value) do
            lines[#lines + 1] = nextIndent .. serialize(item, nextIndent) .. ","
        end
    else
        local keys = {}
        for key in pairs(value) do keys[#keys + 1] = key end
        table.sort(keys)
        for _, key in ipairs(keys) do
            lines[#lines + 1] = nextIndent .. "[" .. serialize(key) .. "] = " .. serialize(value[key], nextIndent) .. ","
        end
    end
    lines[#lines + 1] = indent .. "}"
    return table.concat(lines, "\n")
end

local function loadSaved()
    if not love.filesystem.getInfo(EnemyCatalog.saveFile) then return nil end
    local chunk, message = love.filesystem.load(EnemyCatalog.saveFile)
    if not chunk then return nil, message end
    local ok, saved = pcall(chunk)
    if not ok or type(saved) ~= "table" then return nil, tostring(saved) end
    return saved
end

function EnemyCatalog.load()
    local self = setmetatable({templates = {}, blueprints = {}, loadMessage = ""}, EnemyCatalog)
    local saved, message = loadSaved()
    local savedById = {}
    for _, template in ipairs(saved or {}) do
        if type(template) == "table" and template.id then savedById[template.id] = template end
    end
    for _, template in ipairs(defaults) do
        self.templates[#self.templates + 1] = normalize(savedById[template.id] or template, template)
        savedById[template.id] = nil
    end
    for _, template in pairs(savedById) do
        template.custom = true
        local normalized = normalize(template)
        if normalized then self.templates[#self.templates + 1] = normalized end
    end
    self.loadMessage = message and ("Enemy file ignored: " .. message) or ""
    self:index()
    return self
end

function EnemyCatalog:index()
    self.blueprints = {}
    for _, template in ipairs(self.templates) do
        self.blueprints[template.id] = template
    end
    for _, template in ipairs(self.templates) do
        if template.splitKind and not self.blueprints[template.splitKind] then
            template.splitKind = nil
            template.splitCount = 0
        end
        if template.summonKind and not self.blueprints[template.summonKind] then
            template.summonKind = nil
            template.summonCount = 0
        end
    end
end

function EnemyCatalog:save()
    self:index()
    local ok, message = love.filesystem.write(self.saveFile, "return " .. serialize(self.templates) .. "\n")
    return ok, message
end

function EnemyCatalog:reset()
    self.templates = {}
    for _, template in ipairs(defaults) do
        self.templates[#self.templates + 1] = normalize(template)
    end
    self:index()
end

function EnemyCatalog:newId()
    local number = 1
    while self.blueprints[string.format("custom_%02d", number)] do number = number + 1 end
    return string.format("custom_%02d", number)
end

function EnemyCatalog:add()
    local template = normalize({
        id = self:newId(), name = "New Enemy", custom = true, color = {0.24, 0.82, 0.70},
        hp = 80, speed = 75, damage = 15, xp = 5, score = 60, power = 3, gemCount = 2,
        movement = "chase", spawnMode = "wave", minLevel = 2, minTime = 25, spawnWeight = 12
    })
    self.templates[#self.templates + 1] = template
    self:index()
    return template
end

function EnemyCatalog:randomize(template, seed)
    local random = generator(seed)
    local archetype = archetypes[random:random(1, #archetypes)]
    local tier = between(random, 0.08, 1)
    local palette = palettes[random:random(1, #palettes)]
    local ranged = archetype.ranged or (archetype.name ~= "Runner" and random:random() < 0.16 + tier * 0.16)
    local elite = archetype.elite or tier > 0.86
    local baseHealth = 44 + 1420 * tier ^ 2.08
    local baseDamage = 8 + 47 * tier ^ 1.34
    local baseRadius = 12 + 29 * tier

    template.name = archetype.name .. " " .. tostring(random:random(10, 99))
    template.custom = true
    template.shape = "custom"
    template.customPoints = EnemyCatalog.randomShape(random, rounded(7 + tier * 6))
    template.color = {
        clamp(palette[1] + between(random, -0.08, 0.08), 0, 1),
        clamp(palette[2] + between(random, -0.08, 0.08), 0, 1),
        clamp(palette[3] + between(random, -0.08, 0.08), 0, 1)
    }
    template.projectileColor = copy(template.color)
    template.hp = rounded(baseHealth * archetype.hp)
    template.speed = rounded((55 + 103 * (1 - tier * 0.24)) * archetype.speed)
    template.damage = rounded(baseDamage * archetype.damage)
    template.r = integer(baseRadius * archetype.radius, 7, 92, 18)
    template.elite = elite
    template.movement = archetype.movement
    template.spawnMode = "wave"
    template.ranged = ranged
    template.shotInterval = ranged and between(random, 1.0, 2.8) or 2
    template.shotVariance = ranged and between(random, 0.12, 0.68) or 0.4
    template.projectileSpeed = ranged and rounded(between(random, 115, 265) + tier * 76) or 140
    template.projectileRadius = ranged and integer(4 + tier * 6, 3, 12, 7) or 7
    template.projectileDamage = ranged and between(random, 0.52, 0.98) or 0.8
    template.projectileCount = ranged and integer(1 + tier * 2.3, 1, 4, 1) or 1
    template.projectileSpread = template.projectileCount > 1 and between(random, 0.16, 0.56) or 0
    template.shotPitch = between(random, 0.78, 1.22)
    template.splitKind = nil
    template.splitCount = 0
    template.summonKind = nil
    template.summonCount = 0
    template.power = integer(EnemyCatalog.threatRating(template), 1, 500, 1)
    template.minLevel = EnemyCatalog.recommendedLevel(template)
    template.minTime = rounded(math.max(0, (template.minLevel - 1) * 14 + between(random, -10, 18)))
    template.spawnWeight = integer(76 / (1 + template.power * 0.095), 3, 62, 12)
    template.xp = integer(1 + template.power * 0.62, 1, 1000, 2)
    template.gemCount = integer(1 + template.xp * 0.34, 1, 18, 2)
    template.score = rounded(template.xp * (11 + template.minLevel * 0.5))
    return template
end

function EnemyCatalog:addRandom(seed)
    local template = self:add()
    self:randomize(template, seed)
    return template
end

function EnemyCatalog:duplicate(source)
    local template = normalize(copy(source))
    template.id = self:newId()
    template.name = source.name .. " Copy"
    template.custom = true
    self.templates[#self.templates + 1] = template
    self:index()
    return template
end

function EnemyCatalog:delete(template)
    if not template or not template.custom then return false end
    for index, item in ipairs(self.templates) do
        if item == template then
            table.remove(self.templates, index)
            self:index()
            return true
        end
    end
    return false
end

function EnemyCatalog:waveCandidates(level, elapsed)
    local result = {}
    for _, template in ipairs(self.templates) do
        if template.enabled and template.spawnMode == "wave" and template.spawnWeight > 0
            and level >= template.minLevel and elapsed >= template.minTime then
            result[#result + 1] = template
        end
    end
    return result
end

function EnemyCatalog:eventBlueprints()
    local result = {}
    for _, template in ipairs(self.templates) do
        if template.enabled and template.spawnMode == "event" then result[#result + 1] = template end
    end
    return result
end

return EnemyCatalog
