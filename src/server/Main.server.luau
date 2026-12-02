--!strict
-- Server bootstrap. Runs once when the server starts.
-- It only checks that Rojo synced everything; game systems get their own scripts
-- in this folder (NightManager, LampService, FuelService, CreatureAI).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

print(`[Server] Lighthouse Keepers started. Night length: {Config.NightLengthSeconds}s`)
print(`[Server] Remotes folder found: {Remotes:GetFullName()}`)

Players.PlayerAdded:Connect(function(player: Player)
	print(`[Server] {player.Name} joined the island`)
end)
