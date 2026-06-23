local Shaders = {}

local electricSource = [[
extern number elapsed;
extern number seed;
extern number opacity;
extern vec3 tint;

float randomValue(float value)
{
    return fract(sin(value * 91.317 + seed * 17.19) * 47453.5453);
}

float smoothNoise(float value)
{
    float cell = floor(value);
    float blend = fract(value);
    blend = blend * blend * (3.0 - 2.0 * blend);
    return mix(randomValue(cell), randomValue(cell + 1.0), blend);
}

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screenCoords)
{
    float flash = floor(elapsed * 35.0);
    float edgeLock = sin(uv.x * 3.14159265);
    float displacement = (smoothNoise(uv.x * 20.0 + flash * 0.81) - 0.5) * 0.63 * edgeLock;
    displacement += (smoothNoise(uv.x * 43.0 - flash * 0.47 + 12.0) - 0.5) * 0.16 * edgeLock;

    float distanceToBolt = abs(uv.y - 0.5 - displacement);
    float core = 1.0 - smoothstep(0.012, 0.060, distanceToBolt);
    float glow = 1.0 - smoothstep(0.035, 0.34, distanceToBolt);

    float forkOffset = displacement * 0.45 + (smoothNoise(uv.x * 15.0 + 41.0) - 0.5) * 0.47 * edgeLock;
    float forkMask = step(0.34, uv.x) * (1.0 - step(0.86, uv.x));
    float fork = (1.0 - smoothstep(0.012, 0.045, abs(uv.y - 0.5 - forkOffset))) * forkMask * 0.42;

    float strength = min(1.0, core + glow * 0.48 + fork);
    vec3 electricColor = tint * (0.72 + glow * 0.36) + vec3(core * 0.35);
    return vec4(electricColor, strength * opacity * color.a);
}
]]

local impactSource = [[
extern number progress;
extern number opacity;
extern number seed;
extern vec3 tint;

float randomValue(float value)
{
    return fract(sin(value * 57.13 + seed * 19.71) * 18341.41);
}

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screenCoords)
{
    vec2 centered = uv * 2.0 - 1.0;
    float distanceFromCenter = length(centered);
    float angle = atan(centered.y, centered.x);

    float ringPosition = mix(0.16, 0.92, progress);
    float ring = 1.0 - smoothstep(0.018, 0.072, abs(distanceFromCenter - ringPosition));
    float innerFlash = (1.0 - smoothstep(0.0, 0.42, distanceFromCenter)) * (1.0 - progress);

    float spokeNoise = randomValue(floor((angle + 3.14159265) * 6.0));
    float spokes = pow(max(0.0, sin(angle * 9.0 + seed) * 0.5 + 0.5), 14.0);
    spokes *= step(0.34, spokeNoise) * smoothstep(0.12, ringPosition, distanceFromCenter);
    spokes *= 1.0 - smoothstep(ringPosition, 1.02, distanceFromCenter);

    float edgeFade = 1.0 - smoothstep(0.90, 1.0, distanceFromCenter);
    float strength = (ring * 0.92 + innerFlash * 0.42 + spokes * 0.55) * edgeFade * opacity;
    vec3 finalColor = tint + vec3(innerFlash * 0.30 + ring * 0.18);
    return vec4(finalColor, strength * color.a);
}
]]

local hurtOverlaySource = [[
extern number opacity;
extern number elapsed;

float randomValue(vec2 value)
{
    return fract(sin(dot(value, vec2(127.1, 311.7)) + elapsed * 11.0) * 43758.5453);
}

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screenCoords)
{
    vec2 centered = uv * 2.0 - 1.0;
    centered.x *= 1.18;
    float distanceFromCenter = length(centered);
    float edge = smoothstep(0.36, 0.98, distanceFromCenter);
    float pulse = 0.82 + sin(elapsed * 16.0) * 0.10;
    float scan = randomValue(floor(uv * vec2(64.0, 36.0))) * 0.08;
    float alpha = (edge * 0.72 + scan) * opacity * pulse;
    vec3 tint = vec3(1.0, 0.12, 0.18);
    return vec4(tint, alpha * color.a);
}
]]

local novaSource = [[
extern number progress;
extern number opacity;
extern number elapsed;
extern number seed;
extern vec3 tint;

float randomValue(float value)
{
    return fract(sin(value * 71.91 + seed * 13.17) * 29157.31);
}

vec4 effect(vec4 color, Image texture, vec2 uv, vec2 screenCoords)
{
    vec2 centered = uv * 2.0 - 1.0;
    float distanceFromCenter = length(centered);
    float angle = atan(centered.y, centered.x);
    float pulse = 0.5 + 0.5 * sin(elapsed * 14.0 + distanceFromCenter * 19.0);
    float ringPosition = mix(0.12, 0.94, progress);
    float outerRing = 1.0 - smoothstep(0.018, 0.072, abs(distanceFromCenter - ringPosition));
    float innerRing = 1.0 - smoothstep(0.020, 0.085, abs(distanceFromCenter - ringPosition * 0.58));
    float rays = pow(0.5 + 0.5 * sin(angle * 12.0 + seed + progress * 4.0), 12.0);
    rays *= 1.0 - smoothstep(0.16, 0.96, distanceFromCenter);
    rays *= 0.48 + randomValue(floor((angle + 3.14159265) * 8.0)) * 0.52;
    float core = (1.0 - smoothstep(0.0, 0.32, distanceFromCenter)) * (1.0 - progress);
    float edgeFade = 1.0 - smoothstep(0.91, 1.0, distanceFromCenter);
    float strength = (outerRing + innerRing * 0.58 + rays * (0.34 + pulse * 0.18) + core * 0.85) * edgeFade;
    vec3 finalColor = tint + vec3(core * 0.30 + outerRing * 0.16);
    return vec4(finalColor, strength * opacity * color.a);
}
]]

function Shaders.new()
    local data = love.image.newImageData(1, 1)
    data:setPixel(0, 0, 1, 1, 1, 1)
    return {
        electric = love.graphics.newShader(electricSource),
        impact = love.graphics.newShader(impactSource),
        hurtOverlay = love.graphics.newShader(hurtOverlaySource),
        nova = love.graphics.newShader(novaSource),
        pixel = love.graphics.newImage(data)
    }
end

return Shaders
