--!strict
-- HUD: what each player sees on their screen.
-- Shows the lamp fuel bar and the time left until dawn, and a big message
-- when the night ends.
--
-- You can design the HUD yourself in Studio: make a ScreenGui named "HUD"
-- in StarterGui with these pieces inside (any layout, any nesting):
--   Fill        (Frame)     the colored part of the fuel bar; its width shows the fuel
--   FuelText    (TextLabel) text like "Lamp 72%"
--   Timer       (TextLabel) text like "Dawn in 3:05"
--   EndMessage  (TextLabel) the big win/lose message (set Visible off)
-- If there is no Studio HUD, or a piece is missing, this script builds a
-- simple one in code instead.
--
-- It only shows what the server tells it through RemoteEvents. It never
-- decides fuel, time or who won.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- The pieces of the HUD this script updates.
type HudParts = {
	fill: Frame,
	fuelText: TextLabel,
	timer: TextLabel,
	endMessage: TextLabel,
}

-- Find a RemoteEvent the server creates, or warn if it never shows up.
local function getRemote(name: string): RemoteEvent?
	local remote = Remotes:WaitForChild(name, Config.FindPartTimeoutSeconds)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	warn(`[HUD] ReplicatedStorage.Remotes.{name} not found`)
	return nil
end

-- Look for a HUD designed in Studio. Roblox copies everything in StarterGui
-- into each player's PlayerGui when they spawn.
local function findStudioHud(): HudParts?
	local screen = playerGui:WaitForChild("HUD", Config.StudioHudWaitSeconds)
	if not screen or not screen:IsA("ScreenGui") then
		print("[HUD] No ScreenGui named HUD in StarterGui. Using the built-in HUD.")
		return nil
	end
	-- Keep the HUD when the player respawns, so these references stay valid.
	screen.ResetOnSpawn = false

	-- FindFirstChild(name, true) searches inside frames too, so you can
	-- nest the pieces however you like.
	local fill = screen:FindFirstChild("Fill", true)
	local fuelText = screen:FindFirstChild("FuelText", true)
	local timer = screen:FindFirstChild("Timer", true)
	local endMessage = screen:FindFirstChild("EndMessage", true)

	if not (fill and fill:IsA("Frame")) then
		warn("[HUD] Studio HUD is missing a Frame named Fill. Using the built-in HUD.")
	elseif not (fuelText and fuelText:IsA("TextLabel")) then
		warn("[HUD] Studio HUD is missing a TextLabel named FuelText. Using the built-in HUD.")
	elseif not (timer and timer:IsA("TextLabel")) then
		warn("[HUD] Studio HUD is missing a TextLabel named Timer. Using the built-in HUD.")
	elseif not (endMessage and endMessage:IsA("TextLabel")) then
		warn("[HUD] Studio HUD is missing a TextLabel named EndMessage. Using the built-in HUD.")
	else
		print("[HUD] Using the HUD from StarterGui")
		endMessage.Visible = false
		return { fill = fill, fuelText = fuelText, timer = timer, endMessage = endMessage }
	end

	-- Hide the incomplete Studio HUD so two HUDs don't overlap.
	screen.Enabled = false
	return nil
end

