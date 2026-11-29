--[[-------------------------------------------------------------------------
  SKTools - Hunter range icon on the target's nameplate (a bow and a sword)

  Left of the level badge on your target's nameplate, in the spot the combo
  points use for Rogues and Druids (and no wider):
      shoot range   a bow, arrow nocked     green
      melee range   a sword                 red (and it pulses)
  In the dead zone and out past shoot range there is nothing. The bow's string
  and the arrow's feathers sit behind the level box; the class-set icons
  (Arcane Shot, Raptor Strike...) sit on top of it.

  Gold trim ("Gold trim"), dome shading, a soft glow in the zone colour and a
  dark outline are each switchable; the pulse in melee too.

  Settings and names keep "crescent" (it was a crescent moon once), so saved
  settings carry over. Blizzard's shared crowd-control icon is moved aside
  while it shows on Blizzard's own plates ("Move CC icons aside").

  The zone itself comes from the range detection in
  Modules/HunterBar/RangeBar.lua, unchanged.
---------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local MEDIA = ns.MEDIA

ns.CRESCENT_DEFAULTS = {
    enabled = true,
    size    = 34,        -- pixels; grows and shrinks around its centre
    x       = 0,         -- offset from the level badge
    y       = 0,
    shapes  = true,      -- pulse in melee range
    border  = true,      -- gold trim (bow tips and grip, crossguard, pommel)
    moveCC  = true,      -- push Blizzard's shared crowd-control icon out beside it
    dome    = true,      -- dark shading at the edges of limbs and blade, full colour along the middle
    glow    = true,      -- soft glow in the zone colour (melee and shoot range)
    edge    = 1.0,       -- dark outline round it, for bright ground; 0 = off
    colors  = {
        melee = { 0.92, 0.14, 0.12 },
        shoot = { 0.20, 0.85, 0.30 },
    },
}
-- range zone (from RangeBar.lua) -> colour key; any other zone hides the crescent
local ZONE_KEY = { MELEE = "melee", SHOOT = "shoot" }
ns.CRESCENT_COLOR_KEYS = {
    { "shoot", "Shoot range" },
    { "melee", "Melee range" },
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

local db
-- Smooth curves: no snapping to the pixel grid (that is what makes round edges jagged) and
-- the smoothest filtering the game offers. Each call is guarded for clients without it.
local function Smooth(tex, name)
    pcall(tex.SetTexture, tex, MEDIA .. name, nil, nil, "TRILINEAR")
    if not tex.GetTexture or tex:GetTexture() == nil then tex:SetTexture(MEDIA .. name) end
    if tex.SetSnapToPixelGrid then pcall(tex.SetSnapToPixelGrid, tex, false) end
    if tex.SetTexelSnappingBias then pcall(tex.SetTexelSnappingBias, tex, 0) end
end

local holder, edge, rim, glow, fill, shade, detail, pulse
-- the art: one canvas for both, 56 x 112 of the mock's units; the level badge's left edge at 38
local ART = {
    SHOOT = "RangeBow",
    MELEE = "RangeSword",
}
local CANVAS_W, CANVAS_H, BADGE_X = 56, 112, 38
local function Unit() return (db and db.size or 34) / 69 end     -- px per unit: size 34 -> the bow 47 px tall
local artNow
local function SetArt(zone)
    local a = ART[zone]
    if not a or artNow == a then return end
    artNow = a
    Smooth(edge, a .. "Edge"); Smooth(rim, a .. "Trim"); Smooth(glow, a .. "Glow")
    Smooth(fill, a); Smooth(shade, a .. "Shade"); Smooth(detail, a .. "Detail")
end
local previewing = false
local cachePlate, cacheAnchor, cacheHow, cacheAge = nil, nil, nil, 0
local eligible, eligibleAge = false, -100
local state = "not run yet"       -- for /skt range crescent debug

local function Build()
    holder = CreateFrame("Frame", "SKToolsCrescent", UIParent)
    holder:SetSize(1, 1)
    holder:EnableMouse(false)
    holder:Hide()

    -- dark outline so it reads over any background
    edge = holder:CreateTexture(nil, "ARTWORK", nil, -1)
    -- the gold trim, on top of everything
    rim = holder:CreateTexture(nil, "ARTWORK", nil, 4)
    -- soft glow in the zone colour, added on top of whatever is behind it
    glow = holder:CreateTexture(nil, "ARTWORK", nil, -2)
    glow:SetBlendMode("ADD")
    -- the zone-coloured limbs / blade, then their dome shading
    fill = holder:CreateTexture(nil, "ARTWORK", nil, 1)
    shade = holder:CreateTexture(nil, "ARTWORK", nil, 2)
    shade:SetVertexColor(0, 0, 0, 1)
    -- string, arrow, leather grips: their own colours
    detail = holder:CreateTexture(nil, "ARTWORK", nil, 3)
    for _, t in ipairs({ edge, glow, fill, shade, detail, rim }) do t:SetAllPoints(holder) end
    artNow = nil
    SetArt("SHOOT")

    pulse = holder:CreateAnimationGroup()
    pulse:SetLooping("BOUNCE")
    local a = pulse:CreateAnimation("Alpha")
    a:SetFromAlpha(1)
    a:SetToAlpha(0.35)
    a:SetDuration(0.4)
    a:SetSmoothing("IN_OUT")
end

-- Blizzard's crowd-control icon: plate.UnitFrame.AurasFrame.CrowdControlListFrame.
-- Blizzard re-anchors it on its own updates, so it is re-applied every tick
-- while the crescent is up, and its own points are kept to hand back.
local CC_GAP = 4
local ccSaved = setmetatable({}, { __mode = "k" })     -- cc frame -> Blizzard's points
local ccHeld, ccSize

local function ReleaseCC()
    local cc = ccHeld
    ccHeld = nil
    local pts = cc and ccSaved[cc]
    ccSaved[cc or 0] = nil
    if not pts then return end
    pcall(function()
        cc:ClearAllPoints()
        for _, p in ipairs(pts) do cc:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    end)
end

local function PushCC(plate)
    local uf = plate.UnitFrame
    local auras = type(uf) == "table" and uf.AurasFrame
    local cc = type(auras) == "table" and auras.CrowdControlListFrame
    if type(cc) ~= "table" then cc = nil end
    if cc ~= ccHeld then ReleaseCC() end
    if not cc then return end
    pcall(function()
        local _, rel = cc:GetPoint(1)
        if rel == holder then
            if ccHeld == cc and ccSize == db.size then return end      -- already placed
        else
            local pts = {}                                             -- Blizzard (re)anchored it: keep those
            for i = 1, cc:GetNumPoints() do
                local a, b, c, x, y = cc:GetPoint(i)
                pts[i] = { a, b, c, x, y }
            end
            ccSaved[cc] = pts
        end
        ccHeld, ccSize = cc, db.size
        cc:ClearAllPoints()
        cc:SetPoint("LEFT", holder, "RIGHT", CC_GAP, 0)
    end)
end

local function Paint(zone)
    local key = ZONE_KEY[zone]
    local c = db.colors[key] or ns.CRESCENT_DEFAULTS.colors[key]
    SetArt(zone)
    shade:SetShown(db.dome ~= false)
    rim:SetShown(db.border ~= false)
    edge:SetVertexColor(0, 0, 0, db.edge or 1)
    edge:SetShown((db.edge or 0) > 0)
    glow:SetVertexColor(c[1], c[2], c[3], 0.5)
    glow:SetShown(db.glow ~= false)
    fill:SetVertexColor(c[1], c[2], c[3], 1)

    if db.shapes and zone == "MELEE" then
        if not pulse:IsPlaying() then pulse:Play() end
    else
        pulse:Stop()
        holder:SetAlpha(1)
    end
end

local function Hide(why)
    state = why
    ReleaseCC()
    if holder:IsShown() then
        pulse:Stop()
        holder:Hide()
    end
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
        if previewing and ns.FriendlyTarget() then
            return Hide("preview: the target is friendly")
        end
    else
        -- Hunter with a bow; checked once a second, not every frame
        local now = GetTime()
        if now - eligibleAge > 1 then eligible, eligibleAge = RB.HasBow(), now end
        if not eligible then return Hide("needs a Hunter with a bow equipped") end
        if not RB.ShouldShow("target") then return Hide("no attackable target") end
        zone = RB.Zone("target")
        if not ZONE_KEY[zone] then return Hide("zone " .. tostring(zone) .. " (nothing: only shoot range (bow) and melee range (sword) show)") end
    end

    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit
        and select(2, pcall(C_NamePlate.GetNamePlateForUnit, "target"))
    if type(plate) ~= "table" or (plate.IsForbidden and plate:IsForbidden()) then
        return Hide("zone " .. tostring(zone) .. ", but the target has no nameplate")
    end

    -- same anchor as the combo points: the level badge, found once a second
    if plate ~= cachePlate or GetTime() - cacheAge > 1 or (cacheHow == "sktools") ~= (ns.Plates and ns.Plates.Frame(plate) ~= nil) then
        cacheAnchor, cacheHow = ns.Combo.Anchor(plate, "target")
        cachePlate, cacheAge = plate, GetTime()
    end
    local ours = cacheHow == "sktools"
    holder:SetParent(ours and cacheAnchor or plate)
    holder:SetFrameStrata(plate:GetFrameStrata() or "MEDIUM")
    -- under the level box (the bow's string and feathers go behind it), and so under the class-set
    -- icons too (they sit 20 above the plate); SKTools' level box is 10 above the plate
    holder:SetFrameLevel(math.max(1, (plate:GetFrameLevel() or 1) + (ours and 9 or 0)))
    holder:ClearAllPoints()
    local u = Unit()
    holder:SetSize(CANVAS_W * u, CANVAS_H * u)
    if ours then
        -- the badge's left edge is the bar's left end less the level box
        local le = (ns.Plates and ns.Plates.LeftEdge and ns.Plates.LeftEdge()) or 0
        holder:SetPoint("LEFT", cacheAnchor, "LEFT", db.x - le - BADGE_X * u, db.y)
    elseif cacheHow == "health bar" then
        -- no level found: sit just past the bar's right end
        holder:SetPoint("LEFT", cacheAnchor, "RIGHT", 4 + db.x, db.y)
    else
        holder:SetPoint("LEFT", cacheAnchor, "LEFT", db.x - BADGE_X * u, db.y)
    end
    if ours then ReleaseCC() elseif db.moveCC ~= false then PushCC(plate) else ReleaseCC() end
    Paint(zone)
    holder:Show()
    state = "showing " .. zone .. ", anchored to " .. tostring(cacheHow)
end

local driver = CreateFrame("Frame")
local acc = 0
driver:SetScript("OnUpdate", function(_, elapsed)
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
        DeepFill(root.crescent, ns.CRESCENT_DEFAULTS)
        db = root.crescent
        Build()
        driver:Show()
    end
    cachePlate = nil
    eligibleAge = -100
    Update()
end)

ns.Crescent = {
    ReleaseCC = ReleaseCC,     -- hand Blizzard's CC icon back (our plates take it over)
    Settings = function() return db end,
    Refresh = Update,
    Reset = function()
        local root = ns.InitDB().range
        root.crescent = {}
        DeepFill(root.crescent, ns.CRESCENT_DEFAULTS)
        db = root.crescent
        Update()
    end,
    -- show it green on the target while the settings are open, on any class
    Preview = function(on) previewing = on and true or false; Update() end,
    Debug = function(print)
        print(("range bow: enabled=%s, %s"):format(tostring(db and db.enabled), state))
    end,
}

-- timed by /skt cpu
ns.Profile("Hunter range bow", driver)
