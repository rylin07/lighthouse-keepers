--!strict
-- Client bootstrap. Runs on each player's computer when they join.
-- The HUD and other screen code get their own scripts in this folder.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

local player = Players.LocalPlayer
print(`[Client] Hello {player.Name}! Keep the lamp lit for {Config.NightLengthSeconds} seconds.`)
