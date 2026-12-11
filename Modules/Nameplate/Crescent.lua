--[[-------------------------------------------------------------------------
  SKTools - Hunter range sections on the target's nameplate

  (This file used to draw the range crescent; the sections replace it.)

  Four sections in a row over the top edge of your target's health bar,
  centred, together a little narrower than the bar - where the combo points
  sit for Rogues and Druids:

      Melee   Dead zone   Shoot   Far

  The zone you are in lights up with its name on it: red in melee range (and
  it pulses), green in shoot range, grey in the dead zone and out of range.
  The others stay dark with their names dimmed, so the zone reads by where
  it is and what it says, not by colour alone. Each section has a silver
  frame and a dark outline, like the combo points.

  Only for a Hunter with a bow, gun or crossbow, while there is an
  attackable target. The zone comes from the range detection in
  Modules/HunterBar/RangeBar.lua, unchanged.
---------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local SOLID = "Interface\\Buttons\\WHITE8X8"
local SILVER = { 0.95, 0.96, 1 }
-- top to bottom: a light top and a dark bottom on a texture (flat where the client has no gradients)
local function Grad(tex, c, top, bot, a)
    a = a or 1
    if tex.SetGradient and _G.CreateColor and pcall(tex.SetGradient, tex, "VERTICAL",
        CreateColor(math.min(1, c[1] * bot), math.min(1, c[2] * bot), math.min(1, c[3] * bot), a),
        CreateColor(math.min(1, c[1] * top), math.min(1, c[2] * top), math.min(1, c[3] * top), a)) then
        return
    end
    tex:SetVertexColor(c[1], c[2], c[3], a)
end
local SHARE, GAP = 0.86, 3          -- this much of the bar's width; sections this far apart

ns.CRESCENT_DEFAULTS = {
    enabled = true,
    height  = 11,        -- the sections' height in pixels
    shapes  = true,      -- pulse in melee range
    border  = true,      -- silver frame round each section
    glow    = true,      -- soft glow round the lit section
    edge    = 1.0,       -- dark outline round each section, for bright ground; 0 = off
    smoke   = 0.75,      -- a soft dark smoke behind the row; 0 = off
    colors  = {
        melee = { 0.92, 0.14, 0.12 },
        shoot = { 0.20, 0.85, 0.30 },
        dead  = { 0.45, 0.45, 0.47 },
        far   = { 0.45, 0.45, 0.47 },
    },
}
local SECTIONS = {
    { zone = "MELEE", key = "melee", label = "Melee" },
    { zone = "DEAD",  key = "dead",  label = "Dead zone" },
    { zone = "SHOOT", key = "shoot", label = "Shoot" },
    { zone = "FAR",   key = "far",   label = "Far" },
}
ns.CRESCENT_COLOR_KEYS = {
    { "shoot", "Shoot range" },
    { "melee", "Melee range" },
    { "dead",  "Dead zone" },
    { "far",   "Out of range" },
}

local function DeepFill(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            DeepFill(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-- a smoke as wide as you like and even along its length: the soft round smoke cut in three, its left
-- and right halves as the ends and its middle column stretched between them (one stretched picture is
-- strongest in the middle and fades along its length)
local function NewSmoke(owner, layer)
    local sm = { owner = owner }
    for i, k in ipairs({ "l", "m", "r" }) do
        local t = owner:CreateTexture(nil, layer or "BACKGROUND")
        t:SetTexture(ns.MEDIA .. "Smoke")
        t:SetVertexColor(0, 0, 0, 1)
        t:SetTexCoord(({ 0, 0.49, 0.5 })[i], ({ 0.5, 0.51, 1 })[i], 0, 1)
        t:Hide()
        sm[k] = t
    end
    function sm:Place(w, h, alpha)
        local cap = math.min(h * 0.8, w / 2)
        local mid = math.max(0, w - 2 * cap)
        local L, M, R = self.l, self.m, self.r
        for _, t in ipairs({ L, M, R }) do t:ClearAllPoints(); t:SetAlpha(alpha); t:SetShown(alpha > 0) end
        M:SetSize(math.max(0.01, mid), h); M:SetPoint("CENTER", self.owner, "CENTER", 0, 0)
        L:SetSize(cap, h); L:SetPoint("RIGHT", M, "LEFT", 0, 0)
        R:SetSize(cap, h); R:SetPoint("LEFT", M, "RIGHT", 0, 0)
        if mid <= 0 then M:Hide() end
    end
    function sm:Hide() self.l:Hide(); self.m:Hide(); self.r:Hide() end
    function sm:IsShown() return self.m:IsShown() or self.l:IsShown() end
    return sm
end

local db
local holder, parts, pulse
local previewing = false
local cachePlate, cacheAnchor, cacheHow, cacheAge = nil, nil, nil, 0
local eligible, eligibleAge = false, -100
local state = "not run yet"       -- for /skt range crescent debug
local placedKey

local function Build()
    holder = CreateFrame("Frame", "SKToolsRangeSections", UIParent)
    holder:SetSize(1, 1)
    holder:EnableMouse(false)
    holder:Hide()
    holder.smoke = NewSmoke(holder)
    parts = {}
    for i, sec in ipairs(SECTIONS) do
        local p = { sec = sec }
        p.glow = holder:CreateTexture(nil, "BACKGROUND")
        p.glow:SetTexture(ns.MEDIA .. "Glow")
        p.glow:SetBlendMode("ADD")
        p.edge = holder:CreateTexture(nil, "BORDER", nil, 0); p.edge:SetTexture(SOLID)
        p.frame = holder:CreateTexture(nil, "BORDER", nil, 1); p.frame:SetTexture(SOLID)
        p.bg = holder:CreateTexture(nil, "ARTWORK", nil, 0); p.bg:SetTexture(SOLID)
        p.fill = holder:CreateTexture(nil, "ARTWORK", nil, 1); p.fill:SetTexture(SOLID)
        p.text = holder:CreateFontString(nil, "OVERLAY")
        p.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 8, "OUTLINE")
        p.text:SetText(sec.label)
        parts[i] = p
    end
    -- the melee section pulses (its fill and glow)
    pulse = { t = 0 }
end

-- the sections laid out along a bar `w` wide
local function Place(w)
    local h = db.height or 11
    local total = math.max(80, w * SHARE)
    local sw = (total - (#SECTIONS - 1) * GAP) / #SECTIONS
    holder.smoke:Place(total + h * 4, h * 4.5, db.smoke or 0.75)
    for i, p in ipairs(parts) do
        local x = -total / 2 + sw / 2 + (i - 1) * (sw + GAP)
        local function Put(t, ww, hh)
            t:ClearAllPoints(); t:SetSize(ww, hh); t:SetPoint("CENTER", holder, "CENTER", x, 0)
        end
        Put(p.edge, sw + 4, h + 4); Put(p.frame, sw + 2, h + 2); Put(p.bg, sw, h); Put(p.fill, sw, h)
        Put(p.glow, sw + h * 2, h * 2.8)
        p.text:ClearAllPoints(); p.text:SetPoint("CENTER", holder, "CENTER", x, 0)
        p.text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", math.max(7, math.floor(h * 0.72 + 0.5)), "OUTLINE")
        p.text:SetWidth(sw - 2)
    end
end

local function Paint(zone)
    for _, p in ipairs(parts) do
        local lit = p.sec.zone == zone
        local c = db.colors[p.sec.key] or ns.CRESCENT_DEFAULTS.colors[p.sec.key]
        -- the same look as the combo points: black outline, a silver frame shaded top to bottom,
        -- the lit colour bright at the top and deep at the bottom
        p.edge:SetVertexColor(0, 0, 0, db.edge or 1)
        p.edge:SetShown((db.edge or 0) > 0)
        Grad(p.frame, SILVER, 1.05, 0.55)
        p.frame:SetShown(db.border ~= false)
        Grad(p.bg, { 0.16, 0.16, 0.18 }, 1, 0.3)
        Grad(p.fill, c, 1.25, 0.55)
        p.fill:SetShown(lit)
        p.glow:SetVertexColor(c[1], c[2], c[3], 0.5)
        p.glow:SetShown(lit and db.glow ~= false and (p.sec.key == "melee" or p.sec.key == "shoot"))
        p.text:SetTextColor(lit and 1 or 0.55, lit and 1 or 0.55, lit and 1 or 0.55, 1)
    end
    -- the pulse runs on its own beat (see the driver); steady otherwise
    pulse.on = db.shapes ~= false and zone == "MELEE"
    if not pulse.on then
        for _, p in ipairs(parts) do p.fill:SetAlpha(1); p.glow:SetAlpha(1) end
    end
end

local function Hide(why)
    state = why
    pulse.on = false
    if holder:IsShown() then holder:Hide() end
end

local function Update()
    if not holder or not db then return end
    if not db.enabled then return Hide("turned off in settings") end
    local RB = ns.RangeBar
    if not RB then return Hide("range detection not loaded") end

    local zone
    if previewing then
        zone = "SHOOT"
        -- the preview only on an enemy: friendly players and NPCs keep Blizzard's own plate
        if ns.FriendlyTarget() then return Hide("preview: the target is friendly") end
    else
        -- Hunter with a bow; checked once a second, not every frame
        local now = GetTime()
        if now - eligibleAge > 1 then eligible, eligibleAge = RB.HasBow(), now end
        if not eligible then return Hide("needs a Hunter with a bow equipped") end
        if not RB.ShouldShow("target") then return Hide("no attackable target") end
        zone = RB.Zone("target")
    end

    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit
        and select(2, pcall(C_NamePlate.GetNamePlateForUnit, "target"))
    if type(plate) ~= "table" or (plate.IsForbidden and plate:IsForbidden()) then
        return Hide("zone " .. tostring(zone) .. ", but the target has no nameplate")
    end

    -- our plate's bar, or Blizzard's health bar; looked up once a second
    if plate ~= cachePlate or GetTime() - cacheAge > 1 or (cacheHow == "sktools") ~= (ns.Plates and ns.Plates.Frame(plate) ~= nil) then
        if ns.Plates and ns.Plates.Frame(plate) then
            cacheAnchor, cacheHow = ns.Plates.Frame(plate), "sktools"
        else
            cacheAnchor, cacheHow = ns.Combo.HealthBar(plate), "health bar"
        end
        cachePlate, cacheAge = plate, GetTime()
    end
    if not cacheAnchor then return Hide("zone " .. tostring(zone) .. ", but no health bar found on the plate") end
    local w = (cacheAnchor.GetWidth and cacheAnchor:GetWidth()) or 200
    -- above everything on the bar: on our plate from the bar frame's own level and strata (the plate's
    -- level moves about; the bar's frames do not follow it)
    local ours = cacheHow == "sktools"
    local level = ((ours and cacheAnchor:GetFrameLevel()) or plate:GetFrameLevel() or 1) + 30
    local strata = (ours and cacheAnchor:GetFrameStrata()) or plate:GetFrameStrata() or "MEDIUM"
    local key = table.concat({ tostring(cacheAnchor), tostring(plate), w, db.height or 11, level, strata, db.smoke or 0.75 }, "|")
    if key ~= placedKey then
        placedKey = key
        holder:SetParent(cacheHow == "sktools" and cacheAnchor or plate)
        holder:SetFrameStrata(strata)
        holder:SetFrameLevel(level)
        holder:ClearAllPoints()
        -- 30% of the sections' height over the bar, the rest above it
        holder:SetPoint("CENTER", cacheAnchor, "TOP", 0, (db.height or 11) * (0.5 - (ns.CLASSBAR_OVER or 0.3)))
        Place(w)
    end
    Paint(zone)
    holder:Show()
    state = "showing " .. tostring(zone) .. " on " .. tostring(cacheHow)
end

local driver = CreateFrame("Frame")
local acc = 0
driver:SetScript("OnUpdate", function(_, elapsed)
    -- the melee pulse: fill and glow fade to a third and back, 0.8 s a beat
    if pulse and pulse.on then
        pulse.t = pulse.t + elapsed
        local a = 0.35 + 0.65 * (0.5 + 0.5 * math.cos(pulse.t * math.pi / 0.4))
        local p = parts[1]
        p.fill:SetAlpha(a); p.glow:SetAlpha(a)
    end
    acc = acc + elapsed
    if acc < 0.05 then return end       -- the same pace the range bar ran at
    acc = 0
    Update()
end)
driver:Hide()

driver:RegisterEvent("PLAYER_LOGIN")
pcall(driver.RegisterEvent, driver, "PLAYER_TARGET_CHANGED")
pcall(driver.RegisterEvent, driver, "PLAYER_EQUIPMENT_CHANGED")
driver:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- kept inside the range settings, next to the tint and the combo points
        local root = ns.InitDB().range
        root.crescent = root.crescent or {}
        -- the crescent's own settings are no use to the sections
        for _, k in ipairs({ "size", "x", "y", "dome", "moveCC" }) do root.crescent[k] = nil end
        DeepFill(root.crescent, ns.CRESCENT_DEFAULTS)
        db = root.crescent
        Build()
        driver:Show()
    end
    cachePlate, placedKey = nil, nil
    eligibleAge = -100
    Update()
end)

-- how far above the bar's top edge the class bar reaches (combo points, or these sections), for
-- the classes that have one; the debuff row sits above it (Plates.lua)
-- how much of the class bar (combo points, range sections) lies over the health bar
ns.CLASSBAR_OVER = 0.3

function ns.ClassBarReach()
    local _, class = UnitClass("player")
    if class == "HUNTER" then
        if not (db and db.enabled) then return 0 end
        return (db.height or 11) * (1 - ns.CLASSBAR_OVER) + 2
    end
    if class == "ROGUE" or class == "DRUID" then
        local k = ns.Combo and ns.Combo.Settings and ns.Combo.Settings()
        if not (k and k.enabled) then return 0 end
        local _, _, ph = ns.Combo.Row(k.size)
        return ph * (1 - ns.CLASSBAR_OVER) + 2
    end
    return 0
end

ns.Crescent = {
    ReleaseCC = function() end,     -- (the crescent moved Blizzard's CC icon; the sections leave it be)
    Settings = function() return db end,
    Refresh = function() placedKey = nil; Update(); if ns.Plates and ns.Plates.Refresh then ns.Plates.Refresh() end end,
    Reset = function()
        local root = ns.InitDB().range
        root.crescent = {}
        DeepFill(root.crescent, ns.CRESCENT_DEFAULTS)
        db = root.crescent
        placedKey = nil
        Update()
    end,
    -- show it on the target while the settings are open, on any class (shoot range lit)
    Preview = function(on) previewing = on and true or false; Update() end,
    Sections = function() return parts end,
    Share = SHARE, Gap = GAP,
    Debug = function(print)
        print(("range sections: enabled=%s, %s"):format(tostring(db and db.enabled), state))
    end,
}

-- timed by /skt cpu
ns.Profile("Hunter range sections", driver)
