--!strict
-- Config: every tuning number for Lighthouse Keepers lives here.
-- Change these to make the game easier or scarier without touching other code.
-- Server and client both read this module (it lives in ReplicatedStorage.Shared).

local Config = {}

-- Night
Config.NightLengthSeconds = 300 -- 5 minutes. Set to 20 while testing.
Config.RestartDelaySeconds = 10 -- pause on the win/lose screen before the next night
Config.TimerLogIntervalSeconds = 10 -- how often NightManager prints the time left to Output

-- Lamp fuel
Config.MaxFuel = 100
Config.FuelDrainPerSecond = 100 / 90 -- empty in about 90 seconds
Config.MaxLightRange = 60 -- PointLight Range at full fuel
Config.LampUpdateSeconds = 0.1 -- how often the fuel and light update (smaller = smoother)
Config.FuelLogStep = 10 -- LampService prints fuel each time it drops past a multiple of this

-- Studio parts
Config.FindPartTimeoutSeconds = 10 -- how long scripts wait for a Studio part before warning

-- Fuel cans
Config.FuelPerCan = 40
Config.FuelCanRespawnSeconds = 10
Config.CansOnGround = 3 -- how many cans wait at FuelSpawns at once (keep below the number of spawn parts)
Config.FuelCanSize = Vector3.new(1, 1.5, 1)
Config.FuelCanColor = Color3.fromRGB(200, 40, 40) -- red so it stands out in the fog
Config.CarryOffset = Vector3.new(0, 0, -1.5) -- where a carried can sits, relative to the player (negative Z = in front)
Config.PickupDistance = 8 -- studs; how close you must be to pick up a can
Config.DeliverDistance = 15 -- studs; how close you must be to the Lamp to add fuel. Raise this if your Lamp is high up.
Config.DistanceLeeway = 3 -- extra studs the server allows, so lag doesn't reject honest players

-- HUD (the bar and timer at the top of each player's screen)
Config.HudBarWidth = 300 -- pixels
Config.HudBarHeight = 24 -- pixels
Config.HudTopMargin = 12 -- pixels from the top of the screen
Config.StudioHudWaitSeconds = 5 -- how long to look for a HUD designed in StarterGui before building the default one
Config.LowFuelWarning = 25 -- the fuel bar turns red below this
Config.FuelBarColor = Color3.fromRGB(255, 190, 60) -- warm lamp yellow
Config.LowFuelBarColor = Color3.fromRGB(220, 50, 40)
Config.WinMessageColor = Color3.fromRGB(255, 220, 120)
Config.LoseMessageColor = Color3.fromRGB(220, 50, 40)

-- Creature
Config.CreatureWalkSpeed = 14 -- players walk at 16
Config.CreatureChaseRadius = 40 -- studs
Config.CreatureWanderRadius = 80 -- studs from CreatureSpawn it roams when nobody is near
Config.CreatureSize = Vector3.new(3, 6, 2) -- placeholder body size (width, height, depth)
Config.CreatureHoverHeight = 1 -- studs it floats above the ground (it has no legs)
Config.CreatureColor = Color3.fromRGB(15, 15, 20)
Config.CreatureEyeColor = Color3.fromRGB(255, 30, 30)
Config.CreatureRepathSeconds = 0.5 -- while chasing, how often it recalculates its path to the player
Config.CreatureWaypointTimeout = 2 -- seconds to reach one path point before giving up (stuck)
Config.CreatureThinkSeconds = 0.1 -- how often it checks its surroundings while moving
Config.CreatureAgentRadius = 2 -- how much room pathfinding leaves around rocks and trees
Config.KnockoutRespawnSeconds = 15
Config.CreatureLightMargin = 3 -- extra studs the creature keeps away from the edge of the light

return Config
