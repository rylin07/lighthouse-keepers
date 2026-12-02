--!strict
-- NightManager: runs the night timer.
-- The night starts when the first player joins and counts down from
-- Config.NightLengthSeconds. At zero it announces dawn (the players survived).
-- Each second it tells every client how much time is left through the
-- TimerChanged RemoteEvent, so the HUD can show it. At dawn it fires
-- NightEnded so the HUD shows the win message.
-- Losing and restarting the night come later (build step 8).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

-- The server creates the RemoteEvent so clients can listen for it.
local timerChanged = Instance.new("RemoteEvent")
timerChanged.Name = "TimerChanged"
timerChanged.Parent = Remotes

-- Tells clients the night is over and whether the players won,
-- so the HUD can show the big end message.
local nightEnded = Instance.new("RemoteEvent")
nightEnded.Name = "NightEnded"
nightEnded.Parent = Remotes

local nightStarted = false

local function runNight()
	print(`[NightManager] Night has fallen. Survive {Config.NightLengthSeconds} seconds until dawn.`)
	-- Other server scripts (like LampService) watch this attribute to know
	-- when the night starts and ends.
	ReplicatedStorage:SetAttribute("NightRunning", true)

	-- Count down one second at a time.
	for secondsLeft = Config.NightLengthSeconds, 0, -1 do
		-- FireAllClients sends the number to every player's computer.
		timerChanged:FireAllClients(secondsLeft)

		-- Print now and then so you can follow the timer in Output.
		if secondsLeft % Config.TimerLogIntervalSeconds == 0 then
			print(`[NightManager] {secondsLeft} seconds until dawn`)
		end

		if secondsLeft > 0 then
			task.wait(1)
		end
	end

	ReplicatedStorage:SetAttribute("NightRunning", false)
	print("[NightManager] Dawn! You survived")
	-- true = the players won. Losing comes in build step 8.
	nightEnded:FireAllClients(true)
end

local function onPlayerAdded(player: Player)
	-- Only the first player to join starts the night. Later players join
	-- the night that is already running.
	if nightStarted then
		return
	end
	nightStarted = true
	print(`[NightManager] {player.Name} is the first player. Starting the night.`)

	-- task.spawn runs the countdown on its own so it doesn't block this function.
	task.spawn(runNight)
end

Players.PlayerAdded:Connect(onPlayerAdded)

-- A player may have joined before this script connected to PlayerAdded
-- (this can happen in Studio). Handle anyone already here.
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
