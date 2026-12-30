-- Quadros do Top 50 no mundo. Os oito mundos têm a praça "Ranking"; só a do
-- planeta em que o jogador está recebe as telas (um conjunto só, que troca de
-- peça na viagem). As listas vêm do servidor em ReplicatedStorage.LeaderboardData;
-- a lista completa abre na janela Top 50 (Inventory.client) pelo terminal.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local Theme = require(script.Parent:WaitForChild("VisualTheme"))
local ClientState = require(script.Parent:WaitForChild("ClientState"))
local View = require(script.Parent:WaitForChild("RankingView"))
local C = Theme.Color

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local PIXELS = 44 -- por stud: quadro de 11,4 × 12 studs
local HEADER, PODIUM, ROW, FOOTER = 78, 138, 30, 40
local SCROLL_PAUSE, VIEW_DISTANCE = 1.6, 130

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "OpenRanking" then playerGui:SetAttribute("GalaxyMenuRequest", "Top 50#" .. os.clock()) end
end)

local data = ReplicatedStorage:WaitForChild("LeaderboardData")

local function text(parent, value, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = font or Theme.Font.Label
	label.Text = value
	label.TextColor3 = color
	label.TextSize = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	Theme.fitText(label, size, 9)
	return label
end

local boards = {}
for _, category in ipairs(View.Categories) do
	if category.Kind == "floor" or category.Daily then continue end -- estes dois ficam na placa do Buraco e na janela
	local accent = View.color(category)
	local surface = Instance.new("SurfaceGui")
	surface.Name = "Top50" .. category.Id
	surface.Face = Enum.NormalId.Front
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.PixelsPerStud = PIXELS
	surface.LightInfluence = 0.25
	surface.MaxDistance = 260
	surface.ResetOnSpawn = false
	surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	surface.Parent = playerGui

	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = C.Charcoal
	root.BorderSizePixel = 0
	root.ClipsDescendants = true
	root.Parent = surface
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, HEADER)
	header.BackgroundColor3 = accent
	header.BorderSizePixel = 0
	header.Parent = root
	local badge = Theme.badge(header, category.Icon, C.Bone, 58)
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(0, 12, 0.5, 0)
	local title = text(header, category.Name, 38, C.Ink, Theme.Font.Hero)
	title.Position = UDim2.fromOffset(84, 6)
	title.Size = UDim2.new(1, -96, 0, 42)
	local detail = text(header, category.Detail, 19, C.Ink, Theme.Font.Body)
	detail.Position = UDim2.fromOffset(84, 48)
	detail.Size = UDim2.new(1, -96, 0, 22)

	local top = Instance.new("Frame")
	top.BackgroundTransparency = 1
	top.Position = UDim2.fromOffset(10, HEADER + 8)
	top.Size = UDim2.new(1, -20, 0, PODIUM)
	top.Parent = root
	local rows = Instance.new("ScrollingFrame")
	rows.Name = "Rows"
	rows.BackgroundTransparency = 1
	rows.BorderSizePixel = 0
	rows.ScrollBarThickness = 0
	rows.ScrollingEnabled = false -- anda sozinha; rolar à mão é na janela
	rows.CanvasSize = UDim2.new()
	rows.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rows.Position = UDim2.fromOffset(12, HEADER + PODIUM + 18)
	rows.Size = UDim2.new(1, -24, 1, -(HEADER + PODIUM + 18 + FOOTER + 6))
	rows.Parent = root
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 4)
	layout.Parent = rows
	local empty = text(rows, "", 20, C.Dust, Theme.Font.Body)
	empty.Name = "Empty"
	empty.TextXAlignment = Enum.TextXAlignment.Center
	empty.Size = UDim2.new(1, 0, 0, 60)

	local footer = Instance.new("Frame")
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.fromScale(0, 1)
	footer.Size = UDim2.new(1, 0, 0, FOOTER)
	footer.BackgroundColor3 = accent
	footer.BorderSizePixel = 0
	footer.Parent = root
	local mine = text(footer, "", 19, C.Ink)
	mine.TextXAlignment = Enum.TextXAlignment.Center
	mine.Position = UDim2.fromOffset(12, 0)
	mine.Size = UDim2.new(1, -24, 1, 0)

	local board = { category = category, surface = surface, rows = rows, list = {}, part = "Board" .. category.Id }
	local update = View.standings(rows, category, { Podium = PODIUM, PodiumParent = top, Row = ROW, Dark = true })
	function board.refresh()
		board.list = View.list(category)
		update(board.list)
		empty.Visible = #board.list <= 3
		empty.Text = #board.list == 0 and "Ninguém aqui ainda. O primeiro lugar está livre!"
			or string.format("Restam %d vagas no Top 50", View.Size - #board.list)
		board.footer()
	end
	function board.footer()
		mine.Text = View.mine(category, board.list, ClientState.Get())
	end
	data:GetAttributeChangedSignal(category.Id):Connect(board.refresh)
	board.refresh()
	table.insert(boards, board)
end
ClientState.Subscribe(function()
	for _, board in ipairs(boards) do board.footer() end
end)

-- Prende as telas na praça do planeta atual.
local plaza
local function attach()
	local id = player:GetAttribute("CurrentPlanet") or "TerraNova"
	local world = id == "TerraNova" and workspace:WaitForChild("TerraNova") or workspace:WaitForChild("Planets"):WaitForChild(id)
	local model = world:WaitForChild("Ranking")
	if (player:GetAttribute("CurrentPlanet") or "TerraNova") ~= id then return end -- viajou de novo enquanto esperava
	plaza = model
	for _, board in ipairs(boards) do board.surface.Adornee = model:WaitForChild(board.part) end
end
player:GetAttributeChangedSignal("CurrentPlanet"):Connect(attach)
task.spawn(attach)

-- As linhas descem de três em três e voltam ao começo; só com alguém por perto.
task.spawn(function()
	local step = (ROW + 4) * 3
	while true do
		task.wait(SCROLL_PAUSE)
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local terminal = plaza and plaza:FindFirstChild("Terminal")
		if not root or not terminal or (root.Position - terminal.Position).Magnitude > VIEW_DISTANCE then continue end
		for _, board in ipairs(boards) do
			local rows = board.rows
			local last = rows.AbsoluteCanvasSize.Y - rows.AbsoluteWindowSize.Y
			if last <= 1 then continue end
			local y = rows.CanvasPosition.Y
			local target = y >= last - 1 and 0 or math.min(y + step, last)
			if target == 0 or Theme.reducedMotion(rows) then
				rows.CanvasPosition = Vector2.new(0, target)
			else
				TweenService:Create(rows, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { CanvasPosition = Vector2.new(0, target) }):Play()
			end
		end
	end
end)
