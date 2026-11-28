# Changelog

## v0.1.0 — 2026-11-28
- First release as its own add-on (before, part of the Neutze's Pantry download).
- In combat the target is no longer read (the game does not expose its debuffs then and complained): the glow follows your own Thunder Clap, Sunder Armor and Demoralizing Shout. `/np debuffs` shows what it tracks.
- Debuffs: when the client hides your target's debuffs in combat, it follows your own Thunder Clap, Sunder Armor (stacks) and Demoralizing Shout per target instead: from the combat log where the client gives it, else from your casts on the target, with the debuff's time learned out of combat.
- New add-on **Neutze's Debuffs** (warriors, needs Glow): Thunder Clap, Sunder Armor (until 5 stacks, adjustable) and Demoralizing Shout glow golden when your enemy target doesn't have them. If the client hides the target's debuffs in combat, it says so once in chat.
