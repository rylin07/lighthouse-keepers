--!strict
-- CreatureAI: the fog creature.
-- Makes the creature at Workspace.CreatureSpawn: an invisible floating body
-- that moves, dressed in ServerStorage.CreatureModel (falls back to a dark
-- block with red eyes if that model is missing). When no player is near, it wanders to random spots
-- around its spawn. When a player comes within Config.CreatureChaseRadius, it
-- chases them, using PathfindingService to find a way around rocks and trees.
-- It will not enter the lamp's light: it stops at the edge, and backs out if
-- the light grows around it. Touching a player knocks them out; they respawn
-- (at the SpawnLocation) after Config.KnockoutRespawnSeconds.
-- Between nights it stands still, and each new night it starts again at
-- CreatureSpawn.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))

-- The creature's look, built in Studio (not by Rojo) and kept in ServerStorage.
local CREATURE_MODEL_NAME = "CreatureModel"

local spawnPart = workspace:WaitForChild("CreatureSpawn", Config.FindPartTimeoutSeconds)
if not spawnPart or not spawnPart:IsA("BasePart") then
	warn("[CreatureAI] Workspace.CreatureSpawn not found. CreatureAI is not running.")
	return
end

-- The lamp's light. If it's missing, the creature still works but fears nothing.
local lighthouse = workspace:WaitForChild("Lighthouse", Config.FindPartTimeoutSeconds)
local lamp = lighthouse and lighthouse:WaitForChild("Lamp", Config.FindPartTimeoutSeconds)
local lampPart: BasePart? = nil
local light: PointLight? = nil
if lamp and lamp:IsA("BasePart") then
	lampPart = lamp
	light = lamp:FindFirstChildOfClass("PointLight")
end
if not light then
	warn("[CreatureAI] Lamp PointLight not found. The creature will ignore the light.")
end

-- How long a knocked-out player waits before respawning. Roblox respawns
-- a player this many seconds after their character dies.
Players.RespawnTime = Config.KnockoutRespawnSeconds

----------------------------------------------------------------------
-- Build the placeholder creature.
-- A Humanoid is what lets a model walk with MoveTo, like a player.
----------------------------------------------------------------------

local creature = Instance.new("Model")
creature.Name = "Creature"

local body = Instance.new("Part")
body.Name = "HumanoidRootPart" -- the Humanoid moves the part with this name
body.Size = Config.CreatureSize
body.Color = Config.CreatureColor
body.Material = Enum.Material.SmoothPlastic
body.CFrame = spawnPart.CFrame + Vector3.new(0, Config.CreatureSize.Y / 2 + Config.CreatureHoverHeight, 0)
body.Parent = creature
creature.PrimaryPart = body

-- The scary look is a model built in Studio: ServerStorage.CreatureModel.
-- Its PrimaryPart is an invisible box the size of the body, so moving the
-- model's pivot onto the body lines everything up. Every part is welded to
-- the body and made massless and non-colliding, so it is only decoration:
-- the invisible body still does all the walking, pathfinding and touching.
local template = ServerStorage:FindFirstChild(CREATURE_MODEL_NAME)
if template and template:IsA("Model") and template.PrimaryPart then
	body.Transparency = 1
	local look = template:Clone()
	look.Name = "Look"
	look:PivotTo(body.CFrame)
	for _, part in look:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.CanQuery = false
			part.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = part
			weld.Parent = part
		end
	end
	look.Parent = creature
else
	warn(`[CreatureAI] ServerStorage.{CREATURE_MODEL_NAME} not found (or has no PrimaryPart). Using the plain placeholder.`)
	-- Two glowing eyes on the front, glued on with welds.
	for _, side in { -1, 1 } do
		local eye = Instance.new("Part")
		eye.Name = "Eye"
		eye.Size = Vector3.new(0.4, 0.4, 0.2)
		eye.Color = Config.CreatureEyeColor
		eye.Material = Enum.Material.Neon -- Neon glows in the dark
		eye.CanCollide = false
		eye.Massless = true
		-- Near the top of the body, on the front face (-Z is "forward" in Roblox).
		eye.CFrame = body.CFrame * CFrame.new(side * 0.6, Config.CreatureSize.Y / 2 - 1, -Config.CreatureSize.Z / 2)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = body
		weld.Part1 = eye
		weld.Parent = eye
		eye.Parent = creature
	end
end

