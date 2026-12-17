-- Ambientação por planeta (só neste cliente): luz, névoa, cor e partículas
-- mudam com transição suave quando o jogador chega a outro planeta.
-- Terra Nova usa os valores originais do Lighting (lidos e guardados ao iniciar).
-- Só apresentação: nada aqui altera regras, colisão ou cliques.
-- Respeita GalaxyLowGraphics (sem partículas/aurora), GalaxyReduceMotion
-- (sem tween e sem partículas em movimento) e GalaxyHideDust (sem partículas).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local DETECT_RADIUS = 220 -- ilha tem raio 160; margem para o horizonte
local TRANSITION = 1.5

-- ---------- Planeta atual ----------
local planetById = {}
for _, planet in ipairs(Config.Planets) do
	planetById[planet.Id] = planet
end

-- Atributo do servidor primeiro; sem ele, a posição do personagem.
local function currentPlanet()
	local attribute = player:GetAttribute("CurrentPlanet")
	if type(attribute) == "string" and planetById[attribute] then
		return attribute
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root then
		for _, planet in ipairs(Config.Planets) do
			local offset = Vector2.new(root.Position.X - planet.Origin[1], root.Position.Z - planet.Origin[2])
			if planet.Id ~= "TerraNova" and offset.Magnitude <= DETECT_RADIUS then
				return planet.Id
			end
		end
	end
	return "TerraNova"
end

-- ---------- Efeitos do Lighting (os de Terra Nova, do default.project.json) ----------
local function effect(name, className)
	return Lighting:WaitForChild(name, 5) or Lighting:FindFirstChildOfClass(className)
end
local atmosphere = effect("TerraNovaAtmosphere", "Atmosphere")
local bloom = effect("TerraNovaBloom", "BloomEffect")
local colorFx = effect("TerraNovaColor", "ColorCorrectionEffect")
local sunRays = effect("TerraNovaSunRays", "SunRaysEffect")
local sky = Lighting:FindFirstChild("TerraNovaSky") or Lighting:FindFirstChildOfClass("Sky")

-- Propriedades controladas por objeto (as mesmas são lidas para restaurar Terra Nova).
local PROPERTIES = {
	Lighting = { "Ambient", "OutdoorAmbient", "Brightness", "ExposureCompensation", "ColorShift_Top", "ColorShift_Bottom" },
	Atmosphere = { "Density", "Haze", "Offset", "Glare", "Color", "Decay" },
	Bloom = { "Intensity", "Size", "Threshold" },
	Color = { "Contrast", "Saturation", "Brightness", "TintColor" },
	SunRays = { "Intensity" },
}
local targets = {
	Lighting = Lighting,
	Atmosphere = atmosphere,
	Bloom = bloom,
	Color = colorFx,
	SunRays = sunRays,
}

local original = {}
for key, object in pairs(targets) do
	original[key] = {}
	for _, property in ipairs(PROPERTIES[key]) do
		original[key][property] = (object :: any)[property]
	end
end
local originalStars = sky and sky.StarCount or nil

local function rgb(r, g, b) return Color3.new(r, g, b) end

