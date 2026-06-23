local utf8 = require("utf8")
local Util = require("src.util")

local EnemyEditor = {}
EnemyEditor.__index = EnemyEditor

local tabs = {
    {
        id = "general", label = "GENERAL",
        fields = {
            {id = "name", label = "Name", kind = "text"},
            {id = "enabled", label = "Active in game", kind = "boolean"},
            {id = "shape", label = "Shape", kind = "choice", options = "shapes"},
            {id = "elite", label = "Elite glow", kind = "boolean"},
            {id = "r", label = "Radius", kind = "number", min = 6, max = 110, step = 1},
            {id = "hp", label = "Base health", kind = "number", min = 1, max = 10000, step = 10},
            {id = "speed", label = "Movement speed", kind = "number", min = 0, max = 420, step = 2},
            {id = "damage", label = "Contact damage", kind = "number", min = 0, max = 250, step = 1},
            {id = "xp", label = "Dropped XP", kind = "number", min = 0, max = 1000, step = 1},
            {id = "score", label = "Death score", kind = "number", min = 0, max = 100000, step = 10},
            {id = "power", label = "Threat power", kind = "number", min = 0, max = 500, step = 1}
        }
    },
    {
        id = "spawn", label = "SPAWN",
        fields = {
            {id = "spawnMode", label = "Spawn mode", kind = "choice", options = "spawnModes"},
            {id = "minLevel", label = "Appears after level", kind = "number", min = 1, max = 200, step = 1},
            {id = "minTime", label = "Appears after second", kind = "number", min = 0, max = 3600, step = 5},
            {id = "spawnWeight", label = "Wave weight", kind = "number", min = 0, max = 1000, step = 1},
            {id = "firstSpawn", label = "First event second", kind = "number", min = 0, max = 3600, step = 5},
            {id = "spawnInterval", label = "Event interval", kind = "number", min = 1, max = 1200, step = 1},
            {id = "minSpawnInterval", label = "Minimum interval", kind = "number", min = 1, max = 1200, step = 1},
            {id = "intervalDecay", label = "Interval decay", kind = "number", min = 0, max = 2, step = 0.005, decimals = 3},
            {id = "spawnDistance", label = "Fixed spawn distance", kind = "number", min = 0, max = 1600, step = 10}
        }
    },
    {
        id = "behavior", label = "BEHAVIOR",
        fields = {
            {id = "movement", label = "Movement", kind = "choice", options = "movements"},
            {id = "gemCount", label = "Gem pieces", kind = "number", min = 0, max = 50, step = 1},
            {id = "noPickupDrops", label = "Disable special drops", kind = "boolean"},
            {id = "splitKind", label = "Splits into", kind = "enemy"},
            {id = "splitCount", label = "Split count", kind = "number", min = 0, max = 16, step = 1},
            {id = "summonKind", label = "Summons", kind = "enemy"},
            {id = "summonCount", label = "Summon count", kind = "number", min = 0, max = 20, step = 1},
            {id = "summonInterval", label = "Summon interval", kind = "number", min = 0.5, max = 120, step = 0.5, decimals = 1}
        }
    },
    {
        id = "ranged", label = "RANGED",
        fields = {
            {id = "ranged", label = "Ranged attack", kind = "boolean"},
            {id = "shotInterval", label = "Shot interval", kind = "number", min = 0.1, max = 60, step = 0.1, decimals = 1},
            {id = "shotVariance", label = "Shot variance", kind = "number", min = 0, max = 10, step = 0.1, decimals = 1},
            {id = "projectileSpeed", label = "Projectile speed", kind = "number", min = 10, max = 800, step = 5},
            {id = "projectileRadius", label = "Projectile radius", kind = "number", min = 2, max = 40, step = 1},
            {id = "projectileDamage", label = "Damage multiplier", kind = "number", min = 0, max = 5, step = 0.05, decimals = 2},
            {id = "projectileCount", label = "Projectile count", kind = "number", min = 1, max = 12, step = 1},
            {id = "projectileSpread", label = "Projectile spread", kind = "number", min = 0, max = 2, step = 0.02, decimals = 2},
            {id = "shotPitch", label = "Sound pitch", kind = "number", min = 0.1, max = 3, step = 0.05, decimals = 2}
        }
    },
    {
        id = "color", label = "COLOR",
        fields = {
            {id = "color.1", label = "Body red", kind = "number", min = 0, max = 1, step = 0.01, decimals = 2},
            {id = "color.2", label = "Body green", kind = "number", min = 0, max = 1, step = 0.01, decimals = 2},
            {id = "color.3", label = "Body blue", kind = "number", min = 0, max = 1, step = 0.01, decimals = 2},
            {id = "projectileColor.1", label = "Projectile red", kind = "number", min = 0, max = 1, step = 0.01, decimals = 2},
            {id = "projectileColor.2", label = "Projectile green", kind = "number", min = 0, max = 1, step = 0.01, decimals = 2},
            {id = "projectileColor.3", label = "Projectile blue", kind = "number", min = 0, max = 1, step = 0.01, decimals = 2}
        }
    },
    {
        id = "draw", label = "DRAW",
        fields = {}
    }
}

