# Lighthouse Keepers

A co-op survival horror game for Roblox. 1 to 4 players keep a lighthouse lamp fueled through a foggy night while a creature hunts them in the dark.

Code lives in `src/` as normal files. [Rojo](https://rojo.space) syncs it into Roblox Studio live. You build the island and parts by hand in Studio; Claude Code writes the scripts.

## One-time setup

1. Install [Roblox Studio](https://create.roblox.com), [Git](https://git-scm.com), [VS Code](https://code.visualstudio.com) (optional) and Claude Code.
2. Install [Rokit](https://github.com/rojo-rbx/rokit), the tool manager. Then, in this folder, run:
   ```
   rokit install
   ```
   That installs the Rojo version pinned in `rokit.toml`.
3. Install the Rojo plugin into Studio, then restart Studio:
   ```
   rojo plugin install
   ```
4. In Studio, open a new **Baseplate** and save it as `LighthouseKeepers.rbxl` (anywhere you like; it is git-ignored, so back it up yourself).

## Every time you work

1. In this folder, run:
   ```
   rojo serve
   ```
2. In Studio, open the **Plugins** tab, click **Rojo**, then **Connect**.
3. Press **Play** (F5). In **View > Output** you should see:
   ```
   [Server] Lighthouse Keepers started. Night length: 300s
   [Client] Hello <your name>! Keep the lamp lit for 300 seconds.
   ```
   If you see both lines, everything is connected.
4. Start Claude Code in this folder (`claude`) and work through the build steps in `CLAUDE.md`, one at a time.

## Folder layout

| Folder | Shows up in Studio as | What goes there |
|---|---|---|
| `src/server` | ServerScriptService > Server | Game rules: night timer, lamp, fuel, creature |
| `src/client` | StarterPlayer > StarterPlayerScripts > Client | Each player's screen: HUD, effects |
| `src/shared` | ReplicatedStorage > Shared | Code both sides use, like `Config` |
| (none) | ReplicatedStorage > Remotes | RemoteEvents the server creates at runtime |

File names decide script types: `Name.server.luau` is a Script, `Name.client.luau` is a LocalScript, and plain `Name.luau` is a ModuleScript.

## Important

- **Edit scripts only in the files**, never inside Studio. Rojo overwrites Studio-side script edits.
- **Rojo does not save parts you build in Studio.** Save the `.rbxl` often.
- Commit after every working step: `git add -A && git commit -m "Step 3: lamp fuel"`.

## Push to GitHub

Create an empty **private** repo named `lighthouse-keepers` on GitHub (no README, no .gitignore), then in this folder:
```
git init -b main
git add -A
git commit -m "Starter repo"
git remote add origin https://github.com/<your-username>/lighthouse-keepers.git
git push -u origin main
```
