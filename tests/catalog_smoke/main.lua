local workingDirectory = love.filesystem.getWorkingDirectory()
package.path = workingDirectory .. "/?.lua;" .. package.path

local EnemyCatalog = require("src.enemy_catalog")
local EnemyEditor = require("src.enemy_editor")

function love.load()
    love.filesystem.remove(EnemyCatalog.saveFile)

    local catalog = EnemyCatalog.load()
    assert(#catalog.templates >= 10, "default enemy templates were not loaded")
    assert(catalog.blueprints.titan.summonKind == "spawnling", "titan summon behavior is missing")

    local custom = catalog:add()
    custom.name = "Smoke Enemy"
    custom.minLevel = 14
    custom.score = 987
    custom.splitKind = "shard"
    custom.splitCount = 4
    custom.shape = "custom"
    custom.customPoints = {
        {x = 0, y = -1},
        {x = 0.92, y = 0.68},
        {x = -0.92, y = 0.68}
    }
    assert(catalog:save(), "custom enemy file could not be saved")

    local loaded = EnemyCatalog.load()
    local restored = loaded.blueprints[custom.id]
    assert(restored, "saved custom enemy was not loaded")
    assert(restored.name == "Smoke Enemy", "custom name was not restored")
    assert(restored.minLevel == 14, "custom minimum level was not restored")
    assert(restored.score == 987, "custom death score was not restored")
    assert(restored.splitKind == "shard" and restored.splitCount == 4, "custom split behavior was not restored")
    assert(restored.shape == "custom" and #restored.customPoints == 3, "custom shape points were not restored")
    assert(restored.customPoints[2].x == 0.92, "custom shape coordinates were not restored")

    local editor = EnemyEditor.new(loaded, {}, {})
    for index, template in ipairs(loaded.templates) do
        if template == restored then editor.selected = index break end
    end
    editor.shapeTool = "pencil"
    local canvas = {x = 100, y = 100, w = 300, h = 300}
    editor:shapeCanvasPressed(canvas, 250, 118, 1)
    editor:mousemoved(376, 318)
    editor:mousemoved(124, 318)
    editor:mousereleased(124, 318, 1)
    assert(restored.shape == "custom" and #restored.customPoints == 3, "pencil tool did not create a custom shape")
    assert(restored.customPoints[2].x % 0.125 == 0 and restored.customPoints[2].y % 0.125 == 0,
        "grid snap did not align the custom shape point")
    editor:handleAction("shape_grid_up")
    assert(editor.gridSteps == 16, "grid snap density could not be increased")
    editor:handleAction("shape_grid_down")
    assert(editor.gridSteps == 8, "grid snap density could not be decreased")
    editor:handleAction("shape_snap")
    assert(editor.gridSnap == false, "grid snap could not be disabled")
    editor:handleAction("shape_snap")
    assert(editor.gridSnap == true, "grid snap could not be enabled")
    local removeX, removeY = editor:shapeScreenPoint(canvas, restored.customPoints[#restored.customPoints])
    editor:shapeCanvasPressed(canvas, removeX, removeY, 3)
    assert(#restored.customPoints == 2, "right click did not remove a custom shape point")

    local generatedOne = loaded:addRandom(12345)
    local generatedTwo = loaded:addRandom(12345)
    assert(generatedOne.shape == "custom" and #generatedOne.customPoints >= 5, "random enemy did not receive a custom shape")
    assert(generatedOne.hp == generatedTwo.hp and generatedOne.damage == generatedTwo.damage
        and generatedOne.minLevel == generatedTwo.minLevel, "seeded random enemy generation is not repeatable")
    assert(generatedOne.minLevel == EnemyCatalog.recommendedLevel(generatedOne),
        "random enemy level was not calculated from its threat")
    assert(EnemyCatalog.recommendedLevel({hp = 1600, r = 50, speed = 120, damage = 70, elite = true})
        > EnemyCatalog.recommendedLevel({hp = 30, r = 10, speed = 60, damage = 5}),
        "stronger and more durable enemies did not receive a later level")
    editor.selected = #loaded.templates
    local previousShape = generatedTwo.customPoints
    editor:handleAction("shape_random")
    assert(generatedTwo.customPoints ~= previousShape and #generatedTwo.customPoints >= 5,
        "random shape tool did not replace the custom silhouette")
    editor:handleAction("auto_level")
    assert(generatedTwo.minLevel == EnemyCatalog.recommendedLevel(generatedTwo),
        "automatic level tool did not recalculate the selected enemy")

    local source = loaded:add()
    source.summonKind = restored.id
    source.summonCount = 3
    assert(loaded:delete(restored), "custom enemy could not be deleted")
    assert(source.summonKind == nil and source.summonCount == 0, "deleted enemy reference was not cleared")

    love.filesystem.remove(EnemyCatalog.saveFile)
    print("catalog_smoke=ok")
    love.event.quit()
end