local translations = {
    tr = {
        kicker = "İÇERİK ATÖLYESİ", title = "Düşman Tasarım Editörü",
        subtitle = "Düşmanları fareyle düzenle. Kaydedilen şablonlar yeni koşularda doğrudan kullanılır.",
        templates = "DÜŞMAN ŞABLONLARI", preview = "CANLI ÖNİZLEME", id = "Kimlik",
        new = "YENİ", duplicate = "ÇOĞALT", delete = "SİL", random_enemy = "RASTGELE DÜŞMAN", auto_level = "SEVİYE HESAPLA",
        reset = "VARSAYILAN", save = "KAYDET", close = "KAPAT",
        saved = "Düşman şablonları kaydedildi.", resetDone = "Varsayılan düşmanlar geri yüklendi.",
        deleteBlocked = "Yerleşik düşman silinemez; devre dışı bırakabilirsin.", deleted = "Özel düşman silindi.",
        footer = "Fare: seç, kaydırıcıları sürükle ve sekmeleri değiştir. ESC: ana menü.",
        file = "Kayıt dosyası", custom = "ÖZEL", builtin = "YERLEŞİK", none = "none",
        wave = "dalga", event = "periyodik", child = "yavru", chase = "takip", dash = "atılma", static = "sabit",
        tab_general = "GENEL", tab_spawn = "DOĞUM", tab_behavior = "DAVRANIŞ", tab_ranged = "MENZİLLİ", tab_color = "RENK", tab_draw = "ÇİZİM",
        draw_title = "ÖZEL ŞEKİL ÇİZİM ALANI", draw_pencil = "KALEM", draw_nodes = "KÖŞELER", draw_undo = "GERİ AL",
        draw_clear = "TEMİZLE", draw_star = "YILDIZ ÖRNEĞİ", draw_fix = "DÜZELT", draw_smooth = "YUMUŞAT",
        draw_random = "RASTGELE", draw_points = "Nokta sayısı: %d / 64",
        draw_snap = "SNAP", draw_snap_on = "SNAP AÇIK", draw_snap_off = "SNAP KAPALI", draw_grid = "IZGARA %d",
        draw_help = "Kalem: basılı tutup çiz. Köşeler: tıklayarak ekle, sürükleyerek taşı. Sağ tık: köşe sil.",
        draw_shape_hint = "Çizim yaptığında şekil otomatik olarak ÖZEL olur. En az 3 nokta gerekir.",
        active = "AKTİF", passive = "KAPALI"
    },
    en = {
        kicker = "CONTENT WORKSHOP", title = "Enemy Design Editor",
        subtitle = "Edit enemies with the mouse. Saved templates are used directly in new runs.",
        templates = "ENEMY TEMPLATES", preview = "LIVE PREVIEW", id = "Identifier",
        new = "NEW", duplicate = "DUPLICATE", delete = "DELETE", random_enemy = "RANDOM ENEMY", auto_level = "CALCULATE LEVEL",
        reset = "DEFAULTS", save = "SAVE", close = "CLOSE",
        saved = "Enemy templates saved.", resetDone = "Default enemies restored.",
        deleteBlocked = "Built-in enemies cannot be deleted; disable them instead.", deleted = "Custom enemy deleted.",
        footer = "Mouse: select, drag sliders and change tabs. ESC: main menu.",
        file = "Save file", custom = "CUSTOM", builtin = "BUILT-IN", none = "none",
        wave = "wave", event = "event", child = "child", chase = "chase", dash = "dash", static = "static",
        tab_general = "GENERAL", tab_spawn = "SPAWN", tab_behavior = "BEHAVIOR", tab_ranged = "RANGED", tab_color = "COLOR", tab_draw = "DRAW",
        draw_title = "CUSTOM SHAPE CANVAS", draw_pencil = "PENCIL", draw_nodes = "NODES", draw_undo = "UNDO",
        draw_clear = "CLEAR", draw_star = "STAR SAMPLE", draw_fix = "FIX", draw_smooth = "SMOOTH",
        draw_random = "RANDOM", draw_points = "Points: %d / 64",
        draw_snap = "SNAP", draw_snap_on = "SNAP ON", draw_snap_off = "SNAP OFF", draw_grid = "GRID %d",
        draw_help = "Pencil: hold and draw. Nodes: click to add, drag to move. Right click: remove node.",
        draw_shape_hint = "Drawing automatically selects CUSTOM shape. At least 3 points are required.",
        active = "ACTIVE", passive = "OFF"
    },
    de = {
        kicker = "INHALTSWERKSTATT", title = "Gegner-Editor",
        subtitle = "Bearbeite Gegner mit der Maus. Gespeicherte Vorlagen gelten für neue Läufe.",
        templates = "GEGNERVORLAGEN", preview = "LIVE-VORSCHAU", id = "Kennung",
        new = "NEU", duplicate = "DUPLIZIEREN", delete = "LÖSCHEN", random_enemy = "ZUFALLSGEGNER", auto_level = "LEVEL BERECHNEN",
        reset = "STANDARD", save = "SPEICHERN", close = "SCHLIESSEN",
        saved = "Gegnervorlagen gespeichert.", resetDone = "Standardgegner wiederhergestellt.",
        deleteBlocked = "Eingebaute Gegner können nur deaktiviert werden.", deleted = "Eigener Gegner gelöscht.",
        footer = "Maus: auswählen, Regler ziehen und Tabs wechseln. ESC: Hauptmenü.",
        file = "Speicherdatei", custom = "EIGEN", builtin = "STANDARD", none = "none",
        wave = "Welle", event = "Ereignis", child = "Kind", chase = "Verfolgung", dash = "Sprint", static = "statisch",
        tab_general = "ALLGEMEIN", tab_spawn = "SPAWN", tab_behavior = "VERHALTEN", tab_ranged = "FERNKAMPF", tab_color = "FARBE", tab_draw = "ZEICHNEN",
        draw_title = "EIGENE FORM ZEICHNEN", draw_pencil = "STIFT", draw_nodes = "PUNKTE", draw_undo = "ZURÜCK",
        draw_clear = "LEEREN", draw_star = "STERN", draw_fix = "KORRIGIEREN", draw_smooth = "GLÄTTEN",
        draw_random = "ZUFALL", draw_points = "Punkte: %d / 64",
        draw_snap = "RASTER", draw_snap_on = "RASTER AN", draw_snap_off = "RASTER AUS", draw_grid = "RASTER %d",
        draw_help = "Stift: gedrückt halten und zeichnen. Punkte: hinzufügen und ziehen. Rechtsklick: Punkt löschen.",
        draw_shape_hint = "Beim Zeichnen wird automatisch EIGENE FORM gewählt. Mindestens 3 Punkte sind nötig.",
        active = "AKTIV", passive = "AUS"
    }
}

