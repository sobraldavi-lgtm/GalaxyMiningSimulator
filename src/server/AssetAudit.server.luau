-- Auditoria de assets (só no Studio): lista no Output toda referência a
-- rbxassetid:// e onde ela está. O jogo em si usa apenas recursos internos
-- (rbxasset://), então qualquer rbxassetid encontrado veio de objetos antigos
-- do lugar, de modelos importados ou de plugins — não do projeto Rojo.
-- Erros como "Asset type does not match requested type" costumam vir de um ID
-- de Decal usado como Image/Texture, ou de um ID de outro tipo (som, malha).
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

task.delay(3, function()
	local found, watched = 0, 0
	for _, serviceName in ipairs(SERVICES) do
		local ok, service = pcall(game.GetService, game, serviceName)
		if not ok or not service then continue end
		for _, object in ipairs(service:GetDescendants()) do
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
			if not object:IsA("LuaSourceContainer") or object:IsA("ModuleScript") then continue end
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
