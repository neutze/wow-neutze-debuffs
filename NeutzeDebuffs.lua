-- Neutze's Debuffs (warriors): with Neutze's Glow, Thunder Clap, Sunder Armor and Demoralizing Shout glow golden on
-- your bar when your hostile target doesn't have that debuff (Sunder Armor: fewer than the stacks you set, default 5).
-- Only spells you know, only on a living enemy you can attack. Settings for all characters: NeutzePantryDB.debuffs.
-- The Forever client can hide auras from add-ons in combat. Then it tracks your own casts instead: the combat log
-- (applied, refreshed, removed, missed) where the client allows it, else your successful casts on the target, each
-- with the debuff's time (learned from what the target showed out of combat), per target. Others' Thunder Clap or
-- Sunder Armor can't be seen that way.
local BF = NeutzePantry
if not BF or not BF.Needs or not BF.Needs("Neutze's Debuffs", 2) then return end
if select(2, UnitClass("player")) ~= "WARRIOR" then return end
local G = BF.Glow
if not (G and G.buffChecks) then return end
local GetSpellInfo = BF.API.GetSpellInfo
local P = BF.Print

local LIST = {
  { key = "tclap",  spell = "Thunder Clap",        aura = "thunder clap" },
  { key = "sunder", spell = "Sunder Armor",        aura = "sunder armor", stacks = true },
  { key = "demo",   spell = "Demoralizing Shout",  aura = "demoralizing shout" },
}

local function DB()
  NeutzePantryDB = NeutzePantryDB or {}
  local d = NeutzePantryDB.debuffs
  if not d then d = { tclap = true, sunder = true, demo = true, stacks = 5 }; NeutzePantryDB.debuffs = d end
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
local DEFAULT_DUR = { tclap = 14, sunder = 30, demo = 30 }
local function Dur(key)
  local d = DB()
  d.dur = d.dur or {}
  return d.dur[key] or DEFAULT_DUR[key]
end
local byName = {}
for _, sp in ipairs(LIST) do byName[sp.spell] = sp end
-- In combat the client can hand out the target's GUID as a hidden ("secret") value, and using that as a table key
-- errors ("cannot be indexed with secret keys", BugSack x311 on 2026-11-30). Then the current target is kept under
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

