local Settings = {}

Settings.resolutions = {
    {width = 960, height = 540, label = "960 x 540"},
    {width = 1280, height = 720, label = "1280 x 720"},
    {width = 1600, height = 900, label = "1600 x 900"},
    {width = 1920, height = 1080, label = "1920 x 1080"}
}

local defaults = {
    masterVolume = 80,
    sfxVolume = 80,
    muted = false,
    fullscreen = false,
    resolution = 2,
    vsync = true,
    reduceEffects = false,
    showHud = true,
    showHints = true,
    autoPause = true,
    language = "tr",
    bindings = {
        up = "w",
        down = "s",
        left = "a",
        right = "d",
        pause = "escape",
        skills = "tab",
        fullscreen = "f11"
    }
}

local bindingOrder = {"up", "down", "left", "right", "pause", "skills", "fullscreen"}

local function copyDefaults()
    local result = {}
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            result[key] = {}
            for innerKey, innerValue in pairs(value) do
                result[key][innerKey] = innerValue
            end
        else
            result[key] = value
        end
    end
    return result
end

local function parseBoolean(value, fallback)
    if value == "true" or value == "1" then return true end
    if value == "false" or value == "0" then return false end
    return fallback
end

function Settings.defaults()
    return copyDefaults()
end

function Settings.load()
    local data = copyDefaults()
    if not love.filesystem.getInfo("settings.save") then
        return data
    end
    local contents = love.filesystem.read("settings.save")
    for line in (contents or ""):gmatch("[^\r\n]+") do
        local key, value = line:match("^([^=]+)=(.*)$")
        if key == "masterVolume" or key == "sfxVolume" then
            data[key] = math.max(0, math.min(100, tonumber(value) or data[key]))
        elseif key == "resolution" then
            data.resolution = math.max(1, math.min(#Settings.resolutions, math.floor(tonumber(value) or data.resolution)))
        elseif key == "language" and (value == "tr" or value == "en" or value == "de") then
            data.language = value
        elseif key == "muted" or key == "fullscreen" or key == "vsync"
            or key == "reduceEffects" or key == "showHud" or key == "showHints" or key == "autoPause" then
            data[key] = parseBoolean(value, data[key])
        else
            local action = key and key:match("^bind_(.+)$")
            if action and data.bindings[action] and value ~= "" then
                data.bindings[action] = value
            end
        end
    end
    return data
end

function Settings.save(data)
    local lines = {
        "masterVolume=" .. math.floor(data.masterVolume),
        "sfxVolume=" .. math.floor(data.sfxVolume),
        "muted=" .. tostring(data.muted),
        "fullscreen=" .. tostring(data.fullscreen),
        "resolution=" .. math.floor(data.resolution),
        "vsync=" .. tostring(data.vsync),
        "reduceEffects=" .. tostring(data.reduceEffects),
        "showHud=" .. tostring(data.showHud),
        "showHints=" .. tostring(data.showHints),
        "autoPause=" .. tostring(data.autoPause),
        "language=" .. data.language
    }
    for _, action in ipairs(bindingOrder) do
        lines[#lines + 1] = "bind_" .. action .. "=" .. data.bindings[action]
    end
    love.filesystem.write("settings.save", table.concat(lines, "\n"))
end

return Settings
