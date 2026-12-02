--!strict
-- CreatureAI: the fog creature (part 1: wander and chase).
-- Makes the creature at Workspace.CreatureSpawn: an invisible floating body
-- that moves, dressed in ServerStorage.CreatureModel (falls back to a dark
-- block with red eyes if that model is missing). When no player is near, it wanders to random spots
-- around its spawn. When a player comes within Config.CreatureChaseRadius, it
-- chases them, using PathfindingService to find a way around rocks and trees.
-- Fearing the light and knocking players out come in build step 7.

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
	return hit and hit.Position or nil
end

-- Walks to a point and waits until it gets there, or gives up after a timeout
-- (for example, if it's stuck on something). Returns true if it arrived.
local function walkTo(point: Vector3): boolean
	humanoid:MoveTo(point)
	local startTime = os.clock()
	while os.clock() - startTime < Config.CreatureWaypointTimeout do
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
			walkTo(goal)
		end
		return
	end

	local startTime = os.clock()
	local waypoints = path:GetWaypoints()
	-- Waypoint 1 is where the creature already stands, so start at 2.
	for i = 2, #waypoints do
		if not walkTo(waypoints[i].Position) then
			return -- stuck, plan a new path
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
-- Main loop: chase if someone is close, otherwise wander.
----------------------------------------------------------------------

local wasChasing = false

while true do
	local target = findTarget()
	if target then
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
