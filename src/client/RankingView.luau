-- Desenho do Top 50: pódio, linhas e "sua posição". Usado pelos quadros do mundo
-- (Leaderboards.client) e pela janela Top 50 (Inventory.client). Só apresentação:
-- as listas vêm prontas do servidor em ReplicatedStorage.LeaderboardData.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local C = Theme.Color

local View = {}
View.Categories = Config.Ranking.Categories
View.Size = Config.Ranking.Size

local MONO = Theme.Font.Mono
local GOLD, SILVER, COPPER = C.Gold, Color3.fromHex("#C9CDD2"), Color3.fromHex("#C98A52")
local MEDALS = { GOLD, SILVER, COPPER }
-- Fundo do retrato enquanto a foto do avatar carrega (e em testes sem internet).
local AVATAR_TINTS = { "#4FB3A5", "#F28B50", "#8E7CC3", "#6BA34A", "#D9617E", "#5B8DC9" }

function View.color(category): Color3
	return Color3.fromHex(category.Color)
end

function View.time(seconds: number): string
	seconds = math.floor(seconds)
	local hours, minutes = seconds // 3600, seconds % 3600 // 60
	if hours > 0 then return string.format("%s h %02d min", Theme.format(hours), minutes) end
	return string.format("%d min %02d s", minutes, seconds % 60)
end

function View.value(category, value: number): string
	if category.Kind == "time" then return View.time(value) end
	if category.Kind == "credits" then return Theme.compact(value) .. " Cr" end
	if category.Kind == "floor" then return "andar " .. Theme.format(value) end
	if category.Kind == "daily" then return "andar " .. value // 100 .. " · " .. value % 100 .. "%" end
	return Theme.format(value) .. (value == 1 and " vez" or " vezes")
end

-- Lista publicada pelo servidor: { { U = UserId, N = nome, V = valor }, ... }.
function View.list(category)
	local folder = ReplicatedStorage:FindFirstChild("LeaderboardData")
	local text = folder and folder:GetAttribute(category.Id)
	return type(text) == "string" and HttpService:JSONDecode(text) or {}
end

-- Frase da sua posição: lugar no Top 50 ou o que falta para entrar.
function View.mine(category, list, state): string
	local me = Players.LocalPlayer.UserId
	for rank, entry in ipairs(list) do
		if entry.U == me then return string.format("Você: %dº · %s", rank, View.value(category, entry.V)) end
	end
	local value = state and state[category.Snapshot] or 0
	if value <= 0 then
		return ({ Rebirths = "Renasça uma vez para entrar", PlayTime = "Continue jogando para entrar", Depth = "Desça o Buraco Sem Fundo para entrar", Daily = "Faça o desafio de hoje para entrar" })[category.Id] or "Venda minérios para entrar"
	end
	local last = list[View.Size]
	if last then
		return string.format("Você: %s · o 50º tem %s", View.value(category, value), View.value(category, last.V))
	end
	return "Você: " .. View.value(category, value) .. " · entra na próxima atualização"
end

local function label(parent, size: number, color: Color3, font, align)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = font or Theme.Font.Label
	item.Text = ""
	item.TextSize = size
	item.TextColor3 = color
	item.TextXAlignment = align or Enum.TextXAlignment.Left
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.Parent = parent
	return item
end

