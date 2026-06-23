local Progression = {}

Progression.nodes = {
    {id = "origin", name = "Çekirdek", branch = "KÖK", x = 0.40, y = 1, cost = 8, description = "Kalıcı gelişimin ilk bağlantısı."},

    {id = "vital_1", name = "Sağlamlık I", branch = "DAYANIKLILIK", x = 0.01, y = 2, cost = 12, requires = {"origin"}, description = "Başlangıç canı +4.", effects = {maxHp = 4}},
    {id = "vital_2", name = "Sağlamlık II", branch = "DAYANIKLILIK", x = 0.01, y = 3, cost = 22, requires = {"vital_1"}, description = "Başlangıç canı +5.", effects = {maxHp = 5}},
    {id = "medicine", name = "Saha Hekimi", branch = "DAYANIKLILIK", x = 0.01, y = 4, cost = 38, requires = {"vital_2"}, description = "Can paketleri %12 daha güçlü.", effects = {heal = 0.12}},
    {id = "armor_1", name = "Geometri Zırhı", branch = "DAYANIKLILIK", x = 0.01, y = 5, cost = 62, requires = {"medicine"}, description = "Alınan hasar %3 azalır.", effects = {armor = 0.03}},
    {id = "vital_3", name = "Sağlamlık III", branch = "DAYANIKLILIK", x = 0.01, y = 6, cost = 95, requires = {"armor_1"}, description = "Başlangıç canı +8.", effects = {maxHp = 8}},
    {id = "bulwark", name = "Sonsuz Direnç", branch = "DAYANIKLILIK", x = 0.01, y = 7, cost = 145, requires = {"vital_3"}, description = "Alınan hasar %4 azalır.", effects = {armor = 0.04}},
    {id = "field_ration", name = "Saha Erzağı", branch = "DAYANIKLILIK", x = 0.01, y = 8, cost = 220, requires = {"bulwark"}, description = "Can paketleri %15 daha güçlü.", effects = {heal = 0.15}},
    {id = "bastion", name = "Tabya", branch = "DAYANIKLILIK", x = 0.01, y = 9, cost = 330, requires = {"field_ration"}, description = "Başlangıç canı +12, alınan hasar %2 azalır.", effects = {maxHp = 12, armor = 0.02}},

    {id = "stride_1", name = "Adım I", branch = "ÇEVİKLİK", x = 0.27, y = 2, cost = 12, requires = {"origin"}, description = "Hareket hızı %3 artar.", effects = {speed = 0.03}},
    {id = "gather_1", name = "Toplayıcı", branch = "ÇEVİKLİK", x = 0.27, y = 3, cost = 22, requires = {"stride_1"}, description = "Toplama alanı +10.", effects = {pickup = 10}},
    {id = "wisdom_1", name = "Deneyim", branch = "ÇEVİKLİK", x = 0.27, y = 4, cost = 38, requires = {"gather_1"}, description = "Deneyim kazanımı %3 artar.", effects = {xp = 0.03}},
    {id = "stride_2", name = "Adım II", branch = "ÇEVİKLİK", x = 0.27, y = 5, cost = 62, requires = {"wisdom_1"}, description = "Hareket hızı %4 artar.", effects = {speed = 0.04}},
    {id = "wisdom_2", name = "Bilgelik", branch = "ÇEVİKLİK", x = 0.27, y = 6, cost = 95, requires = {"stride_2"}, description = "Deneyim kazanımı %4 artar.", effects = {xp = 0.04}},
    {id = "tempo", name = "Zaman Ustası", branch = "ÇEVİKLİK", x = 0.27, y = 7, cost = 145, requires = {"wisdom_2"}, description = "Silah bekleme süreleri %4 azalır.", effects = {cooldown = 0.04}},
    {id = "scavenger", name = "Süpürücü", branch = "ÇEVİKLİK", x = 0.27, y = 8, cost = 220, requires = {"tempo"}, description = "Toplama alanı +18, deneyim kazanımı %2 artar.", effects = {pickup = 18, xp = 0.02}},
    {id = "momentum", name = "Momentum", branch = "ÇEVİKLİK", x = 0.27, y = 9, cost = 330, requires = {"scavenger"}, description = "Hareket hızı %5, silah hızı %2 artar.", effects = {speed = 0.05, cooldown = 0.02}},

    {id = "conduit_1", name = "İletken I", branch = "ENERJİ", x = 0.53, y = 2, cost = 14, requires = {"origin"}, description = "Tüm silah hasarı %2 artar.", effects = {damage = 0.02}},
    {id = "conduit_2", name = "İletken II", branch = "ENERJİ", x = 0.53, y = 3, cost = 25, requires = {"conduit_1"}, description = "Tüm silah hasarı %2 artar.", effects = {damage = 0.02}},
    {id = "storm", name = "Fırtına Çekirdeği", branch = "ENERJİ", x = 0.53, y = 4, cost = 42, requires = {"conduit_2"}, description = "Silah bekleme süreleri %3 azalır.", effects = {cooldown = 0.03}},
    {id = "unlock_cryo", name = "Cryo Lisansı", branch = "ENERJİ", x = 0.45, y = 5, cost = 68, requires = {"storm"}, description = "Cryo silah kartını açar.", unlock = "cryo"},
    {id = "capacitor", name = "Kapasitör", branch = "ENERJİ", x = 0.53, y = 6, cost = 105, requires = {"unlock_cryo"}, description = "Tüm silah hasarı %4 artar.", effects = {damage = 0.04}},
    {id = "overcharge", name = "Aşırı Yük", branch = "ENERJİ", x = 0.61, y = 7, cost = 160, requires = {"capacitor"}, description = "Silah bekleme süreleri %5 azalır.", effects = {cooldown = 0.05}},
    {id = "resonance", name = "Rezonans", branch = "ENERJİ", x = 0.53, y = 8, cost = 240, requires = {"overcharge"}, description = "Tüm silah hasarı %5 artar.", effects = {damage = 0.05}},
    {id = "singularity", name = "Tekillik", branch = "ENERJİ", x = 0.53, y = 9, cost = 360, requires = {"resonance"}, description = "Silah hızı %4, tüm silah hasarı %3 artar.", effects = {cooldown = 0.04, damage = 0.03}},
    {id = "pulse_matrix", name = "Pulse Matrisi", branch = "ENERJİ", x = 0.40, y = 10, cost = 430, requires = {"singularity"}, description = "Pulse hasarı %12 artar ve Pulse hattı yeni sekme modüllerini açar.", effects = {pulseDamage = 0.12}},
    {id = "volt_relay", name = "Volt Rölesi", branch = "ENERJİ", x = 0.53, y = 10, cost = 450, requires = {"singularity"}, description = "Volt 1 ek hedefe seker, Volt hasarı %10 artar.", effects = {voltJumps = 1, voltDamage = 0.10}},
    {id = "laser_focus", name = "Prizma Mercek", branch = "ENERJİ", x = 0.66, y = 10, cost = 450, requires = {"singularity"}, description = "Laser hasarı %14 artar ve ışın kalınlaşır.", effects = {laserDamage = 0.14, laserWidth = 2}},
    {id = "ricochet_1", name = "Sekme Modülü I", branch = "ENERJİ", x = 0.40, y = 11, cost = 520, requires = {"pulse_matrix"}, description = "Pulse, Needle ve Disk mermileri yakındaki yeni bir hedefe 1 kez seker.", effects = {ricochet = 1}},
    {id = "nova_engine", name = "Nova Reaktörü", branch = "ENERJİ", x = 0.53, y = 11, cost = 560, requires = {"volt_relay"}, description = "Nova alanı genişler, daha sık patlar ve %12 daha fazla hasar verir.", effects = {novaRadius = 22, novaCooldown = 0.12, novaDamage = 0.12}},
    {id = "orbit_drive", name = "Orbit Sürücüsü", branch = "ENERJİ", x = 0.66, y = 11, cost = 560, requires = {"laser_focus"}, description = "Orbit dönüş hızı artar ve temas hasarı güçlenir.", effects = {orbitSpeed = 0.55, orbitDamage = 5}},
    {id = "ricochet_2", name = "Sekme Modülü II", branch = "ENERJİ", x = 0.40, y = 12, cost = 680, requires = {"ricochet_1"}, description = "Pulse, Needle ve Disk mermileri 1 kez daha seker.", effects = {ricochet = 1}},

    {id = "aim_1", name = "Nişancı I", branch = "CEPHANELİK", x = 0.79, y = 2, cost = 14, requires = {"origin"}, description = "Tüm silah hasarı %2 artar.", effects = {damage = 0.02}},
    {id = "unlock_disc", name = "Disk Planı", branch = "CEPHANELİK", x = 0.74, y = 3, cost = 25, requires = {"aim_1"}, description = "Sekici Disk silah kartını açar.", unlock = "disc"},
    {id = "ballistics", name = "Balistik", branch = "CEPHANELİK", x = 0.79, y = 4, cost = 42, requires = {"unlock_disc"}, description = "Tüm silah hasarı %3 artar.", effects = {damage = 0.03}},
    {id = "unlock_meteor", name = "Meteor Protokolü", branch = "CEPHANELİK", x = 0.84, y = 5, cost = 68, requires = {"ballistics"}, description = "Meteor silah kartını açar.", unlock = "meteor"},
    {id = "arsenal", name = "Arsenal", branch = "CEPHANELİK", x = 0.79, y = 6, cost = 105, requires = {"unlock_meteor"}, description = "Tüm silah hasarı %4 artar.", effects = {damage = 0.04}},
    {id = "war_engine", name = "Savaş Makinesi", branch = "CEPHANELİK", x = 0.79, y = 7, cost = 160, requires = {"arsenal"}, description = "Tüm silah hasarı %5 artar.", effects = {damage = 0.05}},
    {id = "payload", name = "Ağır Mühimmat", branch = "CEPHANELİK", x = 0.79, y = 8, cost = 240, requires = {"war_engine"}, description = "Tüm silah hasarı %5 artar.", effects = {damage = 0.05}},
    {id = "armory", name = "Sonsuz Cephanelik", branch = "CEPHANELİK", x = 0.79, y = 9, cost = 360, requires = {"payload"}, description = "Tüm silah hasarı %6 artar.", effects = {damage = 0.06}},
    {id = "disc_engine", name = "Disk Motoru", branch = "CEPHANELİK", x = 0.70, y = 10, cost = 450, requires = {"armory"}, description = "Disk hasarı %10 artar ve 2 ek hedef deler.", effects = {discDamage = 0.10, discPierce = 2}},
    {id = "meteor_core", name = "Meteor Çekirdeği", branch = "CEPHANELİK", x = 0.88, y = 10, cost = 470, requires = {"armory"}, description = "Meteor 1 ek çarpma yapar ve %16 daha fazla hasar verir.", effects = {meteorCount = 1, meteorDamage = 0.16}},
    {id = "rift_anchor", name = "Yarık Çapası", branch = "CEPHANELİK", x = 0.70, y = 11, cost = 560, requires = {"disc_engine"}, description = "Yarık alanı genişler ve %18 daha fazla hasar verir.", effects = {riftRadius = 18, riftDamage = 0.18}},
    {id = "mine_foundry", name = "Mayın Dökümhanesi", branch = "CEPHANELİK", x = 0.88, y = 11, cost = 580, requires = {"meteor_core"}, description = "Mayın 1 ek mayın bırakır ve %14 daha fazla hasar verir.", effects = {mineCount = 1, mineDamage = 0.14}},
    {id = "fragmentation_1", name = "Parçalanma I", branch = "CEPHANELİK", x = 0.79, y = 12, cost = 680, requires = {"rift_anchor", "mine_foundry"}, description = "Ölen düşmanlar rastgele yönlere 3 kısa menzilli parça fırlatır.", effects = {deathShards = 3}},
    {id = "fragmentation_2", name = "Parçalanma II", branch = "CEPHANELİK", x = 0.79, y = 13, cost = 840, requires = {"fragmentation_1"}, description = "Ölüm parçacığı sayısı +2, parça hasarı +4.", effects = {deathShards = 2, deathShardDamage = 4}},

    {id = "survival_core", name = "Direnç Çekirdeği", branch = "DAYANIKLILIK", x = 0.08, y = 10, cost = 430, requires = {"bastion"}, description = "Başlangıç canı +20, alınan hasar %3 azalır.", effects = {maxHp = 20, armor = 0.03}},
    {id = "recovery_loop", name = "Yenilenme Döngüsü", branch = "DAYANIKLILIK", x = 0.08, y = 11, cost = 560, requires = {"survival_core"}, description = "Başlangıç canı +12, can paketleri %10 daha güçlü.", effects = {maxHp = 12, heal = 0.10}},

    {id = "adrenaline", name = "Adrenalin Hattı", branch = "ÇEVİKLİK", x = 0.24, y = 10, cost = 430, requires = {"momentum"}, description = "Hareket hızı %4, silah hızı %3 artar.", effects = {speed = 0.04, cooldown = 0.03}},
    {id = "collector_star", name = "Toplayıcı Yıldız", branch = "ÇEVİKLİK", x = 0.24, y = 11, cost = 560, requires = {"adrenaline"}, description = "Toplama alanı +20, deneyim kazanımı %5 artar.", effects = {pickup = 20, xp = 0.05}},

    {id = "synthesis", name = "Sentez", branch = "ZİRVE", x = 0.47, y = 14, cost = 1100, requires = {"recovery_loop", "collector_star", "ricochet_2", "nova_engine", "orbit_drive", "fragmentation_2"}, description = "Tüm ana dallar birleşir: hasar %10, silah hızı %5, can +24.", effects = {damage = 0.10, cooldown = 0.05, maxHp = 24}},

    {id = "stellar_gate", name = "Yıldız Kapısı", branch = "YILDIZ", tier = 2, x = 0.47, y = 15, cost = 1200, requires = {"synthesis"}, description = "İkinci ağaç açılır: hasar %16, silah hızı %5, can +40, deneyim %8.", effects = {damage = 0.16, cooldown = 0.05, maxHp = 40, xp = 0.08, pickup = 20}},
    {id = "starforged_pulse", name = "Yıldız Pulse", branch = "YILDIZ", tier = 2, x = 0.24, y = 16, cost = 1380, requires = {"stellar_gate"}, description = "Pulse hasarı %18 artar; Pulse, Needle ve Disk 1 kez daha seker.", effects = {pulseDamage = 0.18, needleDamage = 0.12, ricochet = 1}},
    {id = "storm_circuit", name = "Fırtına Devresi", branch = "YILDIZ", tier = 2, x = 0.38, y = 16, cost = 1420, requires = {"stellar_gate"}, description = "Volt 1 ek hedefe seker; Volt ve Yıldırım hasarı artar.", effects = {voltJumps = 1, voltDamage = 0.18, lightningDamage = 0.12, lightningStrikes = 1}},
    {id = "event_horizon", name = "Olay Ufku", branch = "YILDIZ", tier = 2, x = 0.52, y = 16, cost = 1460, requires = {"stellar_gate"}, description = "Nova ve Yarık daha geniş, daha hızlı ve daha yıkıcı olur.", effects = {novaRadius = 30, novaCooldown = 0.16, novaDamage = 0.18, riftCount = 1, riftDamage = 0.16}},
    {id = "orbital_crown", name = "Yörünge Tacı", branch = "YILDIZ", tier = 2, x = 0.66, y = 16, cost = 1420, requires = {"stellar_gate"}, description = "Orbit hızı ve hasarı artar; alınan hasar biraz azalır.", effects = {orbitSpeed = 0.80, orbitDamage = 10, armor = 0.04}},
    {id = "cataclysm_forge", name = "Kıyamet Ocağı", branch = "YILDIZ", tier = 2, x = 0.80, y = 16, cost = 1480, requires = {"stellar_gate"}, description = "Meteor ve Mayın 1 ek patlama üretir, ikisinin hasarı artar.", effects = {meteorCount = 1, meteorDamage = 0.22, mineCount = 1, mineDamage = 0.18}},

    {id = "survival_protocol", name = "Hayatta Kalma Protokolü", branch = "YILDIZ", tier = 2, x = 0.16, y = 17, cost = 1650, requires = {"starforged_pulse"}, description = "Can +55, alınan hasar %7 azalır, can paketleri %18 güçlenir.", effects = {maxHp = 55, armor = 0.07, heal = 0.18}},
    {id = "velocity_protocol", name = "Hız Protokolü", branch = "YILDIZ", tier = 2, x = 0.30, y = 17, cost = 1680, requires = {"storm_circuit"}, description = "Hareket hızı %8, silah hızı %5, deneyim %6 artar.", effects = {speed = 0.08, cooldown = 0.05, xp = 0.06}},
    {id = "prism_barrage", name = "Prizma Barajı", branch = "YILDIZ", tier = 2, x = 0.44, y = 17, cost = 1720, requires = {"storm_circuit", "event_horizon"}, description = "Laser kalınlaşır; Laser ve Disk çok daha sert vurur.", effects = {laserWidth = 3, laserDamage = 0.20, discPierce = 3, discDamage = 0.18}},
    {id = "shard_storm", name = "Parça Fırtınası", branch = "YILDIZ", tier = 2, x = 0.58, y = 17, cost = 1740, requires = {"event_horizon", "orbital_crown"}, description = "Ölen düşmanlar daha fazla parça saçar; sekme sayısı artar.", effects = {deathShards = 4, deathShardDamage = 8, ricochet = 1}},
    {id = "magnetosphere", name = "Manyetosfer", branch = "YILDIZ", tier = 2, x = 0.72, y = 17, cost = 1680, requires = {"cataclysm_forge"}, description = "Toplama alanı +40, deneyim kazanımı %10 artar.", effects = {pickup = 40, xp = 0.10}},

    {id = "overdrive_chamber", name = "Aşırı Yük Odası", branch = "YILDIZ", tier = 2, x = 0.30, y = 18, cost = 1950, requires = {"survival_protocol", "velocity_protocol"}, description = "Koşulara 3 Aşırı Yük dayanıklılığı, %18 hasar ve %9 tempo ile başlarsın.", effects = {overdriveVitalityStart = 3, overdriveDamageStart = 0.18, overdriveHasteStart = 0.09}},
    {id = "convergence_core", name = "Yakınsama Çekirdeği", branch = "YILDIZ", tier = 2, x = 0.52, y = 18, cost = 2050, requires = {"prism_barrage", "shard_storm"}, description = "Tüm hasar %22, silah hızı %6, can +50.", effects = {damage = 0.22, cooldown = 0.06, maxHp = 50}},
    {id = "century_engine", name = "Yüzüncü Seviye Motoru", branch = "YILDIZ", tier = 2, x = 0.74, y = 18, cost = 2100, requires = {"shard_storm", "magnetosphere"}, description = "100. seviye koşuları için deneyim %12, hasar %18 ve can +45.", effects = {xp = 0.12, damage = 0.18, maxHp = 45}},

    {id = "eternal_constellation", name = "Sonsuz Takımyıldız", branch = "YILDIZ", tier = 2, x = 0.52, y = 19, cost = 2600, requires = {"overdrive_chamber", "convergence_core", "century_engine"}, description = "İkinci ağacın zirvesi: hasar %25, silah hızı %6, can +80, zırh %5.", effects = {damage = 0.25, cooldown = 0.06, maxHp = 80, armor = 0.05}}
}

