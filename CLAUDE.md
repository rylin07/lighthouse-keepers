# Lighthouse Keepers

Co-op survival horror game for Roblox, built with Rojo + Luau. Read this file at the start of every session.

## About the developer

Ryan is a Luau beginner and builds in Roblox Studio. Claude Code writes most of the code. So:
- Do one build step at a time. Keep changes small and testable.
- After writing code, explain in plain words what it does and exactly what to check in Studio to test it (what to click, what should appear in Output).
- When Ryan pastes an error, find the cause before changing code. Don't pile on fixes.
- Never assume a Studio part exists. Ask what it's named, or use the names listed below.

## The game

One night on one small foggy island. Players keep the lighthouse lamp fueled until dawn while a fog creature hunts them.
- Night lasts 5 minutes. Survive to dawn and you win.
- Lamp fuel drains from 100 to 0 in about 90 seconds, and the light's range shrinks with it. At 0 the light goes out.
- Fuel cans spawn around the island. Press E (ProximityPrompt) to pick one up, carry it to the lamp, press E to add 40 fuel. A new can respawns.
- One creature wanders, chases any player within 40 studs with PathfindingService, and will not enter the lamp's current light radius (backs out if inside). Touching a player knocks them out; they respawn at the lighthouse after 15 seconds.
- You lose if the lamp is out and every player is knocked out at the same time.
- Both endings show a screen, then the night restarts after 10 seconds.
- 1 to 4 players per server.

Out of scope for the first playable: saving progress, currency, shop, multiple nights, extra creatures, custom models and sounds.

## Project layout

| Path | Studio location | Purpose |
|---|---|---|
| `src/server/` | ServerScriptService.Server | All game rules. The server is the source of truth. |
| `src/client/` | StarterPlayer.StarterPlayerScripts.Client | UI and visuals only. |
| `src/shared/` | ReplicatedStorage.Shared | Modules both sides use. |
| (created at runtime) | ReplicatedStorage.Remotes | RemoteEvents. Defined in the project file as an empty Folder; the server creates events inside it. |
| `default.project.json` | | Rojo mapping of folders to Studio. |

Planned scripts:
- `src/shared/Config.luau`: every tuning number (exists).
- `src/server/Main.server.luau`: bootstrap check (exists).
- `src/client/Main.client.luau`: bootstrap check (exists).
- `src/server/NightManager.server.luau`: night timer, win/lose, restart.
- `src/server/LampService.server.luau`: fuel drain, light dimming, refills.
- `src/server/FuelService.server.luau`: spawn cans, pick up, carry, deliver.
- `src/server/CreatureAI.server.luau`: wander, chase, avoid light, knock out.
- `src/client/HUD.client.luau`: fuel bar, timer, win/lose screen.

### Parts Ryan builds by hand in Studio (find them by these exact names)

- `Workspace.Lighthouse` (Model) containing `Lamp` (Part) with a `PointLight` inside (Range about 60).
- `Workspace.FuelSpawns` (Folder) of 6 to 8 small invisible, anchored parts where cans appear.
- `Workspace.CreatureSpawn` (Part) where the creature starts.
- Lighting: ClockTime 0, an Atmosphere with high Density for fog.

## Coding conventions

- Files: `.luau` extension. `Name.server.luau` = Script, `Name.client.luau` = LocalScript, `Name.luau` = ModuleScript.
- Start every file with `--!strict` and a short comment saying what the script does.
- **All tuning numbers go in `Config`.** No magic numbers in game scripts.
- Get services with `game:GetService("...")` at the top of the file.
- Use `WaitForChild` for anything replicated or built in Studio, and warn clearly if a required part is missing, e.g. `warn("[LampService] Workspace.Lighthouse.Lamp not found")`.
- Prefix every print/warn with the script name in brackets: `[LampService] fuel = 40`.
- Server owns the rules. Clients never decide fuel, damage, timers or win/lose; they only show state and send requests. The server validates every request from a client (distance checks for pickups and deliveries, etc.).
- Server-to-client updates go through RemoteEvents in `ReplicatedStorage.Remotes`, created by the server. Name them for what happened: `FuelChanged`, `TimerChanged`, `NightEnded`.
- Prefer `task.wait`, `task.spawn`, `task.delay` over the old `wait`, `spawn`, `delay`.
- Disconnect connections and clean up instances when a night restarts.
- Use string interpolation (`` `text {value}` ``) rather than `..` chains.
- Indent with tabs.
- Keep scripts short and readable over clever. Comment the "why" for anything a beginner might not follow.
- Never edit scripts inside Studio. Rojo owns all code.

## Testing

- Play (F5) for one player. Test tab > Clients 2 to 4 > Start for multiplayer.
- View > Output shows prints and red errors.
- While testing, shorten `Config.NightLengthSeconds` to 20.

## Build steps (do in order, test each before moving on)

