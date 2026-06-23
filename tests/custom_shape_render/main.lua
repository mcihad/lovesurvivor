local workingDirectory = love.filesystem.getWorkingDirectory()
package.path = workingDirectory .. "/?.lua;" .. package.path

local Util = require("src.util")
local EnemyEditor = require("src.enemy_editor")

function love.load()
    local canvas = love.graphics.newCanvas(760, 590)
    love.graphics.setCanvas(canvas)
    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(0.2, 0.9, 0.7, 1)
    Util.drawPolygon("custom", 60, 80, 48, 0, {
        {x = 0, y = -1},
        {x = 0.92, y = 0.68},
        {x = -0.92, y = 0.68}
    })
    Util.drawOutlinedPolygon("custom", 60, 80, 48, 0, 2, {
        {x = 0, y = -1},
        {x = 0.92, y = 0.68},
        {x = -0.92, y = 0.68}
    })
    Util.drawPolygon("custom", 160, 80, 48, 0, {
        {x = -1, y = -1},
        {x = 1, y = 1},
        {x = -1, y = 1},
        {x = 1, y = -1}
    })
    local fonts = {
        tiny = love.graphics.newFont(10),
        small = love.graphics.newFont(12),
        button = love.graphics.newFont(14)
    }
    local colors = {
        green = {0.2, 0.9, 0.7},
        amber = {1.0, 0.7, 0.2},
        white = {0.95, 0.98, 1.0},
        dim = {0.55, 0.66, 0.76},
        border = {0.18, 0.29, 0.39},
        grid = {0.085, 0.145, 0.205},
        panelRaised = {0.05, 0.078, 0.112}
    }
    local editor = EnemyEditor.new({
        templates = {{
            shape = "custom",
            color = {0.2, 0.9, 0.7},
            name = "Preview Shape",
            id = "preview_shape",
            r = 18,
            hp = 80,
            damage = 12,
            xp = 5,
            score = 60,
            power = 3,
            minLevel = 2,
            spawnMode = "wave",
            elite = false,
            customPoints = {{x = 0, y = -1}, {x = 0.92, y = 0.68}, {x = -0.92, y = 0.68}}
        }}
    }, fonts, colors)
    editor:drawShapeCanvas(4, 4, 480, 570)
    editor:drawPreview(500, 4, 240, 570)
    love.graphics.setCanvas()
    local pixels = canvas:newImageData()
    local _, green = pixels:getPixel(620, 70)
    assert(green > 0.45, "custom shape did not render visibly in live preview")
    print("custom_shape_render=ok")
    love.event.quit()
end
