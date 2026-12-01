-- Neutze's Debuffs: with Neutze's Glow, the debuffs you keep on your target glow golden on your bar when your hostile
-- target doesn't have them. Warriors: Thunder Clap, Sunder Armor (fewer than the stacks you set, default 5) and
-- Demoralizing Shout; every other class has its own list below (CLASSES), the less common ones off by default.
-- Only spells you know, only on a living enemy you can attack. Settings for all characters: NeutzePantryDB.debuffs.
-- The Forever client can hide auras from add-ons in combat. Then it tracks your own casts instead: the combat log
-- (applied, refreshed, removed, missed) where the client allows it, else your successful casts on the target, each
-- with the debuff's time (learned from what the target showed out of combat), per target. Others' Thunder Clap or
-- Sunder Armor can't be seen that way.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Debuffs", 2) then return end
local G = BF.Glow
if not (G and G.buffChecks) then return end
local GetSpellInfo = BF.API.GetSpellInfo
local P = BF.Printer("Neutze's Debuffs")
local _, ns = ...
local L = ns.L

-- Per class: the debuffs you keep on your target. dur = its time in seconds until one is seen on a target; aoe = it
-- lands on everyone around you (the mouseover too); off = its box starts off. spell: the English name; id: the spell
-- ID, which gives the name in the game's language (auraId: the debuff's own, where it has another name). A spell
-- this character doesn't know never glows.
local CLASSES = {
  WARRIOR = {
    { key = "tclap",  spell = "Thunder Clap", id = 6343,        aura = "thunder clap", dur = 14, aoe = true },
    { key = "sunder", spell = "Sunder Armor", id = 7386,        aura = "sunder armor", dur = 30, stacks = true },
    { key = "demo",   spell = "Demoralizing Shout", id = 1160,  aura = "demoralizing shout", dur = 30, aoe = true },
  },
  HUNTER = {
    { key = "mark",    spell = "Hunter's Mark", id = 1130,  aura = "hunter's mark", dur = 120 },
    { key = "serpent", spell = "Serpent Sting", id = 1978,  aura = "serpent sting", dur = 15, off = true },
  },
  SHAMAN = {
    { key = "flameshock", spell = "Flame Shock", id = 8050, aura = "flame shock", dur = 12, off = true },
  },
  DRUID = {
    { key = "faerie",  spell = "Faerie Fire", id = 770,       aura = "faerie fire", dur = 40 },
    { key = "roar",    spell = "Demoralizing Roar", id = 99, aura = "demoralizing roar", dur = 30, aoe = true },
    { key = "moonfire", spell = "Moonfire", id = 8921,         aura = "moonfire", dur = 12, off = true },
    { key = "swarm",   spell = "Insect Swarm", id = 5570,      aura = "insect swarm", dur = 12, off = true },
  },
  PRIEST = {
    { key = "swp",     spell = "Shadow Word: Pain", id = 589, aura = "shadow word: pain", dur = 18 },
    { key = "vamp",    spell = "Vampiric Embrace", id = 15286,  aura = "vampiric embrace", dur = 60, off = true },
  },
  WARLOCK = {
    { key = "corruption", spell = "Corruption", id = 172,       aura = "corruption", dur = 18 },
    { key = "agony",      spell = "Curse of Agony", id = 980,   aura = "curse of agony", dur = 24 },
    { key = "immolate",   spell = "Immolate", id = 348,         aura = "immolate", dur = 15, off = true },
    { key = "elements",   spell = "Curse of the Elements", id = 1490, aura = "curse of the elements", dur = 300, off = true },
  },
  PALADIN = {
    { key = "judge",   spell = "Judgement", id = 20271,         aura = "judgement of", dur = 10, off = true },
  },
  ROGUE = {
    { key = "expose",  spell = "Expose Armor", id = 8647,      aura = "expose armor", dur = 30, off = true },
  },
  MAGE = {
    { key = "scorch",  spell = "Scorch", id = 2948,            aura = "fire vulnerability", auraId = 22959, dur = 30, stacks = true, off = true },
  },
}
local LIST = CLASSES[select(2, UnitClass("player"))]
if not LIST then return end
-- An English client keeps the English names, so a wrong ID can never break it there; /np debuffs shows where the
-- ID gives another name.
local ENGLISH = GetLocale() == "enUS" or GetLocale() == "enGB"
local function IdName(sp, id)
  local ok, n = pcall(GetSpellInfo, id or sp.id)
  return ok and type(n) == "string" and n ~= "" and n or nil
end
for _, sp in ipairs(LIST) do
  sp.name = (not ENGLISH and IdName(sp)) or sp.spell
  if not ENGLISH then   -- the debuff's name in the game's language: the aura's own ID, else the spell's name
    sp.aura = ((sp.auraId and IdName(sp, sp.auraId)) or sp.name):lower()
  end
end

local function DB()
  NeutzePantryDB = NeutzePantryDB or {}
  local d = NeutzePantryDB.debuffs
  if not d then d = { stacks = 5 }; NeutzePantryDB.debuffs = d end
  for _, sp in ipairs(LIST) do if d[sp.key] == nil then d[sp.key] = not sp.off end end
  return d
