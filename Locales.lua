-- Translations. Every text the player sees is looked up here by its English wording; a language without an entry
-- shows the English text. To add a language, copy the deDE block, change the locale code and translate the right side.
-- Spell names are not here: they come from the game in its own language (by spell ID).
local _, ns = ...
local L = setmetatable({}, { __index = function(_, k) return k end })
ns.L = L

local locale = GetLocale()
if locale == "deDE" then
  L["Debuffs: target %s, in combat (following your own casts)"] = "Debuffs: Ziel %s, im Kampf (folgt deinen eigenen Zaubern)"
  L["Debuffs: target %s, out of combat (reading the target)"] = "Debuffs: Ziel %s, außerhalb des Kampfes (liest das Ziel)"
  L["none"] = "keins"
  L["  glowing now: %s"] = "  leuchtet jetzt: %s"
  L["nothing"] = "nichts"
  L["Debuffs"] = "Debuffs"
  L["Debuffs on your target (warriors)"] = "Debuffs auf deinem Ziel (Krieger)"
  L["Glow golden on the spell (on your bar or in a macro of yours) when your enemy target doesn't have it:"] =
    "Golden auf dem Zauber leuchten (auf deiner Leiste oder in einem eigenen Makro), wenn dein feindliches Ziel ihn nicht hat:"
  L["%s: until it has"] = "%s: bis es hat"
  L["stacks"] = "Stapel"
  L["Only on elites, bosses and players (off: on every enemy)"] = "Nur bei Elite-Gegnern, Bossen und Spielern (aus: bei jedem Gegner)"
end
