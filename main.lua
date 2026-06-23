local Game = require("src.game")

local game

local function argumentRequested(arguments, requested)
    for _, value in ipairs(arguments or {}) do
        if value == requested then
            return true
        end
    end
    for _, value in pairs(arg or {}) do
        if value == requested then
            return true
        end
    end
    return false
end

function love.load(arguments)
    love.graphics.setDefaultFilter("linear", "linear")
    love.graphics.setLineStyle("smooth")
    game = Game.new(argumentRequested(arguments, "--debug"))
    if argumentRequested(arguments, "--editor") then game:openEnemyEditor() end
end

function love.update(dt)
    game:update(dt)
end

function love.draw()
    game:draw()
end

function love.keypressed(key, scancode, isrepeat)
    game:keypressed(key, scancode, isrepeat)
end

function love.mousepressed(x, y, button)
    game:mousepressed(x, y, button)
end

function love.mousereleased(x, y, button)
    game:mousereleased(x, y, button)
end

function love.mousemoved(x, y)
    game:mousemoved(x, y)
end

function love.wheelmoved(x, y)
    game:wheelmoved(x, y)
end

function love.textinput(text)
    game:textinput(text)
end

function love.resize()
    game:resize()
end

function love.focus(focused)
    game:focus(focused)
end