end

-- Debuffs on the target: name (lower case) -> stacks. nil when the client won't show them.
local function TargetDebuffs()
  local out = {}
  for i = 1, 40 do
    local name, count
    if UnitDebuff then
      local n, _, c = UnitDebuff("target", i)
      name, count = n, c
    elseif C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex then
      local a = C_UnitAuras.GetDebuffDataByIndex("target", i)
      if a then name, count = a.name, a.applications end
    end
    if not name then break end
    local k = tostring(name):lower()            -- a hidden ("secret") value errors here, caught below
    out[k] = math.max(out[k] or 0, (count and count > 0) and count or 1)
  end
  return out
end

-- ---------- our own record, for when the client hides the target's debuffs ----------
-- mine[guid][key] = { exp = GetTime() when it runs out, n = stacks }. dur[key]: the time seen on a target (account-wide).
local mine = {}
local byName, byKey = {}, {}
for _, sp in ipairs(LIST) do byName[sp.name] = sp; byKey[sp.key] = sp end
local function Dur(key)
  local d = DB()
  d.dur = d.dur or {}
  return d.dur[key] or (byKey[key] and byKey[key].dur) or 30
end
-- In combat the client can hand out the target's GUID as a hidden ("secret") value, and using that as a table key
-- errors ("cannot be indexed with secret keys", hundreds of BugSack entries). Then the current target is kept under
-- one fixed key instead, cleared when you change target.
local SECRET = "secret-target"
local probe = {}
local function Key(guid)
  if issecretvalue and issecretvalue(guid) then return SECRET end
  local ok, k = pcall(function()                      -- even comparing a hidden value can error: all inside pcall
    if guid == nil then return nil end
    probe[guid] = true; probe[guid] = nil
    return guid
  end)
  if not ok then return SECRET end
  return k
end
local function Applied(guid, sp, stack)
  guid = Key(guid)
  if not guid then return end
  mine[guid] = mine[guid] or {}
  local e = mine[guid][sp.key] or { n = 0 }
  if GetTime() > (e.exp or 0) then e.n = 0 end
  e.exp = GetTime() + Dur(sp.key)
  e.n = stack or (sp.stacks and math.min(5, e.n + 1)) or 1
  mine[guid][sp.key] = e
  C_Timer.After(Dur(sp.key) + 0.1, function() G.Refresh() end)   -- glow again the moment it runs out
end
local function Removed(guid, sp) guid = Key(guid); if guid and mine[guid] then mine[guid][sp.key] = nil end end

-- In combat the game does not expose the target's debuffs to add-ons, and trying makes it complain ("not exposed").
-- So in combat the target is never read: the glow follows your own casts on it (below).
-- Out of combat the target is read normally, and how long each debuff lasts is learned from it.
-- Worth it: by default only elites, bosses and players (Sunder x5 on every wolf is noise).
-- d.targets = "all" glows on any enemy.
local function Worth(d)
  if d.targets == "all" or UnitIsPlayer("target") then return true end
  if UnitLevel("target") == -1 then return true end
  local c = UnitClassification and UnitClassification("target")
  return c == "elite" or c == "rareelite" or c == "worldboss"
