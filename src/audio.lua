local Audio = {}
Audio.__index = Audio

local SAMPLE_RATE = 44100
local MAX_ACTIVE_SOURCES = 36

local soundSpecs = {
    shoot = {
        duration = 0.14, gain = 0.92, cooldown = 0.028,
        layers = {
            {wave = "sine", frequency = 220, finish = 92, gain = 0.62, attack = 0.002, decay = 28},
            {wave = "saw", frequency = 620, finish = 240, gain = 0.19, attack = 0.001, decay = 34},
            {wave = "noise", gain = 0.16, attack = 0.001, decay = 48, smooth = 0.42}
        }
    },
    needle = {
        duration = 0.11, gain = 0.72, cooldown = 0.024,
        layers = {
            {wave = "triangle", frequency = 1480, finish = 540, gain = 0.38, attack = 0.001, decay = 37},
            {wave = "sine", frequency = 390, finish = 165, gain = 0.34, attack = 0.001, decay = 30},
            {wave = "noise", gain = 0.13, attack = 0.001, decay = 66, smooth = 0.30}
        }
    },
    lightning = {
        duration = 0.46, gain = 0.88, cooldown = 0.07,
        echo = {delay = 0.075, decay = 0.22, taps = 2},
        layers = {
            {wave = "noise", gain = 0.44, attack = 0.001, decay = 9, smooth = 0.13},
            {wave = "noise", gain = 0.24, attack = 0.005, decay = 4.8, smooth = 0.68},
            {wave = "sine", frequency = 92, finish = 48, gain = 0.42, attack = 0.002, decay = 7},
            {wave = "crackle", frequency = 510, gain = 0.21, attack = 0.001, decay = 5.4}
        }
    },
    volt = {
        duration = 0.23, gain = 0.67, cooldown = 0.045,
        echo = {delay = 0.038, decay = 0.16, taps = 2},
        layers = {
            {wave = "crackle", frequency = 680, gain = 0.34, attack = 0.001, decay = 14},
            {wave = "sine", frequency = 320, finish = 138, gain = 0.36, attack = 0.001, decay = 13},
            {wave = "noise", gain = 0.16, attack = 0.001, decay = 18, smooth = 0.34}
        }
    },
    laser = {
        duration = 0.24, gain = 0.72, cooldown = 0.045,
        echo = {delay = 0.042, decay = 0.16, taps = 2},
        layers = {
            {wave = "saw", frequency = 1080, finish = 280, gain = 0.31, attack = 0.004, decay = 10},
            {wave = "sine", frequency = 620, finish = 170, gain = 0.44, attack = 0.002, decay = 12},
            {wave = "noise", gain = 0.10, attack = 0.001, decay = 20, smooth = 0.55}
        }
    },
    disc = {
        duration = 0.27, gain = 0.76, cooldown = 0.04,
        echo = {delay = 0.052, decay = 0.13, taps = 2},
        layers = {
            {wave = "triangle", frequency = 330, finish = 210, gain = 0.45, attack = 0.002, decay = 11},
            {wave = "metal", frequency = 710, finish = 440, gain = 0.25, attack = 0.001, decay = 16},
            {wave = "sine", frequency = 118, finish = 74, gain = 0.30, attack = 0.002, decay = 13}
        }
    },
    cryo = {
        duration = 0.48, gain = 0.67, cooldown = 0.075,
        echo = {delay = 0.082, decay = 0.24, taps = 3},
        layers = {
            {wave = "chime", frequency = 740, finish = 490, gain = 0.36, attack = 0.008, decay = 5.8},
            {wave = "chime", frequency = 1110, finish = 860, gain = 0.20, attack = 0.012, decay = 7.2},
            {wave = "noise", gain = 0.10, attack = 0.001, decay = 8.2, smooth = 0.86}
        }
    },
    meteor = {
        duration = 0.64, gain = 0.95, cooldown = 0.10,
        echo = {delay = 0.105, decay = 0.18, taps = 2},
        layers = {
            {wave = "sine", frequency = 128, finish = 38, gain = 0.62, attack = 0.003, decay = 4.7},
            {wave = "noise", gain = 0.39, attack = 0.001, decay = 5.5, smooth = 0.54},
            {wave = "saw", frequency = 82, finish = 31, gain = 0.23, attack = 0.002, decay = 4.2}
        }
    },
    nova = {
        duration = 0.44, gain = 0.72, cooldown = 0.09,
        echo = {delay = 0.068, decay = 0.17, taps = 2},
        layers = {
            {wave = "sine", frequency = 104, finish = 46, gain = 0.55, attack = 0.003, decay = 6.7},
            {wave = "triangle", frequency = 310, finish = 118, gain = 0.25, attack = 0.006, decay = 7.5},
            {wave = "noise", gain = 0.11, attack = 0.001, decay = 9, smooth = 0.72}
        }
    },
    rift = {
        duration = 0.66, gain = 0.76, cooldown = 0.11,
        echo = {delay = 0.086, decay = 0.23, taps = 3},
        layers = {
            {wave = "sine", frequency = 84, finish = 42, gain = 0.50, attack = 0.014, decay = 4.2},
            {wave = "metal", frequency = 340, finish = 116, gain = 0.22, attack = 0.010, decay = 4.8},
            {wave = "noise", gain = 0.17, attack = 0.006, decay = 5.4, smooth = 0.88}
        }
    },
    mineDrop = {
        duration = 0.16, gain = 0.58, cooldown = 0.045,
        layers = {
            {wave = "triangle", frequency = 280, finish = 155, gain = 0.43, attack = 0.002, decay = 18},
            {wave = "sine", frequency = 88, finish = 62, gain = 0.31, attack = 0.002, decay = 16}
        }
    },
    mineBlast = {
        duration = 0.42, gain = 0.82, cooldown = 0.045,
        echo = {delay = 0.071, decay = 0.14, taps = 2},
        layers = {
            {wave = "sine", frequency = 114, finish = 38, gain = 0.60, attack = 0.001, decay = 7.2},
            {wave = "noise", gain = 0.36, attack = 0.001, decay = 8.4, smooth = 0.48},
            {wave = "saw", frequency = 168, finish = 58, gain = 0.18, attack = 0.001, decay = 8.8}
        }
    },
    hit = {
        duration = 0.12, gain = 0.62, cooldown = 0.018,
        layers = {
            {wave = "sine", frequency = 182, finish = 72, gain = 0.52, attack = 0.001, decay = 29},
            {wave = "noise", gain = 0.32, attack = 0.001, decay = 37, smooth = 0.34}
        }
    },
    xp = {
        duration = 0.14, gain = 0.42, cooldown = 0.045,
        layers = {
            {wave = "sine", frequency = 780, finish = 1040, gain = 0.43, attack = 0.003, decay = 17},
            {wave = "chime", frequency = 1170, finish = 1390, gain = 0.17, attack = 0.004, decay = 20}
        }
    },
    level = {
        duration = 0.72, gain = 0.73, cooldown = 0.16,
        echo = {delay = 0.11, decay = 0.25, taps = 3},
        layers = {
            {wave = "chime", frequency = 392, finish = 620, gain = 0.34, attack = 0.008, decay = 3.8},
            {wave = "chime", frequency = 523, finish = 880, gain = 0.28, attack = 0.020, decay = 4.2},
            {wave = "sine", frequency = 196, finish = 330, gain = 0.24, attack = 0.004, decay = 4.6}
        }
    },
    hurt = {
        duration = 0.34, gain = 0.90, cooldown = 0.10,
        layers = {
            {wave = "sine", frequency = 138, finish = 48, gain = 0.62, attack = 0.001, decay = 7.2},
            {wave = "saw", frequency = 246, finish = 68, gain = 0.25, attack = 0.001, decay = 8.8},
            {wave = "noise", gain = 0.23, attack = 0.001, decay = 10, smooth = 0.48}
        }
    },
    magnet = {
        duration = 0.62, gain = 0.72, cooldown = 0.12,
        echo = {delay = 0.085, decay = 0.18, taps = 3},
        layers = {
            {wave = "sine", frequency = 170, finish = 760, gain = 0.44, attack = 0.006, decay = 4.4},
            {wave = "triangle", frequency = 260, finish = 1080, gain = 0.22, attack = 0.010, decay = 5.2},
            {wave = "noise", gain = 0.09, attack = 0.002, decay = 7, smooth = 0.82}
        }
    },
    heal = {
        duration = 0.58, gain = 0.68, cooldown = 0.12,
        echo = {delay = 0.095, decay = 0.22, taps = 3},
        layers = {
            {wave = "chime", frequency = 520, finish = 790, gain = 0.38, attack = 0.018, decay = 4.2},
            {wave = "sine", frequency = 780, finish = 1160, gain = 0.23, attack = 0.026, decay = 4.9},
            {wave = "sine", frequency = 260, finish = 390, gain = 0.20, attack = 0.012, decay = 4.4}
        }
    },
    hostile = {
        duration = 0.19, gain = 0.70, cooldown = 0.035,
        layers = {
            {wave = "saw", frequency = 210, finish = 88, gain = 0.42, attack = 0.002, decay = 17},
            {wave = "sine", frequency = 104, finish = 48, gain = 0.37, attack = 0.001, decay = 15},
            {wave = "noise", gain = 0.12, attack = 0.001, decay = 24, smooth = 0.45}
        }
    },
    select = {
        duration = 0.12, gain = 0.48, cooldown = 0.035,
        layers = {
            {wave = "sine", frequency = 430, finish = 690, gain = 0.40, attack = 0.003, decay = 18},
            {wave = "triangle", frequency = 860, finish = 1120, gain = 0.14, attack = 0.002, decay = 23}
        }
    },
    gameover = {
        duration = 1.05, gain = 0.82, cooldown = 0.50,
        echo = {delay = 0.13, decay = 0.20, taps = 3},
        layers = {
            {wave = "sine", frequency = 220, finish = 58, gain = 0.48, attack = 0.008, decay = 2.9},
            {wave = "triangle", frequency = 165, finish = 42, gain = 0.28, attack = 0.012, decay = 3.2},
            {wave = "noise", gain = 0.12, attack = 0.004, decay = 3.8, smooth = 0.72}
        }
    },
    deathBlast = {
        duration = 1.62, gain = 0.98, cooldown = 0.50,
        echo = {delay = 0.17, decay = 0.25, taps = 4},
        layers = {
            {wave = "sine", frequency = 116, finish = 24, gain = 0.72, attack = 0.001, decay = 2.7},
            {wave = "saw", frequency = 184, finish = 36, gain = 0.32, attack = 0.001, decay = 3.4},
            {wave = "noise", gain = 0.48, attack = 0.001, decay = 4.2, smooth = 0.56},
            {wave = "metal", frequency = 420, finish = 88, gain = 0.15, attack = 0.002, decay = 5.1}
        }
    }
}

