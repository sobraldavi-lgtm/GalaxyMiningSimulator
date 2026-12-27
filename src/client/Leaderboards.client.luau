-- Placares no mundo (Top 10). O servidor publica os dados em
-- ReplicatedStorage.LeaderboardData; aqui só desenhamos as telas.
-- Visual de quadro de avisos da mina: chapa osso, faixa laranja com o título,
-- números em fonte de instrumento e nenhuma luz própria.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local C = Theme.Color
-- Paleta "Companhia de Mineração Orion" (chaves novas do tema, com reserva).
local P = {
	Charcoal = C.Charcoal or Color3.fromHex("#1F2326"),
	Graphite = C.Graphite or Color3.fromHex("#2C3236"),
	Bone = C.Bone or Color3.fromHex("#E9E1CF"),
	Ink = C.Ink,
	Chalk = C.Chalk or Color3.fromHex("#F2EDE3"),
	Dust = C.Dust or Color3.fromHex("#A39E92"),
	Orange = C.Orange,
	Mustard = C.Gold,
	Moss = C.Moss or Color3.fromHex("#6BA34A"),
	Teal = C.Teal or Color3.fromHex("#2F7F86"),
	Brick = C.Brick or Color3.fromHex("#C2412D"),
	Plum = C.Plum,
	Shadow = C.Shadow or Color3.fromHex("#121416"),
}
local function pickFont(name: string, fallback: Enum.Font): Enum.Font
	local ok, font = pcall(function()
		return (Enum.Font :: any)[name]
	end)
	return ok and font or fallback
end
local MONO = Theme.Font.Mono or pickFont("RobotoMono", Enum.Font.Code)

local function edge(object, color, thickness)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color or P.Shadow
	stroke.Thickness = thickness or 1
	stroke.Parent = object
	return stroke
end

-- Chapa opaca com cantos pouco arredondados e contorno fino escuro.
local function plate(object, color, radius)
	object.BackgroundColor3 = color or P.Graphite
	object.BackgroundTransparency = 0
	object.BorderSizePixel = 0
	Theme.round(object, radius or 4)
	return edge(object, P.Shadow, 1)
end

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color or P.Chalk
	label.TextSize = size
	label.TextWrapped = true
	label.Parent = parent
	return label
end
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")

local data = ReplicatedStorage:WaitForChild("LeaderboardData", 60)
local folder = workspace:WaitForChild("TerraNova"):WaitForChild("Leaderboards", 60)
if not data or not folder then return end

local boards = {
	{ Part = "BoardLifetime", Key = "Lifetime", Code = "QD-01", Title = "Top mineradores", Subtitle = "Créditos ganhos em vendas",
		Accent = P.Orange, Icon = "coin", Format = function(value) return Theme.compact(value) .. " Cr" end },
	{ Part = "BoardRebirths", Key = "Rebirths", Code = "QD-02", Title = "Top renascimentos", Subtitle = "Quem mais renasceu",
		Accent = P.Teal, Icon = "rebirth", Format = function(value) return Theme.format(value) .. "x" end },
}
-- Plaquetas de pódio pintadas (ouro velho, aço, cobre), sem brilho.
local MEDALS = { C.Gold, Color3.fromHex("#B9B6AE"), Color3.fromHex("#B8733A") }

local function build(spec, part)
	local surface = Instance.new("SurfaceGui")
	surface.Name = spec.Key .. "Board"
	surface.Adornee = part
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = 50
	surface.LightInfluence = 0.6
	surface.Brightness = 1
	surface.ResetOnSpawn = false
	surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	surface.Parent = playerGui

	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = P.Bone
	root.BorderSizePixel = 0
	root.Parent = surface

	local header = Instance.new("Frame")
	header.Position = UDim2.fromOffset(0, 0)
	header.Size = UDim2.new(1, 0, 0, 92)
	header.BackgroundColor3 = spec.Accent
	header.BorderSizePixel = 0
	header.Parent = root
	local rule = Instance.new("Frame")
	rule.Position = UDim2.new(0, 0, 1, 0)
	rule.Size = UDim2.new(1, 0, 0, 4)
	rule.BackgroundColor3 = P.Ink
	rule.BorderSizePixel = 0
	rule.Parent = header
	local badge = Theme.badge(header, spec.Icon, P.Bone, 64)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 14, 0.5, 0)
	local title = text(header, spec.Title, 40, P.Ink)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Position = UDim2.fromOffset(92, 6)
	title.Size = UDim2.new(1, -200, 0, 46)
	Theme.fitText(title, 40, 16)
	local subtitle = text(header, spec.Subtitle, 20, P.Ink, Theme.Font.Body)
	subtitle.TextXAlignment = Enum.TextXAlignment.Left
	subtitle.TextTransparency = 0.2
	subtitle.Position = UDim2.fromOffset(92, 52)
	subtitle.Size = UDim2.new(1, -104, 0, 24)
	local code = text(header, spec.Code, 18, P.Ink, MONO)
	code.AnchorPoint = Vector2.new(1, 0)
	code.Position = UDim2.new(1, -14, 0, 10)
	code.Size = UDim2.fromOffset(90, 22)
	code.TextXAlignment = Enum.TextXAlignment.Right

	local rows = {}
	for rank = 1, 10 do
		local row = Instance.new("Frame")
		row.Position = UDim2.new(0, 16, 0, 104 + (rank - 1) * 32)
		row.Size = UDim2.new(1, -32, 0, 28)
		row.BackgroundColor3 = P.Ink
		row.BackgroundTransparency = rank % 2 == 0 and 0.94 or 0.86
		row.BorderSizePixel = 0
		Theme.round(row, 2)
		row.Parent = root
		local medal = text(row, string.format("%02d", rank), 18, rank <= 3 and P.Ink or P.Chalk, MONO)
		medal.BackgroundTransparency = 0
		medal.BackgroundColor3 = MEDALS[rank] or P.Graphite
		medal.Position = UDim2.fromOffset(4, 2)
		medal.Size = UDim2.fromOffset(40, 24)
		Theme.round(medal, 2)
		local name = text(row, "-", 18, P.Ink)
		name.TextXAlignment = Enum.TextXAlignment.Left
		name.Position = UDim2.fromOffset(56, 0)
		name.Size = UDim2.new(1, -220, 1, 0)
		Theme.fitText(name, 18, 10)
		local value = text(row, "", 18, P.Ink, MONO)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.AnchorPoint = Vector2.new(1, 0)
		value.Position = UDim2.new(1, -12, 0, 0)
		value.Size = UDim2.fromOffset(160, 28)
		rows[rank] = { name = name, value = value, row = row }
	end

	local function refresh()
		local ok, list = pcall(function()
			return HttpService:JSONDecode(data:GetAttribute(spec.Key) or "[]")
		end)
		list = ok and list or {}
		for rank, entry in ipairs(rows) do
			local item = list[rank]
			entry.name.Text = item and item.Name or "-"
			entry.value.Text = item and spec.Format(item.Value) or ""
			entry.row.BackgroundTransparency = item and (rank % 2 == 0 and 0.94 or 0.86) or 0.97
		end
	end
	data:GetAttributeChangedSignal(spec.Key):Connect(refresh)
	refresh()
end

for _, spec in ipairs(boards) do
	task.spawn(function()
		local part = folder:WaitForChild(spec.Part, 60)
		if part then build(spec, part) end
	end)
end
