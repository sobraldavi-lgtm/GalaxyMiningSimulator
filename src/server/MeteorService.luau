-- Meteoro cooperativo. A cada Config.Meteor.Interval segundos cai um meteoro na
-- cratera (MeteorSite) de cada mundo que tem jogadores. A vida é contada em golpes
-- e dividida por todos; quem deu MinHits golpes recebe o prêmio.
--
-- O cliente só desenha: lê os atributos do modelo MeteorSite
--   State = "idle" | "warning" | "landed" | "broken" | "gone"
--   At    = hora (workspace:GetServerTimeNow) em que a etapa atual termina
-- e os atributos Remaining e MaxHits da peça "Meteor".
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MiningConfig"))
local Inventory = require(script.Parent:WaitForChild("InventoryService"))
local Guardians = require(script.Parent:WaitForChild("GuardianService"))

local Service = {}
local settings = Config.Meteor
local SIZE = Vector3.new(11, 9, 11)
local active = {} -- peça → { Site, Hits = { [jogador] = golpes } }
local started = false

local function worldModel(planetId)
	if planetId == "TerraNova" then return workspace:FindFirstChild("TerraNova") end
	local planets = workspace:FindFirstChild("Planets")
	return planets and planets:FindFirstChild(planetId)
end

local function siteOf(planetId)
	local world = worldModel(planetId)
	return world and world:FindFirstChild("MeteorSite")
end

local function anyoneIn(planetId)
	for _, player in ipairs(Players:GetPlayers()) do
		if Inventory.IsReady(player) and (player:GetAttribute("CurrentPlanet") or "TerraNova") == planetId then return true end
	end
	return false
end

local function announce(site, state, at)
	site:SetAttribute("At", at)
	site:SetAttribute("State", state)
end

-- Todos os mundos mostram a contagem, mesmo os que estão vazios agora.
local function announceAll(state, at)
	for _, planet in ipairs(Config.Planets) do
		local site = siteOf(planet.Id)
		if site then announce(site, state, at) end
	end
end

local function land(site, endsAt)
	local pad = site:FindFirstChild("Pad")
	if not pad then return end
	local maximum = settings.Hits
	local rock = Instance.new("Part")
	rock.Name = "Meteor"
	rock.Anchored = true
	rock.Size = SIZE
	rock.Color = Color3.fromHex("#4A3530")
	rock.Material = Enum.Material.Basalt
	-- Pad é um disco (cilindro deitado): a espessura dele está em Size.X.
	rock.CFrame = CFrame.new(pad.Position + Vector3.new(0, pad.Size.X / 2 + SIZE.Y / 2 - 1.5, 0)) * CFrame.Angles(0.2, 0.6, 0.1)
	rock:SetAttribute("Mineable", true)
	rock:SetAttribute("Meteor", true)
	rock:SetAttribute("MaxHits", maximum)
	rock:SetAttribute("Remaining", maximum)
	active[rock] = { Site = site, Hits = {} }
	rock.Parent = site
	announce(site, "landed", endsAt)
end

function Service.IsMeteor(target)
	return active[target] ~= nil
end

-- Golpe já com ritmo e personagem validados por Mining.server. Aqui: alcance e vida.
function Service.Hit(player, rock, root)
	local meteor = active[rock]
	-- Alcance até a superfície: a pedra é larga, o centro fica longe dos pés.
	if (root.Position - rock.Position).Magnitude > Config.Reach + SIZE.X / 2 then
		return { Message = "Aproxime-se do meteoro." }
	end
	-- A vida cresce quando outro jogador começa a bater, e não com quem só passa pelo mundo.
	if not meteor.Hits[player] and next(meteor.Hits) then
		local extra = math.min(settings.HitsPerExtraPlayer, settings.MaxHits - rock:GetAttribute("MaxHits"))
		rock:SetAttribute("MaxHits", rock:GetAttribute("MaxHits") + extra)
		rock:SetAttribute("Remaining", rock:GetAttribute("Remaining") + extra)
	end
	meteor.Hits[player] = (meteor.Hits[player] or 0) + 1
	local remaining = rock:GetAttribute("Remaining") - 1
	rock:SetAttribute("Remaining", remaining)
	local maximum = rock:GetAttribute("MaxHits")
	if remaining <= 0 then
		active[rock] = nil
		announce(meteor.Site, "broken", meteor.Site:GetAttribute("At"))
		for helper, hits in pairs(meteor.Hits) do
			if helper.Parent and hits >= settings.MinHits then
				Inventory.RewardMeteor(helper)
			elseif helper.Parent then
				Inventory.Publish(helper, string.format("Meteoro quebrado! O prêmio pede %d golpes; você deu %d.", settings.MinHits, hits), "info")
			end
		end
		rock:Destroy()
	end
	return {
		Target = rock, Meteor = true, Damage = 1, Name = settings.Name,
		Remaining = math.max(remaining, 0), Maximum = maximum,
		Message = meteor.Hits[player] < settings.MinHits
			and string.format("Mais %d golpes para garantir o prêmio.", settings.MinHits - meteor.Hits[player])
			or "Prêmio garantido. Ajude a quebrar!",
	}
end

function Service.Forget(player)
	for _, meteor in pairs(active) do meteor.Hits[player] = nil end
end

local function sleepUntil(moment)
	while workspace:GetServerTimeNow() < moment do
		task.wait(math.clamp(moment - workspace:GetServerTimeNow(), 0.05, 1))
	end
end

function Service.Start()
	if started then return end
	started = true
	task.spawn(function()
		local landing = workspace:GetServerTimeNow() + settings.FirstDelay
		while true do
			announceAll("idle", landing)
			sleepUntil(landing - settings.Warning)
			announceAll("warning", landing)
			sleepUntil(landing)
			local endsAt = landing + settings.Duration
			for _, planet in ipairs(Config.Planets) do
				local site = siteOf(planet.Id)
				if site then
					-- Guardião na cratera: o meteoro cai em cima dele e quem lutava leva o prêmio.
					local struck = Guardians.MeteorStrike(planet.Id, settings.MinHits)
					if struck then
						announce(site, "broken", endsAt)
						for _, helper in ipairs(struck) do Inventory.RewardMeteor(helper) end
					elseif anyoneIn(planet.Id) then
						land(site, endsAt)
					else
						announce(site, "gone", endsAt)
					end
				end
			end
			-- Termina quando todos quebrarem ou quando o tempo acabar.
			while next(active) and workspace:GetServerTimeNow() < endsAt do task.wait(0.5) end
			for rock, meteor in pairs(active) do
				active[rock] = nil
				announce(meteor.Site, "gone", endsAt)
				rock:Destroy()
			end
			landing += settings.Interval
			task.wait(4) -- deixa o cliente mostrar "quebrado" antes da nova contagem
		end
	end)
end

return Service
