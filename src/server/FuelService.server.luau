--!strict
-- FuelService: fuel cans.
-- Puts red fuel cans on random parts in Workspace.FuelSpawns. A player presses E
-- near a can to pick it up and carry it. Pressing E at the lighthouse's
-- FuelIntake (or the Lamp, if there is no intake) adds
-- Config.FuelPerCan fuel (through LampService) and uses up the can.
-- Every picked-up can is replaced by a new one after Config.FuelCanRespawnSeconds.
-- The server checks distances itself, so a player can't pick up or deliver
-- from across the map.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- Find what Ryan built in Studio, and the AddFuel event LampService creates.
local spawnFolder = workspace:WaitForChild("FuelSpawns", Config.FindPartTimeoutSeconds)
if not spawnFolder then
	warn("[FuelService] Workspace.FuelSpawns not found. FuelService is not running.")
	return
end

local lighthouse = workspace:WaitForChild("Lighthouse", Config.FindPartTimeoutSeconds)
local lamp = lighthouse and lighthouse:WaitForChild("Lamp", Config.FindPartTimeoutSeconds)
if not lamp or not lamp:IsA("BasePart") then
	warn("[FuelService] Workspace.Lighthouse.Lamp not found. FuelService is not running.")
	return
end

-- Where players hand in fuel: Lighthouse.FuelIntake (a brass funnel by the
-- door, built in Studio) so nobody has to climb up to the lamp. If there is
-- no intake, fall back to the Lamp itself.
local deliverPart: BasePart = lamp
local intake = lighthouse and lighthouse:FindFirstChild("FuelIntake")
if intake and intake:IsA("BasePart") then
	deliverPart = intake
else
	print("[FuelService] No Lighthouse.FuelIntake found. Players add fuel at the Lamp.")
end

local addFuel = ServerStorage:WaitForChild("AddFuel", Config.FindPartTimeoutSeconds)
if not addFuel or not addFuel:IsA("BindableEvent") then
	warn("[FuelService] ServerStorage.AddFuel not found (is LampService running?). FuelService is not running.")
	return
end

-- Collect the spawn parts.
local spawnPoints: { BasePart } = {}
for _, child in spawnFolder:GetChildren() do
	if child:IsA("BasePart") then
		table.insert(spawnPoints, child)
	end
end
if #spawnPoints == 0 then
	warn("[FuelService] Workspace.FuelSpawns has no parts in it. FuelService is not running.")
	return
end
print(`[FuelService] Found {#spawnPoints} fuel spawn points`)

-- All cans on the ground go in this folder, so they are easy to find and clean up.
local canFolder = Instance.new("Folder")
canFolder.Name = "FuelCans"
canFolder.Parent = workspace

-- Which spawn point each can on the ground is sitting on.
local canSpawnPoint: { [BasePart]: BasePart } = {}
-- Which spawn points already have a can.
local spawnTaken: { [BasePart]: boolean } = {}
-- The can each player is carrying, if any.
local carrying: { [Player]: BasePart } = {}

-- Returns the player's HumanoidRootPart (the invisible part at the
-- center of every character), or nil if they have no character right now.
local function getRoot(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root
	end
	return nil
end

-- True if the player is close enough to the part. The leeway allows for lag.
local function isNear(player: Player, part: BasePart, maxDistance: number): boolean
	local root = getRoot(player)
	if not root then
		return false
	end
	local distance = (root.Position - part.Position).Magnitude
	return distance <= maxDistance + Config.DistanceLeeway
end

-- spawnCan is written further down, but pickUp needs to call it.
-- Declaring the name here first lets pickUp see it.
local spawnCan: () -> ()

local function pickUp(player: Player, can: BasePart, prompt: ProximityPrompt)
	-- Ignore if this can was already taken, or the player already holds one.
	local spawnPoint = canSpawnPoint[can]
	if not spawnPoint or carrying[player] then
		return
	end
	-- Server-side distance check, so nobody can grab cans from far away.
	if not isNear(player, can, Config.PickupDistance) then
		warn(`[FuelService] {player.Name} tried to pick up a can from too far away`)
		return
	end
	local root = getRoot(player)
	if not root then
		return
	end

	-- Free the spawn point and schedule a new can somewhere.
	canSpawnPoint[can] = nil
	spawnTaken[spawnPoint] = false
	prompt:Destroy()
	task.delay(Config.FuelCanRespawnSeconds, function()
		spawnCan()
	end)

	-- Stick the can to the player. A WeldConstraint glues two parts together.
	-- Parenting the can to the character means it disappears with them
	-- if they die or leave.
	can.CFrame = root.CFrame * CFrame.new(Config.CarryOffset)
	can.Anchored = false
	can.Massless = true -- so it doesn't slow the player down
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = can
	weld.Parent = can
	can.Parent = player.Character
	carrying[player] = can

	print(`[FuelService] {player.Name} picked up a fuel can`)
end

-- Makes one can on a random free spawn point.
spawnCan = function()
	-- Find the spawn points that don't have a can yet.
	local free: { BasePart } = {}
	for _, point in spawnPoints do
		if not spawnTaken[point] then
			table.insert(free, point)
		end
	end
	if #free == 0 then
		return
	end
	local point = free[math.random(1, #free)]

	local can = Instance.new("Part")
	can.Name = "FuelCan"
	can.Size = Config.FuelCanSize
	can.Color = Config.FuelCanColor
	can.Anchored = true
	can.CanCollide = false
	can.CFrame = point.CFrame

	-- The ProximityPrompt shows "E  Pick up" when a player is close.
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = "Fuel can"
	prompt.MaxActivationDistance = Config.PickupDistance
	prompt.Parent = can

	-- Triggered runs on the server when a player presses E.
	prompt.Triggered:Connect(function(player: Player)
		pickUp(player, can, prompt)
	end)

	can.Parent = canFolder
	canSpawnPoint[can] = point
	spawnTaken[point] = true
end

-- The prompt for delivering fuel (on the FuelIntake, or the Lamp if there is none).
local lampPrompt = Instance.new("ProximityPrompt")
lampPrompt.ActionText = "Add fuel"
lampPrompt.ObjectText = "Lamp"
lampPrompt.MaxActivationDistance = Config.DeliverDistance
-- The lamp is often inside the lighthouse walls, so don't require a clear view.
lampPrompt.RequiresLineOfSight = false
lampPrompt.Parent = deliverPart

lampPrompt.Triggered:Connect(function(player: Player)
	local can = carrying[player]
	if not can then
		print(`[FuelService] {player.Name} has no fuel can to add`)
		return
	end
	if not isNear(player, deliverPart, Config.DeliverDistance) then
		warn(`[FuelService] {player.Name} tried to add fuel from too far away`)
		return
	end
	carrying[player] = nil
	can:Destroy()
	addFuel:Fire(Config.FuelPerCan)
	print(`[FuelService] {player.Name} added {Config.FuelPerCan} fuel`)
end)

-- If a player respawns or leaves, forget the can they were carrying.
-- (The can itself was inside their character, so it is already gone.)
Players.PlayerAdded:Connect(function(player: Player)
	player.CharacterRemoving:Connect(function()
		carrying[player] = nil
	end)
end)
for _, player in Players:GetPlayers() do
	player.CharacterRemoving:Connect(function()
		carrying[player] = nil
	end)
end
Players.PlayerRemoving:Connect(function(player: Player)
	carrying[player] = nil
end)

-- Put the first cans out.
for _ = 1, Config.CansOnGround do
	spawnCan()
end
print(`[FuelService] Placed {Config.CansOnGround} fuel cans`)
