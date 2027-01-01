# robloxscripts Repository Guide

## Structure
- `ErrorCode201012 Menu.lua` is the primary standalone menu script; it runs directly and has no build step.
- `Script Loader` is the larger loader/runtime script; do not copy menu logic into it unless the task explicitly requires that integration.
- This directory has no automated test, lint, typecheck, build, or formatter configuration.

## Luau Change Rules
- Use camelCase for new code and local identifiers.
- Keep public feature IDs, UI protocol strings, executor API names, Roblox property names, `shared` keys, and instance names unchanged unless the task explicitly includes a migration.
- `HttpGet` is the current HTTP helper name in both files. Do not restore `ydHttpGet`.
- `settings.toggles` and `settings.choices` are shared UI, feature, preset, and save/load state. Any choice-key rename must update registration, getters/setters, save/load logic, and legacy-key migration together.
- The current choice keys are `aimTargetPart`, `crosshairSize`, `gunSoundSelection`, `laserColor`, and `customBulletColorChoice`.
- `S` was renamed to `settings`; do not restore `S`.
- Internal UI/constants are camelCase, including `arsenicGui`, `watermarkGui`, `pageHeight`, `columnWidth`, `rowHeight`, `presetChoices`, and `mokPresenceFile`.
- Keep existing snake_case feature IDs such as `silent_aimbot`, `team_check`, `save_settings`, and `get_all_guns`; these are current internal protocol keys.
- Wrap normal `game:GetService(...)` calls with `cloneref(...)` for this repository's executor compatibility style.

## Verification
- Run `luau-analyze --formatter=plain "ErrorCode201012 Menu.lua"` and `luau-analyze --formatter=plain "Script Loader"` after changes.
- Luau analysis reports many Roblox/executor globals such as `task`, `Enum`, `Instance`, and `UDim2` as Unknown global; treat those separately from syntax or explicit code errors.
- `Script Loader` may report code-too-complex/type-inference failures. Do not use the analyzer alone as a runtime proof.
- Run `git diff --check` before finishing. Preserve existing mixed indentation and trailing-whitespace behavior in `Script Loader`; do not run a whole-file formatter without an explicit request.

- Crosshair uses one persistent UICorner; hitmarker clears snapshots while disabled; mute-announcements restores recorded Visibility state.
- Anti-Kick now uses one AntiKick state: `settings.antiKick` in the menu and `antiKick` in the loader; only legacy preset IDs may migrate to it.
- Old V2/V3/V4 Anti-Kick implementations are removed. Only `anti_kick` and `antiKick` are used; legacy preset IDs may migrate only to `anti_kick`.
- Upstream sync `8f36b94` added Anti-Fling V2 and Anti-Velocity to `Script Loader`; keep those feature IDs and credits registered.
- Unlock FPS now preserves/restores the previous FPS cap instead of changing it only to 999; old Anti-Kick preset IDs migrate into `anti_kick`.
- Hitmarker invalidates delayed hide tokens while disabled to prevent stale marks from reappearing.
- Auto Reload disconnects stale tool connections when disabled; Get All Guns restores CFrame/velocity/PlatformStand; Rejoin resets busy state after teleport success.
- Laser and Custom Bullet Color now clear/restore local state immediately when disabled.
- Gun Sound polling is idle while disabled and restores originals immediately through the existing original-sound snapshot.
- Riot Shield and Vehicle Wallbang now restore snapshots rather than removing containers from mutable filter state blindly.
- Anti-Fling snapshots/restores CanCollide, CanQuery, and CustomPhysicalProperties.
- Rejoin clears its failure handler after a successful teleport; Server Hop resets its busy state in all result paths.
- Unified AntiKick tracks and cancels its own task thread on disable/regeneration.
- C4 ESP tracks workspace connections and clears cache/tracked state when disabled.
- Priority ESP and Forcefield ESP already use stop/untrack or tag clearing; preserve that cleanup pattern.
- Anti-Fling V2 snapshots/restores CanQuery; Anti-Velocity disconnects and restores speed on destroy.
- Unlock FPS is a toggle in both scripts and restores the previous cap when turned off.
- Loader rejoin success clears rejoinBusy immediately; failures keep the existing retry/reset delay.
- Anti-AFK Loader stop resets enabled state, disconnects Idled, and runs on CharacterRemoving.
- Speedwalk preserves/restores normal WalkSpeed across characters and toggles.
- Remove self-congratulatory/history comments, but preserve comments that explain engine-ordering or executor quirks.
- Newly merged upstream sections also use cloneref for Players and RunService service locals.
- Remove stale “original y0ungDare” comments; preserve comments that document actual executor/engine quirks.
- Loader comment cleanup removes source-provenance banners but preserves engine/executor caveats.
- Both Luau files use tab-indentation; Script Loader preserves mixed CRLF/LF and git diff may report CR bytes as trailing whitespace.
- `_fake_script` generated wrapper names in `Script Loader` are replaced with descriptive names; do not add random wrapper names.
- Dense Lua statements in save/load and repeat loops should be split across lines when touched.
- Executor compatibility is centralized in `Script Loader` via resolve/publish and cached `Services`; do not reintroduce the old 100-line global mutation block.
- Rewrites and upstream syncs should keep the merge commit as the branch tip before any follow-up commit.
