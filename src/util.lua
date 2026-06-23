local Util = {}

function Util.clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

function Util.lerp(a, b, t)
    return a + (b - a) * t
end

function Util.length(x, y)
    return math.sqrt(x * x + y * y)
end

function Util.normalize(x, y)
    local length = Util.length(x, y)
    if length == 0 then
        return 0, 0, 0
    end
    return x / length, y / length, length
end

function Util.distanceSquared(a, b)
    local dx = a.x - b.x
    local dy = a.y - b.y
    return dx * dx + dy * dy
end

function Util.distancePointToSegmentSquared(point, startPoint, endPoint)
    local dx = endPoint.x - startPoint.x
    local dy = endPoint.y - startPoint.y
    local lengthSquared = dx * dx + dy * dy
    if lengthSquared == 0 then
        return Util.distanceSquared(point, startPoint)
    end
    local projection = ((point.x - startPoint.x) * dx + (point.y - startPoint.y) * dy) / lengthSquared
    projection = Util.clamp(projection, 0, 1)
    local closest = {x = startPoint.x + dx * projection, y = startPoint.y + dy * projection}
    return Util.distanceSquared(point, closest)
end

function Util.collides(a, b, padding)
    local radius = (a.r or 0) + (b.r or 0) + (padding or 0)
    return Util.distanceSquared(a, b) <= radius * radius
end

function Util.shuffle(items)
    for index = #items, 2, -1 do
        local other = love.math.random(index)
        items[index], items[other] = items[other], items[index]
    end
    return items
end

function Util.formatTime(seconds)
    local minutes = math.floor(seconds / 60)
    return string.format("%02d:%02d", minutes, math.floor(seconds % 60))
end

function Util.angleTo(a, b)
    return math.atan2(b.y - a.y, b.x - a.x)
end

function Util.pointInView(x, y, camera, margin)
    margin = margin or 0
    local width, height = love.graphics.getDimensions()
    return x >= camera.x - margin and x <= camera.x + width + margin
        and y >= camera.y - margin and y <= camera.y + height + margin
end

local function customVertices(points, x, y, radius, rotation, minimum)
    if type(points) ~= "table" or #points < (minimum or 3) then return nil end
    local vertices = {}
    local cosine = math.cos(rotation or 0)
    local sine = math.sin(rotation or 0)
    for _, point in ipairs(points) do
        local px = (point.x or point[1] or 0) * radius
        local py = (point.y or point[2] or 0) * radius
        vertices[#vertices + 1] = x + px * cosine - py * sine
        vertices[#vertices + 1] = y + px * sine + py * cosine
    end
    return vertices
end

function Util.drawPolygon(shape, x, y, radius, rotation, customPoints)
    if shape == "custom" then
        local vertices = customVertices(customPoints, x, y, radius, rotation)
        if vertices then
            local ok, triangles = pcall(love.math.triangulate, vertices)
            if ok and #triangles > 0 then
                for _, triangle in ipairs(triangles) do
                    love.graphics.polygon("fill", triangle)
                end
            else
                local drawn = pcall(love.graphics.polygon, "fill", vertices)
                if not drawn then love.graphics.circle("fill", x, y, radius * 0.42) end
            end
        else
            love.graphics.circle("fill", x, y, radius * 0.42)
        end
        return
    end
    local sides = shape == "triangle" and 3
        or shape == "diamond" and 4
        or shape == "hexagon" and 6
        or shape == "octagon" and 8
    if shape == "square" then
        love.graphics.rectangle("fill", x - radius, y - radius, radius * 2, radius * 2, 3, 3)
        return
    end
    if not sides then
        love.graphics.circle("fill", x, y, radius)
        return
    end
    local vertices = {}
    rotation = rotation or 0
    for index = 1, sides do
        local angle = rotation + (index - 1) * math.pi * 2 / sides
        vertices[#vertices + 1] = x + math.cos(angle) * radius
        vertices[#vertices + 1] = y + math.sin(angle) * radius
    end
    love.graphics.polygon("fill", vertices)
end

function Util.drawOutlinedPolygon(shape, x, y, radius, rotation, width, customPoints)
    local oldWidth = love.graphics.getLineWidth()
    if shape == "custom" then
        local vertices = customVertices(customPoints, x, y, radius, rotation, 2)
        love.graphics.setLineWidth(width or 3)
        if vertices then
            love.graphics.line(vertices)
            if #customPoints >= 3 then
                love.graphics.line(vertices[#vertices - 1], vertices[#vertices], vertices[1], vertices[2])
            end
        else
            love.graphics.circle("line", x, y, radius * 0.42)
        end
        love.graphics.setLineWidth(oldWidth)
        return
    end
    local sides = shape == "triangle" and 3
        or shape == "diamond" and 4
        or shape == "hexagon" and 6
        or shape == "octagon" and 8
    love.graphics.setLineWidth(width or 3)
    if shape == "square" then
        love.graphics.rectangle("line", x - radius, y - radius, radius * 2, radius * 2, 3, 3)
    elseif not sides then
        love.graphics.circle("line", x, y, radius)
    else
        local vertices = {}
        rotation = rotation or 0
        for index = 1, sides do
            local angle = rotation + (index - 1) * math.pi * 2 / sides
            vertices[#vertices + 1] = x + math.cos(angle) * radius
            vertices[#vertices + 1] = y + math.sin(angle) * radius
        end
        love.graphics.polygon("line", vertices)
    end
    love.graphics.setLineWidth(oldWidth)
end

return Util
