local Util = require("src.util")

local Skills = {}

Skills.order = {
    "pulse", "volt", "lightning", "laser", "orbit", "nova", "needle", "disc", "cryo", "meteor", "rift", "mine",
    "vigor", "stride", "focus", "guard", "thorns", "regen", "fortune"
}

Skills.definitions = {
    pulse = {
        name = "Pulse",
        evolved = {[4] = "Resonant Pulse", [7] = "Prism Pulse"},
        kind = "active",
        max = 8,
        color = {0.20, 0.92, 0.54},
        description = function(level)
            return string.format("Hedefe enerji atışı. Hasar %d, aralık %.2fs.", 10 + level * 5, math.max(0.30, 0.76 - level * 0.055))
        end
    },
    volt = {
        name = "Volt",
        evolved = {[4] = "Arc Volt", [7] = "Storm Volt"},
        kind = "active",
        max = 8,
        color = {0.34, 0.86, 1.00},
        description = function(level)
            return string.format("%d hedefe zincir elektrik, %d hasar.", 1 + math.floor((level + 1) / 2), 8 + level * 4)
        end
    },
    lightning = {
        name = "Yıldırım",
        evolved = {[4] = "Fırtına Yıldırımı", [7] = "İlahi Yıldırım"},
        kind = "active",
        max = 8,
        color = {0.58, 0.90, 1.00},
        description = function(level)
            local strikes = level >= 7 and 3 or level >= 4 and 2 or 1
            return string.format("Rastgele %d noktaya düşer, %d alan hasarı.", strikes, 19 + level * 7)
        end
    },
    laser = {
        name = "Laser",
        evolved = {[4] = "Twin Laser", [7] = "Prism Laser"},
        kind = "active",
        max = 8,
        color = {1.00, 0.22, 0.39},
        description = function(level)
            return string.format("Düz hatta delici ışın, %d hasar.", 16 + level * 6)
        end
    },
    orbit = {
        name = "Orbit",
        evolved = {[4] = "Quad Orbit", [7] = "Halo Orbit"},
        kind = "active",
        max = 8,
        color = {1.00, 0.69, 0.28},
        description = function(level)
            return string.format("Etrafında %d koruyucu küre, %d temas hasarı.", math.min(4, level), 6 + level * 3)
        end
    },
    nova = {
        name = "Nova",
        evolved = {[4] = "Deep Nova", [7] = "Supernova"},
        kind = "active",
        max = 8,
        color = {0.73, 0.43, 1.00},
        description = function(level)
            local evolved = level >= 4
            local radius = 92 + level * 13 + (evolved and 22 or 0)
            local damage = 13 + level * 6 + (evolved and 9 + level * 2 or 0)
            return string.format("Periyodik alan darbesi: yarıçap %d, hasar %d.", radius, damage)
        end
    },
    needle = {
        name = "Needle",
        evolved = {[4] = "Rail Needle", [7] = "Infinity Needle"},
        kind = "active",
        max = 8,
        color = {1.00, 0.40, 0.52},
        description = function(level)
            return string.format("Delici hızlı atış: %d hasar, %d delme.", 6 + level * 3, 1 + math.floor(level / 2))
        end
    },
    disc = {
        name = "Disk",
        evolved = {[4] = "Çift Bıçak", [7] = "Testere Çemberi"},
        kind = "active",
        requiresNode = "disc",
        max = 8,
        color = {1.00, 0.76, 0.23},
        description = function(level)
            return string.format("Geniş delici disk: %d hasar, %d delme.", 13 + level * 5, 2 + math.floor(level / 2))
        end
    },
    cryo = {
        name = "Cryo",
        evolved = {[4] = "Permafrost", [7] = "Mutlak Sıfır"},
        kind = "active",
        requiresNode = "cryo",
        max = 8,
        color = {0.36, 0.84, 1.00},
        description = function(level)
            return string.format("Donduran alan: %d hasar, %.1fs yavaşlatma.", 8 + level * 4, 0.7 + level * 0.12)
        end
    },
    meteor = {
        name = "Meteor",
        evolved = {[4] = "Meteor Yağmuru", [7] = "Kıyamet"},
        kind = "active",
        requiresNode = "meteor",
        max = 8,
        color = {1.00, 0.42, 0.16},
        description = function(level)
            local count = level >= 7 and 3 or level >= 4 and 2 or 1
            return string.format("%d çarpma, %d alan hasarı.", count, 29 + level * 9)
        end
    },
    rift = {
        name = "Yarık",
        evolved = {[4] = "Çift Yarık", [7] = "Kara Yarık"},
        kind = "active",
        max = 8,
        color = {0.70, 0.34, 1.00},
        description = function(level)
            local count = level >= 7 and 2 or 1
            return string.format("%d enerji yarığı açar: yarıçap %d, hasar %d.", count, 78 + level * 10, 18 + level * 7)
        end
    },
    mine = {
        name = "Mayın",
        evolved = {[4] = "İkiz Mayın", [7] = "Mayın Tarlası"},
        kind = "active",
        max = 8,
        color = {1.00, 0.88, 0.25},
        description = function(level)
            local count = level >= 7 and 3 or level >= 4 and 2 or 1
            return string.format("%d yakınlık mayını bırakır: patlama %d, hasar %d.", count, 54 + level * 7, 20 + level * 6)
        end
    },
    vigor = {
        name = "Vigor",
        evolved = {[4] = "Iron Vigor", [7] = "Titan Vigor"},
        kind = "passive",
        max = 8,
        color = {0.98, 0.34, 0.36},
        description = function(level)
            return string.format("Azami can +%d, anlık iyileşme +%d.", level * 12, 5 + level * 3)
        end
    },
    stride = {
        name = "Stride",
        evolved = {[4] = "Wind Stride", [7] = "Flash Stride"},
        kind = "passive",
        max = 8,
        color = {0.27, 0.95, 0.68},
        description = function(level)
            return string.format("Hareket hızı +%%%d.", level * 7)
        end
    },
    focus = {
        name = "Focus",
        evolved = {[4] = "Keen Focus", [7] = "Perfect Focus"},
        kind = "passive",
        max = 8,
        color = {1.00, 0.84, 0.26},
        description = function(level)
            return string.format("Tüm silah aralıkları -%%%d.", level * 6)
        end
    },
    guard = {
        name = "Guard",
        evolved = {[4] = "Aegis Guard", [7] = "Eternal Guard"},
        kind = "passive",
        max = 8,
        color = {0.42, 0.68, 1.00},
        description = function(level)
            return string.format("Alınan hasar -%%%d.", math.min(40, level * 5))
        end
    },
    thorns = {
        name = "Diken",
        evolved = {[4] = "Diken Kalkanı", [7] = "Misilleme Alanı"},
        kind = "passive",
        max = 8,
        color = {0.74, 1.00, 0.28},
        description = function(level)
            return string.format("Vurulunca yakındaki düşmanlara %d hasar verir.", 6 + level * 4)
        end
    },
    regen = {
        name = "Yenilenme",
        evolved = {[4] = "Hızlı Yenilenme", [7] = "Sonsuz Yenilenme"},
        kind = "passive",
        max = 8,
        color = {0.24, 1.00, 0.48},
        description = function(level)
            return string.format("Hasar almadığında saniyede %.1f can yeniler.", 0.45 + level * 0.32)
        end
    },
    fortune = {
        name = "Fortune",
        evolved = {[4] = "Rich Fortune", [7] = "Cosmic Fortune"},
        kind = "passive",
        max = 8,
        color = {0.98, 0.59, 0.90},
        description = function(level)
            return string.format("Toplama alanı +%d, deneyim +%%%d.", level * 18, level * 4)
        end
    }
}

