--!strict
-- HUD: what each player sees on their screen.
-- Shows the lamp fuel bar and the time left until dawn at the top of the
-- screen, and a big message when the night ends.
-- It only shows what the server tells it through RemoteEvents. It never
-- decides fuel, time or who won.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local player = Players.LocalPlayer

-- Find a RemoteEvent the server creates, or warn if it never shows up.
local function getRemote(name: string): RemoteEvent?
	local remote = Remotes:WaitForChild(name, Config.FindPartTimeoutSeconds)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	warn(`[HUD] ReplicatedStorage.Remotes.{name} not found`)
	return nil
end

----------------------------------------------------------------------
-- Build the screen. Everything is made in code, so there is nothing
-- to set up in Studio.
----------------------------------------------------------------------

-- A ScreenGui holds everything drawn on the player's screen.
local screen = Instance.new("ScreenGui")
screen.Name = "HUD"
screen.ResetOnSpawn = false -- keep the HUD when the player respawns
screen.Parent = player:WaitForChild("PlayerGui")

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
local barFill = Instance.new("Frame")
barFill.Name = "Fill"
barFill.Size = UDim2.new(1, 0, 1, 0)
barFill.BackgroundColor3 = Config.FuelBarColor
barFill.BorderSizePixel = 0
barFill.Parent = barBack

-- Text on top of the bar, like "Lamp 72%".
local barText = Instance.new("TextLabel")
barText.Name = "Label"
barText.Size = UDim2.new(1, 0, 1, 0)
barText.BackgroundTransparency = 1
barText.TextColor3 = Color3.new(1, 1, 1)
barText.TextStrokeTransparency = 0.5 -- dark outline so it reads on any color
barText.Font = Enum.Font.GothamBold
barText.TextScaled = true
barText.Text = "Lamp"
barText.ZIndex = 2 -- draw above the fill
barText.Parent = barBack

-- The timer, just under the bar.
local timerText = Instance.new("TextLabel")
timerText.Name = "Timer"
timerText.AnchorPoint = Vector2.new(0.5, 0)
timerText.Position = UDim2.new(0.5, 0, 0, Config.HudTopMargin * 2 + Config.HudBarHeight)
timerText.Size = UDim2.new(0, Config.HudBarWidth, 0, Config.HudBarHeight)
timerText.BackgroundTransparency = 1
timerText.TextColor3 = Color3.new(1, 1, 1)
timerText.TextStrokeTransparency = 0.5
timerText.Font = Enum.Font.GothamBold
timerText.TextScaled = true
timerText.Text = "Waiting for night..."
timerText.Parent = screen

-- The big message in the middle of the screen. Hidden until the night ends.
local endText = Instance.new("TextLabel")
endText.Name = "EndMessage"
endText.AnchorPoint = Vector2.new(0.5, 0.5)
endText.Position = UDim2.new(0.5, 0, 0.4, 0)
endText.Size = UDim2.new(0.8, 0, 0.15, 0)
endText.BackgroundTransparency = 1
endText.TextStrokeTransparency = 0
endText.Font = Enum.Font.GothamBlack
endText.TextScaled = true
endText.Visible = false
endText.Parent = screen

----------------------------------------------------------------------
-- Update the screen when the server sends news.
----------------------------------------------------------------------

local fuelChanged = getRemote("FuelChanged")
if fuelChanged then
	fuelChanged.OnClientEvent:Connect(function(fuel: number)
		local fraction = math.clamp(fuel / Config.MaxFuel, 0, 1)
		barFill.Size = UDim2.new(fraction, 0, 1, 0)
		if fuel < Config.LowFuelWarning then
			barFill.BackgroundColor3 = Config.LowFuelBarColor
		else
			barFill.BackgroundColor3 = Config.FuelBarColor
		end
		if fuel <= 0 then
			barText.Text = "Lamp OUT"
		else
			barText.Text = `Lamp {math.ceil(fraction * 100)}%`
		end
	end)
end

local timerChanged = getRemote("TimerChanged")
if timerChanged then
	timerChanged.OnClientEvent:Connect(function(secondsLeft: number)
		local minutes = math.floor(secondsLeft / 60)
		local seconds = secondsLeft % 60
		-- %02d pads the seconds with a zero, so 3:05 doesn't show as 3:5.
		timerText.Text = `Dawn in {string.format("%d:%02d", minutes, seconds)}`
	end)
end

local nightEnded = getRemote("NightEnded")
if nightEnded then
	nightEnded.OnClientEvent:Connect(function(won: boolean)
		if won then
			endText.Text = "Dawn! You survived"
			endText.TextColor3 = Config.WinMessageColor
		else
			endText.Text = "The light is gone..."
			endText.TextColor3 = Config.LoseMessageColor
		end
		endText.Visible = true
		print(`[HUD] Night ended. won = {won}`)
	end)
end

print("[HUD] Ready")