local humanoid = Instance.new("Humanoid")
-- R15 uses HipHeight as "how high the body floats above the ground",
-- which works for a creature with no legs.
humanoid.RigType = Enum.HumanoidRigType.R15
humanoid.HipHeight = Config.CreatureHoverHeight
humanoid.WalkSpeed = Config.CreatureWalkSpeed
humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- no name or health bar
-- Don't let it trip over and lie on the ground.
humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
humanoid:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
humanoid.Parent = creature

creature.Parent = workspace
-- The server controls the creature's physics, not a nearby player's computer.
-- Without this it can stutter when players get close.
body:SetNetworkOwner(nil)

print("[CreatureAI] Creature spawned at CreatureSpawn")

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------

-- Pathfinding settings. Water costs "infinity", so it never walks into the sea.
local path = PathfindingService:CreatePath({
	AgentRadius = Config.CreatureAgentRadius,
	AgentHeight = Config.CreatureSize.Y + Config.CreatureHoverHeight,
	AgentCanJump = false,
	Costs = { Water = math.huge },
})

-- Distance between two points, ignoring height (as seen from above).
local function flatDistance(a: Vector3, b: Vector3): number
	return ((a - b) * Vector3.new(1, 0, 1)).Magnitude
end

-- How far from the lamp the creature must stay right now.
-- It follows the PointLight's Range, so the safe zone shrinks as fuel drains,
-- and it is 0 when the light is off.
local function lightRadius(): number
	if not light or not light.Enabled or light.Range <= 0 then
		return 0
	end
	return light.Range + Config.CreatureLightMargin
end

local function isInLight(position: Vector3): boolean
	local radius = lightRadius()
	return lampPart ~= nil and radius > 0 and flatDistance(position, lampPart.Position) < radius
end

-- The point on the edge of the light, in the direction of `position`.
local function lightEdgeToward(position: Vector3): Vector3
	-- Only called when isInLight was true, so lampPart exists here.
	local center = (lampPart :: BasePart).Position
	local direction = (position - center) * Vector3.new(1, 0, 1)
	if direction.Magnitude < 0.1 then
		direction = Vector3.new(1, 0, 0) -- right on top of the lamp: pick any direction
	end
	local edge = center + direction.Unit * (lightRadius() + Config.CreatureLightMargin)
	return Vector3.new(edge.X, body.Position.Y, edge.Z)
end

-- Returns the root part of the closest living player within chase range.
local function findTarget(): BasePart?
	local closest: BasePart? = nil
	local closestDistance = Config.CreatureChaseRadius
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local targetHumanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and root:IsA("BasePart") and targetHumanoid and targetHumanoid.Health > 0 then
			local distance = (root.Position - body.Position).Magnitude
			if distance <= closestDistance then
				closest = root
				closestDistance = distance
			end
		end
	end
	return closest
end

-- Picks a random spot on the ground near CreatureSpawn.
local function randomWanderPoint(): Vector3?
	local angle = math.random() * math.pi * 2
	local distance = math.random() * Config.CreatureWanderRadius
	local point = spawnPart.Position + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)

	-- Shoot a ray straight down from high above to find the ground there.
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { creature }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local up = Vector3.new(0, Config.CreatureWanderRadius, 0)
	local hit = workspace:Raycast(point + up, -up * 2, params)
	if not hit or isInLight(hit.Position) then
		return nil -- no ground there, or it's in the light: try again next loop
	end
	return hit.Position
end