end
local function Check()
  local d, keys = DB(), {}
  if not UnitExists("target") or UnitIsDeadOrGhost("target") or not UnitCanAttack("player", "target") then return keys end
  if not Worth(d) then return keys end
  local guid = Key(UnitGUID("target"))
  local deb
  if not InCombatLockdown() then
    local ok, got = pcall(TargetDebuffs)
    if ok and got then
      deb = got
      d.dur = d.dur or {}
      pcall(function()                       -- the game can still hide a debuff just as a fight ends
        for i = 1, 40 do
          local a = C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex and C_UnitAuras.GetDebuffDataByIndex("target", i)
          if not a then break end
          local sp = byName[a.name]
          if sp and a.duration and a.duration > 0 and (a.sourceUnit == "player" or a.isFromPlayerOrPlayerPet) then
            d.dur[sp.key] = a.duration
          end
        end
      end)
    end
  end
  if not deb then                                        -- in combat (or unreadable): our own record of this target
    deb = {}
    local m = guid and mine[guid]
    for _, sp in ipairs(LIST) do
      local e = m and m[sp.key]
      if e and GetTime() < e.exp then deb[sp.aura] = e.n end
    end
  end
  for _, s in ipairs(LIST) do
    if d[s.key] and GetSpellInfo(s.name) then
      local have = deb[s.aura] or 0
      if have == 0 or (s.stacks and have < (d.stacks or 5)) then keys[#keys + 1] = "spell:" .. s.aura end
    end
  end
  return keys
end
BF.DebuffsCheck = Check

-- Your casts: the spell you cast on your target. No COMBAT_LOG_EVENT_UNFILTERED: Forever forbids it for add-ons
-- (even inside pcall it reports an error).
local clog = CreateFrame("Frame")
clog:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
clog:RegisterEvent("PLAYER_REGEN_ENABLED")
clog:SetScript("OnEvent", function(_, e, unit, _, spellID)
  if e == "PLAYER_REGEN_ENABLED" then wipe(mine); return end          -- a new fight starts clean
  if unit ~= "player" or BF.Secret(spellID) then return end
  local name = spellID and GetSpellInfo(spellID)
  local sp = not BF.Secret(name) and name and byName[name]
  if not sp then return end
  Applied(UnitGUID("target"), sp)
  if sp.aoe then                                         -- hits everyone around you: the mouseover too
    local mo = UnitExists("mouseover") and UnitCanAttack("player", "mouseover") and Key(UnitGUID("mouseover"))
    if mo and mo ~= SECRET then Applied(mo, sp) end   -- a hidden mouseover GUID would land on the target's record
  end
  G.Refresh()
end)
table.insert(G.buffChecks, Check)
if G.AddSwitch then
  for i, sp in ipairs(LIST) do
    G.AddSwitch({ label = sp.name, group = "class", order = 30 + i,
      get = function() return DB()[sp.key] end, set = function(v) DB()[sp.key] = v end })
  end
end

-- Glow only refreshes on your own auras; refresh on the target's too.
local ev, queued = CreateFrame("Frame"), false
ev:RegisterEvent("PLAYER_TARGET_CHANGED"); ev:RegisterEvent("UNIT_AURA")
ev:SetScript("OnEvent", function(_, e, unit)
  if e == "UNIT_AURA" and unit ~= "target" then return end
  if e == "PLAYER_TARGET_CHANGED" then mine[SECRET] = nil end   -- the fixed key belonged to the old target
  if queued then return end
  queued = true
  C_Timer.After(0.2, function() queued = false; G.Refresh() end)
end)

-- /np debuffs: what Debuffs thinks right now
BF.commands = BF.commands or {}
BF.commands.debuffs = function()
  local guid = Key(UnitGUID("target"))
  P((InCombatLockdown() and L["Debuffs: target %s, in combat (following your own casts)"] or L["Debuffs: target %s, out of combat (reading the target)"]):format(UnitName("target") or L["none"]))
  local m = guid and mine[guid] or {}
  for _, sp in ipairs(LIST) do
    local e = m[sp.key]
    local idName = IdName(sp)
    local check = (idName and idName ~= sp.name) and (" |cffff5555(" .. sp.id .. " is " .. idName .. ")|r") or ""
    P(string.format("  %s: %s, known %s, glow %s%s", sp.name, e and GetTime() < e.exp and string.format("%d stack(s), %.0fs left", e.n, e.exp - GetTime()) or "not recorded",
      GetSpellInfo(sp.name) and "yes" or "no", DB()[sp.key] and "on" or "off", check))
  end
  local keys = Check()
  P(L["  glowing now: %s"]:format(#keys > 0 and table.concat(keys, ", ") or L["nothing"]))
end

-- ---------- options page ----------
local SEC = { group = "selfbuffs", display = 9, order = 99, page = L["Debuffs"], title = L["Debuffs on your target"] }
SEC.custom = function(p, h)
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText(L["Glow golden on the spell (on your bar or in a macro of yours) when your enemy target doesn't have it:"])
  local prev = intro
  for _, s in ipairs(LIST) do
    local cb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    cb:SetSize(24, 24); cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == intro and -6 or -2)
    if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
    cb:SetChecked(d[s.key])
    cb:SetScript("OnClick", function(self) d[s.key] = self:GetChecked() and true or false; G.Refresh() end)
    local fs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(s.stacks and L["%s: until it has"]:format(s.name) or s.name)
    if BF.Native then BF.Native(cb, fs) end
    if s.stacks then
      local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
      box:SetSize(24, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(1)
      box:SetPoint("LEFT", fs, "RIGHT", 8, 0); box:SetText(tostring(d.stacks))
      local function apply(e) local n = tonumber(e:GetText()); if n and n >= 1 then d.stacks = math.min(n, 5) end; e:SetText(tostring(d.stacks)); G.Refresh() end
      box:SetScript("OnEnterPressed", function(e) apply(e); e:ClearFocus() end)
      box:SetScript("OnEditFocusLost", apply)
      local m = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      m:SetPoint("LEFT", box, "RIGHT", 4, 0); m:SetText(L["stacks"])
    end
    prev = cb
  end
  local ecb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
  ecb:SetSize(24, 24); ecb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -8)
  if type(ecb.text) == "table" and ecb.text.SetText then ecb.text:SetText("") end
  ecb:SetChecked(d.targets ~= "all")
  ecb:SetScript("OnClick", function(self) d.targets = self:GetChecked() and "elite" or "all"; G.Refresh() end)
  local efs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  efs:SetPoint("LEFT", ecb, "RIGHT", 2, 0); efs:SetText(L["Only on elites, bosses and players (off: on every enemy)"])
  if BF.Native then BF.Native(ecb, efs) end
  prev = ecb
  SEC.height = 60 + #LIST * 26
  return prev
end
BF.RegisterSection(SEC)
