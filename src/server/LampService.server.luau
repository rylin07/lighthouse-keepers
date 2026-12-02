--!strict
-- LampService: owns the lighthouse lamp's fuel.
-- While the night is running, fuel drains from Config.MaxFuel to 0.
-- The PointLight's Range shrinks with the fuel, and the light turns off at 0.
-- Every update it tells all clients the new fuel through the FuelChanged
-- RemoteEvent, so the HUD (build step 5) can draw a fuel bar.
-- FuelService refills the lamp through the AddFuel BindableEvent in ServerStorage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- Find the lamp parts Ryan built in Studio. The timeout means we warn
-- instead of waiting forever if something is missing or misnamed.
local lighthouse = workspace:WaitForChild("Lighthouse", Config.FindPartTimeoutSeconds)
if not lighthouse then
	warn("[LampService] Workspace.Lighthouse not found. LampService is not running.")
	return
end

local lamp = lighthouse:WaitForChild("Lamp", Config.FindPartTimeoutSeconds)
if not lamp or not lamp:IsA("BasePart") then
	warn("[LampService] Workspace.Lighthouse.Lamp (a Part) not found. LampService is not running.")
	return
end

local light = lamp:FindFirstChildOfClass("PointLight")
if not light then
	warn("[LampService] No PointLight inside Workspace.Lighthouse.Lamp. LampService is not running.")
	return
end

-- The server creates the RemoteEvent so clients can listen for it.
local fuelChanged = Instance.new("RemoteEvent")
fuelChanged.Name = "FuelChanged"
fuelChanged.Parent = Remotes

-- FuelService fires this BindableEvent when a player delivers a fuel can.
-- A BindableEvent is like a RemoteEvent, but for scripts on the same side
-- (server to server). ServerStorage is only visible to the server.
local addFuel = Instance.new("BindableEvent")
addFuel.Name = "AddFuel"
addFuel.Parent = ServerStorage

local fuel = Config.MaxFuel

-- Used to print only when fuel drops past a multiple of Config.FuelLogStep.
local lastLogged = math.floor(fuel / Config.FuelLogStep)

-- Make the light match the current fuel and tell everyone about it.
local function applyFuel()
	-- fuel / MaxFuel is a number from 0 to 1, so the range goes from 0 to MaxLightRange.
	light.Range = Config.MaxLightRange * (fuel / Config.MaxFuel)
	light.Enabled = fuel > 0
	-- The lamp glass glows while lit and goes dark glass when it runs out,
	-- so players can see from far away that the lamp is out.
	lamp.Material = if fuel > 0 then Enum.Material.Neon else Enum.Material.Glass

	-- Save the fuel on the Lamp as an attribute. Other server scripts
	-- (like the creature later on) can read it from there.
	lamp:SetAttribute("Fuel", fuel)

	fuelChanged:FireAllClients(fuel)
end

-- When a new player joins, send them the current fuel right away
-- instead of making them wait for the next update.
Players.PlayerAdded:Connect(function(player: Player)
	fuelChanged:FireClient(player, fuel)
end)

-- A delivered can adds fuel, but never above the maximum.
-- This also relights the lamp if it had gone out.
addFuel.Event:Connect(function(amount: number)
	fuel = math.min(fuel + amount, Config.MaxFuel)
	lastLogged = math.floor(fuel / Config.FuelLogStep)
	applyFuel()
	print(`[LampService] Refilled by {amount}. fuel = {math.floor(fuel)}`)
end)

local function runLamp()
	fuel = Config.MaxFuel
	lastLogged = math.floor(fuel / Config.FuelLogStep)
	applyFuel()
	print(`[LampService] Lamp lit. fuel = {fuel}`)

	-- NightRunning is an attribute NightManager sets. Keep going until dawn.
	-- The loop keeps running even when the lamp is out, because a refill
	-- can relight it.
	while ReplicatedStorage:GetAttribute("NightRunning") do
		-- task.wait returns how many seconds really passed, which keeps the
		-- drain speed correct even if the server is a little slow.
		local elapsed = task.wait(Config.LampUpdateSeconds)

		if fuel > 0 then
			fuel = math.max(fuel - Config.FuelDrainPerSecond * elapsed, 0)
			applyFuel()

			local step = math.floor(fuel / Config.FuelLogStep)
			if step < lastLogged then
				lastLogged = step
				print(`[LampService] fuel = {math.floor(fuel)}`)
			end

			if fuel <= 0 then
				print("[LampService] The lamp went out!")
			end
		end
	end
end

-- Show a full, bright lamp before the night starts.
applyFuel()

-- Start draining each time NightManager says the night has started.
ReplicatedStorage:GetAttributeChangedSignal("NightRunning"):Connect(function()
	if ReplicatedStorage:GetAttribute("NightRunning") then
		task.spawn(runLamp)
	end
end)

-- The night may have started before this script got here.
if ReplicatedStorage:GetAttribute("NightRunning") then
	task.spawn(runLamp)
end
