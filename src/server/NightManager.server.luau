--!strict
-- NightManager: runs the nights, decides win or lose, and restarts.
-- The first night starts when the first player joins and counts down from
-- Config.NightLengthSeconds. Each second it tells every client the time left
-- (TimerChanged) and checks for a loss.
--   Win:  the timer reaches zero (dawn).
--   Lose: the lamp is out AND every player is knocked out at the same time.
-- Either way it fires NightEnded (true = won) so the HUD shows the end screen,
-- waits Config.RestartDelaySeconds, respawns everyone and starts a new night
-- (NightStarted tells the HUD to hide the end screen).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- The server creates the RemoteEvents so clients can listen for them.
local timerChanged = Instance.new("RemoteEvent")
timerChanged.Name = "TimerChanged"
timerChanged.Parent = Remotes

-- Tells clients the night is over and whether the players won.
local nightEnded = Instance.new("RemoteEvent")
nightEnded.Name = "NightEnded"
nightEnded.Parent = Remotes

-- Tells clients a new night has begun (the HUD hides the end message).
local nightStartedEvent = Instance.new("RemoteEvent")
nightStartedEvent.Name = "NightStarted"
nightStartedEvent.Parent = Remotes

-- LampService stores the fuel as an attribute on the Lamp; we read it to
-- know if the lamp is out.
local lighthouse = workspace:WaitForChild("Lighthouse", Config.FindPartTimeoutSeconds)
local lamp = lighthouse and lighthouse:WaitForChild("Lamp", Config.FindPartTimeoutSeconds)
if not lamp then
	warn("[NightManager] Workspace.Lighthouse.Lamp not found. Players can't lose without a lamp.")
end

local function isLampOut(): boolean
	if not lamp then
		return false
	end
	local fuel = lamp:GetAttribute("Fuel")
	return typeof(fuel) == "number" and fuel <= 0
end

-- True only if there is at least one player and every player is knocked out.
-- CreatureAI sets the KnockedOut attribute on each Player.
local function isEveryoneKnockedOut(): boolean
	local players = Players:GetPlayers()
	if #players == 0 then
		return false
	end
	for _, player in players do
		if not player:GetAttribute("KnockedOut") then
			return false
		end
	end
	return true
end

-- Runs one night. Returns true if the players survived to dawn.
local function runNight(): boolean
	print(`[NightManager] Night has fallen. Survive {Config.NightLengthSeconds} seconds until dawn.`)
	-- Other server scripts (LampService, CreatureAI) watch this attribute to
	-- know when the night starts and ends.
	ReplicatedStorage:SetAttribute("NightRunning", true)
	nightStartedEvent:FireAllClients()

	-- Count down one second at a time.
	for secondsLeft = Config.NightLengthSeconds, 0, -1 do
		-- FireAllClients sends the number to every player's computer.
		timerChanged:FireAllClients(secondsLeft)

		-- Print now and then so you can follow the timer in Output.
		if secondsLeft % Config.TimerLogIntervalSeconds == 0 then
			print(`[NightManager] {secondsLeft} seconds until dawn`)
		end

		if isLampOut() and isEveryoneKnockedOut() then
			return false
		end

		if secondsLeft > 0 then
			task.wait(1)
		end
	end
	return true
end

-- Gives every player a fresh character at the SpawnLocation (by the lighthouse).
-- This also brings back anyone who is knocked out.
local function respawnEveryone()
	for _, player in Players:GetPlayers() do
		player:LoadCharacter()
	end
end

-- Runs nights forever: night, end screen, pause, restart.
local function nightLoop()
	while true do
		local won = runNight()
		ReplicatedStorage:SetAttribute("NightRunning", false)

		if won then
			print("[NightManager] Dawn! You survived")
		else
			print("[NightManager] The lamp is out and everyone was caught. You lose.")
		end
		nightEnded:FireAllClients(won)

		print(`[NightManager] Next night in {Config.RestartDelaySeconds} seconds`)
		task.wait(Config.RestartDelaySeconds)

		-- If everyone left, wait for someone to join before starting again.
		while #Players:GetPlayers() == 0 do
			task.wait(1)
		end
		respawnEveryone()
	end
end

local loopStarted = false

local function onPlayerAdded(player: Player)
	-- Only the first player to join starts the nights. Later players join
	-- the night that is already running.
	if loopStarted then
		return
	end
	loopStarted = true
	print(`[NightManager] {player.Name} is the first player. Starting the night.`)

	-- task.spawn runs the loop on its own so it doesn't block this function.
	task.spawn(nightLoop)
end

Players.PlayerAdded:Connect(onPlayerAdded)

-- A player may have joined before this script connected to PlayerAdded
-- (this can happen in Studio). Handle anyone already here.
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