local function clamp(value, low, high)
    return math.max(low, math.min(high, value))
end

local function smoothstep(value)
    value = clamp(value, 0, 1)
    return value * value * (3 - 2 * value)
end

local function oscillator(kind, phase, noiseValue, random)
    if kind == "triangle" then
        return (2 / math.pi) * math.asin(math.sin(phase))
    elseif kind == "saw" then
        return math.sin(phase) * 0.74 + math.sin(phase * 2) * 0.18 + math.sin(phase * 3) * 0.08
    elseif kind == "chime" then
        return math.sin(phase) * 0.68 + math.sin(phase * 1.5) * 0.22 + math.sin(phase * 2.07) * 0.10
    elseif kind == "metal" then
        return math.sin(phase) * 0.46 + math.sin(phase * 1.71) * 0.31 + math.sin(phase * 2.43) * 0.23
    elseif kind == "noise" then
        return noiseValue
    elseif kind == "crackle" then
        return random:random() > 0.91 and noiseValue or noiseValue * 0.22
    end
    return math.sin(phase)
end

local function layerEnvelope(layer, t, duration)
    local attack = smoothstep(t / math.max(0.0001, layer.attack or 0.004))
    local releaseStart = duration * (layer.releaseStart or 0.72)
    local release = 1
    if t > releaseStart then
        release = 1 - smoothstep((t - releaseStart) / math.max(0.0001, duration - releaseStart))
    end
    return attack * math.exp(-(layer.decay or 8) * t) * release