-- Build a simple HUD in code. Used when there is no Studio HUD.
local function buildDefaultHud(): HudParts
	local screen = Instance.new("ScreenGui")
	screen.Name = "DefaultHUD"
	screen.ResetOnSpawn = false -- keep the HUD when the player respawns
	screen.Parent = playerGui

	-- The dark background of the fuel bar, centered at the top.
	-- UDim2.new(scaleX, pixelsX, scaleY, pixelsY): scale 0.5 means "half the screen".
	local barBack = Instance.new("Frame")
	barBack.Name = "FuelBar"
	barBack.AnchorPoint = Vector2.new(0.5, 0) -- position from the bar's top middle
	barBack.Position = UDim2.new(0.5, 0, 0, Config.HudTopMargin)
	barBack.Size = UDim2.new(0, Config.HudBarWidth, 0, Config.HudBarHeight)
	barBack.BackgroundColor3 = Color3.new(0, 0, 0)
	barBack.BackgroundTransparency = 0.4
	barBack.BorderSizePixel = 0
	barBack.Parent = screen

	-- The colored fill. Its width is the fuel percentage.
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.new(1, 0, 1, 0)
	fill.BackgroundColor3 = Config.FuelBarColor
	fill.BorderSizePixel = 0
	fill.Parent = barBack

	-- Text on top of the bar, like "Lamp 72%".
	local fuelText = Instance.new("TextLabel")
	fuelText.Name = "FuelText"
	fuelText.Size = UDim2.new(1, 0, 1, 0)
	fuelText.BackgroundTransparency = 1
	fuelText.TextColor3 = Color3.new(1, 1, 1)
	fuelText.TextStrokeTransparency = 0.5 -- dark outline so it reads on any color
	fuelText.Font = Enum.Font.GothamBold
	fuelText.TextScaled = true
	fuelText.Text = "Lamp"
	fuelText.ZIndex = 2 -- draw above the fill
	fuelText.Parent = barBack

	-- The timer, just under the bar.
	local timer = Instance.new("TextLabel")
	timer.Name = "Timer"
	timer.AnchorPoint = Vector2.new(0.5, 0)
	timer.Position = UDim2.new(0.5, 0, 0, Config.HudTopMargin * 2 + Config.HudBarHeight)
	timer.Size = UDim2.new(0, Config.HudBarWidth, 0, Config.HudBarHeight)
	timer.BackgroundTransparency = 1
	timer.TextColor3 = Color3.new(1, 1, 1)
	timer.TextStrokeTransparency = 0.5
	timer.Font = Enum.Font.GothamBold
	timer.TextScaled = true
	timer.Text = "Waiting for night..."
	timer.Parent = screen

	-- The big message in the middle of the screen. Hidden until the night ends.
	local endMessage = Instance.new("TextLabel")
	endMessage.Name = "EndMessage"
	endMessage.AnchorPoint = Vector2.new(0.5, 0.5)
	endMessage.Position = UDim2.new(0.5, 0, 0.4, 0)
	endMessage.Size = UDim2.new(0.8, 0, 0.15, 0)
	endMessage.BackgroundTransparency = 1
	endMessage.TextStrokeTransparency = 0
	endMessage.Font = Enum.Font.GothamBlack
	endMessage.TextScaled = true
	endMessage.Visible = false
	endMessage.Parent = screen

	return { fill = fill, fuelText = fuelText, timer = timer, endMessage = endMessage }
end

local hud = findStudioHud() or buildDefaultHud()

-- Remember the bar's own color and height, so a Studio design keeps its look.
-- The built-in HUD's fill starts as Config.FuelBarColor.
local normalFillColor = hud.fill.BackgroundColor3
local fillHeight = hud.fill.Size.Y

----------------------------------------------------------------------
-- Update the screen when the server sends news.
----------------------------------------------------------------------

local fuelChanged = getRemote("FuelChanged")
if fuelChanged then
	fuelChanged.OnClientEvent:Connect(function(fuel: number)
		local fraction = math.clamp(fuel / Config.MaxFuel, 0, 1)
		-- Only the width changes; the height stays as designed.
		hud.fill.Size = UDim2.new(UDim.new(fraction, 0), fillHeight)
		if fuel < Config.LowFuelWarning then
			hud.fill.BackgroundColor3 = Config.LowFuelBarColor
		else
			hud.fill.BackgroundColor3 = normalFillColor
		end
		if fuel <= 0 then
			hud.fuelText.Text = "Lamp OUT"
		else
			hud.fuelText.Text = `Lamp {math.ceil(fraction * 100)}%`
		end
	end)
end

local timerChanged = getRemote("TimerChanged")
if timerChanged then
	timerChanged.OnClientEvent:Connect(function(secondsLeft: number)
		local minutes = math.floor(secondsLeft / 60)
		local seconds = secondsLeft % 60
		-- %02d pads the seconds with a zero, so 3:05 doesn't show as 3:5.
		hud.timer.Text = `Dawn in {string.format("%d:%02d", minutes, seconds)}`
	end)
end

local nightEnded = getRemote("NightEnded")
if nightEnded then
	nightEnded.OnClientEvent:Connect(function(won: boolean)
		if won then
			hud.endMessage.Text = "Dawn! You survived"
			hud.endMessage.TextColor3 = Config.WinMessageColor
		else
			hud.endMessage.Text = "The light is gone..."
			hud.endMessage.TextColor3 = Config.LoseMessageColor
		end
		hud.endMessage.Visible = true
		print(`[HUD] Night ended. won = {won}`)
	end)
end

-- A new night started: hide the end message.
local nightStarted = getRemote("NightStarted")
if nightStarted then
	nightStarted.OnClientEvent:Connect(function()
		hud.endMessage.Visible = false
	end)
end

print("[HUD] Ready")