1. **Island and mood** (Ryan, in Studio). Test: dark and foggy, clear circle of light around the lighthouse.
2. **Config and night timer.** `NightManager`: 5-minute countdown starting when the first player joins; announces "Dawn! You survived" at zero. Test: night length 20s, watch Output.
3. **Lamp fuel.** `LampService`: fuel 100 to 0 over ~90s, PointLight Range scales from `Config.MaxLightRange` to 0; light off at 0. `FuelChanged` RemoteEvent for the HUD. Test: watch the light shrink and turn off.
4. **Fuel cans.** `FuelService` spawns cans at `FuelSpawns`, E to pick up and carry, E at the lamp adds `Config.FuelPerCan`. Test: refill works and a new can respawns.
5. **HUD.** Fuel bar and night timer at the top of the screen, plus a big win/lose message. Test: bar moves as fuel drains and refills.
6. **Creature part 1: chase.** Placeholder model at `CreatureSpawn`. `CreatureAI` wanders and chases players within `Config.CreatureChaseRadius` using PathfindingService. Test: it follows around rocks without getting stuck.
7. **Creature part 2: fear the light.** Won't enter the current light radius, backs away when inside. Touch = knockout, respawn at lighthouse after `Config.KnockoutRespawnSeconds`. Test: light is safe, safe zone shrinks as fuel drops.
8. **Win and lose.** Lose when lamp is out and all players are knocked out. Both endings show a screen and restart after `Config.RestartDelaySeconds`. Test: both endings, then a 2-player test.
9. **Tune and share.** Adjust `Config` until a night is tense but fair. Publish privately and invite 2 or 3 friends.

## Progress

Update this section at the end of each step.

- [x] Starter repo: Rojo project, Config, server and client bootstrap scripts
- [ ] 1. Island and mood
- [x] 2. Config and night timer
- [x] 3. Lamp fuel
- [x] 4. Fuel cans
- [x] 5. HUD
- [x] 6. Creature: chase
- [x] 7. Creature: fear the light
- [ ] 8. Win and lose
- [ ] 9. Tune and share

## Notes and decisions

(Add anything learned along the way: Studio quirks, tuning changes, bugs to remember.)

- Night state: NightManager sets the `NightRunning` attribute on ReplicatedStorage (true at nightfall, false at dawn). Other server scripts watch it instead of talking to NightManager directly.
- Lamp fuel is stored as the `Fuel` attribute on `Workspace.Lighthouse.Lamp`, owned by LampService.
- Refills: FuelService fires the `AddFuel` BindableEvent in ServerStorage (created by LampService) with the amount. A refill relights a lamp that went out.
- Carried cans are welded to the player's HumanoidRootPart and parented to their character, so they vanish if the player dies or leaves.
- `NightEnded` RemoteEvent carries one boolean: true = players won (dawn), false = lost. `NightStarted` (no data) fires at the start of every night; the HUD hides the end message. NightManager loops forever: night, end screen, `Config.RestartDelaySeconds` pause, `LoadCharacter` for everyone, next night. The lose check runs once per second: Lamp `Fuel` attribute <= 0 and every Player's `KnockedOut` attribute true. Between nights the creature stands still and can't knock anyone out; each new night it is moved back to CreatureSpawn. The HUD can be designed by Ryan in Studio: a ScreenGui `StarterGui.HUD` containing `Fill` (Frame), `FuelText`, `Timer`, `EndMessage` (TextLabels), nested any way. HUD.client.luau only updates those; if any is missing it builds a default HUD in code. Rojo doesn't map StarterGui, so the design lives in the .rbxl file.
- Workflow split: scripts only come from this repo via Rojo. The AI inside Studio (MCP) builds parts, terrain and lighting, never scripts.
- Lighthouse (rebuilt 2026-12-01, gothic, ~38 studs tall, same spot as before, centre (-0.8, 0, 27.5)): `Lamp` is a Neon ball at y ≈ 23.8 with PointLight (Brightness 14, Shadows off so the circle is even). LampService turns the lamp Glass when fuel is 0. Fuel is delivered at `Lighthouse.FuelIntake` (brass funnel by the door); FuelService falls back to the Lamp if it's missing. No stairs or interior.
- Light edge: a Roblox PointLight fades to nothing at its Range (max 60), so the clearly lit ground ends at about 45 studs at full fuel (~0.75 × Range). Step 7 decided: the creature's no-go radius uses the full Range plus `Config.CreatureLightMargin`, so it stays a little beyond the visible edge. Make the margin smaller (even negative) in tuning if the safe zone feels too big.
- Island (built by Studio MCP, 2026-12-01): terrain island with the walkable ground at y = 0, rocky cliffs, sea of terrain Water up to y = -4 out to ±700 studs. Baseplate and the old `Forest` folder were deleted. Trees and rocks live in `Workspace.Island.Trees` / `.Rocks` (anchored parts, leaves and branches CanCollide off). The island stretches from the Lighthouse out to CreatureSpawn (-165, -150). Players can swim in terrain water.
- Creature is built in code: a single-part R15 Humanoid (HipHeight = hover height, no legs) named `Workspace.Creature`, with network owner set to the server. Pathfinding treats Water as impassable. Its body is invisible and wears `ServerStorage.CreatureModel` (built in Studio, lives in the .rbxl, not Rojo): ~110 decoration parts, PrimaryPart `Root` = invisible box matching the body, cloned as `Creature.Look`, welded, massless, CanCollide/CanTouch/CanQuery off. Only the body touches players. If the model is missing the script falls back to the old black block with red eyes. Don't name model parts `Head`/`Torso` (Humanoid treats those specially).
- Light fear: the creature keeps its flat (XZ) distance from the Lamp above `PointLight.Range + Config.CreatureLightMargin` (0 when the light is off). If a player is in the light it lurks at the edge nearest them.
- Knockout = creature sets the player's Humanoid.Health to 0 and the `KnockedOut` attribute on the Player to true (reset to false on CharacterAdded). `Players.RespawnTime` = `Config.KnockoutRespawnSeconds`. Players respawn at the SpawnLocation, which Ryan places beside the lighthouse.