end

local function synthesize(name, spec)
    local samples = math.floor(SAMPLE_RATE * spec.duration)
    local data = love.sound.newSoundData(samples, SAMPLE_RATE, 16, 1)
    local random = love.math.newRandomGenerator(9187 + #name * 137)
    local layers = {}
    for index, layer in ipairs(spec.layers) do
        layers[index] = {
            spec = layer,
            phase = random:random() * math.pi * 2,
            noise = 0
        }
    end

    local buffer = {}
    for index = 0, samples - 1 do
        local t = index / SAMPLE_RATE
        local progress = t / spec.duration
        local value = 0
        for _, state in ipairs(layers) do
            local layer = state.spec
            local frequency = layer.frequency or 0
            if layer.finish then
                frequency = frequency + (layer.finish - frequency) * smoothstep(progress)
            end
            state.phase = state.phase + frequency * math.pi * 2 / SAMPLE_RATE
            local rawNoise = random:random() * 2 - 1
            local smoothing = layer.smooth or 0
            state.noise = state.noise + (rawNoise - state.noise) * (1 - smoothing)
            value = value + oscillator(layer.wave, state.phase, state.noise, random)
                * layerEnvelope(layer, t, spec.duration) * (layer.gain or 1)
        end
        buffer[index] = value
    end

    local echo = spec.echo
    if echo then
        local delaySamples = math.floor(echo.delay * SAMPLE_RATE)
        for tap = 1, echo.taps or 1 do
            local offset = delaySamples * tap
            local strength = echo.decay ^ tap
            for index = offset, samples - 1 do
                buffer[index] = buffer[index] + buffer[index - offset] * strength
            end
        end
    end

    for index = 0, samples - 1 do
        local value = buffer[index] * (spec.gain or 1)
        value = value / (1 + math.abs(value) * 0.72)
        data:setSample(index, clamp(value, -1, 1))
    end
    return love.audio.newSource(data, "static")
end

function Audio.new()
    local self = setmetatable({
        sources = {},
        active = {},
        lastPlayed = {},
        volume = 1
    }, Audio)
    for name, spec in pairs(soundSpecs) do
        self.sources[name] = synthesize(name, spec)
    end
    return self
end

function Audio:setVolume(masterVolume, effectsVolume, muted)
    local master = clamp(masterVolume or 100, 0, 100) / 100
    local effects = clamp(effectsVolume or 100, 0, 100) / 100
    self.volume = muted and 0 or master * effects
    for _, sound in ipairs(self.active) do
        sound:setVolume(self.volume)
    end
end

function Audio:pruneSources()
    for index = #self.active, 1, -1 do
        if not self.active[index]:isPlaying() then
            table.remove(self.active, index)
        end
    end
    while #self.active >= MAX_ACTIVE_SOURCES do
        self.active[1]:stop()
        table.remove(self.active, 1)
    end
end

function Audio:play(name, pitch)
    local original = self.sources[name]
    local spec = soundSpecs[name]
    if not original or self.volume <= 0 then
        return
    end
    local now = love.timer.getTime()
    if spec.cooldown and now - (self.lastPlayed[name] or -100) < spec.cooldown then
        return
    end
    self.lastPlayed[name] = now
    self:pruneSources()
    local sound = original:clone()
    sound:setPitch(pitch or 1)
    sound:setVolume(self.volume)
    sound:play()
    self.active[#self.active + 1] = sound
end

return Audio
