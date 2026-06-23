local workingDirectory = love.filesystem.getWorkingDirectory()
package.path = workingDirectory .. "/?.lua;" .. package.path

local Game = require("src.game")
local Progression = require("src.progression")
local Skills = require("src.skills")

function Game:loadFonts()
    local function newFont(size)
        return love.graphics.newFont(size)
    end
    self.fonts = {
        tiny = newFont(12), small = newFont(14), normal = newFont(18), button = newFont(18),
        stat = newFont(22), medium = newFont(29), display = newFont(48), title = newFont(66)
    }
    if self.enemyEditor then self.enemyEditor:setFonts(self.fonts) end
end

local function maximizeSkills(game)
    for id, definition in pairs(Skills.definitions) do
        game.tree[id] = definition.max
    end
end

local function selectCard(game, id)
    for index, card in ipairs(game.cards) do
        if card.id == id then
            game.cardSelection = index
            game:applySelectedCard()
            return
        end
    end
    error("card not found: " .. id)
end

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    love.graphics.setLineStyle("smooth")
    local baseProgression = {currency = 0, lifetime = 0, runs = 0, best = 0, owned = {}}
    local almostBaseProgression = {currency = 0, lifetime = 0, runs = 0, best = 0, owned = {}}
    for _, node in ipairs(Progression.nodes) do
        if node.tier ~= 2 then
            baseProgression.owned[node.id] = true
            if node.id ~= "synthesis" then
                almostBaseProgression.owned[node.id] = true
            end
        end
    end
    assert(Progression.baseComplete(baseProgression), "main mastery tree did not count as complete")
    assert(#Progression.visibleNodeEntries(baseProgression) > #Progression.visibleNodeEntries(almostBaseProgression),
        "stellar web did not open after synthesis")
    local baseBonuses = Progression.bonuses(baseProgression)
    assert(baseBonuses.apex == true and baseBonuses.ascended == false,
        "main tree completion should activate apex without finishing the stellar web")

    local fullProgression = {currency = 0, lifetime = 0, runs = 0, best = 0, owned = {}}
    for _, node in ipairs(Progression.nodes) do
        fullProgression.owned[node.id] = true
    end
    local fullBonuses = Progression.bonuses(fullProgression)
    assert(fullBonuses.apex == true and fullBonuses.ascended == true, "full mastery tree did not activate its late bonuses")
    assert(fullBonuses.pulseDamage > 0 and fullBonuses.voltJumps >= 1 and fullBonuses.meteorCount >= 1,
        "weapon specialization mastery bonuses are missing")
    assert(fullBonuses.overdriveDamageStart >= 0.18 and fullBonuses.overdriveVitalityStart >= 3,
        "stellar web did not add starting overdrive bonuses")
    assert(fullBonuses.damage >= 1.50 and fullBonuses.maxHp >= 420,
        "full mastery tree is still too weak")

    local game = Game.new(false)
    game.progression = fullProgression
    game:startRun()
    assert(game.overdrive.damage >= 0.18 and game.overdrive.haste >= 0.09 and game.overdrive.vitality >= 3,
        "starting overdrive bonuses were not applied to the run")
    assert(game.player.maxHp >= 100 + fullBonuses.maxHp + 72,
        "starting overdrive vitality did not increase starting health")
    maximizeSkills(game)
    game.level = 100

    game.pendingLevels = 1
    game:openCards(false)
    assert(#game.cards == 3, "maxed late game did not offer three overdrive cards")
    for _, card in ipairs(game.cards) do
        assert(card.id:match("^overdrive_"), "maxed late game still offered a dead-end card")
    end
    selectCard(game, "overdrive_damage")
    assert(game.overdrive.damage >= 0.26, "damage overdrive was not applied")

    game.bonuses.cooldown = 0.21
    local previousFactor = game:focusFactor()
    game.pendingLevels = 1
    game:openCards(false)
    selectCard(game, "overdrive_haste")
    assert(game:focusFactor() < previousFactor, "haste overdrive did not shorten weapon intervals")

    local previousMaxHp = game.player.maxHp
    game.player.hp = 1
    game.pendingLevels = 1
    game:openCards(false)
    selectCard(game, "overdrive_vitality")
    assert(game.player.maxHp == previousMaxHp + 24 and game.player.hp > 1, "vitality overdrive did not improve survival")

    game:startRun()
    game.level = 35
    game.pendingLevels = 1
    game:openCards(false)
    local hasOverdrive = false
    for _, card in ipairs(game.cards) do
        if card.id:match("^overdrive_") then hasOverdrive = true end
    end
    assert(hasOverdrive, "late game overdrive option did not appear at level 35")

    game.elapsed = 180 + 20 * 60
    assert(game:combatPressure() < game:latePressure(), "late combat pressure was not softened")
    game.elapsed = game.elapsed + 60
    assert(game:combatPressure() > 8, "late combat pressure stopped growing")

    print("late_game_smoke=ok")
    love.event.quit()
end
