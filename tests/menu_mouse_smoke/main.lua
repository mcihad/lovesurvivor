local workingDirectory = love.filesystem.getWorkingDirectory()
package.path = workingDirectory .. "/?.lua;" .. package.path

local Game = require("src.game")

function love.errorhandler(message)
    io.stderr:write(tostring(message), "\n", debug.traceback("", 2), "\n")
    return function()
        love.event.quit(1)
    end
end

function Game:loadFonts()
    local function newFont(size)
        return love.graphics.newFont(size)
    end
    self.fonts = {
        tiny = newFont(12),
        small = newFont(14),
        normal = newFont(18),
        button = newFont(18),
        stat = newFont(22),
        medium = newFont(29),
        display = newFont(48),
        title = newFont(66)
    }
    if self.enemyEditor then self.enemyEditor:setFonts(self.fonts) end
end

local function findArea(game, action, payload)
    game:draw()
    for _, area in ipairs(game.mouseAreas) do
        local matches = area.action == action
        if type(payload) == "function" then
            matches = matches and payload(area.payload)
        elseif payload ~= nil then
            matches = matches and area.payload == payload
        end
        if matches then return area end
    end
    error("mouse area not found: " .. action)
end

local function click(game, action, payload, button)
    local area = findArea(game, action, payload)
    game:mousepressed(area.x + area.w / 2, area.y + area.h / 2, button or 1)
end

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    love.graphics.setLineStyle("smooth")
    local game = Game.new(false)

    click(game, "menu", 4)
    assert(game.state == "enemy_editor", "enemy editor menu click failed")
    game.state = "menu"

    click(game, "menu", 3)
    assert(game.state == "settings", "settings menu click failed")
    click(game, "settings_tab", 1)
    game.settings.masterVolume = 50
    local volume = game.settings.masterVolume
    click(game, "settings_adjust", function(payload) return payload.index == 1 and payload.direction == 1 end)
    assert(game.settings.masterVolume == volume + 5, "settings plus click failed")
    local muted = game.settings.muted
    click(game, "settings_row", function(payload) return payload.index == 3 end)
    assert(game.settings.muted ~= muted, "settings row click failed")
    click(game, "settings_back")
    assert(game.state == "menu", "settings back click failed")

    game.state = "help"
    click(game, "help_back")
    assert(game.state == "menu", "help back click failed")

    game.state = "paused"
    click(game, "pause", 1)
    assert(game.state == "playing", "pause resume click failed")

    game.state = "tree"
    click(game, "tree_close")
    assert(game.state == "playing", "tree close click failed")

    game:openMastery("menu")
    click(game, "mastery_node", 2)
    assert(game.masterySelection == 2, "mastery node click failed")
    click(game, "mastery_back")
    assert(game.state == "menu", "mastery back click failed")

    game.pendingLevels = 1
    game:openCards(false)
    click(game, "card", 1)
    assert(game.state == "playing", "card click failed")

    game:startRun()
    game.player.hp = 1
    game:hurtPlayer(9999)
    assert(game.state == "death_cinematic", "lethal damage did not start the death cinematic")
    assert(game.deathCinematic and #game.effects > 10, "death cinematic explosion effects were not created")
    game:update(1)
    assert(game.state == "death_cinematic", "death cinematic ended too early")
    game:update(2)
    assert(game.state == "gameover", "game over screen did not open after the death cinematic")
    assert(game.runRewardClaimed, "run reward was not claimed after the death cinematic")
    click(game, "gameover", 3)
    assert(game.state == "menu", "game over menu click failed")

    print("menu_mouse_smoke=ok")
    love.event.quit()
end
