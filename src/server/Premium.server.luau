-- Liga MonetizationService às APIs reais do Roblox e aplica os cosméticos dos passes.
-- Nada aqui confia no cliente: posse de passes e recibos vêm do MarketplaceService.
local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Catalog = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Monetization"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))

local service = MonetizationService.new({
	Catalog = Catalog,
	Players = Players,
	Inventory = Inventory,
	OwnsPass = function(userId, passId)
		return MarketplaceService:UserOwnsGamePassAsync(userId, passId)
	end,
	Granted = Enum.ProductPurchaseDecision.PurchaseGranted,
	NotProcessedYet = Enum.ProductPurchaseDecision.NotProcessedYet,
	Now = os.time,
	Wait = task.wait,
	Clock = os.clock,
	Warn = warn,
})

-- Único callback de recibos do jogo (o Roblox aceita apenas um).
MarketplaceService.ProcessReceipt = function(info)
	local ok, decision = pcall(service.ProcessReceipt, service, info)
	if ok then return decision end
	warn("[Monetization] Erro ao processar recibo: " .. tostring(decision))
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Compra de passe confirmada pelo próprio Roblox no servidor.
MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
	task.spawn(service.OnPassPurchaseFinished, service, player, passId, purchased)
end)

-- Posse dos passes a cada entrada; se a API falhar, tenta de novo a cada minuto.
local function checkPasses(player)
	for _ = 1, 10 do
		if not player.Parent then return end
		if service:RefreshPasses(player) then return end
		task.wait(60)
	end
end
Inventory.PlayerLoaded:Connect(function(player)
	task.spawn(checkPasses, player)
end)
for _, player in ipairs(Players:GetPlayers()) do
	if Inventory.GetInventory(player) then task.spawn(checkPasses, player) end
end

-- ---------- Cosméticos visíveis a todos (VIP e Rastro Nebuloso) ----------
local function vipTag(character, on)
	local head = character:FindFirstChild("Head")
	local existing = head and head:FindFirstChild("GalaxyVIPTag")
	if not on then
		if existing then existing:Destroy() end
		return
	end
	if not head or existing then return end
	local tag = Instance.new("BillboardGui")
	tag.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	tag.Name = "GalaxyVIPTag"
	tag.Size = UDim2.fromOffset(70, 26)
	tag.StudsOffset = Vector3.new(0, 2.6, 0)
	tag.MaxDistance = 80
	tag.AlwaysOnTop = false
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromHex("#E8B42C")
	label.TextColor3 = Color3.fromHex("#1A1C1E")
	label.Font = Enum.Font.Oswald
	label.TextScaled = true
	label.Text = "VIP"
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = label
	label.Parent = tag
	tag.Parent = head
end

local TRAIL_PARTS = { "GalaxyNebulaTrail", "GalaxyTrailTop", "GalaxyTrailBottom" }
local function trail(character, on)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if not on then
		for _, name in ipairs(TRAIL_PARTS) do
			local item = root:FindFirstChild(name)
			if item then item:Destroy() end
		end
		return
	end
	if root:FindFirstChild("GalaxyNebulaTrail") then return end
	local top = Instance.new("Attachment")
	top.Name = "GalaxyTrailTop"
	top.Position = Vector3.new(0, 0.8, 0)
	top.Parent = root
	local bottom = Instance.new("Attachment")
	bottom.Name = "GalaxyTrailBottom"
	bottom.Position = Vector3.new(0, -0.8, 0)
	bottom.Parent = root
	local effect = Instance.new("Trail")
	effect.Name = "GalaxyNebulaTrail"
	effect.Attachment0 = top
	effect.Attachment1 = bottom
	effect.Lifetime = 0.6
	effect.LightEmission = 0.8
	effect.FaceCamera = true
	effect.Color = ColorSequence.new(Color3.fromHex("#A65BFF"), Color3.fromHex("#22E1FF"))
	effect.Transparency = NumberSequence.new(0.2, 1)
	effect.Parent = root
end

local function applyCosmetics(player)
	local character = player.Character
	if not character then return end
	vipTag(character, player:GetAttribute("VIP") == true)
	trail(character, player:GetAttribute("NebulaTrail") == true)
end

local function track(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head", 10)
		character:WaitForChild("HumanoidRootPart", 10)
		applyCosmetics(player)
	end)
	player:GetAttributeChangedSignal("VIP"):Connect(function() applyCosmetics(player) end)
	player:GetAttributeChangedSignal("NebulaTrail"):Connect(function() applyCosmetics(player) end)
	applyCosmetics(player)
end
Players.PlayerAdded:Connect(track)
for _, player in ipairs(Players:GetPlayers()) do track(player) end