function Skills.newTree()
    return {pulse = 1}
end

function Skills.level(tree, id)
    return tree[id] or 0
end

function Skills.orbitCount(level)
    return math.min(4, math.max(0, level))
end

function Skills.displayName(id, level)
    local definition = Skills.definitions[id]
    local result = definition.name
    for _, threshold in ipairs({4, 7}) do
        local evolvedName = definition.evolved[threshold]
        if level >= threshold and evolvedName then
            result = evolvedName
        end
    end
    return result
end

function Skills.nextLabel(id, nextLevel)
    local definition = Skills.definitions[id]
    local prefix = nextLevel == 1 and "YENİ" or "GELİŞTİR"
    if definition.evolved[nextLevel] then
        prefix = "EVRİM"
    end
    return prefix .. " - " .. Skills.displayName(id, nextLevel)
end

function Skills.available(id, unlocks)
    local required = Skills.definitions[id].requiresNode
    return not required or (unlocks and unlocks[required])
end

function Skills.cards(tree, count, unlocks)
    local pool, activePool, passivePool = {}, {}, {}
    for _, id in ipairs(Skills.order) do
        local definition = Skills.definitions[id]
        if Skills.available(id, unlocks) and Skills.level(tree, id) < definition.max then
            pool[#pool + 1] = id
            local typedPool = definition.kind == "active" and activePool or passivePool
            typedPool[#typedPool + 1] = id
        end
    end
    Util.shuffle(activePool)
    Util.shuffle(passivePool)
    local cards = {}
    local included = {}
    local function addCard(id)
        if not id or included[id] then return end
        local nextLevel = Skills.level(tree, id) + 1
        cards[#cards + 1] = {
            id = id,
            level = nextLevel,
            label = Skills.nextLabel(id, nextLevel),
            description = Skills.definitions[id].description(nextLevel),
            kind = Skills.definitions[id].kind,
            color = Skills.definitions[id].color
        }
        included[id] = true
    end
    addCard(activePool[1])
    addCard(passivePool[1])
    Util.shuffle(pool)
    for _, id in ipairs(pool) do
        if #cards >= (count or 3) then break end
        addCard(id)
    end
    Util.shuffle(cards)
    return cards
end

function Skills.apply(tree, id)
    local definition = Skills.definitions[id]
    local current = Skills.level(tree, id)
    if current >= definition.max then
        return false, current
    end
    tree[id] = current + 1
    return true, tree[id]
end

function Skills.owned(tree, kind)
    local result = {}
    for _, id in ipairs(Skills.order) do
        local level = Skills.level(tree, id)
        local definition = Skills.definitions[id]
        if level > 0 and (not kind or definition.kind == kind) then
            result[#result + 1] = {id = id, level = level, name = Skills.displayName(id, level), definition = definition}
        end
    end
    return result
end

return Skills