local nodeById = {}
for _, node in ipairs(Progression.nodes) do
    nodeById[node.id] = node
end

local function defaultData()
    return {currency = 0, lifetime = 0, runs = 0, best = 0, owned = {}}
end

function Progression.node(id)
    return nodeById[id]
end

function Progression.load()
    local data = defaultData()
    if not love.filesystem.getInfo("mastery.save") then
        return data
    end
    local contents = love.filesystem.read("mastery.save")
    for line in (contents or ""):gmatch("[^\r\n]+") do
        local key, value = line:match("^([^=]+)=(.+)$")
        if key == "currency" or key == "lifetime" or key == "runs" or key == "best" then
            data[key] = tonumber(value) or data[key]
        elseif key == "node" and nodeById[value] then
            data.owned[value] = true
        end
    end
    return data
end

function Progression.save(data)
    local lines = {
        "currency=" .. math.floor(data.currency),
        "lifetime=" .. math.floor(data.lifetime),
        "runs=" .. math.floor(data.runs),
        "best=" .. math.floor(data.best)
    }
    for _, node in ipairs(Progression.nodes) do
        if data.owned[node.id] then
            lines[#lines + 1] = "node=" .. node.id
        end
    end
    love.filesystem.write("mastery.save", table.concat(lines, "\n"))
end

function Progression.available(data, node)
    if data.owned[node.id] then return false, "ALINDI" end
    if node.tier == 2 and not data.owned.synthesis then
        return false, "ÖN KOŞUL: " .. nodeById.synthesis.name
    end
    for _, requiredId in ipairs(node.requires or {}) do
        if not data.owned[requiredId] then
            return false, "ÖN KOŞUL: " .. nodeById[requiredId].name
        end
    end
    if data.currency < node.cost then
        return false, "USTALIK YETERSİZ"
    end
    return true
end

function Progression.purchase(data, id)
    local node = nodeById[id]
    if not node then return false, "DÜĞÜM BULUNAMADI" end
    local available, reason = Progression.available(data, node)
    if not available then return false, reason end
    data.currency = data.currency - node.cost
    data.owned[node.id] = true
    Progression.save(data)
    return true
end

function Progression.baseComplete(data)
    for _, node in ipairs(Progression.nodes) do
        if node.tier ~= 2 and not data.owned[node.id] then
            return false
        end
    end
    return true
end

function Progression.isVisible(data, node)
    return node.tier ~= 2 or data.owned.synthesis or Progression.baseComplete(data)
end

function Progression.visibleNodeEntries(data)
    local entries = {}
    for index, node in ipairs(Progression.nodes) do
        if Progression.isVisible(data, node) then
            entries[#entries + 1] = {index = index, node = node}
        end
    end
    return entries
end

function Progression.bonuses(data)
    local result = {
        maxHp = 0, speed = 0, pickup = 0, xp = 0, cooldown = 0, damage = 0, armor = 0, heal = 0,
        ricochet = 0, deathShards = 0, deathShardDamage = 0, apex = false, ascended = false
    }
    for _, node in ipairs(Progression.nodes) do
        if data.owned[node.id] then
            for key, amount in pairs(node.effects or {}) do
                result[key] = (result[key] or 0) + amount
            end
        end
    end
    if Progression.baseComplete(data) then
        result.apex = true
        result.damage = result.damage + 0.18
        result.cooldown = result.cooldown + 0.08
        result.maxHp = result.maxHp + 35
        result.armor = result.armor + 0.06
        result.heal = result.heal + 0.10
        result.xp = result.xp + 0.08
        result.pickup = result.pickup + 24
    end
    if Progression.countOwned(data) == #Progression.nodes then
        result.ascended = true
        result.damage = result.damage + 0.25
        result.cooldown = result.cooldown + 0.06
        result.maxHp = result.maxHp + 80
        result.armor = result.armor + 0.05
        result.xp = result.xp + 0.12
        result.pickup = result.pickup + 32
    end
    return result
end

function Progression.maxRow(data)
    local maxRow = 1
    for _, node in ipairs(Progression.nodes) do
        if not data or Progression.isVisible(data, node) then
            maxRow = math.max(maxRow, node.y)
        end
    end
    return maxRow
end

function Progression.unlocks(data)
    local unlocks = {}
    for _, node in ipairs(Progression.nodes) do
        if data.owned[node.id] and node.unlock then
            unlocks[node.unlock] = true
        end
    end
    return unlocks
end

function Progression.reward(score, elapsed, level)
    local survival = math.floor(elapsed / 20)
    local performance = math.floor(math.sqrt(math.max(0, score)) * 0.52)
    local growth = math.floor(math.max(0, level - 1) * 0.72)
    return math.max(8, 4 + survival + performance + growth)
end

function Progression.countOwned(data, entries)
    local count = 0
    local source = entries or Progression.nodes
    for _, item in ipairs(source) do
        local node = item.node or item
        if data.owned[node.id] then
            count = count + 1
        end
    end
    return count
end

function Progression.award(data, score, elapsed, level)
    local reward = Progression.reward(score, elapsed, level)
    data.currency = data.currency + reward
    data.lifetime = data.lifetime + reward
    data.runs = data.runs + 1
    data.best = math.max(data.best, score)
    Progression.save(data)
    return reward
end

function Progression.navigate(index, direction, data)
    local source = Progression.nodes[index]
    if data and (not source or not Progression.isVisible(data, source)) then
        local entries = Progression.visibleNodeEntries(data)
        return entries[1] and entries[1].index or index
    end
    local bestIndex, bestScore
    local entries = data and Progression.visibleNodeEntries(data)
    if not entries then
        entries = {}
        for candidateIndex, candidate in ipairs(Progression.nodes) do
            entries[#entries + 1] = {index = candidateIndex, node = candidate}
        end
    end
    for _, entry in ipairs(entries) do
        local candidateIndex, candidate = entry.index, entry.node
        if candidateIndex ~= index then
            local dx = candidate.x - source.x
            local dy = candidate.y - source.y
            local valid = (direction == "left" and dx < -0.01)
                or (direction == "right" and dx > 0.01)
                or (direction == "up" and dy < 0)
                or (direction == "down" and dy > 0)
            if valid then
                local primary = (direction == "left" or direction == "right") and math.abs(dx) or math.abs(dy)
                local secondary = (direction == "left" or direction == "right") and math.abs(dy) or math.abs(dx) * 7
                local score = primary + secondary
                if not bestScore or score < bestScore then
                    bestIndex, bestScore = candidateIndex, score
                end
            end
        end
    end
    return bestIndex or index
end

return Progression
