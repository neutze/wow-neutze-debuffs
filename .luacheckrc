-- luacheck settings for the Neutze add-ons (the gate of the GitHub Action "Lua check").
-- It fails on Lua syntax errors and on writing a global the suite doesn't own (usually a typo or a missing "local").
-- Reading WoW API globals is allowed: the game defines hundreds of them.
std = "lua51"
max_line_length = false
ignore = {
  "113",        -- reading an undefined global (the WoW API)
  "143",        -- undefined field of a standard library table (WoW adds string, table and math functions)
  "2..", "3..", -- unused variables, arguments and values
  "4..",        -- shadowing
  "5..",        -- empty blocks, "not (x == y)"
  "6..",        -- whitespace
}
globals = {
  -- the suite's own globals and saved variables
  "NeutzePantry", "NeutzePantryDB", "NeutzePantryCharDB",
  "NeutzeCursorDB", "NeutzeCursor_Fix", "NeutzeHush", "NeutzeHushDB",
  "NeutzeCompanion", "NeutzeCompanionDB", "NeutzeStable", "NeutzeStableDB",
  "NeutzeMacros", "NeutzeMacrosCharDB", "NeutzeBestBuysDB", "NeutzeJunkDB", "NeutzeJunk_Free",
  -- slash commands and key bindings
  "SLASH_NEUTZEPANTRY1", "SLASH_NEUTZEPANTRY2", "SLASH_NEUTZEPANTRY3",
  "SLASH_NEUTZECURSOR1", "SLASH_NEUTZEHUSH1", "SLASH_NEUTZEHUSH2",
  "SLASH_NEUTZECOMPANION1", "SLASH_NEUTZECOMPANION2", "SLASH_NEUTZESTABLE1", "SLASH_NEUTZESTABLE2",
  "SLASH_NEUTZEMACROS1", "SLASH_NEUTZEMACROS2",
  "BINDING_HEADER_NEUTZECURSOR", "BINDING_NAME_NEUTZECURSOR_FIX",
  "BINDING_HEADER_NEUTZEJUNK", "BINDING_NAME_NEUTZEJUNK_FREE",
  -- Blizzard tables the add-ons write into
  "SlashCmdList", "StaticPopupDialogs", "UISpecialFrames",
}