-- Perfis dos planetas novos. Terra Nova = valores originais.
local profiles = {
	Vulkar = {
		Lighting = { Ambient = rgb(0.42, 0.22, 0.16), OutdoorAmbient = rgb(0.62, 0.36, 0.24), Brightness = 2.2,
			ExposureCompensation = 0.15, ColorShift_Top = rgb(1, 0.66, 0.4), ColorShift_Bottom = rgb(0.42, 0.12, 0.06) },
		Atmosphere = { Density = 0.38, Haze = 2.2, Offset = 0.1, Glare = 0.35, Color = rgb(0.55, 0.2, 0.08),
			Decay = rgb(0.36, 0.08, 0.04) },
		Bloom = { Intensity = 0.8, Size = 28, Threshold = 1.3 },
		Color = { Contrast = 0.2, Saturation = 0.15, Brightness = 0.02, TintColor = rgb(1, 0.9, 0.82) },
		SunRays = { Intensity = 0.06 },
		Stars = 1200,
	},
	Cryon = {
		Lighting = { Ambient = rgb(0.34, 0.4, 0.52), OutdoorAmbient = rgb(0.55, 0.66, 0.82), Brightness = 2.3,
			ExposureCompensation = 0.25, ColorShift_Top = rgb(0.82, 0.95, 1), ColorShift_Bottom = rgb(0.2, 0.32, 0.45) },
		Atmosphere = { Density = 0.4, Haze = 1.8, Offset = 0.08, Glare = 0.2, Color = rgb(0.55, 0.72, 0.88),
			Decay = rgb(0.3, 0.5, 0.7) },
		Bloom = { Intensity = 0.7, Size = 26, Threshold = 1.4 },
		Color = { Contrast = 0.12, Saturation = -0.05, Brightness = 0.04, TintColor = rgb(0.9, 0.97, 1) },
		SunRays = { Intensity = 0.05 },
		Stars = 3000,
	},
	Nebulon = {
		Lighting = { Ambient = rgb(0.36, 0.24, 0.5), OutdoorAmbient = rgb(0.5, 0.36, 0.7), Brightness = 1.8,
			ExposureCompensation = 0.2, ColorShift_Top = rgb(0.9, 0.6, 1), ColorShift_Bottom = rgb(0.3, 0.12, 0.45) },
		-- Névoa violeta mais rala: as estrelas aparecem com força.
		Atmosphere = { Density = 0.24, Haze = 0.8, Offset = 0.03, Glare = 0.3, Color = rgb(0.32, 0.14, 0.5),
			Decay = rgb(0.5, 0.2, 0.65) },
		Bloom = { Intensity = 0.9, Size = 30, Threshold = 1.25 },
		Color = { Contrast = 0.22, Saturation = 0.25, Brightness = 0.02, TintColor = rgb(0.96, 0.9, 1) },
		SunRays = { Intensity = 0.03 },
		Stars = 5000,
	},
}

local tweens = {}
local function applyLighting(planetId)
	for _, tween in ipairs(tweens) do tween:Cancel() end
	table.clear(tweens)
	local profile = profiles[planetId]
	local instant = playerGui:GetAttribute("GalaxyReduceMotion") == true
	local info = TweenInfo.new(TRANSITION, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
	for key, object in pairs(targets) do
		local goal = profile and profile[key] or original[key]
		if instant then
			for property, value in pairs(goal) do
				(object :: any)[property] = value
			end
		else
			local tween = TweenService:Create(object, info, goal)
			table.insert(tweens, tween)
			tween:Play()
		end
	end
	if sky then
		sky.StarCount = profile and profile.Stars or originalStars
	end
end

-- ---------- Partículas ao redor da câmera ----------
local anchor = Instance.new("Part")
anchor.Name = "PlanetAmbienceAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.CastShadow = false
anchor.Transparency = 1
anchor.Size = Vector3.new(80, 20, 80)
anchor.Parent = workspace

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"

local function emitter(props)
	local particles = Instance.new("ParticleEmitter")
	particles.Enabled = false
	particles.Shape = Enum.ParticleEmitterShape.Box
	particles.Rotation = NumberRange.new(0, 360)
	particles.LightInfluence = 0
	for key, value in pairs(props) do
		(particles :: any)[key] = value
	end
	particles.Parent = anchor
	return particles
end

local function fade(peak)
	return NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, peak),
		NumberSequenceKeypoint.new(1, 0),
	})
end

-- Taxas baixas (celular): poucas dezenas de partículas vivas por emissor.
local planetParticles = {
	Vulkar = {
		-- Brasas subindo.
		emitter({ Texture = FIRE, Rate = 6, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(25, 25), EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0.6, 2, 0), Size = fade(0.35), LightEmission = 1,
			Color = ColorSequence.new(Color3.fromHex("#FFC04A"), Color3.fromHex("#FF3B1F")),
			Transparency = NumberSequence.new(0.15) }),
		-- Cinzas flutuando devagar.
		emitter({ Texture = SPARKLE, Rate = 5, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.3, 0.4, 0), Size = fade(0.3),
			LightEmission = 0, Color = ColorSequence.new(Color3.fromHex("#5A4A48"), Color3.fromHex("#2B2222")),
			Transparency = NumberSequence.new(0.35) }),
	},
	Cryon = {
		-- Neve caindo.
		emitter({ Texture = SPARKLE, Rate = 14, Lifetime = NumberRange.new(6, 8), Speed = NumberRange.new(1.5, 2.5),
			SpreadAngle = Vector2.new(15, 15), EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(0.4, -0.6, 0.2), Size = fade(0.3), LightEmission = 0.3,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHex("#CFEFFF")),
			Transparency = NumberSequence.new(0.1) }),
	},
	Nebulon = {
		-- Partículas prismáticas flutuando.
		emitter({ Texture = SPARKLE, Rate = 9, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.3, 1.2),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.2, 0), Size = fade(0.4),
			LightEmission = 1, Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromHex("#FF7BF2")),
				ColorSequenceKeypoint.new(0.5, Color3.fromHex("#7CE8FF")),
				ColorSequenceKeypoint.new(1, Color3.fromHex("#9B6BFF")),
			}), Transparency = NumberSequence.new(0.25) }),
	},
}

