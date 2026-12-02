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

-- Creature
Config.CreatureWalkSpeed = 14 -- players walk at 16
Config.CreatureChaseRadius = 40 -- studs
Config.KnockoutRespawnSeconds = 15

return Config
