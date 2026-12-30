-- Trilha sonora (só apresentação): escolhe a música do lugar, toca as partituras de
-- MusicScore com os sons que já vêm no Roblox ou o áudio posto em shared/AudioConfig.luau.
-- A percussão entra enquanto o jogador minera e acelera nos últimos segundos do Buraco.
-- Desligada quando PlayerGui tem o atributo GalaxyMuteMusic (Ajustes > Música).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local AudioConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("AudioConfig"))
local MusicScore = require(script.Parent:WaitForChild("MusicScore"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local HOME_DEPTH = 276 -- a última faixa do Buraco é a casa da Vó
local MINING_HOLD = 7 -- segundos de percussão depois do último golpe
local LATE = 0.25 -- atraso máximo que ainda se recupera; mais que isso pula (aba parada, travada)

local group = Instance.new("SoundGroup")
group.Name = "GalaxyMusica"
group.Volume = 0
local echo = Instance.new("EchoSoundEffect")
echo.Delay, echo.Feedback, echo.DryLevel = 0.32, 0.3, 0
echo.Parent = group
local reverb = Instance.new("ReverbSoundEffect")
reverb.DecayTime, reverb.DryLevel = 2.4, 0
reverb.Parent = group
-- O "ping" é estridente: menos agudo, mais corpo.
local equalizer = Instance.new("EqualizerSoundEffect")
equalizer.HighGain, equalizer.MidGain, equalizer.LowGain = -9, -1, 4
equalizer.Parent = group
group.Parent = SoundService

-- ---------- Que música toca agora ----------
local boss, lastHit, endsAt = false, -math.huge, nil
ReplicatedStorage:WaitForChild("MiningRequest").OnClientEvent:Connect(function() lastHit = os.clock() end)
ReplicatedStorage:WaitForChild("PitRequest").OnClientEvent:Connect(function(message)
	local view = message.View
	boss = view ~= nil and view.Floor == "Boss" and view.Phase ~= "stop"
	endsAt = view and view.Phase == "dig" and view.EndsAt or nil
end)

local function wanted(): string
	local preview = playerGui:GetAttribute("GalaxyMusicPreview") -- painel de conferência do Studio
	if preview then return preview end
	if playerGui:GetAttribute("GalaxyBossBar") or boss then return "Boss" end
	local depth = player:GetAttribute("PitDepth")
	if depth then return depth >= HOME_DEPTH and "Grandma" or "Pit" end
	return player:GetAttribute("CurrentPlanet") or "TerraNova"
end

-- ---------- Áudio escolhido pelo dono do jogo ----------
local files, failed = {}, {}
local function fileFor(name)
	local entry = AudioConfig.Music[name]
	if not entry or entry.Id == 0 or failed[name] then return nil end
	local sound = files[name]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "Galaxy_" .. name
		sound.SoundId = "rbxassetid://" .. entry.Id
		sound.Looped = true
		sound.Volume = entry.Volume
		sound.SoundGroup = group
		sound.Parent = SoundService
		files[name] = sound
		task.delay(15, function()
			if sound.IsLoaded then return end
			failed[name] = true
			sound:Stop()
			if RunService:IsStudio() then
				warn("[Música] A faixa de " .. name .. " (Id " .. entry.Id .. ") não carregou; tocando a trilha própria. Confira se o áudio é público ou seu.")
			end
		end)
	end
	return sound
end

-- ---------- Trilha própria ----------
local VOICES = { ping = 14, tick = 6, button = 3 }
local pools = {}
for sample, count in pairs(VOICES) do
	pools[sample] = { next = 0 }
	for index = 1, count do
		local sound = Instance.new("Sound")
		sound.Name = "Galaxy_nota"
		sound.SoundId = Sound.Samples[sample]
		sound.SoundGroup = group
		sound.Parent = SoundService
		pools[sample][index] = sound
	end
end
local function strike(note, volume)
	local pool = pools[note.Sample]
	pool.next = pool.next % #pool + 1
	local sound = pool[pool.next]
	sound.PlaybackSpeed = note.Speed
	sound.Volume = note.Volume * volume
	sound:Play()
end

local current, file, step, nextAt
local fading
local function fade(volume, seconds)
	if fading then fading:Cancel() end
	fading = TweenService:Create(group, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Volume = volume })
	fading:Play()
end

local function start(name)
	current, step, nextAt = name, 0, os.clock() + 0.7
	if file then file:Stop() end
	file = fileFor(name)
	local track = MusicScore.Tracks[name] or MusicScore.Tracks.TerraNova
	-- Eco e sala só na trilha própria; uma faixa pronta já vem mixada.
	echo.Enabled, reverb.Enabled, equalizer.Enabled = file == nil, file == nil, file == nil
	echo.WetLevel = -26 + track.Echo * 22
	reverb.WetLevel = -26 + track.Reverb * 22
	if file then file:Play() end
	group.Volume = 0
	fade(AudioConfig.MusicVolume, 1.6)
end

local function silent(): boolean
	return playerGui:GetAttribute("GalaxyMuteMusic") == true or playerGui:GetAttribute("GalaxyCutscene") == true
end

RunService.Heartbeat:Connect(function()
	if silent() then
		if current then
			current = nil
			if file then file:Stop() end
			file = nil
			fade(0, 0.3)
		end
		return
	end
	local name = wanted()
	if name ~= current then start(name) end
	if file then
		if failed[current] then start(current) end
		return
	end
	local now = os.clock()
	if now < nextAt then return end
	local track = MusicScore.Tracks[current] or MusicScore.Tracks.TerraNova
	if now - nextAt > LATE then nextAt = now end
	local drums = playerGui:GetAttribute("GalaxyMusicPreview") ~= nil or current == "Boss" or current == "Pit" or current == "Grandma" or now - lastHit < MINING_HOLD
	local volume = (AudioConfig.Music[current] or AudioConfig.Music.TerraNova).Volume / 0.4
	for _, note in ipairs(MusicScore.at(track, step, drums)) do strike(note, volume) end
	step = (step + 1) % MusicScore.stepsPerLoop(track)
	local hurry = endsAt and endsAt - workspace:GetServerTimeNow() < 10 and 1.25 or 1
	nextAt += MusicScore.stepSeconds(track) / hurry
end)
