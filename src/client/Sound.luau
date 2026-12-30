-- Efeitos sonoros locais (só apresentação). Cada efeito é uma receita de camadas feitas com
-- sons que já vêm no Roblox (rbxasset://), sem IDs externos, ou o áudio posto em
-- shared/AudioConfig.luau. Desligados quando PlayerGui tem o atributo GalaxyMute.
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local AudioConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("AudioConfig"))

local Sound = {}
-- swoosh.wav não carrega no Studio ("not approved"): ficam só os três que carregam.
Sound.Samples = table.freeze({
	button = "rbxasset://sounds/button.wav",
	tick = "rbxasset://sounds/clickfast.wav",
	ping = "rbxasset://sounds/electronicpingshort.wav",
})

-- Camadas: { som, velocidade (tom), volume, atraso em segundos }.
Sound.Recipes = table.freeze({
	click = { { "button", 1, 1, 0 } },
	open = { { "button", 0.7, 1, 0 }, { "ping", 0.75, 0.35, 0.03 } },
	deny = { { "button", 0.6, 1, 0 }, { "button", 0.48, 1, 0.09 } },
	hit = { { "tick", 1, 1, 0 }, { "button", 0.55, 0.35, 0 } },
	crit = { { "tick", 0.8, 1, 0 }, { "ping", 1.5, 0.5, 0 }, { "ping", 2, 0.45, 0.05 } },
	smash = { { "tick", 0.45, 1, 0 }, { "button", 0.4, 0.8, 0.02 }, { "tick", 0.7, 0.6, 0.06 }, { "ping", 1.3, 0.4, 0.08 } },
	reward = { { "ping", 1, 1, 0 }, { "ping", 1.5, 0.5, 0.07 } },
	victory = { { "ping", 1, 1, 0 }, { "ping", 1.26, 1, 0.11 }, { "ping", 1.5, 1, 0.22 }, { "ping", 2, 1, 0.36 }, { "ping", 1.5, 0.5, 0.36 } },
	over = { { "ping", 0.94, 0.9, 0 }, { "ping", 0.79, 0.9, 0.16 }, { "ping", 0.63, 1, 0.34 } },
	land = { { "tick", 0.38, 1, 0 }, { "button", 0.36, 0.8, 0.03 } },
	alarm = { { "ping", 2, 0.7, 0 }, { "tick", 1.5, 0.6, 0 } },
	split = { { "ping", 0.6, 0.8, 0 }, { "ping", 0.9, 0.8, 0.06 }, { "ping", 0.7, 0.7, 0.13 } },
	snore = { { "ping", 0.35, 0.8, 0 }, { "ping", 0.3, 0.6, 0.22 } },
	phone = { { "ping", 1.6, 1, 0 }, { "ping", 2, 1, 0.07 }, { "ping", 1.6, 1, 0.14 }, { "ping", 2, 1, 0.21 }, { "ping", 1.6, 1, 0.62 }, { "ping", 2, 1, 0.69 }, { "ping", 1.6, 1, 0.76 }, { "ping", 2, 1, 0.83 } },
	page = { { "button", 1.7, 0.7, 0 }, { "tick", 2, 0.5, 0.05 }, { "button", 1.4, 0.5, 0.1 } },
})

local group = Instance.new("SoundGroup")
group.Name = "GalaxyEfeitos"
group.Volume = AudioConfig.EffectsVolume
group.Parent = SoundService

-- Poucos Sounds reaproveitados em vez de um novo a cada golpe.
local VOICES = 8
local pools = {}
local function voice(id)
	local pool = pools[id]
	if not pool then
		pool = { next = 0 }
		pools[id] = pool
	end
	pool.next = pool.next % VOICES + 1
	local sound = pool[pool.next]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "Galaxy_efeito"
		sound.SoundId = id
		sound.SoundGroup = group
		sound.Parent = SoundService
		pool[pool.next] = sound
	end
	return sound
end
local function emit(id, speed, volume)
	local sound = voice(id)
	sound.PlaybackSpeed = speed
	sound.Volume = volume
	sound:Play()
end

-- Áudio escolhido em AudioConfig: só é usado depois de carregar de verdade.
local custom = {}
for name, entry in pairs(AudioConfig.Effects) do
	if entry.Id ~= 0 then
		task.spawn(function()
			local id = "rbxassetid://" .. entry.Id
			local sound = voice(id)
			local limit = os.clock() + 15
			while not sound.IsLoaded and os.clock() < limit do task.wait(0.25) end
			if sound.IsLoaded then
				custom[name] = id
			elseif RunService:IsStudio() then
				warn("[Som] O efeito '" .. name .. "' (Id " .. entry.Id .. ") não carregou; tocando o som padrão. Confira se o áudio é público ou seu.")
			end
		end)
	end
end

local lastPlayed = {}
local function muted(): boolean
	local player = Players.LocalPlayer
	local playerGui = player and player:FindFirstChildOfClass("PlayerGui")
	return playerGui ~= nil and playerGui:GetAttribute("GalaxyMute") == true
end

-- pitch opcional (1 = normal); sons iguais em menos de 40 ms são ignorados.
function Sound.play(name: string, pitch: number?)
	local recipe = Sound.Recipes[name]
	if not recipe or muted() then return end
	local now = os.clock()
	if now - (lastPlayed[name] or 0) < 0.04 then return end
	lastPlayed[name] = now
	local volume, tone = AudioConfig.Effects[name].Volume, pitch or 1
	if custom[name] then
		emit(custom[name], tone, volume)
		return
	end
	for _, layer in ipairs(recipe) do
		local id, speed, loud = Sound.Samples[layer[1]], layer[2] * tone, layer[3] * volume
		if layer[4] == 0 then emit(id, speed, loud) else task.delay(layer[4], emit, id, speed, loud) end
	end
end

return Sound
