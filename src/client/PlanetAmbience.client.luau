-- Ambientação por planeta (só neste cliente): luz, névoa, cor e partículas
-- mudam com transição suave quando o jogador chega a outro planeta.
-- Terra Nova usa os valores originais do Lighting (lidos e guardados ao iniciar,
-- nunca fixados aqui: o default.project.json pode mudar).
-- Direção de arte (docs/DIRECAO-DE-ARTE.md): cada planeta tem UMA cor dominante e
-- neutros; pouco bloom e partículas discretas.
-- Só apresentação: nada aqui altera regras, colisão ou cliques.
-- Respeita GalaxyLowGraphics (sem partículas/aurora), GalaxyReduceMotion
-- (sem tween e sem partículas em movimento) e GalaxyHideDust (sem partículas).
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared:WaitForChild("MiningConfig"))
local GroundColors = require(Shared:WaitForChild("GroundColors"))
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
-- Pelo nome; sem ele, pela classe. Se o efeito não existir, cria um neutro (não muda
-- Terra Nova) para os planetas poderem usá-lo. A Atmosphere nunca é criada aqui.
-- Havendo o do projeto, os outros da mesma classe saem (só neste cliente): o modelo
-- "Baseplate" do Studio traz céu, atmosfera e brilho próprios, que se somariam aos do jogo.
local function effect(name, className, neutral)
	local ours = Lighting:WaitForChild(name, 3)
	if ours then
		for _, object in ipairs(Lighting:GetChildren()) do
			if object ~= ours and object.ClassName == className then object:Destroy() end
		end
		return ours
	end
	local found = Lighting:FindFirstChildOfClass(className)
	if found or not neutral then return found end
	local created = Instance.new(className)
	created.Name = "PlanetAmbience" .. className
	for property, value in pairs(neutral) do
		(created :: any)[property] = value
	end
	created.Parent = Lighting
	return created
