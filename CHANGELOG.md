# Changelog

## v0.2.0 — 2026-12-01
- New: menus, buttons and chat messages in German on a German client; every other language shows English. The texts sit in `Locales.lua`, so another language is one more block there.
- New: debuffs are found by spell ID, so they work in every language; `/np debuffs` marks in red any ID whose name differs.
- New: every class. Hunters: Hunter's Mark (Serpent Sting off by default). Druids: Faerie Fire and Demoralizing Roar (Moonfire, Insect Swarm off). Priests: Shadow Word: Pain (Vampiric Embrace off). Warlocks: Corruption and Curse of Agony (Immolate, Curse of the Elements off). Off by default: shaman Flame Shock, paladin Judgement, rogue Expose Armor, mage Fire Vulnerability (Scorch stacks). Tested in the game on Warrior, Hunter and Shaman only so far; please report anything odd on the other classes.

## v0.1.1 — 2026-12-01
- Fixed: no Lua error when the game still hides a debuff on your target just as a fight ends.
- Fixed: code comments cleaned up; nothing changes in the game.

## v0.1.0 — 2026-11-30
- Skips spells the game hides in combat; the unused combat-log code is gone.
- For WoW Forever only: the TOC lists Interface 16001 (Classic Era's 11509 is gone).
- Fixed: a Lua error in combat when the game hides your target's identity ("cannot be indexed with secret keys").
- By default only on elites, bosses and players (a switch turns it on for every enemy).
- Every Neutze add-on now sits in one group and one category (**Neutze's**) in the AddOns list.
- First release as its own add-on (before, part of the Neutze's Pantry download).
- In combat the target is no longer read (the game does not expose its debuffs then and complained): the glow follows your own Thunder Clap, Sunder Armor and Demoralizing Shout. `/np debuffs` shows what it tracks.
- Debuffs: when the client hides your target's debuffs in combat, it follows your own Thunder Clap, Sunder Armor (stacks) and Demoralizing Shout per target instead: from the combat log where the client gives it, else from your casts on the target, with the debuff's time learned out of combat.
- New add-on **Neutze's Debuffs** (warriors, needs Glow): Thunder Clap, Sunder Armor (until 5 stacks, adjustable) and Demoralizing Shout glow golden when your enemy target doesn't have them. If the client hides the target's debuffs in combat, it says so once in chat.
