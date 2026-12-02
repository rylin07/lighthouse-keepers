--!strict
-- LampService: owns the lighthouse lamp's fuel.
-- While the night is running, fuel drains from Config.MaxFuel to 0.
-- The PointLight's Range shrinks with the fuel, and the light turns off at 0.
-- Every update it tells all clients the new fuel through the FuelChanged
-- RemoteEvent, so the HUD (build step 5) can draw a fuel bar.
-- Refilling with fuel cans comes in build step 4.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
if not lamp then
	warn("[LampService] Workspace.Lighthouse.Lamp not found. LampService is not running.")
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

local fuel = Config.MaxFuel

-- Make the light match the current fuel and tell everyone about it.
local function applyFuel()
	-- fuel / MaxFuel is a number from 0 to 1, so the range goes from 0 to MaxLightRange.
	light.Range = Config.MaxLightRange * (fuel / Config.MaxFuel)
	light.Enabled = fuel > 0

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

local function runLamp()
	fuel = Config.MaxFuel
	applyFuel()
	print(`[LampService] Lamp lit. fuel = {fuel}`)

	-- Used to print only when fuel drops past a multiple of Config.FuelLogStep.
	local lastLogged = math.floor(fuel / Config.FuelLogStep)

	-- NightRunning is an attribute NightManager sets. Keep draining until dawn
	-- or until the fuel runs out.
	while ReplicatedStorage:GetAttribute("NightRunning") and fuel > 0 do
		-- task.wait returns how many seconds really passed, which keeps the
		-- drain speed correct even if the server is a little slow.
		local elapsed = task.wait(Config.LampUpdateSeconds)
		fuel = math.max(fuel - Config.FuelDrainPerSecond * elapsed, 0)
		applyFuel()

		local step = math.floor(fuel / Config.FuelLogStep)
		if step < lastLogged then
			lastLogged = step
			print(`[LampService] fuel = {math.floor(fuel)}`)
		end
	end

	if fuel <= 0 then
		print("[LampService] The lamp went out!")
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