-- In combat the game does not expose the target's debuffs to add-ons, and trying makes it complain ("not exposed",
-- Johannes 2026-11-28). So in combat the target is never read: the glow follows your own casts on it (below).
-- Out of combat the target is read normally, and how long each debuff lasts is learned from it.
-- Worth it: by default only elites, bosses and players (review 2026-11-29: Sunder x5 on every wolf is noise).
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
      for i = 1, 40 do
        local a = C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex and C_UnitAuras.GetDebuffDataByIndex("target", i)
        if not a then break end
        local sp = byName[a.name]
        if sp and a.duration and a.duration > 0 and (a.sourceUnit == "player" or a.isFromPlayerOrPlayerPet) then
          d.dur[sp.key] = a.duration
        end
      end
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
    if d[s.key] and GetSpellInfo(s.spell) then
      local have = deb[s.aura] or 0
      if have == 0 or (s.stacks and have < (d.stacks or 5)) then keys[#keys + 1] = "spell:" .. s.spell:lower() end
    end
  end
  return keys
end
BF.DebuffsCheck = Check

-- Your casts: the combat log where the client gives it, else the spell you cast on your target.
local clog = CreateFrame("Frame")
local logWorks = false
-- No COMBAT_LOG_EVENT_UNFILTERED: Forever forbids it for add-ons (even inside pcall it reports an error).
clog:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
clog:RegisterEvent("PLAYER_REGEN_ENABLED")
clog:SetScript("OnEvent", function(_, e, unit, _, spellID)
  if e == "PLAYER_REGEN_ENABLED" then wipe(mine); return end          -- a new fight starts clean
  if e == "UNIT_SPELLCAST_SUCCEEDED" then
    if unit ~= "player" then return end
    local name = spellID and GetSpellInfo(spellID)
    local sp = name and byName[name]
    if not sp or (logWorks and sp.stacks) then return end
    Applied(UnitGUID("target"), sp)
    if sp.key == "tclap" or sp.key == "demo" then          -- hits everyone around you: the mouseover too
      local mo = UnitExists("mouseover") and UnitCanAttack("player", "mouseover") and Key(UnitGUID("mouseover"))
      if mo and mo ~= SECRET then Applied(mo, sp) end   -- a hidden mouseover GUID would land on the target's record
    end
    G.Refresh()
    return
  end
  if not CombatLogGetCurrentEventInfo then return end
  local handled = pcall(function()                  -- the client may hand add-ons hidden values: then stop using it
    local _, sub, _, src, _, _, _, dst, _, _, _, _, spell, _, _, amount = CombatLogGetCurrentEventInfo()
    dst = Key(dst)
    if sub == "UNIT_DIED" then if dst then mine[dst] = nil end; logWorks = true; return end
    if src ~= UnitGUID("player") then return end
    logWorks = true
    local sp = byName[spell]
    if not sp then return end
    if sub == "SPELL_AURA_APPLIED" or sub == "SPELL_AURA_REFRESH" then
      Applied(dst, sp, sp.stacks and (mine[dst] and mine[dst][sp.key] and mine[dst][sp.key].n or 1) or 1)
    elseif sub == "SPELL_AURA_APPLIED_DOSE" then Applied(dst, sp, type(amount) == "number" and amount or nil)
    elseif sub == "SPELL_AURA_REMOVED" then Removed(dst, sp)
    else return end
    G.Refresh()
  end)
  if not handled then logWorks = false; clog:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED") end
end)
table.insert(G.buffChecks, Check)
if G.AddSwitch then
  for i, sp in ipairs(LIST) do
    G.AddSwitch({ label = sp.spell, group = "class", order = 30 + i,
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
  P("Debuffs: target " .. (UnitName("target") or "none") .. (InCombatLockdown() and ", in combat (following your own casts)" or ", out of combat (reading the target)")
    .. (logWorks and ", combat log in use" or ", using your casts"))
  local m = guid and mine[guid] or {}
  for _, sp in ipairs(LIST) do
    local e = m[sp.key]
    P(string.format("  %s: %s, known %s, glow %s", sp.spell, e and GetTime() < e.exp and string.format("%d stack(s), %.0fs left", e.n, e.exp - GetTime()) or "not recorded",
      GetSpellInfo(sp.spell) and "yes" or "no", DB()[sp.key] and "on" or "off"))
  end
  local keys = Check()
  P("  glowing now: " .. (#keys > 0 and table.concat(keys, ", ") or "nothing"))
end

-- ---------- options page ----------
local SEC = { group = "selfbuffs", display = 9, order = 99, page = "Debuffs", title = "Debuffs on your target (warriors)" }
SEC.custom = function(p, h)
  local d = DB()
  local intro = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  intro:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -6)
  intro:SetWidth(BF.CONTENT_W()); intro:SetJustifyH("LEFT")
  intro:SetText("Glow golden on the spell (on your bar or in a macro of yours) when your enemy target doesn't have it:")
  local prev = intro
  for _, s in ipairs(LIST) do
    local cb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
    cb:SetSize(24, 24); cb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, prev == intro and -6 or -2)
    if type(cb.text) == "table" and cb.text.SetText then cb.text:SetText("") end
    cb:SetChecked(d[s.key])
    cb:SetScript("OnClick", function(self) d[s.key] = self:GetChecked() and true or false; G.Refresh() end)
    local fs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", cb, "RIGHT", 2, 0); fs:SetText(s.spell .. (s.stacks and ": until it has" or ""))
    if BF.Native then BF.Native(cb, fs) end
    if s.stacks then
      local box = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
      box:SetSize(24, 20); box:SetAutoFocus(false); box:SetNumeric(true); box:SetMaxLetters(1)
      box:SetPoint("LEFT", fs, "RIGHT", 8, 0); box:SetText(tostring(d.stacks))
      local function apply(e) local n = tonumber(e:GetText()); if n and n >= 1 then d.stacks = math.min(n, 5) end; e:SetText(tostring(d.stacks)); G.Refresh() end
      box:SetScript("OnEnterPressed", function(e) apply(e); e:ClearFocus() end)
      box:SetScript("OnEditFocusLost", apply)
      local m = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
      m:SetPoint("LEFT", box, "RIGHT", 4, 0); m:SetText("stacks")
    end
    prev = cb
  end
  local ecb = CreateFrame("CheckButton", nil, p, "UICheckButtonTemplate")
  ecb:SetSize(24, 24); ecb:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -8)
  if type(ecb.text) == "table" and ecb.text.SetText then ecb.text:SetText("") end
  ecb:SetChecked(d.targets ~= "all")
  ecb:SetScript("OnClick", function(self) d.targets = self:GetChecked() and "elite" or "all"; G.Refresh() end)
  local efs = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  efs:SetPoint("LEFT", ecb, "RIGHT", 2, 0); efs:SetText("Only on elites, bosses and players (off: on every enemy)")
  if BF.Native then BF.Native(ecb, efs) end
  prev = ecb
  SEC.height = 60 + #LIST * 26
  return prev
end
BF.RegisterSection(SEC)