-- ---------- Aurora discreta de Cryon ----------
-- Cortina de faixas verdes muito translúcidas ao longe, presa à origem do planeta.
local aurora = Instance.new("Folder")
aurora.Name = "CryonAurora"
local auroraBands = {}
do
	local cryon = planetById.Cryon
	if cryon then
		local center = Vector3.new(cryon.Origin[1], 0, cryon.Origin[2])
		local colors = { Color3.fromHex("#3DFFC2"), Color3.fromHex("#5BFF9E"), Color3.fromHex("#4FE3FF") }
		for step = 0, 17 do
			local angle = -2.2 + step * 0.06
			local radius = 520 + math.sin(step * 0.7) * 30
			local position = center + Vector3.new(math.cos(angle) * radius, 230 + math.sin(step * 0.9) * 16,
				math.sin(angle) * radius)
			local band = Instance.new("Part")
			band.Anchored = true
			band.CanCollide = false
			band.CanQuery = false
			band.CanTouch = false
			band.CastShadow = false
			band.Material = Enum.Material.Neon
			band.Color = colors[step // 4 % #colors + 1]
			band.Transparency = 0.9
			band.Size = Vector3.new(30, 80 + math.sin(step * 1.3) * 24, 1)
			band.CFrame = CFrame.lookAt(position, Vector3.new(center.X, position.Y, center.Z))
			band.Parent = aurora
			table.insert(auroraBands, { part = band, phase = step * 0.5 })
		end
	end
end

-- ---------- Aplicação ----------
local activePlanet = nil

local function particlesAllowed()
	return not playerGui:GetAttribute("GalaxyLowGraphics") and not playerGui:GetAttribute("GalaxyReduceMotion")
		and not playerGui:GetAttribute("GalaxyHideDust")
end

local function applyEffects()
	local allowed = particlesAllowed()
	for planetId, list in pairs(planetParticles) do
		for _, particles in ipairs(list) do
			particles.Enabled = allowed and planetId == activePlanet
		end
	end
	if activePlanet == "Cryon" and not playerGui:GetAttribute("GalaxyLowGraphics") then
		aurora.Parent = workspace
	else
		aurora.Parent = nil
	end
end

local function refresh()
	local planetId = currentPlanet()
	if planetId ~= activePlanet then
		activePlanet = planetId
		applyLighting(planetId)
	end
	applyEffects()
end

for _, attribute in ipairs({ "GalaxyLowGraphics", "GalaxyReduceMotion", "GalaxyHideDust" }) do
	playerGui:GetAttributeChangedSignal(attribute):Connect(applyEffects)
end
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(refresh)

-- Reavalia a cada 0,5 s (cobre o caso sem atributo, pela posição) e segue a câmera a ~15 Hz.
local detectClock, followClock = 0, 0
RunService.Heartbeat:Connect(function(dt)
	detectClock += dt
	followClock += dt
	if detectClock >= 0.5 then
		detectClock = 0
		refresh()
	end
	if followClock < 1 / 15 then return end
	followClock = 0
	if activePlanet == "TerraNova" then return end
	local camera = workspace.CurrentCamera
	if camera then
		-- Neve nasce acima da câmera; brasas e prismas, em volta dela.
		local lift = activePlanet == "Cryon" and 18 or 2
		anchor.Position = camera.CFrame.Position + Vector3.new(0, lift, 0)
	end
	-- Aurora ondula devagar só no brilho (desligada com movimento reduzido).
	if aurora.Parent and not playerGui:GetAttribute("GalaxyReduceMotion") then
		local t = os.clock()
		for _, band in ipairs(auroraBands) do
			band.part.Transparency = 0.86 + (math.sin(t * 0.6 + band.phase) + 1) * 0.045
		end
	end
end)

refresh()