local fieldLabels = {
    tr = {
        name = "Ad", enabled = "Oyunda aktif", shape = "Şekil", elite = "Elit parıltı", r = "Yarıçap",
        hp = "Temel can", speed = "Hareket hızı", damage = "Temas hasarı", xp = "Bıraktığı deneyim",
        score = "Ölüm skoru", power = "Tehdit gücü", spawnMode = "Doğum biçimi", minLevel = "Çıkacağı asgari seviye",
        minTime = "Çıkacağı asgari saniye", spawnWeight = "Dalga ağırlığı", firstSpawn = "İlk periyodik doğum",
        spawnInterval = "Doğum aralığı", minSpawnInterval = "Asgari doğum aralığı", intervalDecay = "Aralık azalması",
        spawnDistance = "Sabit doğum mesafesi", movement = "Hareket biçimi", gemCount = "Deneyim parçası sayısı",
        noPickupDrops = "Özel düşüşleri kapat", splitKind = "Ölünce bölüneceği tip", splitCount = "Parça sayısı",
        summonKind = "Yavrulayacağı tip", summonCount = "Yavru sayısı", summonInterval = "Yavrulama aralığı",
        ranged = "Menzilli saldırı", shotInterval = "Atış aralığı", shotVariance = "Atış sapması",
        projectileSpeed = "Mermi hızı", projectileRadius = "Mermi yarıçapı", projectileDamage = "Mermi hasar çarpanı",
        projectileCount = "Mermi sayısı", projectileSpread = "Mermi yayılımı", shotPitch = "Ses perdesi",
        ["color.1"] = "Gövde kırmızı", ["color.2"] = "Gövde yeşil", ["color.3"] = "Gövde mavi",
        ["projectileColor.1"] = "Mermi kırmızı", ["projectileColor.2"] = "Mermi yeşil", ["projectileColor.3"] = "Mermi mavi"
    }
}

local function copyColor(color, alpha)
    return color[1], color[2], color[3], alpha or color[4] or 1
end

local function inside(x, y, area)
    return x >= area.x and x <= area.x + area.w and y >= area.y and y <= area.y + area.h
end

local function round(value, decimals)
    local multiplier = 10 ^ (decimals or 0)
    return math.floor(value * multiplier + 0.5) / multiplier
end

local function pointAngle(y, x)
    if math.atan2 then return math.atan2(y, x) end
    if x > 0 then return math.atan(y / x) end
    if x < 0 and y >= 0 then return math.atan(y / x) + math.pi end
    if x < 0 then return math.atan(y / x) - math.pi end
    if y > 0 then return math.pi / 2 end
    if y < 0 then return -math.pi / 2 end
    return 0
end

local function getValue(template, id)
    local key, index = id:match("^([%w_]+)%.(%d)$")
    if key then return template[key][tonumber(index)] end
    return template[id]
end

local function setValue(template, id, value)
    local key, index = id:match("^([%w_]+)%.(%d)$")
    if key then
        template[key][tonumber(index)] = value
    else
        template[id] = value
    end
end

function EnemyEditor.new(catalog, fonts, colors)
    local self = setmetatable({}, EnemyEditor)
    self.catalog = catalog
    self.fonts = fonts
    self.colors = colors
    self.selected = 1
    self.tab = 1
    self.scroll = 0
    self.listScroll = 0
    self.hitAreas = {}
    self.dragging = nil
    self.shapeTool = "pencil"
    self.gridSnap = true
    self.gridSteps = 8
    self.shapeStroke = false
    self.activeText = nil
    self.message = catalog.loadMessage or ""
    return self
end

function EnemyEditor:setFonts(fonts)
    self.fonts = fonts
end

function EnemyEditor:text(key, ...)
    local language = self.language or "tr"
    local value = (translations[language] or translations.tr)[key] or key
    return select("#", ...) > 0 and string.format(value, ...) or value
end

function EnemyEditor:fieldLabel(field)
    return (fieldLabels[self.language] or {})[field.id] or field.label
end

function EnemyEditor:template()
    return self.catalog.templates[self.selected]
end

function EnemyEditor:addHit(x, y, w, h, action, payload)
    self.hitAreas[#self.hitAreas + 1] = {x = x, y = y, w = w, h = h, action = action, payload = payload}
end

function EnemyEditor:panel(x, y, w, h, radius)
    love.graphics.setColor(0.006, 0.014, 0.026, 0.90)
    love.graphics.rectangle("fill", x, y, w, h, radius or 10, radius or 10)
    love.graphics.setColor(copyColor(self.colors.border, 0.62))
    love.graphics.rectangle("line", x, y, w, h, radius or 10, radius or 10)
end

function EnemyEditor:button(label, x, y, w, h, action, payload, accent)
    love.graphics.setColor(copyColor(accent and self.colors.green or self.colors.panelRaised, accent and 0.22 or 0.90))
    love.graphics.rectangle("fill", x, y, w, h, 7, 7)
    love.graphics.setColor(copyColor(accent and self.colors.green or self.colors.border, 0.82))
    love.graphics.rectangle("line", x, y, w, h, 7, 7)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(accent and self.colors.green or self.colors.white))
    love.graphics.printf(label, x, y + 9, w, "center")
    self:addHit(x, y, w, h, action, payload)
