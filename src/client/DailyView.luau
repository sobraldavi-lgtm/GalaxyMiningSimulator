-- Telas do desafio do dia: a janela com a regra de hoje, os Selos, os chapéus e o ranking
-- do dia, e o resultado de cada tentativa. Só apresentação: tentativas, pontuação, Selos e
-- chapéus são do servidor (PitService e InventoryService). Aberto por Pit.client.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local Portrait = require(script.Parent:WaitForChild("Portrait"))
local ArtStyle = require(script.Parent:WaitForChild("ArtStyle"))
local RankingView = require(script.Parent:WaitForChild("RankingView"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("MiningConfig"))
local PitDaily = require(Shared:WaitForChild("PitDaily"))
local C = Theme.Color
local daily = Config.Pit.Daily
local SKY = Color3.fromHex("#5AB8FF")
local MIDDLE = Enum.TextXAlignment.Center

local category
for _, entry in ipairs(RankingView.Categories) do if entry.Daily then category = entry end end

local View = {}

function View.today(): number return workspace:GetServerTimeNow() // 86400 end

-- Situação de hoje, mesmo se o último estado do servidor for de ontem.
function View.status(s)
	local mine = s and s.Daily
	if mine and mine.Day == View.today() then return mine end
	return { Day = View.today(), Tries = 0, Best = 0, Stamps = 0 }
end

function View.triesLeft(s): number return math.max(0, daily.Tries - View.status(s).Tries) end

local function untilTomorrow(): string
	local left = 86400 - workspace:GetServerTimeNow() % 86400
	local hours, minutes = left // 3600, left % 3600 // 60
	return hours > 0 and string.format("%d h %02d min", hours, minutes) or string.format("%d min", minutes + 1)
end

local function hatById(id)
	for _, hat in ipairs(Config.Hats) do if hat.Id == id then return hat end end
	return nil
end

-- kit = peças de tela de Pit.client: gui, frame, words, scrollArea, clearBody, openWindow, closeWindow,
-- e start(parts), que fecha a janela e pede a descida.
function View.new(kit)
	local frame, words = kit.frame, kit.words
	local window = Theme.window(kit.gui, "Desafio do dia", { Accent = SKY, MaxSize = Vector2.new(700, 600), Icon = "daily" })
	local result = Theme.window(kit.gui, "Fim da tentativa", { Accent = SKY, MaxSize = Vector2.new(620, 560), Icon = "daily" })
	local self = { window = window, result = result }
	local clockLabel

	-- Três Selos do dia com o andar que cada um pede.
	local function stampRow(parent, y, best)
		local row = frame(parent, C.Graphite, 6)
		row.Position = UDim2.fromOffset(0, y)
		row.Size = UDim2.new(1, 0, 0, 62)
		local floors = best // 100
		local tight = parent.AbsoluteSize.X > 0 and parent.AbsoluteSize.X < 420 -- celular em pé
		local size, left = tight and 34 or 46, tight and 42 or 58
		for index, need in ipairs(daily.Stamps) do
			local done = floors >= need
			local cell = frame(row)
			cell.Position = UDim2.new((index - 1) / #daily.Stamps, tight and 2 or 6, 0, 0)
			cell.Size = UDim2.new(1 / #daily.Stamps, tight and -4 or -12, 1, 0)
			local badge = Theme.badge(cell, done and "stamp" or "lock", done and C.Brick or C.SteelGray, size)
			badge.AnchorPoint = Vector2.new(0, 0.5)
			badge.Position = UDim2.new(0, 4, 0.5, 0)
			if done then badge.Rotation = -6 end
			local title = words(cell, "Andar " .. need, tight and 14 or 18, done and C.White or C.Bone, Theme.Font.Hero)
			title.TextWrapped = false
			title.Position = UDim2.fromOffset(left, 10)
			title.Size = UDim2.new(1, -left, 0, 22)
			Theme.fitText(title, tight and 14 or 18, 9)
			local note = words(cell, done and "Selo ganho" or "vale 1 Selo", 13, done and C.Mint or C.Dust, Theme.Font.Body)
			note.TextWrapped = false
			note.Position = UDim2.fromOffset(left, 33)
			note.Size = UDim2.new(1, -left, 0, 18)
			Theme.fitText(note, tight and 11 or 13, 7)
		end
		return y + 70
	end

	-- Chapéus: toque para usar ou tirar.
	local function hatRow(parent, y, s)
		local caption = words(parent, "Chapéus · " .. s.StampTotal .. (s.StampTotal == 1 and " Selo" or " Selos") .. " no total", 16, C.Bone, Theme.Font.Label)
		caption.Position = UDim2.fromOffset(2, y)
		caption.Size = UDim2.new(1, -4, 0, 22)
		local wide = parent.AbsoluteSize.X >= 520
		local columns = wide and #Config.Hats or 4
		for index, hat in ipairs(Config.Hats) do
			local owned = hat.Pot and s.Pot and s.Pot.Done >= #Config.Pot.Items or hat.Stamps and s.StampTotal >= hat.Stamps
			local wearing = s.Hat == hat.Id
			local button = Instance.new("TextButton")
			button.Name = "Hat_" .. hat.Id
			button.Text = ""
			button.AutoButtonColor = false
			button.BorderSizePixel = 0
			button.BackgroundColor3 = wearing and C.Moss or C.Graphite
			button.Position = UDim2.new((index - 1) % columns / columns, 2, 0, y + 26 + (index - 1) // columns * 112)
			button.Size = UDim2.new(1 / columns, -4, 0, 106)
			Theme.round(button, 6)
			button.Parent = parent
			local art, control = Portrait.show(button, "Hat", hat.Id, { Size = 62, Color = Color3.fromHex(hat.Color) })
			art.AnchorPoint = Vector2.new(0.5, 0)
			art.Position = UDim2.new(0.5, 0, 0, 6)
			control:Silhouette(not owned)
			local name = words(button, hat.Name, 13, owned and C.White or C.Dust, Theme.Font.Label, MIDDLE)
			name.Position = UDim2.fromOffset(3, 69)
			name.Size = UDim2.new(1, -6, 0, 17)
			Theme.fitText(name, 13, 7)
			local note = words(button, wearing and "Usando" or owned and "Usar" or hat.Pot and "Panela cheia" or hat.Stamps .. (hat.Stamps == 1 and " Selo" or " Selos"), 12, wearing and C.White or owned and C.Mint or C.Gold, Theme.Font.Body, MIDDLE)
			note.Position = UDim2.fromOffset(3, 86)
			note.Size = UDim2.new(1, -6, 0, 15)
			Theme.fitText(note, 12, 7)
			button.Activated:Connect(function()
				if not owned then
					Sound.play("deny")
					return
				end
				Sound.play("click", 1.1)
				ClientState.Remote:FireServer("SetHat", if wearing then nil else hat.Id)
			end)
		end
		return y + 26 + math.ceil(#Config.Hats / columns) * 112
	end

	local function podium(parent, y)
		local list = RankingView.list(category)
		local head = words(parent, "Os mais fundos de hoje", 16, C.Bone)
		head.Position = UDim2.fromOffset(2, y)
		head.Size = UDim2.new(1, -4, 0, 22)
		y += 25
		if #list == 0 then
			local empty = words(parent, "Ninguém desceu ainda. O primeiro lugar está vazio!", 15, C.Dust, Theme.Font.Body)
			empty.Position = UDim2.fromOffset(2, y)
			empty.Size = UDim2.new(1, -4, 0, 22)
			Theme.fitText(empty, 15, 8)
			return y + 30
		end
		for rank = 1, math.min(3, #list) do
			local entry = list[rank]
			local line = frame(parent, C.Graphite, 4)
			line.Position = UDim2.fromOffset(0, y)
			line.Size = UDim2.new(1, 0, 0, 30)
			local name = words(line, rank .. "º  " .. entry.N, 16, rank == 1 and C.Gold or C.Bone)
			name.Position = UDim2.fromOffset(12, 0)
			name.Size = UDim2.new(0.6, -12, 1, 0)
			Theme.fitText(name, 16, 8)
			local value = words(line, RankingView.value(category, entry.V), 15, C.White, Theme.Font.Mono, Enum.TextXAlignment.Right)
			value.Position = UDim2.fromScale(0.6, 0)
			value.Size = UDim2.new(0.4, -12, 1, 0)
			Theme.fitText(value, 15, 8)
			y += 34
		end
		return y + 4
	end

	local function footer(parts, text, color, short, action)
		local button = Theme.action(parts.Body, text, color, { TextSize = 24, Name = "StartDaily" })
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.fromScale(0.5, 1)
		button.Size = UDim2.new(1, 0, 0, short and 42 or 56)
		button.Activated:Connect(action)
		return button
	end

	function self.draw()
		local s = ClientState.Get()
		if not s then return end
		kit.clearBody(window)
		local short = window.Body.AbsoluteSize.Y < 300
		local body = kit.scrollArea(window, short and 50 or 64)
		local today, left = View.status(s), View.triesLeft(s)
		local twist = PitDaily.twist(Config, View.today())
		-- Regra do dia.
		local hero = frame(body, SKY, 8)
		hero.Size = UDim2.new(1, 0, 0, 92)
		local badge = Theme.badge(hero, twist.Icon, C.Bone, 68)
		badge.Position = UDim2.fromOffset(12, 12)
		local name = words(hero, twist.Name, 28, C.Ink, Theme.Font.Hero)
		name.Position = UDim2.fromOffset(94, 8)
		name.Size = UDim2.new(1, -106, 0, 34)
		Theme.fitText(name, 28, 13)
		local text = words(hero, twist.Text .. ". A descida e a força são iguais para todo mundo.", 16, C.Ink, Theme.Font.Body)
		text.TextWrapped = true
		text.TextYAlignment = Enum.TextYAlignment.Top
		text.Position = UDim2.fromOffset(94, 42)
		text.Size = UDim2.new(1, -106, 0, 42)
		Theme.fitText(text, 16, 8)
		for index, tile in ipairs({
			{ "Tentativas de hoje", left .. " de " .. daily.Tries, left > 0 and C.Mint or C.Orange },
			{ "Seu melhor hoje", today.Best > 0 and RankingView.value(category, today.Best) or "ainda nada", SKY },
			{ "Muda em", untilTomorrow(), C.Gold },
		}) do
			local box = frame(body, C.Graphite, 6)
			box.Position = UDim2.new((index - 1) / 3, index == 1 and 0 or 4, 0, 100)
			box.Size = UDim2.new(1 / 3, index == 2 and -8 or -4, 0, 58)
			local strip = frame(box, tile[3], 2)
			strip.Size = UDim2.new(1, 0, 0, 4)
			local caption = words(box, tile[1], 13, C.Dust, Theme.Font.Body, MIDDLE)
			caption.Position = UDim2.fromOffset(4, 7)
			caption.Size = UDim2.new(1, -8, 0, 17)
			Theme.fitText(caption, 13, 7)
			local value = words(box, tile[2], 22, C.White, Theme.Font.Hero, MIDDLE)
			value.Position = UDim2.fromOffset(4, 25)
			value.Size = UDim2.new(1, -8, 0, 28)
			Theme.fitText(value, 22, 9)
			if index == 3 then clockLabel = value end
		end
		local y = stampRow(body, 166, today.Best)
		y = podium(body, y)
		y = hatRow(body, y, s)
		body.CanvasSize = UDim2.fromOffset(0, y)
		footer(window, left > 0 and "Começar" or "Amanhã tem outro", left > 0 and C.Orange or C.Gray, short, function()
			if View.triesLeft(ClientState.Get()) > 0 then kit.start(window) end
		end)
	end

	function self.open()
		self.draw()
		kit.openWindow(window)
	end

	-- message = "over" do servidor com Daily = { Score, Best, Record, Stamps, Total, Tries, Hats } ou nil (o dia virou).
	function self.finish(message)
		kit.clearBody(result)
		local short = result.Body.AbsoluteSize.Y < 300
		local body = kit.scrollArea(result, short and 50 or 62)
		local prize = message.Daily
		local score = prize and prize.Score or 0
		local title = words(body, not prize and "O dia virou!" or prize.Record and "Seu melhor de hoje!" or "Andar " .. score // 100 .. " vencido", 30, prize and prize.Record and C.Gold or C.White, Theme.Font.Hero, MIDDLE)
		title.Size = UDim2.new(1, 0, 0, 36)
		Theme.fitText(title, 30, 14)
		local detail = words(body, not prize and "Esta tentativa começou ontem e não vale para hoje."
			or "Você venceu " .. score // 100 .. (score // 100 == 1 and " andar" or " andares") .. " e " .. score % 100 .. "% do seguinte."
				.. (prize.Record and "" or " Seu melhor é " .. RankingView.value(category, prize.Best) .. "."), 17, C.Chalk, Theme.Font.Body, MIDDLE)
		detail.Position = UDim2.fromOffset(0, 36)
		detail.Size = UDim2.new(1, 0, 0, 24)
		Theme.fitText(detail, 17, 9)
		local y = 68
		if prize then
			y = stampRow(body, y, prize.Best)
			for _, id in ipairs(prize.Hats) do
				local hat = hatById(id)
				local line = frame(body, Color3.fromHex(hat.Color):Lerp(C.Ink, 0.45), 6)
				line.Position = UDim2.fromOffset(0, y)
				line.Size = UDim2.new(1, 0, 0, 84)
				local art = Portrait.show(line, "Hat", id, { Size = 70, Color = Color3.fromHex(hat.Color) })
				art.Position = UDim2.fromOffset(8, 7)
				local head = words(line, "Chapéu novo: " .. hat.Name, 20, C.White, Theme.Font.Hero)
				head.Position = UDim2.fromOffset(90, 16)
				head.Size = UDim2.new(1, -100, 0, 26)
				Theme.fitText(head, 20, 10)
				local note = words(line, "Todo mundo vê. Troque quando quiser na janela do desafio.", 14, C.Bone, Theme.Font.Body)
				note.Position = UDim2.fromOffset(90, 43)
				note.Size = UDim2.new(1, -100, 0, 22)
				Theme.fitText(note, 14, 7)
				y += 90
			end
			local nextHat
			for _, hat in ipairs(Config.Hats) do if hat.Stamps and hat.Stamps > prize.Total then nextHat = hat break end end
			if nextHat then
				kit.goalLine(body, y, "hat", Color3.fromHex(nextHat.Color), "Próximo chapéu: " .. nextHat.Name, prize.Total / nextHat.Stamps, prize.Total .. "/" .. nextHat.Stamps .. " Selos")
				y += 58
			end
			y = podium(body, y)
		end
		body.CanvasSize = UDim2.fromOffset(0, y)
		local left = prize and math.max(0, daily.Tries - prize.Tries) or daily.Tries
		local again = footer(result, left > 0 and "Tentar de novo (" .. left .. ")" or "Ver o desafio", left > 0 and C.Orange or C.Teal, short, function()
			if left > 0 then kit.start(result) else kit.closeWindow(result, self.open) end
		end)
		kit.openWindow(result)
		if prize and (prize.Record or #prize.Hats > 0) then Theme.confetti(kit.gui, 40) end
		Sound.play(prize and (prize.Stamps > 0 or prize.Record) and "victory" or "over")
		return again
	end

	task.spawn(function()
		while true do
			task.wait(5)
			if window.Overlay.Visible and clockLabel and clockLabel.Parent then clockLabel.Text = untilTomorrow() end
		end
	end)
	ReplicatedStorage:WaitForChild("LeaderboardData"):GetAttributeChangedSignal(category.Id):Connect(function()
		if window.Overlay.Visible and not window.Closing then self.draw() end
	end)
	return self
end

return View