-- Retrato redondo: inicial colorida atrás e a foto do avatar por cima.
local function avatar(parent, size: number)
	local holder = Instance.new("Frame")
	holder.Name = "Avatar"
	holder.Size = UDim2.fromOffset(size, size)
	holder.BorderSizePixel = 0
	Theme.round(holder, size / 2)
	holder.Parent = parent
	local initial = label(holder, math.floor(size * 0.52), C.Ink, Theme.Font.Label, Enum.TextXAlignment.Center)
	initial.Size = UDim2.fromScale(1, 1)
	local photo = Instance.new("ImageLabel")
	photo.BackgroundTransparency = 1
	photo.Size = UDim2.fromScale(1, 1)
	photo.ZIndex = 2
	Theme.round(photo, size / 2)
	photo.Parent = holder
	local shown
	return holder, function(entry)
		holder.Visible = entry ~= nil
		if not entry or shown == entry.U then return end
		shown = entry.U
		holder.BackgroundColor3 = Color3.fromHex(AVATAR_TINTS[math.abs(entry.U) % #AVATAR_TINTS + 1])
		initial.Text = Theme.upper((utf8.len(entry.N) or 0) > 0 and entry.N:sub(1, (utf8.offset(entry.N, 2) or 2) - 1) or "?")
		-- Contas de teste do Studio têm UserId negativo e não têm foto.
		photo.Image = entry.U > 0 and string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", entry.U) or ""
	end
end

-- Pódio (2º, 1º, 3º). Devolve a função que o atualiza.
local function podium(parent, category, height: number)
	local cards = {}
	for place, rank in ipairs({ 2, 1, 3 }) do
		local first = rank == 1
		local tall = first and height or math.floor(height * 0.84)
		local card = Instance.new("Frame")
		card.Name = "Place" .. rank
		card.AnchorPoint = Vector2.new(0.5, 1)
		card.Position = UDim2.new((place - 0.5) / 3, 0, 1, 0)
		card.Size = UDim2.new(1 / 3, -8, 0, tall)
		card.BackgroundColor3 = MEDALS[rank]
		card.BorderSizePixel = 0
		Theme.round(card, 8)
		Theme.stroke(card, C.Ink, 2)
		card.Parent = parent
		local size = math.floor(height * (first and 0.44 or 0.36))
		local face, setFace = avatar(card, size)
		face.AnchorPoint = Vector2.new(0.5, 0)
		face.Position = UDim2.new(0.5, 0, 0, 8)
		Theme.stroke(face, C.Ink, 2)
		local number = label(card, first and 24 or 20, C.Ink, MONO, Enum.TextXAlignment.Left)
		number.Text = rank .. "º"
		number.Position = UDim2.fromOffset(8, 4)
		number.Size = UDim2.fromOffset(44, 26)
		local name = label(card, 17, C.Ink, Theme.Font.Label, Enum.TextXAlignment.Center)
		name.AnchorPoint = Vector2.new(0, 1)
		name.Position = UDim2.new(0, 6, 1, -24)
		name.Size = UDim2.new(1, -12, 0, 20)
		local value = label(card, 15, C.Ink, MONO, Enum.TextXAlignment.Center)
		value.AnchorPoint = Vector2.new(0, 1)
		value.Position = UDim2.new(0, 4, 1, -5)
		value.Size = UDim2.new(1, -8, 0, 18)
		Theme.fitText(value, 15, 8)
		cards[rank] = function(entry)
			setFace(entry)
			name.Text = entry and entry.N or "Vaga livre"
			value.Text = entry and View.value(category, entry.V) or "-"
			card.BackgroundTransparency = entry and 0 or 0.45
		end
	end
	return function(list)
		for rank, set in ipairs(cards) do set(list[rank]) end
	end
end

local function createRow(parent, rank: number, height: number, dark: boolean)
	local row = Instance.new("Frame")
	row.Name = "Rank" .. rank
	row.LayoutOrder = rank
	row.Size = UDim2.new(1, 0, 0, height)
	row.BorderSizePixel = 0
	Theme.round(row, 4)
	local ink = dark and C.Chalk or C.Ink
	local number = label(row, 16, ink, MONO, Enum.TextXAlignment.Right)
	number.Text = rank .. "º"
	number.Size = UDim2.new(0, 38, 1, 0)
	local face, setFace = avatar(row, height - 6)
	face.Position = UDim2.fromOffset(48, 3)
	local name = label(row, 17, ink)
	name.Position = UDim2.fromOffset(50 + height, 0)
	name.Size = UDim2.new(1, -(50 + height + 166), 1, 0)
	local value = label(row, 16, ink, MONO, Enum.TextXAlignment.Right)
	value.AnchorPoint = Vector2.new(1, 0)
	value.Position = UDim2.new(1, -10, 0, 0)
	value.Size = UDim2.new(0, 154, 1, 0)
	Theme.fitText(value, 16, 9)
	row.Parent = parent
	return function(category, entry)
		row.Visible = entry ~= nil
		if not entry then return end
		setFace(entry)
		name.Text = entry.N
		value.Text = View.value(category, entry.V)
		local mine = entry.U == Players.LocalPlayer.UserId
		row.BackgroundColor3 = mine and View.color(category) or (dark and C.Chalk or C.Ink)
		row.BackgroundTransparency = mine and (dark and 0.6 or 0.15) or (rank % 2 == 0 and 0.95 or 0.9)
	end
end

-- Pódio + linhas do 4º ao 50º dentro de `parent` (com UIListLayout).
-- Devolve update(list): linhas são criadas uma vez e reaproveitadas.
function View.standings(parent, category, options)
	local holder = Instance.new("Frame")
	holder.Name = "Podium"
	holder.LayoutOrder = 1
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.new(1, 0, 0, options.Podium)
	holder.Parent = options.PodiumParent or parent
	local setPodium = podium(holder, category, options.Podium)
	local rows = {}
	return function(list)
		setPodium(list)
		for rank = 4, math.max(#list, #rows + 3) do
			local row = rows[rank - 3]
			if not row then
				row = createRow(parent, rank, options.Row, options.Dark)
				rows[rank - 3] = row
			end
			row(category, list[rank])
		end
	end
end

return View
