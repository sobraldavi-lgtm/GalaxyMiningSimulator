-- Auditoria de assets (só no Studio): lista no Output toda referência a
-- rbxassetid:// e onde ela está. O jogo em si usa apenas recursos internos
-- (rbxasset://), então qualquer rbxassetid encontrado veio de objetos antigos
-- do lugar, de modelos importados ou de plugins — não do projeto Rojo.
-- Erros como "Asset type does not match requested type" costumam vir de um ID
-- de Decal usado como Image/Texture, ou de um ID de outro tipo (som, malha).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

-- ID relatado no Output do usuário; destacado se aparecer.
local WATCHED = { ["203785492"] = true }

local PROPERTIES = {
	"Image", "HoverImage", "PressedImage", "Texture", "TextureID", "TextureId", "MeshId", "SoundId",
	"AnimationId", "ShirtTemplate", "PantsTemplate", "Graphic", "ColorMap", "NormalMap", "MetalnessMap",
	"RoughnessMap", "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp",
	"SunTextureId", "MoonTextureId", "CursorIcon", "LinkedSource",
}

local SERVICES = { "Workspace", "Lighting", "ReplicatedStorage", "ReplicatedFirst", "ServerStorage",
	"ServerScriptService", "StarterGui", "StarterPack", "StarterPlayer", "SoundService", "MaterialService" }

local function contentText(value)
	if typeof(value) == "string" then return value end
	-- Propriedades novas usam o tipo Content; tostring devolve o URI.
	local ok, text = pcall(tostring, value)
	return ok and text or ""
end

-- O próprio Roblox põe objetos no lugar durante o Play: controles, câmera, sons, chat e o
-- avatar de cada jogador, com roupas, animações e scripts. Não são do projeto nem são antigos.
local ROBLOX = { PlayerModule = true, PlayerScriptsLoader = true, RbxCharacterSounds = true,
	ChatServiceRunner = true, ChatScript = true, BubbleChat = true }
local function fromRoblox(object: Instance): boolean
	local parent: Instance? = object
	while parent and parent ~= game do
		if ROBLOX[parent.Name] then return true end
		if parent:IsA("Model") and Players:GetPlayerFromCharacter(parent) then return true end
		parent = parent.Parent
	end
	return false
end

task.delay(3, function()
	local found, watched = 0, 0
	for _, serviceName in ipairs(SERVICES) do
		local ok, service = pcall(game.GetService, game, serviceName)
		if not ok or not service then continue end
		for _, object in ipairs(service:GetDescendants()) do
			if fromRoblox(object) then continue end
			for _, property in ipairs(PROPERTIES) do
				local readOk, value = pcall(function() return (object :: any)[property] end)
				if not readOk or value == nil then continue end
				local text = contentText(value)
				local id = string.match(text, "rbxassetid://(%d+)") or string.match(text, "[?&]id=(%d+)")
				if id then
					found += 1
					if WATCHED[id] then
						watched += 1
						warn(string.format("[AssetAudit] ID %s (com erro no Output) em %s.%s (%s). Remova ou troque.",
							id, object:GetFullName(), property, object.ClassName))
					else
						print(string.format("[AssetAudit] rbxassetid://%s em %s.%s (%s)",
							id, object:GetFullName(), property, object.ClassName))
					end
				end
			end
		end
	end
	-- Peça antiga ao lado da nova, com o mesmo nome e outra classe: sobra de uma versão anterior
	-- do cenário num lugar salvo. O Rojo remove ao conectar (tools/fechar_cenario.py).
	local leftovers, example = 0, ""
	for _, rootName in ipairs({ "TerraNova", "Planets" }) do
		local root = workspace:FindFirstChild(rootName)
		for _, object in ipairs(root and root:GetDescendants() or {}) do
			local first = object.Parent and object.Parent:FindFirstChild(object.Name)
			if first and first ~= object and first.ClassName ~= object.ClassName then
				leftovers += 1
				if example == "" then example = object:GetFullName() end
			end
		end
	end
	if leftovers > 0 then
		warn(string.format("[AssetAudit] Este lugar guarda peças de versões antigas do cenário (%d repetidas, ex.: %s)."
			.. " Atualize a pasta do projeto, conecte o Rojo e aceite a remoção.", leftovers, example))
	end
	-- Scripts fora das pastas do projeto Rojo podem rodar código antigo.
	-- Uma a uma: pasta ausente viraria um nil no meio da lista e esconderia as seguintes.
	local managed = {}
	for _, place in ipairs({
		{ game:GetService("ServerScriptService"), "Server" },
		{ game:GetService("StarterPlayer").StarterPlayerScripts, "Client" },
		{ game:GetService("ReplicatedFirst"), "GalaxyLoading" },
	}) do
		local root = place[1]:FindFirstChild(place[2])
		if root then table.insert(managed, root) end
	end
	local strays = 0
	for _, serviceName in ipairs(SERVICES) do
		local ok, service = pcall(game.GetService, game, serviceName)
		if not ok or not service then continue end
		for _, object in ipairs(service:GetDescendants()) do
			if not object:IsA("LuaSourceContainer") or object:IsA("ModuleScript") or fromRoblox(object) then continue end
			local inside = false
			for _, root in ipairs(managed) do
				if root and (object == root or object:IsDescendantOf(root)) then inside = true break end
			end
			-- Scripts criados em execução pelo próprio jogo ficam no personagem/PlayerGui, fora desta lista.
			if not inside then
				strays += 1
				warn("[AssetAudit] Script fora do projeto Rojo: " .. object:GetFullName()
					.. " — confira se é antigo; ele roda junto com o jogo.")
			end
		end
	end
	if strays == 0 then
		print("[AssetAudit] Nenhum script fora das pastas do projeto.")
	end
	if found == 0 then
		print("[AssetAudit] Nenhuma referência rbxassetid no lugar. Se ainda aparecer erro de asset,"
			.. " ele vem de um plugin do Studio ou de um script antigo fora do projeto Rojo.")
	else
		print(string.format("[AssetAudit] %d referência(s) rbxassetid encontrada(s); %d com o ID problemático.",
			found, watched))
	end
end)
