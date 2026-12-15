-- Diagnóstico inicial: confirma no Output qual versão do código está rodando.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Build = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Build"))
print(string.format("[Galaxy] Versão %s — %s. Servidor iniciado (Rojo OK).", Build.Version, Build.Label))