end
local atmosphere = effect("TerraNovaAtmosphere", "Atmosphere")
local bloom = effect("TerraNovaBloom", "BloomEffect", { Intensity = 0, Size = 24, Threshold = 2 })
local colorFx = effect("TerraNovaColor", "ColorCorrectionEffect", {})
local sunRays = effect("TerraNovaSunRays", "SunRaysEffect", { Intensity = 0 })
local sky = effect("TerraNovaSky", "Sky")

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
-- Vulkar: laranja de brasa; Cryon: azul-gelo pálido; Nebulon: violeta. O resto é neutro
-- (cinzas quentes/frios), com saturação contida e bloom baixo: só lava, cristais e
-- lâmpadas chegam ao limiar do brilho.
local profiles = {
	Vulkar = {
		Lighting = { Ambient = rgb(0.52, 0.38, 0.32), OutdoorAmbient = rgb(0.78, 0.58, 0.48), Brightness = 3.6,
			ExposureCompensation = 0.55, ColorShift_Top = rgb(1, 0.8, 0.62), ColorShift_Bottom = rgb(0.3, 0.19, 0.15) },
		Atmosphere = { Density = 0.36, Haze = 1.8, Offset = 0.1, Glare = 0.12, Color = rgb(0.72, 0.4, 0.26),
			Decay = rgb(0.32, 0.21, 0.16) },
		Bloom = { Intensity = 0.35, Size = 18, Threshold = 1.8 },
		Color = { Contrast = 0.1, Saturation = -0.08, Brightness = 0, TintColor = rgb(1, 0.95, 0.9) },
		SunRays = { Intensity = 0.03 },
		Stars = 800,
	},
	Cryon = {
		Lighting = { Ambient = rgb(0.36, 0.4, 0.46), OutdoorAmbient = rgb(0.56, 0.62, 0.7), Brightness = 2.2,
			ExposureCompensation = 0.12, ColorShift_Top = rgb(0.9, 0.95, 1), ColorShift_Bottom = rgb(0.24, 0.29, 0.35) },
		Atmosphere = { Density = 0.38, Haze = 1.6, Offset = 0.08, Glare = 0.08, Color = rgb(0.66, 0.73, 0.8),
			Decay = rgb(0.46, 0.53, 0.61) },
		Bloom = { Intensity = 0.3, Size = 16, Threshold = 1.9 },
		Color = { Contrast = 0.08, Saturation = -0.15, Brightness = 0.02, TintColor = rgb(0.95, 0.98, 1) },
		SunRays = { Intensity = 0.03 },
		Stars = 2000,
	},
	Nebulon = {
		Lighting = { Ambient = rgb(0.5, 0.45, 0.6), OutdoorAmbient = rgb(0.74, 0.68, 0.86), Brightness = 3.4,
			ExposureCompensation = 0.55, ColorShift_Top = rgb(0.86, 0.78, 0.97), ColorShift_Bottom = rgb(0.22, 0.17, 0.29) },
		-- Névoa violeta rala: as estrelas continuam visíveis.
		Atmosphere = { Density = 0.26, Haze = 0.8, Offset = 0.03, Glare = 0.08, Color = rgb(0.42, 0.32, 0.62),
			Decay = rgb(0.38, 0.29, 0.47) },
		Bloom = { Intensity = 0.4, Size = 18, Threshold = 1.75 },
		Color = { Contrast = 0.12, Saturation = -0.05, Brightness = 0, TintColor = rgb(0.97, 0.94, 1) },
		SunRays = { Intensity = 0.02 },
		Stars = 3500,
	},
	-- Lanchônia: meio-dia dourado de lanchonete.
	Lanchonia = {
		Lighting = { Ambient = rgb(0.56, 0.5, 0.44), OutdoorAmbient = rgb(0.84, 0.77, 0.68), Brightness = 3.1,
			ExposureCompensation = 0.3, ColorShift_Top = rgb(1, 0.95, 0.82), ColorShift_Bottom = rgb(0.36, 0.26, 0.18) },
		Atmosphere = { Density = 0.28, Haze = 1.5, Offset = 0.1, Glare = 0.1, Color = rgb(0.55, 0.76, 0.86),
			Decay = rgb(0.86, 0.62, 0.36) },
		Bloom = { Intensity = 0.25, Size = 16, Threshold = 1.95 },
		Color = { Contrast = 0.08, Saturation = 0.08, Brightness = 0, TintColor = rgb(1, 0.985, 0.95) },
		SunRays = { Intensity = 0.03 },
		Stars = 400,
	},
	-- Banhônia: vapor de banho, tudo claro e limpo.
	Banhonia = {
		Lighting = { Ambient = rgb(0.5, 0.55, 0.58), OutdoorAmbient = rgb(0.74, 0.8, 0.83), Brightness = 2.7,
			ExposureCompensation = 0, ColorShift_Top = rgb(1, 0.98, 0.92), ColorShift_Bottom = rgb(0.24, 0.36, 0.4) },
		Atmosphere = { Density = 0.3, Haze = 1.8, Offset = 0.1, Glare = 0.08, Color = rgb(0.98, 0.72, 0.62),
			Decay = rgb(0.5, 0.76, 0.84) },
		Bloom = { Intensity = 0.25, Size = 16, Threshold = 2 },
		Color = { Contrast = 0.1, Saturation = 0.08, Brightness = 0, TintColor = rgb(0.98, 1, 1) },
		SunRays = { Intensity = 0.02 },
		Stars = 600,
	},
	-- Recreio: manhã de recreio, céu azul de desenho.
	Recreio = {
		Lighting = { Ambient = rgb(0.52, 0.53, 0.56), OutdoorAmbient = rgb(0.8, 0.82, 0.84), Brightness = 3.1,
			ExposureCompensation = 0.32, ColorShift_Top = rgb(1, 0.97, 0.88), ColorShift_Bottom = rgb(0.24, 0.3, 0.28) },
		Atmosphere = { Density = 0.27, Haze = 1.4, Offset = 0.1, Glare = 0.08, Color = rgb(0.45, 0.66, 0.95),
			Decay = rgb(0.72, 0.82, 0.94) },
		Bloom = { Intensity = 0.25, Size = 16, Threshold = 1.95 },
		Color = { Contrast = 0.09, Saturation = 0.08, Brightness = 0, TintColor = rgb(1, 1, 0.98) },
		SunRays = { Intensity = 0.03 },
		Stars = 300,
	},
	-- Pixelônia: céu chapado de fase um, sol a pino e sombras duras.
	Pixelonia = {
		Lighting = { Ambient = rgb(0.5, 0.53, 0.58), OutdoorAmbient = rgb(0.76, 0.8, 0.84), Brightness = 3.1,
			ExposureCompensation = 0.28, ColorShift_Top = rgb(1, 0.98, 0.9), ColorShift_Bottom = rgb(0.24, 0.32, 0.24) },
		Atmosphere = { Density = 0.25, Haze = 1.1, Offset = 0.1, Glare = 0.05, Color = rgb(0.36, 0.72, 0.98),
			Decay = rgb(0.5, 0.8, 0.98) },
		Bloom = { Intensity = 0.3, Size = 14, Threshold = 1.9 },
		Color = { Contrast = 0.12, Saturation = 0.14, Brightness = 0, TintColor = rgb(1, 1, 0.98) },
		SunRays = { Intensity = 0.02 },
		Stars = 200,
	},
	-- Pijâmia: a hora azul antes de dormir, com abajures acesos.
	Pijamia = {
		Lighting = { Ambient = rgb(0.46, 0.43, 0.6), OutdoorAmbient = rgb(0.64, 0.6, 0.82), Brightness = 2.2,
			ExposureCompensation = 0.2, ColorShift_Top = rgb(0.98, 0.9, 1), ColorShift_Bottom = rgb(0.24, 0.2, 0.38) },
		Atmosphere = { Density = 0.3, Haze = 1.4, Offset = 0.06, Glare = 0.05, Color = rgb(0.44, 0.4, 0.72),
			Decay = rgb(0.86, 0.6, 0.72) },
		Bloom = { Intensity = 0.4, Size = 20, Threshold = 1.7 },
		Color = { Contrast = 0.05, Saturation = 0.04, Brightness = 0.01, TintColor = rgb(0.98, 0.96, 1) },
		SunRays = { Intensity = 0.02 },
		Stars = 3200,
	},
	-- Festolândia: começo de noite de festa, céu azul-escuro para os fogos aparecerem.
	Festolandia = {
		Lighting = { Ambient = rgb(0.56, 0.5, 0.5), OutdoorAmbient = rgb(0.78, 0.72, 0.72), Brightness = 2.6,
			ExposureCompensation = 0.12, ColorShift_Top = rgb(1, 0.92, 0.8), ColorShift_Bottom = rgb(0.32, 0.24, 0.3) },
		Atmosphere = { Density = 0.26, Haze = 1, Offset = 0.05, Glare = 0.06, Color = rgb(0.24, 0.3, 0.58),
			Decay = rgb(0.95, 0.55, 0.42) },
		Bloom = { Intensity = 0.4, Size = 18, Threshold = 1.75 },
		Color = { Contrast = 0.1, Saturation = 0.1, Brightness = 0, TintColor = rgb(1, 0.985, 0.96) },
		SunRays = { Intensity = 0.02 },
		Stars = 2200,
	},
	-- Brainrot: fim de tarde cor de chiclete, claro como nenhum outro mundo.
	Brainrot = {
		Lighting = { Ambient = rgb(0.56, 0.48, 0.55), OutdoorAmbient = rgb(0.86, 0.74, 0.82), Brightness = 3.2,
			ExposureCompensation = 0.4, ColorShift_Top = rgb(1, 0.92, 0.84), ColorShift_Bottom = rgb(0.34, 0.24, 0.32) },
		Atmosphere = { Density = 0.3, Haze = 1.6, Offset = 0.1, Glare = 0.1, Color = rgb(0.86, 0.55, 0.72),
			Decay = rgb(0.52, 0.36, 0.6) },
		Bloom = { Intensity = 0.3, Size = 16, Threshold = 1.9 },
		Color = { Contrast = 0.08, Saturation = 0.08, Brightness = 0.01, TintColor = rgb(1, 0.98, 0.97) },
		SunRays = { Intensity = 0.03 },
		Stars = 1200,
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

-- Taxas baixas (celular) e partículas pequenas: ambiente, não efeito especial.
local planetParticles = {
	Vulkar = {
		-- Poucas brasas subindo.
		emitter({ Texture = FIRE, Rate = 3, Lifetime = NumberRange.new(3, 5), Speed = NumberRange.new(1, 2.5),
			SpreadAngle = Vector2.new(25, 25), EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0.5, 1.6, 0), Size = fade(0.22), LightEmission = 0.6,
			Color = ColorSequence.new(Color3.fromHex("#FFB36B"), Color3.fromHex("#C2412D")),
			Transparency = NumberSequence.new(0.3) }),
		-- Cinza fina flutuando devagar.
		emitter({ Texture = SPARKLE, Rate = 4, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.3, 0.3, 0), Size = fade(0.25),
			LightEmission = 0, Color = ColorSequence.new(Color3.fromHex("#6A625E"), Color3.fromHex("#3A3533")),
			Transparency = NumberSequence.new(0.45) }),
	},
	Cryon = {
		-- Neve caindo.
		emitter({ Texture = SPARKLE, Rate = 10, Lifetime = NumberRange.new(6, 8), Speed = NumberRange.new(1.5, 2.5),
			SpreadAngle = Vector2.new(15, 15), EmissionDirection = Enum.NormalId.Bottom,
			Acceleration = Vector3.new(0.4, -0.6, 0.2), Size = fade(0.25), LightEmission = 0,
			Color = ColorSequence.new(Color3.fromHex("#F2EDE3"), Color3.fromHex("#DCE4EA")),
			Transparency = NumberSequence.new(0.25) }),
	},
	Nebulon = {
		-- Poeira violeta pálida flutuando.
		emitter({ Texture = SPARKLE, Rate = 4, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.3, 1),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, 0.15, 0), Size = fade(0.25),
			LightEmission = 0.4, Color = ColorSequence.new(Color3.fromHex("#B79BE0"), Color3.fromHex("#E4DCEF")),
			Transparency = NumberSequence.new(0.45) }),
	},
	Lanchonia = {
		-- Migalhas e gergelim flutuando no ar quente.
		emitter({ Texture = SPARKLE, Rate = 3, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.4, 1.1),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.2, 0.2, 0), Size = fade(0.24),
			LightEmission = 0.1, Color = ColorSequence.new(Color3.fromHex("#FFF1D0"), Color3.fromHex("#F2A54A")),
			Transparency = NumberSequence.new(0.25) }),
	},
	Banhonia = {
		-- Bolhinhas de sabão subindo.
		emitter({ Texture = SPARKLE, Rate = 6, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.8, 1.8),
			SpreadAngle = Vector2.new(30, 30), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0.2, 0.3, 0),
			Size = fade(0.4), LightEmission = 0.3, Color = ColorSequence.new(Color3.fromHex("#FFFFFF"), Color3.fromHex("#9FE8F5")),
			Transparency = NumberSequence.new(0.25) }),
	},
	Recreio = {
		-- Pó de giz colorido.
		emitter({ Texture = SPARKLE, Rate = 4, Lifetime = NumberRange.new(4, 7), Speed = NumberRange.new(0.4, 1.2),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.3, 0, 0), Size = fade(0.26),
			LightEmission = 0.1, Color = ColorSequence.new(Color3.fromHex("#FFF6C8"), Color3.fromHex("#8FD3F5")),
			Transparency = NumberSequence.new(0.3) }),
	},
	Pixelonia = {
		-- Faíscas de pixel subindo, como energia de fase.
		emitter({ Texture = SPARKLE, Rate = 4, Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(0.6, 1.4),
			SpreadAngle = Vector2.new(20, 20), EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, 0.2, 0),
			Rotation = NumberRange.new(0), Size = NumberSequence.new(0.2), LightEmission = 0.3,
			Color = ColorSequence.new(Color3.fromHex("#FFC93C"), Color3.fromHex("#8CE03A")), Transparency = NumberSequence.new(0.2) }),
	},
	Pijamia = {
		-- Poeirinha de sono e plumas de travesseiro caindo bem devagar.
		emitter({ Texture = SPARKLE, Rate = 5, Lifetime = NumberRange.new(7, 10), Speed = NumberRange.new(0.2, 0.7),
			SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0.1, -0.08, 0), Size = fade(0.34),
			LightEmission = 0.35, Color = ColorSequence.new(Color3.fromHex("#FFF3C8"), Color3.fromHex("#CFC6FF")),
			Transparency = NumberSequence.new(0.25) }),
	},
	Festolandia = {
		-- Confete de papel girando.
		emitter({ Texture = SPARKLE, Rate = 6, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.6, 1.4),
			SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(0.3, -0.5, 0), RotSpeed = NumberRange.new(-160, 160),
			Size = fade(0.3), LightEmission = 0.1, Color = ColorSequence.new(Color3.fromHex("#F0443E"), Color3.fromHex("#FFC93C")),
			Transparency = NumberSequence.new(0.1) }),
		emitter({ Texture = SPARKLE, Rate = 4, Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0.6, 1.4),
			SpreadAngle = Vector2.new(70, 70), Acceleration = Vector3.new(-0.2, -0.5, 0.2), RotSpeed = NumberRange.new(-160, 160),
			Size = fade(0.3), LightEmission = 0.1, Color = ColorSequence.new(Color3.fromHex("#35C2B0"), Color3.fromHex("#FF80B8")),
			Transparency = NumberSequence.new(0.1) }),
	},
	Brainrot = {
		-- Confete amarelo e rosa caindo devagar: festa que ninguém sabe de quem é.
		emitter({ Texture = SPARKLE, Rate = 4, Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(0.8, 1.6),
			SpreadAngle = Vector2.new(60, 60), Acceleration = Vector3.new(0.2, -0.3, 0), Size = fade(0.28),
			LightEmission = 0.2, Color = ColorSequence.new(Color3.fromHex("#FFD83D"), Color3.fromHex("#FF7EB6")),
			Transparency = NumberSequence.new(0.2) }),
	},
}

