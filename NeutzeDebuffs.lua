-- Neutze's Debuffs (warriors): with Neutze's Glow, Thunder Clap, Sunder Armor and Demoralizing Shout glow golden on
-- your bar when your hostile target doesn't have that debuff (Sunder Armor: fewer than the stacks you set, default 5).
-- Only spells you know, only on a living enemy you can attack. Settings for all characters: NeutzePantryDB.debuffs.
-- The Forever client can hide auras from add-ons in combat. If it does for the target, nothing glows and you get one
-- chat line saying so.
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

local told = false
local function Check()
  local d, keys = DB(), {}
  if not UnitExists("target") or UnitIsDeadOrGhost("target") or not UnitCanAttack("player", "target") then return keys end
  local ok, deb = pcall(TargetDebuffs)
  if not ok or not deb then
    if not told then told = true; P("the game hides your target's debuffs from add-ons right now, so Thunder Clap, Sunder Armor and Demoralizing Shout can't glow.") end
    return keys
  end
  for _, s in ipairs(LIST) do
    if d[s.key] and GetSpellInfo(s.spell) then
      local have = deb[s.aura] or 0
      if have == 0 or (s.stacks and have < (d.stacks or 5)) then keys[#keys + 1] = "spell:" .. s.spell:lower() end
    end
  end
  return keys
end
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
  if queued then return end
  queued = true
  C_Timer.After(0.2, function() queued = false; G.Refresh() end)
end)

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
  SEC.height = 30 + #LIST * 26
  return prev
end
BF.RegisterSection(SEC)
