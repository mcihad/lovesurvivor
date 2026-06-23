local workingDirectory = love.filesystem.getWorkingDirectory()
package.path = workingDirectory .. "/?.lua;" .. package.path

local Game = require("src.game")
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

local function enemy(game)
    return {
        x = game.player.x + 210, y = game.player.y, r = 16,
        hp = 10000, maxHp = 10000, dead = false, score = 0, xp = 0,
        color = {1, 0.3, 0.2}, orbitCooldown = 0
    }
end

local function findEffect(game, kind)
    for _, effect in ipairs(game.effects) do
        if effect.kind == kind then return effect end
    end
end

function love.load()
    love.graphics.setDefaultFilter("linear", "linear")
    love.graphics.setLineStyle("smooth")
    local game = Game.new(false)
    game:startRun()

    assert(Skills.definitions.orbit.max == 8, "orbit maximum level is not eight")
    assert(Skills.orbitCount(1) == 1 and Skills.orbitCount(4) == 4 and Skills.orbitCount(8) == 4,
        "orbit count does not grow to four and stop")
    assert(game:orbitAngularSpeed(5) > game:orbitAngularSpeed(4) + 0.3, "orbit speed does not increase after level four")
    assert(game:orbitAngularSpeed(8) > game:orbitAngularSpeed(7) + 0.7, "full orbit speed bonus is missing")
    for id, definition in pairs(Skills.definitions) do
        for level = 1, definition.max do
            assert(type(Skills.nextLabel(id, level)) == "string", "skill card label is missing: " .. id .. " " .. level)
        end
    end

    local target = enemy(game)
    game.enemies = {target}
    game.bonuses.pulseDamage = 0.25
    game.tree.pulse = 4
    game.weaponTimers.pulse = 0
    game:updateWeapons(0)
    assert(#game.projectiles == 2, "twin pulse did not create two projectiles")
    assert(math.abs(game.projectiles[1].vy) < 0.001, "twin pulse did not preserve its center projectile")
    assert(game.projectiles[1].damage > 30, "pulse mastery damage bonus did not affect projectiles")

    game.projectiles = {}
    game.bonuses.discPierce = 2
    game:fireDisc(4, target)
    assert(#game.projectiles == 2, "twin disc did not create two projectiles")
    assert(math.abs(game.projectiles[1].vy) < 0.001, "twin disc did not preserve its center projectile")
    assert(game.projectiles[1].pierce >= 6, "disc mastery pierce bonus did not apply")

    game.effects = {}
    game.bonuses.laserDamage = 0.25
    game.bonuses.laserWidth = 2
    local previousHp = target.hp
    game:fireLaser(4, target)
    assert(target.hp < previousHp, "twin laser did not hit the centered enemy")
    local lasers = {}
    for _, effect in ipairs(game.effects) do
        if effect.kind == "laser" then lasers[#lasers + 1] = effect end
    end
    assert(#lasers == 2, "twin laser did not create two beams")
    assert(math.abs((lasers[1].y2 - lasers[1].y) - (lasers[2].y2 - lasers[2].y)) < 0.001,
        "twin laser beams are not parallel")

    game.effects = {}
    game.bonuses.meteorCount = 1
    game.bonuses.meteorDamage = 0.25
    game:fireMeteor(4)
    assert(findEffect(game, "meteor"), "meteor impact effect is missing")
    local meteorEffects = 0
    for _, effect in ipairs(game.effects) do
        if effect.kind == "meteor" then meteorEffects = meteorEffects + 1 end
    end
    assert(meteorEffects == 3, "meteor mastery extra impact did not apply")
    local crack = findEffect(game, "meteorCrack")
    assert(crack and crack.life >= 4, "temporary meteor ground crack is missing")

    game.effects = {}
    local _, damageThree, intervalThree = game:novaStats(3)
    local _, damageFour, intervalFour = game:novaStats(4)
    assert(damageFour > damageThree and intervalFour < intervalThree, "deep nova upgrade is not stronger and faster")
    game.bonuses.novaRadius = 24
    game.bonuses.novaCooldown = 0.12
    local baseRadius, _, baseInterval = game:novaStats(4)
    game.bonuses.novaRadius = 0
    game.bonuses.novaCooldown = 0
    local plainRadius, _, plainInterval = game:novaStats(4)
    assert(baseRadius > plainRadius and baseInterval < plainInterval, "nova mastery bonuses did not change nova stats")
    game:fireNova(4)
    assert(game.shaders.nova and findEffect(game, "nova"), "deep nova shader effect is missing")

    print("weapon_smoke=ok")
    love.event.quit()
end