-- Walks to a point and waits until it gets there, or gives up after a timeout
-- (for example, if it's stuck on something). Returns true if it arrived.
-- If avoidLight is true, it stops the moment it steps into the light.
local function walkTo(point: Vector3, avoidLight: boolean): boolean
	humanoid:MoveTo(point)
	local startTime = os.clock()
	while os.clock() - startTime < Config.CreatureWaypointTimeout do
		if avoidLight and isInLight(body.Position) then
			humanoid:MoveTo(body.Position) -- stop right here
			return false
		end
		-- Compare positions ignoring height, since the creature floats.
		local flatOffset = (point - body.Position) * Vector3.new(1, 0, 1)
		if flatOffset.Magnitude < Config.CreatureAgentRadius then
			return true
		end
		task.wait(Config.CreatureThinkSeconds)
	end
	return false
end

-- Finds a path to the goal and follows it.
-- isChasing = true: stop after Config.CreatureRepathSeconds, so the next loop
--   plans a fresh path to where the player is now.
-- isChasing = false (wandering): stop as soon as a player comes into range.
local function followPathTo(goal: Vector3, isChasing: boolean)
	-- ComputeAsync can error (for example, if the goal is off the map),
	-- so pcall catches the error instead of breaking the script.
	local ok = pcall(function()
		path:ComputeAsync(body.Position, goal)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		if isChasing then
			-- No path found: just head straight for the player.
			walkTo(goal, true)
		end
		return
	end

	local startTime = os.clock()
	local waypoints = path:GetWaypoints()
	-- Waypoint 1 is where the creature already stands, so start at 2.
	for i = 2, #waypoints do
		-- Never step into the light, even if the path goes through it.
		if isInLight(waypoints[i].Position) then
			return
		end
		if not walkTo(waypoints[i].Position, true) then
			return -- stuck or reached the light, plan again
		end
		if isChasing and os.clock() - startTime > Config.CreatureRepathSeconds then
			return
		end
		if not isChasing and findTarget() then
			return
		end
	end
end

----------------------------------------------------------------------
-- Knockouts: touching a player knocks them out.
----------------------------------------------------------------------

body.Touched:Connect(function(hit: BasePart)
	local character = hit.Parent
	if not character then
		return
	end
	local player = Players:GetPlayerFromCharacter(character)
	local targetHumanoid = character:FindFirstChildOfClass("Humanoid")
	-- Touched fires many times per bump, so skip players already knocked out.
	-- No knockouts on the end screen between nights either.
	if not player or not targetHumanoid or targetHumanoid.Health <= 0 then
		return
	end
	if not ReplicatedStorage:GetAttribute("NightRunning") then
		return
	end
	-- The KnockedOut attribute lets other scripts (win/lose in step 8) see who is down.
	player:SetAttribute("KnockedOut", true)
	-- Health 0 makes Roblox respawn them after Players.RespawnTime seconds.
	targetHumanoid.Health = 0
	print(`[CreatureAI] Knocked out {player.Name}. Back in {Config.KnockoutRespawnSeconds} seconds.`)
end)

-- When a player gets a new character (they respawned), they're no longer knocked out.
local function watchPlayer(player: Player)
	player:SetAttribute("KnockedOut", false)
	player.CharacterAdded:Connect(function()
		player:SetAttribute("KnockedOut", false)
	end)
end
Players.PlayerAdded:Connect(watchPlayer)
for _, player in Players:GetPlayers() do
	watchPlayer(player)
end

----------------------------------------------------------------------
-- Main loop: back out of the light, chase if someone is close, otherwise wander.
----------------------------------------------------------------------

-- Where the creature starts, so each new night can put it back there.
local startCFrame = body.CFrame

ReplicatedStorage:GetAttributeChangedSignal("NightRunning"):Connect(function()
	if ReplicatedStorage:GetAttribute("NightRunning") then
		-- PivotTo moves the whole model (body and its look) in one go.
		creature:PivotTo(startCFrame)
		humanoid:MoveTo(startCFrame.Position)
		print("[CreatureAI] New night: back to CreatureSpawn")
	end
end)

local wasChasing = false

while true do
	local target = findTarget()
	if not ReplicatedStorage:GetAttribute("NightRunning") then
		-- Between nights (or before the first one): stand still and wait.
		humanoid:MoveTo(body.Position)
		wasChasing = false
	elseif isInLight(body.Position) then
		-- The light grew around it (someone refilled the lamp). Get out!
		print("[CreatureAI] In the light! Backing out.")
		walkTo(lightEdgeToward(body.Position), false)
	elseif target and isInLight(target.Position) then
		-- The player is safe in the light. Lurk at the edge closest to them.
		local edge = lightEdgeToward(target.Position)
		if flatDistance(edge, body.Position) > Config.CreatureAgentRadius then
			followPathTo(edge, true)
		end
	elseif target then
		if not wasChasing then
			local targetPlayer = Players:GetPlayerFromCharacter(target.Parent)
			print(`[CreatureAI] Chasing {targetPlayer and targetPlayer.Name or "a player"}`)
			wasChasing = true
		end
		followPathTo(target.Position, true)
	else
		if wasChasing then
			print("[CreatureAI] Lost the player. Wandering.")
			wasChasing = false
		end
		local point = randomWanderPoint()
		if point then
			followPathTo(point, false)
		end
	end
	-- A short pause so the loop never spins without waiting.
	task.wait(Config.CreatureThinkSeconds)
end
