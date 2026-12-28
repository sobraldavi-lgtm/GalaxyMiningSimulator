-- Estátuas gigantes de Brainrot (só apresentação): cada pedestal do cenário
-- (Workspace.Planets.Brainrot.Art.Statues.<Id do pet>) recebe o modelo do próprio
-- pet, ampliado. Mexem-se devagar enquanto o jogador está no planeta e param com
-- "Reduzir movimento" ou "Gráficos leves". A colisão é do pedestal, no mapa.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("MiningConfig"))
local PetModels = require(script.Parent:WaitForChild("PetModels"))
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local planet = workspace:WaitForChild("Planets"):WaitForChild("Brainrot", 60)
local art = planet and planet:WaitForChild("Art", 60)
local pedestals = art and art:WaitForChild("Statues", 60)
if not pedestals then
	warn("[BrainrotStatues] pedestais não encontrados")
	return
end

local folder = Instance.new("Folder")
folder.Name = "GalaxyBrainrotStatues"
folder.Parent = workspace

local swings = {} -- { part, base, center, axis, amp, speed, phase }
for _, pet in ipairs(Config.Pets) do
	local pedestal = pedestals:FindFirstChild(pet.Id)
	if pedestal and pedestal:IsA("BasePart") then
		-- Sem medalha nem luz de raridade: a estátua é só o bicho.
		local plain = table.clone(pet)
		plain.Rarity = "Comum"
		local model, k = PetModels.build(plain)
		local scale = pedestal.Size.Y * (pet.Id == "SixSeven" and 2.4 or 1.7)
		local bottom = math.huge
		for _, part in ipairs(model:GetChildren()) do
			local frame, half = part.CFrame, part.Size / 2
			bottom = math.min(bottom, frame.Position.Y - math.abs(frame.RightVector.Y) * half.X
				- math.abs(frame.UpVector.Y) * half.Y - math.abs(frame.LookVector.Y) * half.Z)
		end
		local ground = pedestal.CFrame * CFrame.new(0, pedestal.Size.Y / 2 - bottom * scale, 0)
		for _, part in ipairs(model:GetChildren()) do
			local swing = k.motion[part]
			part.Size *= scale
			part.CFrame = ground * (part.CFrame.Rotation + part.CFrame.Position * scale)
			part.CastShadow = false
			if swing then
				table.insert(swings, { part = part, base = part.CFrame, center = ground * CFrame.new(swing.center * scale),
					axis = swing.axis, amp = swing.amp * 0.7, speed = swing.speed * 0.5, phase = swing.phase })
			end
		end
		model.Name = "Statue" .. pet.Id
		model.Parent = folder
		task.wait()
	end
end

local parts, frames = {}, table.create(#swings)
for _, swing in ipairs(swings) do table.insert(parts, swing.part) end
local clock = 0
RunService.Heartbeat:Connect(function(dt)
	clock += dt
	if clock < 1 / 20 then return end
	clock = 0
	if player:GetAttribute("CurrentPlanet") ~= "Brainrot" or playerGui:GetAttribute("GalaxyReduceMotion")
		or playerGui:GetAttribute("GalaxyLowGraphics") then return end
	local now = os.clock()
	for index, swing in ipairs(swings) do
		local turn = CFrame.fromAxisAngle(swing.axis, math.sin(now * swing.speed + swing.phase) * swing.amp)
		frames[index] = swing.center * turn * swing.center:Inverse() * swing.base
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end)
