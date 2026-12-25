# Forever Gearing Kit

Gear planner addon for WoW Forever: plan sets, search items by stats, track what you own, alert on drops.

## Principles

- **No bloat.** Every feature has to earn its place. No settings panel, no options nobody asked for. Commands live under `/fgk`.
- **Blizzard-like.** Reuse Blizzard templates, atlases, sounds and systems before drawing anything custom: `ButtonFrameTemplate`, character sheet atlases (`UI-Character-Info-*`), the loot toast (`LootWonAlertFrameTemplate`), `SOUNDKIT`. It should look like part of the game.
- **Stay out of other addons' way.** Own frames with `ForeverGearingKit` prefixed names, read-only event listening, no hooks on Blizzard frames, no shared queues where an own anchor works.
- **Only what was asked.** Change nothing the user did not request: no redesigns, regroupings or behaviour changes on the side, even as a workaround for a bug. If a fix needs one, ask first.
- **Respect existing installs.** Players already have saved sets. A change to saved data or defaults must never lose, reshape or reassign what they have: new defaults apply only to fresh installs, existing data is migrated additively, and anything else is opt-in.
- **Verify, don't guess.** Forever is the retail engine with 1.x content, game type `camelot`, `## Interface: 16001`. Check every API, event, template and atlas in [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source) on the `forever` branch before using it. `[Family]` in Blizzard TOCs resolves to `Mainline` there.

## Data

LibItemDB (`ItemDB` folder) is the item source. Known gaps, work around them instead of trusting them:

- Class tags are soft (dungeon and tier sets tagged to one class). Class restrictions come from the game tooltip (`ITEM_CLASSES_ALLOWED`), proficiency from `ClassProficient`.
- Many BoP drops have no required level. Search estimates it as item level minus 5, capped at 60.
- Forever's own new items often have no vendor or place name. Nothing to fix on our side.
- Links can be missing and items uncached. Load with `Item:CreateFromItemID(id):ContinueOnItemLoad` before handing them to Blizzard code.

## Code

- Lua 5.1 style, shared `ns` table per file (`local _, ns = ...`). No comments.
- Keep pure logic out of UI files so it can be tested (`Filter.lua`). UI files create frames at load and cannot run outside the game.
- Specs live in `spec/`, run with `eval "$(luarocks path)" && busted`. Write a failing spec before fixing a logic bug.
- Before handing over: `luac -p *.lua`, no trailing whitespace, specs pass.
- A Lua change needs `/reload` in game. A new file or TOC change needs a full game restart.
- Files in this folder get reset to 777, `chmod 644` before `git add`.

## Decisions

- Stat rows: Req ticked means must have at least min, unticked means ranking only. Picking a stat on an empty row or typing a min into an empty box ticks Req. Row weights are 1, 0.15, 0.05.
- Each slot holds BiS plus up to 2 alternatives in a fixed order. Selecting one never reorders, dragging does.
- Unplanned slots show the equipped item faded. Search pins the equipped item on top so it can be added.
- Drop alerts fire only when there is something to take (loot, roll, quest reward), only for items not owned, and stay until that window closes. Gold toast for BiS, silver for alternatives, one sound.

## Release

- Manual: GitHub Actions, Release workflow, enter the version (`v1.2.0`). It tags `main`, packages with BigWigsMods/packager and uploads to CurseForge project 1884066. Never create the tag by hand, the workflow fails on an existing tag.
- Changelog comes from commit messages since the last tag, so write them for players.
- `.pkgmeta` ignore list keeps docs, screenshots and specs out of the zip.
- The CurseForge summary and description are edited on the website, the API cannot change them.

## Screenshots

- Each file in `screenshots/` stays under 2MB. Downscale with `sips -Z 1400` before adding.
- No character, set, guild or player names. Redact them, the set selector included, before committing.