-- ---------- Aurora de Cryon ----------
-- Duas cortinas curvas atrás do pico: painéis invisíveis lado a lado, cada um com um
-- degradê vertical (verde embaixo, azul ou violeta em cima, sumindo nas pontas).
local aurora = Instance.new("Folder")
aurora.Name = "CryonAurora"
local auroraBands = {}
do
	local cryon = planetById.Cryon
	local curtains = {
		{ z = -330, y = 150, height = 120, wave = 46, count = 30, step = 22, low = "#46F0B0", high = "#2A7BD8" },
		{ z = -390, y = 205, height = 100, wave = 60, count = 28, step = 27, low = "#5CF5A6", high = "#7A5BE8" },
	}
	for row, curtain in ipairs(cryon and curtains or {}) do
		local function at(index)
			return Vector3.new(cryon.Origin[1] + (index - curtain.count / 2) * curtain.step, curtain.y,
				cryon.Origin[2] + curtain.z + curtain.wave * math.sin(index * 0.42 + row * 2) + 18 * math.sin(index * 1.1))
		end
		for index = 0, curtain.count - 1 do
			local from, to = at(index), at(index + 1)
			local panel = Instance.new("Part")
			panel.Anchored, panel.CanCollide, panel.CanQuery, panel.CanTouch, panel.CastShadow = true, false, false, false, false
			panel.Transparency = 1
			panel.Size = Vector3.new((to - from).Magnitude + 0.3, curtain.height * (0.8 + 0.2 * math.sin(index * 0.7)), 0.2)
			-- Face traseira (+Z) voltada para o planeta.
			panel.CFrame = CFrame.fromMatrix((from + to) / 2, (to - from).Unit, Vector3.yAxis)
			local gui = Instance.new("SurfaceGui")
			gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			gui.Face = Enum.NormalId.Back
			gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			gui.CanvasSize = Vector2.new(32, 256)
			gui.LightInfluence = 0
			gui.MaxDistance = 2000
			gui.Parent = panel
			local glow = Instance.new("Frame")
			glow.Size = UDim2.fromScale(1, 1)
			glow.BorderSizePixel = 0
			glow.BackgroundColor3 = Color3.new(1, 1, 1)
			glow.Parent = gui
			-- Mais fraca nas extremidades da cortina, com variação entre painéis.
			local fade = math.min(0.95, 0.25 + 0.2 * (1 + math.sin(index * 0.9 + row)) + 0.35 * math.abs(2 * index / curtain.count - 1) ^ 3)
			local gradient = Instance.new("UIGradient")
			gradient.Rotation = 90
			gradient.Color = ColorSequence.new(Color3.fromHex(curtain.high), Color3.fromHex(curtain.low))
			gradient.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.72, fade),
				NumberSequenceKeypoint.new(0.93, math.min(fade + 0.1, 0.96)), NumberSequenceKeypoint.new(1, 1) })
			gradient.Parent = glow
			panel.Parent = aurora
			table.insert(auroraBands, { glow = glow, phase = index * 0.35 + row * 2 })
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
		GroundColors.apply(workspace.Terrain, planetId)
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
			band.glow.BackgroundTransparency = 0.16 + 0.16 * math.sin(t * 0.5 + band.phase)
		end
	end
end)

refresh()