end

function EnemyEditor:options(name)
    if name == "enemy" then
        local result = {"none"}
        for _, template in ipairs(self.catalog.templates) do result[#result + 1] = template.id end
        return result
    end
    return self.catalog[name]
end

function EnemyEditor:cycle(field, direction)
    local template = self:template()
    local options = field.kind == "enemy" and self:options("enemy") or self:options(field.options)
    local current = getValue(template, field.id) or "none"
    local selected = 1
    for index, option in ipairs(options) do
        if option == current then selected = index break end
    end
    selected = ((selected - 1 + direction) % #options) + 1
    local value = options[selected]
    setValue(template, field.id, value == "none" and nil or value)
end

function EnemyEditor:setSlider(field, mouseX, x, width)
    local ratio = Util.clamp((mouseX - x) / width, 0, 1)
    local value = round(field.min + (field.max - field.min) * ratio, field.decimals)
    if not field.decimals then value = math.floor(value + 0.5) end
    setValue(self:template(), field.id, value)
end

function EnemyEditor:adjust(field, direction)
    local value = tonumber(getValue(self:template(), field.id)) or field.min
    setValue(self:template(), field.id, Util.clamp(round(value + field.step * direction, field.decimals), field.min, field.max))
end

function EnemyEditor:shapePoint(area, x, y)
    local radius = math.min(area.w, area.h) * 0.43
    local pointX = Util.clamp((x - area.x - area.w / 2) / radius, -1, 1)
    local pointY = Util.clamp((y - area.y - area.h / 2) / radius, -1, 1)
    if self.gridSnap then
        local step = 1 / self.gridSteps
        pointX = Util.clamp(round(pointX / step) * step, -1, 1)
        pointY = Util.clamp(round(pointY / step) * step, -1, 1)
    end
    return {
        x = pointX,
        y = pointY
    }
end

function EnemyEditor:shapeScreenPoint(area, point)
    local radius = math.min(area.w, area.h) * 0.43
    return area.x + area.w / 2 + point.x * radius, area.y + area.h / 2 + point.y * radius
end

function EnemyEditor:nearestShapePoint(area, x, y)
    local nearest, nearestDistance
    for index, point in ipairs(self:template().customPoints) do
        local pointX, pointY = self:shapeScreenPoint(area, point)
        local distance = (pointX - x) ^ 2 + (pointY - y) ^ 2
        if distance <= 14 ^ 2 and (not nearestDistance or distance < nearestDistance) then
            nearest, nearestDistance = index, distance
        end
    end
    return nearest
end

function EnemyEditor:addShapePoint(area, x, y, force)
    local points = self:template().customPoints
    if #points >= 64 then return end
    local point = self:shapePoint(area, x, y)
    local previous = points[#points]
    if force or not previous or (point.x - previous.x) ^ 2 + (point.y - previous.y) ^ 2 >= 0.045 ^ 2 then
        points[#points + 1] = point
    end
end

function EnemyEditor:snapShapePoint(point)
    if not self.gridSnap then return point end
    local step = 1 / self.gridSteps
    return {
        x = Util.clamp(round(point.x / step) * step, -1, 1),
        y = Util.clamp(round(point.y / step) * step, -1, 1)
    }
end

function EnemyEditor:cleanShape(sortPoints)
    local source = self:template().customPoints
    if #source < 2 then return end
    local points = {}
    for _, point in ipairs(source) do
        local previous = points[#points]
        if not previous or (point.x - previous.x) ^ 2 + (point.y - previous.y) ^ 2 >= 0.035 ^ 2 then
            points[#points + 1] = {x = point.x, y = point.y}
        end
    end
    if #points > 2 and (points[1].x - points[#points].x) ^ 2 + (points[1].y - points[#points].y) ^ 2 < 0.06 ^ 2 then
        table.remove(points)
    end
    if #points < 2 then return end

    local centerX, centerY = 0, 0
    for _, point in ipairs(points) do
        centerX = centerX + point.x
        centerY = centerY + point.y
    end
    centerX, centerY = centerX / #points, centerY / #points
    if sortPoints and #points >= 3 then
        table.sort(points, function(a, b)
            return pointAngle(a.y - centerY, a.x - centerX) < pointAngle(b.y - centerY, b.x - centerX)
        end)
    end

    local maximum = 0
    for _, point in ipairs(points) do
        point.x, point.y = point.x - centerX, point.y - centerY
        maximum = math.max(maximum, math.sqrt(point.x ^ 2 + point.y ^ 2))
    end
    local scale = maximum > 0 and 0.94 / maximum or 1
    local cleaned = {}
    for _, point in ipairs(points) do
        point = self:snapShapePoint({x = point.x * scale, y = point.y * scale})
        local previous = cleaned[#cleaned]
        if not previous or (point.x - previous.x) ^ 2 + (point.y - previous.y) ^ 2 >= 0.025 ^ 2 then
            cleaned[#cleaned + 1] = point
        end
    end
    self:template().customPoints = cleaned
end

function EnemyEditor:smoothShape()
    self:cleanShape(true)
    local source = self:template().customPoints
    if #source < 3 then return end
    local points = {}
    for index, point in ipairs(source) do
        local previous = source[((index - 2) % #source) + 1]
        local following = source[(index % #source) + 1]
        points[index] = {
            x = (previous.x + point.x * 2 + following.x) / 4,
            y = (previous.y + point.y * 2 + following.y) / 4
        }
    end
    self:template().customPoints = points
    self:cleanShape(true)
end

function EnemyEditor:finishShapeStroke()
    if not self.shapeStroke then return end
    self:cleanShape(true)
end

function EnemyEditor:randomShape()
    local template = self:template()
    template.shape = "custom"
    template.customPoints = self.catalog.randomShape()
end

function EnemyEditor:recommendedLevel(template)
    return self.catalog.recommendedLevel and self.catalog.recommendedLevel(template) or template.minLevel
end

function EnemyEditor:recalculateLevel()
    local template = self:template()
    if self.catalog.threatRating then template.power = math.floor(self.catalog.threatRating(template) + 0.5) end
    template.minLevel = self:recommendedLevel(template)
    template.minTime = math.max(0, (template.minLevel - 1) * 14)
end

function EnemyEditor:shapeCanvasPressed(area, x, y, button)
    local template = self:template()
    template.shape = "custom"
    if button == 2 or button == 3 then
        local index = self:nearestShapePoint(area, x, y)
        if index then table.remove(template.customPoints, index) end
        return
    end
    if button ~= 1 then return end
    if self.shapeTool == "pencil" then
        template.customPoints = {}
        self.shapeStroke = {area = area}
        self:addShapePoint(area, x, y, true)
    else
        local index = self:nearestShapePoint(area, x, y)
        if not index then
            self:addShapePoint(area, x, y, true)
            index = #template.customPoints
        end
        self.dragging = {kind = "shapeNode", area = area, index = index}
    end
end

function EnemyEditor:starShape()
    local points = {}
    for index = 1, 10 do
        local angle = -math.pi / 2 + (index - 1) * math.pi / 5
        local radius = index % 2 == 1 and 0.94 or 0.43
        points[#points + 1] = {x = math.cos(angle) * radius, y = math.sin(angle) * radius}
    end
    local template = self:template()
    template.shape = "custom"
    template.customPoints = points
end

function EnemyEditor:save()
    local ok, message = self.catalog:save()
    self.message = ok and self:text("saved") or tostring(message)
end

function EnemyEditor:handleAction(action, payload, mouseX)
    if action == "select" then
        self.selected = payload
        self.activeText = nil
        love.keyboard.setTextInput(false)
    elseif action == "tab" then
        self.tab = payload
        self.scroll = 0
    elseif action == "new" then
        self.catalog:add()
        self.selected = #self.catalog.templates
        self.message = ""
    elseif action == "random_enemy" then
        self.catalog:addRandom()
        self.selected = #self.catalog.templates
        self.message = ""
    elseif action == "auto_level" then
        self:recalculateLevel()
    elseif action == "duplicate" then
        self.catalog:duplicate(self:template())
        self.selected = #self.catalog.templates
        self.message = ""
    elseif action == "delete" then
        if self.catalog:delete(self:template()) then
            self.selected = math.max(1, math.min(self.selected, #self.catalog.templates))
            self.message = self:text("deleted")
        else
            self.message = self:text("deleteBlocked")
        end
    elseif action == "reset" then
        self.catalog:reset()
        self.selected = 1
        self.message = self:text("resetDone")
    elseif action == "save" then
        self:save()
    elseif action == "close" then
        self.closeRequested = true
    elseif action == "text" then
        self.activeText = payload.id
        love.keyboard.setTextInput(true)
    elseif action == "boolean" then
        setValue(self:template(), payload.id, not getValue(self:template(), payload.id))
    elseif action == "choice" then
        self:cycle(payload, 1)
    elseif action == "minus" then
        self:adjust(payload, -1)
    elseif action == "plus" then
        self:adjust(payload, 1)
    elseif action == "slider" then
        self.dragging = payload
        self:setSlider(payload.field, mouseX, payload.x, payload.w)
    elseif action == "shape_tool" then
        self.shapeTool = payload
    elseif action == "shape_undo" then
        table.remove(self:template().customPoints)
    elseif action == "shape_clear" then
        self:template().customPoints = {}
        self:template().shape = "custom"
    elseif action == "shape_star" then
        self:starShape()
    elseif action == "shape_fix" then
        self:cleanShape(true)
    elseif action == "shape_smooth" then
        self:smoothShape()
    elseif action == "shape_random" then
        self:randomShape()
    elseif action == "shape_snap" then
        self.gridSnap = not self.gridSnap
    elseif action == "shape_grid_down" then
        self.gridSteps = math.max(4, self.gridSteps / 2)
    elseif action == "shape_grid_up" then
        self.gridSteps = math.min(32, self.gridSteps * 2)
    end
end

function EnemyEditor:mousepressed(x, y, button)
    for index = #self.hitAreas, 1, -1 do
        local area = self.hitAreas[index]
        if inside(x, y, area) then
            if area.action == "shape_canvas" then
                self:shapeCanvasPressed(area.payload, x, y, button)
            elseif button == 1 then
                self:handleAction(area.action, area.payload, x)
            end
            return
        end
    end
end

function EnemyEditor:mousereleased(_, _, button)
    if button == 1 then
        self:finishShapeStroke()
        self.dragging = nil
        self.shapeStroke = false
    end
end

function EnemyEditor:mousemoved(x, y)
    if self.shapeStroke then
        self:addShapePoint(self.shapeStroke.area, x, y)
    elseif self.dragging and self.dragging.kind == "shapeNode" then
        self:template().customPoints[self.dragging.index] = self:shapePoint(self.dragging.area, x, y)
    elseif self.dragging then
        self:setSlider(self.dragging.field, x, self.dragging.x, self.dragging.w)
    end
end

function EnemyEditor:wheelmoved(_, y)
    local mouseX = love.mouse.getX()
    if mouseX < 274 then
        self.listScroll = math.max(0, self.listScroll - y * 3)
    else
        self.scroll = math.max(0, self.scroll - y * 3)
    end
end

function EnemyEditor:keypressed(key)
    if key == "escape" then
        if self.activeText then
            self.activeText = nil
            love.keyboard.setTextInput(false)
        else
            self.closeRequested = true
        end
    elseif key == "backspace" and self.activeText then
        local template = self:template()
        local value = tostring(getValue(template, self.activeText) or "")
        local offset = utf8.offset(value, -1)
        if offset then setValue(template, self.activeText, value:sub(1, offset - 1)) end
    elseif key == "return" and self.activeText then
        self.activeText = nil
        love.keyboard.setTextInput(false)
    elseif key == "s" and (love.keyboard.isDown("lctrl") or love.keyboard.isDown("rctrl")) then
        self:save()
    end
end

function EnemyEditor:textinput(text)
    if not self.activeText then return end
    local template = self:template()
    local value = tostring(getValue(template, self.activeText) or "")
    if #value < 48 then setValue(template, self.activeText, value .. text) end
end

function EnemyEditor:drawField(field, x, y, width)
    local template = self:template()
    local value = getValue(template, field.id)
    local rowHeight = 38
    love.graphics.setColor(copyColor(self.colors.panelRaised, 0.55))
    love.graphics.rectangle("fill", x, y, width, rowHeight - 4, 6, 6)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(self.colors.white))
    love.graphics.print(self:fieldLabel(field), x + 12, y + 8)
    local controlX = x + width * 0.48
    local controlW = width * 0.49 - 8
    if field.kind == "text" then
        love.graphics.setColor(copyColor(self.activeText == field.id and self.colors.green or self.colors.border, 0.82))
        love.graphics.rectangle("line", controlX, y + 5, controlW, 24, 5, 5)
        love.graphics.setColor(copyColor(self.colors.white))
        love.graphics.printf(tostring(value), controlX + 7, y + 7, controlW - 14, "left")
        self:addHit(controlX, y + 4, controlW, 26, "text", field)
    elseif field.kind == "boolean" then
        local active = value == true
        love.graphics.setColor(copyColor(active and self.colors.green or self.colors.red, active and 0.30 or 0.18))
        love.graphics.rectangle("fill", controlX, y + 5, controlW, 24, 12, 12)
        love.graphics.setColor(copyColor(active and self.colors.green or self.colors.red))
        love.graphics.printf(active and self:text("active") or self:text("passive"), controlX, y + 7, controlW, "center")
        self:addHit(controlX, y + 4, controlW, 26, "boolean", field)
    elseif field.kind == "choice" or field.kind == "enemy" then
        love.graphics.setColor(copyColor(self.colors.border, 0.74))
        love.graphics.rectangle("line", controlX, y + 5, controlW, 24, 5, 5)
        love.graphics.setColor(copyColor(self.colors.green))
        local display = field.kind == "enemy" and tostring(value or self:text("none")) or self:text(tostring(value))
        love.graphics.printf("<  " .. display .. "  >", controlX, y + 7, controlW, "center")
        self:addHit(controlX, y + 4, controlW, 26, "choice", field)
    else
        local sliderX = controlX + 27
        local sliderW = controlW - 91
        local ratio = (tonumber(value) - field.min) / (field.max - field.min)
        love.graphics.setColor(copyColor(self.colors.border, 0.72))
        love.graphics.rectangle("fill", sliderX, y + 15, sliderW, 4, 2, 2)
        love.graphics.setColor(copyColor(self.colors.green))
        love.graphics.rectangle("fill", sliderX, y + 15, sliderW * ratio, 4, 2, 2)
        love.graphics.circle("fill", sliderX + sliderW * ratio, y + 17, 6)
        love.graphics.printf("-", controlX, y + 7, 20, "center")
        love.graphics.printf("+", controlX + controlW - 22, y + 7, 20, "center")
        love.graphics.setColor(copyColor(self.colors.white))
        love.graphics.printf(string.format("%." .. (field.decimals or 0) .. "f", value), controlX + controlW - 82, y + 7, 56, "right")
        self:addHit(controlX, y + 4, 20, 26, "minus", field)
        self:addHit(sliderX, y + 7, sliderW, 20, "slider", {field = field, x = sliderX, w = sliderW})
        self:addHit(controlX + controlW - 22, y + 4, 22, 26, "plus", field)
    end
end

function EnemyEditor:drawShapeCanvas(x, y, width, height)
    local template = self:template()
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(self.colors.green))
    love.graphics.print(self:text("draw_title"), x + 2, y + 5)

    local buttonY = y + 27
    self:button(self:text("draw_pencil"), x + 2, buttonY, 68, 29, "shape_tool", "pencil", self.shapeTool == "pencil")
    self:button(self:text("draw_nodes"), x + 76, buttonY, 74, 29, "shape_tool", "nodes", self.shapeTool == "nodes")
    self:button(self:text("draw_undo"), x + 162, buttonY, 70, 29, "shape_undo")
    self:button(self:text("draw_clear"), x + 238, buttonY, 72, 29, "shape_clear")
    self:button(self:text("draw_star"), x + 316, buttonY, 102, 29, "shape_star")
    local gridY = y + 62
    self:button(self.gridSnap and self:text("draw_snap_on") or self:text("draw_snap_off"),
        x + 2, gridY, 86, 25, "shape_snap", nil, self.gridSnap)
    self:button("-", x + 98, gridY, 24, 25, "shape_grid_down")
    self:button(self:text("draw_grid", self.gridSteps), x + 128, gridY, 102, 25, "shape_snap", nil, self.gridSnap)
    self:button("+", x + 236, gridY, 24, 25, "shape_grid_up")
    local improveY = y + 93
    self:button(self:text("draw_fix"), x + 2, improveY, 78, 25, "shape_fix")
    self:button(self:text("draw_smooth"), x + 86, improveY, 90, 25, "shape_smooth")
    self:button(self:text("draw_random"), x + 182, improveY, 112, 25, "shape_random", nil, true)

    local canvas = {x = x + 2, y = y + 129, w = width - 4, h = math.max(90, height - 188)}
    love.graphics.setColor(0.012, 0.027, 0.046, 0.96)
    love.graphics.rectangle("fill", canvas.x, canvas.y, canvas.w, canvas.h, 7, 7)
    love.graphics.setColor(copyColor(self.colors.border, 0.58))
    love.graphics.rectangle("line", canvas.x, canvas.y, canvas.w, canvas.h, 7, 7)
    love.graphics.setColor(copyColor(self.colors.grid, 0.46))
    for index = 1, self.gridSteps - 1 do
        local gridX = canvas.x + canvas.w * index / self.gridSteps
        local gridY = canvas.y + canvas.h * index / self.gridSteps
        love.graphics.line(gridX, canvas.y, gridX, canvas.y + canvas.h)
        love.graphics.line(canvas.x, gridY, canvas.x + canvas.w, gridY)
    end
    love.graphics.setColor(copyColor(self.colors.border, 0.82))
    love.graphics.line(canvas.x + canvas.w / 2, canvas.y + 7, canvas.x + canvas.w / 2, canvas.y + canvas.h - 7)
    love.graphics.line(canvas.x + 7, canvas.y + canvas.h / 2, canvas.x + canvas.w - 7, canvas.y + canvas.h / 2)

    local radius = math.min(canvas.w, canvas.h) * 0.43
    local centerX, centerY = canvas.x + canvas.w / 2, canvas.y + canvas.h / 2
    if #template.customPoints >= 3 then
        love.graphics.setColor(copyColor(template.color, 0.28))
        Util.drawPolygon("custom", centerX, centerY, radius, 0, template.customPoints)
    end
    if #template.customPoints >= 2 then
        local vertices = {}
        for _, point in ipairs(template.customPoints) do
            local pointX, pointY = self:shapeScreenPoint(canvas, point)
            vertices[#vertices + 1] = pointX
            vertices[#vertices + 1] = pointY
        end
        love.graphics.setColor(copyColor(template.color, 0.95))
        love.graphics.setLineWidth(3)
        love.graphics.line(vertices)
        if #template.customPoints >= 3 then
            love.graphics.line(vertices[#vertices - 1], vertices[#vertices], vertices[1], vertices[2])
        end
        love.graphics.setLineWidth(1)
    end
    for index, point in ipairs(template.customPoints) do
        local pointX, pointY = self:shapeScreenPoint(canvas, point)
        love.graphics.setColor(copyColor(index == 1 and self.colors.amber or self.colors.green))
        love.graphics.circle("fill", pointX, pointY, self.shapeTool == "nodes" and 6 or 4)
        love.graphics.setColor(copyColor(self.colors.white, 0.82))
        love.graphics.circle("line", pointX, pointY, self.shapeTool == "nodes" and 6 or 4)
    end
    self:addHit(canvas.x, canvas.y, canvas.w, canvas.h, "shape_canvas", canvas)

    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(self.colors.white))
    love.graphics.print(self:text("draw_points", #template.customPoints), x + 2, canvas.y + canvas.h + 8)
    love.graphics.setColor(copyColor(self.colors.dim))
    love.graphics.print(self:text("draw_help"), x + 2, canvas.y + canvas.h + 25)
    love.graphics.print(self:text("draw_shape_hint"), x + 2, canvas.y + canvas.h + 41)
end

function EnemyEditor:drawPreview(x, y, width, height)
    local template = self:template()
    self:panel(x, y, width, height, 10)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(self.colors.green))
    love.graphics.print(self:text("preview"), x + 15, y + 14)
    local centerX, centerY = x + width / 2, y + 122
    local radius = template.shape == "custom" and math.min(76, width * 0.34)
        or math.min(67, math.max(15, template.r))
    local rotation = template.shape == "custom" and 0 or -math.pi / 2
    love.graphics.setColor(copyColor(template.color, 0.18))
    love.graphics.circle("fill", centerX, centerY, math.min(84, radius + 23))
    love.graphics.setColor(copyColor(template.color))
    Util.drawPolygon(template.shape, centerX, centerY, radius, rotation, template.customPoints)
    love.graphics.setColor(copyColor(self.colors.white, 0.88))
    Util.drawOutlinedPolygon(template.shape, centerX, centerY, radius, rotation, template.elite and 5 or 2, template.customPoints)
    love.graphics.setFont(self.fonts.button)
    love.graphics.setColor(copyColor(self.colors.white))
    love.graphics.printf(template.name, x + 12, y + 211, width - 24, "center")
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(self.colors.dim))
    love.graphics.printf(self:text("id") .. ": " .. template.id, x + 12, y + 239, width - 24, "center")
    local stats = {
        "HP  " .. math.floor(template.hp),
        "DMG  " .. math.floor(template.damage),
        "XP  " .. math.floor(template.xp),
        "SCORE  " .. math.floor(template.score),
        "POWER  " .. math.floor(template.power),
        "LVL  " .. math.floor(template.minLevel),
        "AUTO LVL  " .. self:recommendedLevel(template),
        "MODE  " .. template.spawnMode
    }
    love.graphics.setFont(self.fonts.small)
    for index, line in ipairs(stats) do
        love.graphics.setColor(copyColor(index % 2 == 0 and self.colors.green or self.colors.white, 0.86))
        love.graphics.print(line, x + 21, y + 278 + (index - 1) * 23)
    end
end

function EnemyEditor:draw(language)
    self.language = language or "tr"
    self.hitAreas = {}
    local width, height = love.graphics.getDimensions()
    love.graphics.setColor(0.006, 0.014, 0.027, 0.72)
    love.graphics.rectangle("fill", 0, 0, width, height)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(self.colors.green))
    love.graphics.print(self:text("kicker"), 24, 18)
    love.graphics.setFont(self.fonts.medium)
    love.graphics.setColor(copyColor(self.colors.white))
    love.graphics.print(self:text("title"), 24, 34)
    love.graphics.setFont(self.fonts.small)
    love.graphics.setColor(copyColor(self.colors.dim))
    love.graphics.print(self:text("subtitle"), 25, 72)

    local top, bottom = 103, height - 70
    local sidebarX, sidebarW = 20, 254
    local mainX, mainW = 287, width - 307
    local previewW = math.min(235, math.max(196, mainW * 0.26))
    local fieldsW = mainW - previewW - 13
    self:panel(sidebarX, top, sidebarW, bottom - top, 10)
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(self.colors.green))
    love.graphics.print(self:text("templates"), sidebarX + 13, top + 13)
    local listTop, itemHeight = top + 37, 39
    local listBottom = bottom - 88
    love.graphics.setScissor(sidebarX + 4, listTop, sidebarW - 8, listBottom - listTop)
    for index, template in ipairs(self.catalog.templates) do
        local y = listTop + (index - 1 - self.listScroll) * itemHeight
        if y + itemHeight >= listTop and y <= listBottom then
            local selected = index == self.selected
            love.graphics.setColor(copyColor(selected and self.colors.green or self.colors.panelRaised, selected and 0.17 or 0.55))
            love.graphics.rectangle("fill", sidebarX + 7, y + 2, sidebarW - 14, itemHeight - 5, 6, 6)
            love.graphics.setColor(copyColor(selected and self.colors.green or self.colors.white))
            love.graphics.setFont(self.fonts.small)
            love.graphics.print(template.name, sidebarX + 16, y + 7)
            love.graphics.setFont(self.fonts.tiny)
            love.graphics.setColor(copyColor(template.custom and self.colors.amber or self.colors.dim))
            love.graphics.printf(template.custom and self:text("custom") or self:text("builtin"), sidebarX + 16, y + 9, sidebarW - 31, "right")
            self:addHit(sidebarX + 7, y + 2, sidebarW - 14, itemHeight - 5, "select", index)
        end
    end
    love.graphics.setScissor()
    self:button(self:text("random_enemy"), sidebarX + 8, bottom - 78, 146, 28, "random_enemy", nil, true)
    self:button(self:text("auto_level"), sidebarX + 161, bottom - 78, 84, 28, "auto_level")
    self:button(self:text("new"), sidebarX + 8, bottom - 42, 72, 31, "new", nil, true)
    self:button(self:text("duplicate"), sidebarX + 87, bottom - 42, 75, 31, "duplicate")
    self:button(self:text("delete"), sidebarX + 169, bottom - 42, 76, 31, "delete")

    self:panel(mainX, top, fieldsW, bottom - top, 10)
    local tabGap = 5
    local tabW = (fieldsW - 20 - (#tabs - 1) * tabGap) / #tabs
    for index, tab in ipairs(tabs) do
        local x = mainX + 10 + (index - 1) * (tabW + tabGap)
        self:button(self:text("tab_" .. tab.id), x, top + 10, tabW, 31, "tab", index, self.tab == index)
    end
    local fieldTop, fieldBottom = top + 51, bottom - 9
    if tabs[self.tab].id == "draw" then
        self:drawShapeCanvas(mainX + 10, fieldTop, fieldsW - 20, fieldBottom - fieldTop)
    else
        love.graphics.setScissor(mainX + 7, fieldTop, fieldsW - 14, fieldBottom - fieldTop)
        for index, field in ipairs(tabs[self.tab].fields) do
            local y = fieldTop + (index - 1 - self.scroll) * 38
            if y + 38 >= fieldTop and y <= fieldBottom then self:drawField(field, mainX + 10, y, fieldsW - 20) end
        end
        love.graphics.setScissor()
    end
    self:drawPreview(mainX + fieldsW + 13, top, previewW, bottom - top)

    local buttons = {
        {self:text("reset"), "reset", false, 108},
        {self:text("save"), "save", true, 92},
        {self:text("close"), "close", false, 88}
    }
    local buttonX = width - 20
    for index = #buttons, 1, -1 do
        local item = buttons[index]
        buttonX = buttonX - item[4]
        self:button(item[1], buttonX, height - 49, item[4] - 8, 32, item[2], nil, item[3])
    end
    love.graphics.setFont(self.fonts.tiny)
    love.graphics.setColor(copyColor(self.colors.dim))
    love.graphics.print(self:text("footer"), 22, height - 42)
    love.graphics.print(self:text("file") .. ": " .. love.filesystem.getSaveDirectory() .. "/" .. self.catalog.saveFile, 22, height - 24)
    if self.message ~= "" then
        love.graphics.setColor(copyColor(self.colors.green))
        love.graphics.printf(self.message, width * 0.36, height - 67, width * 0.55, "right")
    end
end

return EnemyEditor
