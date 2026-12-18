# ArgentisWarrior – WoW Forever Edition

**ArgentisWarrior** is the Warrior module of the Argentis addon suite. It builds three prioritized
Tank / Arms / Fury shortcut macros (plus a utility macro) and hands them to secure buttons.

Requires **ArgentisCore 1.13-forever** or newer. Optional: ItemRack.

## Compatibility

- Game: WoW Forever
- Client: WoW Forever (Mainline-family UI, Lua 5.1)
- TOC interface: `16001`
- Addon folder: `ArgentisWarrior`

> Versions up to 2.0 targeted Vanilla 1.12 (Lua 5.0) and cast spells from addon code. That is not
> possible on the Forever client, so 2.1-forever was rebuilt around secure buttons and macros.
> Checked against Blizzard's UI source for the Forever client (build 1.60.1.71427). If the game
> flags the addon as out of date, enable "Load out of date AddOns".

## Installation

1. Download the latest release.
2. Extract `ArgentisWarrior` **and** `ArgentisCore` into `Interface/AddOns/`.
3. Launch the game on a Warrior.

## Usage

Create one macro per shortcut and put it on your action bar (or bind it to the mouse wheel):

| Shortcut | Macro body |
| --- | --- |
| 1 – Tank | `/click ArgentisWarriorTank` |
| 2 – Arms | `/click ArgentisWarriorArms` |
| 3 – Fury | `/click ArgentisWarriorFury` |
| Utility | `/click ArgentisWarriorUtil` |

`/agwar tank|arms|fury|util` prints the generated macro text in chat for reference. `/ag warrior` opens the panel.

> The generated macros are longer than 255 characters, the limit of Blizzard's macro editor, so they only
> work through the secure buttons (`/click ...`); do not paste the printed text into a regular macro.

### Modifiers

| Key | Tank | Arms | Fury | Util |
| --- | --- | --- | --- | --- |
| *(none)* | rotation | rotation | rotation | Battle Shout |
| Ctrl | Intercept (in combat) | Intercept | Intercept | Demoralizing Shout |
| Alt | Heroic Strike | AoE | AoE | Thunder Clap |
| Shift | Taunt | Rend + Heroic Strike | Heroic Strike | Shield Block |

Only spells you already know are written into the macros; they are rebuilt when you learn spells
and after combat ends (secure attributes cannot change during combat).

## What changed from 2.0

Macros cannot read rage, cooldown state, buffs, swing timers or target health, and the Forever
client hides that data from addons in restricted combat. Removed or replaced:

- Rage thresholds (Heroic Strike / Slam) → Heroic Strike on a modifier; Slam is an opt-in toggle.
- Execute HP% slider → Execute simply fires when it is usable.
- Overpower after dodge tracking → Overpower fires when usable.
- Auto Taunt → Shift = Taunt.
- Buff/debuff upkeep (Shield Block, Demoralizing Shout, Battle Shout) → the Util macro.
- ItemRack swaps now follow your stance (Battle = `TH`, Defensive = `WS`, Berserker = `DW`), out of combat.
- `/agwar1`, `/agwar2` and `/agwar3` are deprecated; use `/click` macros instead.
- The Sunder 4/5 alert is kept (read-only).

## Version

Current version: 2.1-forever

## License

This project is licensed under the MIT License.
