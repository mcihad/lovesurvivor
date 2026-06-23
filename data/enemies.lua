return {
    {
        id = "triangle", name = "Triangle", enabled = true, shape = "triangle", color = {1.00, 0.28, 0.39},
        r = 14, hp = 21, speed = 91, damage = 12, xp = 2, score = 24, power = 1,
        movement = "chase", spawnMode = "wave", minLevel = 1, minTime = 0, spawnWeight = 100
    },
    {
        id = "square", name = "Square", enabled = true, shape = "square", color = {1.00, 0.48, 0.18},
        r = 19, hp = 53, speed = 52, damage = 18, xp = 4, score = 48, power = 2,
        movement = "chase", spawnMode = "wave", minLevel = 1, minTime = 18, spawnWeight = 50
    },
    {
        id = "diamond", name = "Diamond", enabled = true, shape = "diamond", color = {0.94, 0.26, 0.62},
        r = 15, hp = 31, speed = 122, damage = 14, xp = 3, score = 36, power = 2,
        movement = "dash", spawnMode = "wave", minLevel = 1, minTime = 35, spawnWeight = 22
    },
    {
        id = "boss", name = "Boss", enabled = true, shape = "hexagon", color = {0.55, 0.28, 0.88},
        r = 34, hp = 360, speed = 38, damage = 24, xp = 26, score = 312, power = 12,
        elite = true, gemCount = 8, movement = "chase", spawnMode = "event", minLevel = 1,
        firstSpawn = 55, spawnInterval = 58, minSpawnInterval = 34, intervalDecay = 0.035,
        ranged = true, shotInterval = 2.6, shotVariance = 0.7, projectileSpeed = 128,
        projectileRadius = 10, projectileDamage = 0.82, projectileColor = {0.55, 0.28, 0.88},
        projectileCount = 1, projectileSpread = 0, shotPitch = 0.72
    },
    {
        id = "turret", name = "Turret", enabled = true, shape = "octagon", color = {0.22, 0.70, 0.92},
        r = 25, hp = 128, speed = 0, damage = 17, xp = 10, score = 120, power = 6,
        gemCount = 3, movement = "static", spawnMode = "event", minLevel = 1,
        firstSpawn = 26, spawnInterval = 34, minSpawnInterval = 19, intervalDecay = 0.025, spawnDistance = 480,
        ranged = true, shotInterval = 1.65, shotVariance = 0.55, projectileSpeed = 168,
        projectileRadius = 7, projectileDamage = 0.82, projectileColor = {0.22, 0.70, 0.92},
        projectileCount = 1, projectileSpread = 0, shotPitch = 1
    },
    {
        id = "brute", name = "Brute", enabled = true, shape = "octagon", color = {1.00, 0.68, 0.14},
        r = 47, hp = 790, speed = 28, damage = 35, xp = 48, score = 576, power = 24,
        elite = true, gemCount = 10, movement = "chase", spawnMode = "event", minLevel = 1,
        firstSpawn = 125, spawnInterval = 55, minSpawnInterval = 33, intervalDecay = 0.045,
        splitKind = "shard", splitCount = 3
    },
    {
        id = "titan", name = "Titan", enabled = true, shape = "hexagon", color = {0.78, 0.16, 0.72},
        r = 66, hp = 1920, speed = 22, damage = 48, xp = 105, score = 1260, power = 55,
        elite = true, gemCount = 18, movement = "chase", spawnMode = "event", minLevel = 1,
        firstSpawn = 240, spawnInterval = 112, minSpawnInterval = 68, intervalDecay = 0.065,
        ranged = true, shotInterval = 2.85, shotVariance = 0.6, projectileSpeed = 118,
        projectileRadius = 13, projectileDamage = 0.60, projectileColor = {0.78, 0.16, 0.72},
        projectileCount = 3, projectileSpread = 0.22, shotPitch = 0.48,
        summonKind = "spawnling", summonCount = 4, summonInterval = 7.4
    },
    {
        id = "splitter", name = "Splitter", enabled = true, shape = "square", color = {1.00, 0.36, 0.55},
        r = 30, hp = 184, speed = 54, damage = 25, xp = 9, score = 108, power = 8,
        gemCount = 3, movement = "chase", spawnMode = "wave", minLevel = 1, minTime = 145, spawnWeight = 8,
        splitKind = "shard", splitCount = 2
    },
    {
        id = "shard", name = "Shard", enabled = true, shape = "triangle", color = {1.00, 0.68, 0.14},
        r = 11, hp = 44, speed = 178, damage = 15, xp = 2, score = 24, power = 3,
        movement = "chase", spawnMode = "wave", minLevel = 1, minTime = 230, spawnWeight = 7
    },
    {
        id = "spawnling", name = "Spawnling", enabled = true, shape = "diamond", color = {0.78, 0.16, 0.72},
        r = 12, hp = 56, speed = 206, damage = 17, xp = 0, score = 0, power = 4,
        gemCount = 0, noPickupDrops = true, movement = "chase", spawnMode = "child", minLevel = 1
    }
}
