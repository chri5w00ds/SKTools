--[[-------------------------------------------------------------------------
  SKTools - cooldown panes

  Our own display of Blizzard's Cooldown Manager. You choose what is tracked
  in the Cooldown Manager; its own panes are made invisible and SKTools
  shows everything:

    The main block, top to bottom: the Essential cooldowns, health, your main
      power, a Druid form's power when in one, and the cast bar along the
      bottom while casting (nothing above it moves).
    Tracked buffs, Utility, Items (on-use trinkets) and Tracked bars, each a
      pane of its own.

  Icons: cooldown sweep and its number in the middle; stacks and charges top
  right; reagents in your bags top left (Rebirth: the seeds its rank uses); out of range turns the icon red; short of the resource for it, the
  icon greys and a thin frame in the resource's colour fills clockwise from
  12 o'clock as you build up to the cost (red too when out of range).
  Tracked buffs and tracked bars show only while their buff is up.

  Icons are a fixed size, grown from the centre line. Icons per row is a cap:
  as few rows as it allows, spread evenly. The main block and the tracked
  buffs keep their shorter rows on top (the full row meets the bars); Utility
  and Items keep them at the bottom. A thin white outline follows the shape,
  its outer corners rounded.

  How it reads Blizzard's panes: each of their icons is mirrored. When the
  game sets a cooldown or a stack count on its icon, the same values (hidden
  ones too) are passed on to ours, so ours run in combat as theirs do.
---------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local function Plain(v)
    if v == nil then return nil end
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function issecret(v) return issecretvalue ~= nil and issecretvalue(v) == true end
local function Ask(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if not ok then return nil end
    return a, b, c, d, e
end

local FONT = _G.STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local FONT_THIN = "Fonts\\ARIALN.TTF"            -- condensed, for the bar numbers
local BAR_TEX = "Interface\\Buttons\\WHITE8X8"

-- the SKTools pastels (as on the nameplates), plus a pastel rage
local COLORS = {
    health = { 0.25, 0.62, 0.30 },
    mana   = { 0.45, 0.72, 0.92 },
    energy = { 0.86, 0.78, 0.52 },
    rage   = { 0.84, 0.42, 0.44 },
    focus  = { 0.90, 0.62, 0.40 },
    other  = { 0.75, 0.75, 0.80 },
    cast   = { 0.93, 0.52, 0.72 },        -- pink, a pastel like the rest
    range  = { 0.95, 0.22, 0.20 },
    track  = { 0.055, 0.055, 0.065 },
}

local PT = (Enum and Enum.PowerType) or {}
local MANA, RAGE, FOCUS, ENERGY = PT.Mana or 0, PT.Rage or 1, PT.Focus or 2, PT.Energy or 3
local POWER_KEY = { [MANA] = "mana", [RAGE] = "rage", [FOCUS] = "focus", [ENERGY] = "energy" }

ns.CDM_DEFAULTS = {
    enabled      = true,
    berryEnabled = false,     -- Berry Mode keeps its own switch, off until turned on
    snap         = true,      -- moved panes snap to a grid (the buff widgets' too)
    grid         = 8,
    replacePRD   = true,      -- Blizzard's personal resource display off while the block shows health and power
    swingTop     = true,      -- swing timer along the block's top line
    swingTopBerry = false,    -- (Berry Mode keeps its own on / off for it, off until turned on)
    hideCastBar  = true,      -- Blizzard's own cast bar off while ours shows
    reagents     = true,      -- how many of a spell's reagent you carry, top left of its icon (Rebirth's seeds)
    reagentsBerry = false,    -- (Berry Mode keeps its own on / off for it, off until turned on)
    unlocked     = false,
    -- x, y: from the middle of the screen to each pane's fixed edge: the bottom of the Essential icons
    -- and of the tracked buffs (they grow up), the top of the others
    -- sizes in pixels; while snapping to the grid they are taken in whole grid boxes
    -- our resource bars (health, power, cast): their own on / off, apart from the cooldown panes
    block   = { x = 0,    y = -136, width = 224, health = 16, power = 8, cast = 16, show = true, showBerry = false },
    essential = { x = 0,  y = -135, size = 40, cap = 6 },      -- a pixel above the bars: their frames share a line
    buffs   = { x = 0,    y = -87,  size = 32, cap = 6 },
    utility = { x = 0,    y = -200, size = 32, cap = 7 },
    items   = { x = 152,  y = -96,  size = 32, cap = 2 },
    -- on-use weapons and armour: a row of its own fixed on top of the items row (no place of its own)
    gear    = { size = 32, cap = 6 },
    bars    = { x = -240, y = -96,  width = 168, height = 16 },
    -- the pet frame: free-standing, placed by the top of its bars (debuffs above, skills below)
    pet     = { x = -280, y = -136, width = 160, health = 16, power = 8, xp = 3, icon = 22, debuff = 20,
                show = true, showBerry = false, hideBlizzard = true },
    -- the focus frame: the pet frame's look for your focus; a cast bar while it casts, your debuffs on it
    -- above and its own buffs below (all right-aligned)
    focus   = { x = 280, y = -136, width = 160, health = 16, power = 8, cast = 14, debuff = 20, buff = 20,
                show = true, showBerry = false, hideBlizzard = true },
    -- our resource display (the block's bars): the settings the Blizzard one had
    res     = { alpha = 1, gradient = 0, cylinder = 0, druidEnergy = false, colors = {} },
}
local GRADIENT_MAX, CYLINDER_MAX = 0.70, 0.90
local GRADIENT_TEXTURE = ns.MEDIA .. "gradient.tga"   -- black on the left, clear on the right
local CYLINDER_TEXTURE = ns.MEDIA .. "cylinder.tga"   -- dark top and bottom edges

local VIEWERS = {
    essential = "EssentialCooldownViewer",
    utility = "UtilityCooldownViewer",
    buffs   = "BuffIconCooldownViewer",
    bars    = "BuffBarCooldownViewer",
}
-- the slots of the gear row, in paper-doll order: head, neck, shoulder, chest, waist, legs, feet,
-- wrist, hands, rings, back, main hand, off hand, ranged (not the trinkets: those are the items row)
local GEAR_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 15, 16, 17, 18 }
local GROW = { essential = "up", buffs = "up", utility = "down", items = "down", gear = "up" }

local db
local panes = {}
local state = { panes = {}, blizzard = "-" }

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

-- on: its own switch for the mode in use (off in Berry Mode until turned on there: see Core.lua)
local function On()
    return db and ns.FeatureOn(db) or false
end

-- our resource bars (the block): their own switch, for the mode in use (Berry Mode: off until turned on)
local function ResOn()
    local t = db and db.block
    if type(t) ~= "table" then return false end
    if ns.BerryMode and ns.BerryMode() then return t.showBerry == true end
    return t.show ~= false
end

-- one pane: the panes on, and that pane not switched off on its own
local function PaneOn(key)
    if not On() then return false end
    local t = db[key]
    return not (type(t) == "table" and t.show == false)
end

local function InCombat()
    local ok, r = pcall(_G.InCombatLockdown or function() return false end)
    if ok and Plain(r) == true then return true end
    local ok2, r2 = pcall(UnitAffectingCombat, "player")
    return ok2 and Plain(r2) == true
end

-- the nameplates' bar look: light at the top, dark at the bottom
local function Clamp01(v) return math.max(0, math.min(1, v)) end
local function Gradient(tex, c, lift)
    lift = lift or 1
    local top = { Clamp01(c[1] * 1.15 + 0.12), Clamp01(c[2] * 1.15 + 0.12), Clamp01(c[3] * 1.15 + 0.12) }
    local bot = { c[1] * 0.55 * lift, c[2] * 0.55 * lift, c[3] * 0.55 * lift }
    local ok = false
    if tex.SetGradient and _G.CreateColor then
        ok = pcall(tex.SetGradient, tex, "VERTICAL",
            CreateColor(bot[1], bot[2], bot[3], 1), CreateColor(top[1], top[2], top[3], 1))
    end
    if not ok then tex:SetVertexColor(c[1], c[2], c[3], 1) end
end

----------------------------------------------------------------------
-- Snap to grid: a faint grid on the screen while panes are unlocked; a dropped pane's place is
-- rounded to the nearest grid point (from the middle of the screen, where the grid's bright lines
-- cross). Used by the buff widgets' panes too.
----------------------------------------------------------------------
-- one screen pixel, in the frame's units
local function Px(frame)
    local scale = frame.GetEffectiveScale and frame:GetEffectiveScale() or 1
    if PixelUtil and PixelUtil.GetNearestPixelSize then
        local ok, v = pcall(PixelUtil.GetNearestPixelSize, 1, scale, 1)
        if ok and type(v) == "number" and v > 0 then return v end
    end
    local okH, h = pcall(function() return select(2, GetPhysicalScreenSize()) end)
    if okH and type(h) == "number" and h > 0 and scale > 0 then return 768 / h / scale end
    return 1
end

local gridFrame
local function GridSize() return math.max(2, (db and db.grid) or 8) end
local function Snap(x, y)
    if not (db and db.snap ~= false) then return x, y end
    local g = GridSize()
    return math.floor(x / g + 0.5) * g, math.floor(y / g + 0.5) * g
end
local function SnapOne(v)
    if not (db and db.snap ~= false) then return v end
    local g = GridSize()
    return math.floor(v / g + 0.5) * g
end
-- a size in whole grid boxes (at least one) while snapping is on
local function Boxes(v)
    if not (db and db.snap ~= false) then return v end
    local g = GridSize()
    return math.max(g, math.floor(v / g + 0.5) * g)
end
-- the pixel taken off a pane's far side while snapping, so its far frame line lands on a grid line too
-- (each frame line sits a pixel outside the pane; a grid line starts at its position)
local function Trim(p) return (db and db.snap ~= false) and Px(p) or 0 end
local function ShowGrid(on)
    if not on then if gridFrame then gridFrame:Hide() end; return end
    local g = GridSize()
    if not gridFrame then
        gridFrame = CreateFrame("Frame", "SKToolsGrid", UIParent)
        gridFrame:SetAllPoints(UIParent)
        gridFrame:SetFrameStrata("BACKGROUND")
        gridFrame.lines = {}
    end
    local onePx = Px(gridFrame)
    if gridFrame.size ~= g or gridFrame.px ~= onePx then
        gridFrame.size, gridFrame.px = g, onePx
        for _, t in ipairs(gridFrame.lines) do t:Hide() end
        local w, h = UIParent:GetWidth() or 1920, UIParent:GetHeight() or 1080
        local n = 0
        local function Line(vertical, off)
            n = n + 1
            local t = gridFrame.lines[n]
            if not t then t = gridFrame:CreateTexture(nil, "BACKGROUND"); gridFrame.lines[n] = t end
            t:ClearAllPoints()
            local centre = math.abs(off) < 0.5
            local major = (math.floor(off / g + 0.5) % 8 == 0)
            t:SetColorTexture(centre and 1 or 0.6, centre and 0.85 or 0.8, centre and 0.3 or 1, centre and 0.5 or (major and 0.22 or 0.09))
            -- one screen pixel wide, starting at its grid position: a pane's frame line snaps onto it
            if vertical then t:SetPoint("TOPLEFT", gridFrame, "TOP", off, 0); t:SetSize(onePx, h)
            else t:SetPoint("BOTTOMLEFT", gridFrame, "LEFT", 0, off); t:SetSize(w, onePx) end
            t:Show()
        end
        for x = 0, w / 2, g do Line(true, x); if x > 0 then Line(true, -x) end end
        for y = 0, h / 2, g do Line(false, y); if y > 0 then Line(false, -y) end end
    end
    gridFrame:Show()
end
ns.Snap = function(x, y) return Snap(x, y) end

----------------------------------------------------------------------
-- Layout: icons per row as a cap
----------------------------------------------------------------------

-- rows for count icons with at most cap per row: as few rows as possible, spread evenly. Returned
-- top to bottom; the fuller rows sit on the side the pane grows from ("up": the bottom, "down": the top).
local function Rows(count, cap, grow)
    cap = math.max(1, cap or 6)
    if count <= 0 then return {}, 0 end
    local rows = math.ceil(count / cap)
    local base, extra = math.floor(count / rows), count % rows
    local sizes = {}
    for r = 1, rows do
        local full
        if grow == "up" then full = r > rows - extra else full = r <= extra end
        sizes[r] = base + (full and 1 or 0)
    end
    return sizes, math.ceil(count / rows)
end

----------------------------------------------------------------------
-- Panes that grow by rows: the line pool (seams)
----------------------------------------------------------------------

local function LinePool(parent)
    local pool = { n = 0, parent = parent, list = {} }
    function pool:Get()
        self.n = self.n + 1
        local t = self.list[self.n]
        if not t then
            t = self.parent:CreateTexture(nil, "OVERLAY", nil, 7)
            t:SetColorTexture(0, 0, 0, 1)
            self.list[self.n] = t
        end
        t:ClearAllPoints()
        t:SetVertexColor(1, 1, 1, 1)
        t:SetAlpha(1)
        t:Show()
        return t
    end
    function pool:Done() for i = self.n + 1, #self.list do self.list[i]:Hide() end; self.n = 0 end
    -- after drawing: hide whatever was not used this time (keeps the count)
    function pool:Trim() for i = self.n + 1, #self.list do self.list[i]:Hide() end end
    return pool
end
----------------------------------------------------------------------
-- Frames: a ring round each pane (or round each set of equal-width rows of one), drawn on top of the
-- content: four corner pieces (Media\RingCorner: a smooth rounded band that also covers the
-- content's square corner) and four one-pixel edges. The buff widget frames' silver, bright at the
-- top of the pane and darker towards the bottom. Sizes are whole screen pixels at your UI scale, so
-- every edge is equally thin.
----------------------------------------------------------------------

local RING_CORNER = ns.MEDIA .. "RingCorner"
local SILVER_TOP, SILVER_BOTTOM = { 0.94, 0.94, 0.96 }, { 0.58, 0.59, 0.63 }
local function SilverAt(f)
    f = math.max(0, math.min(1, f))
    return SILVER_TOP[1] + (SILVER_BOTTOM[1] - SILVER_TOP[1]) * f, SILVER_TOP[2] + (SILVER_BOTTOM[2] - SILVER_TOP[2]) * f,
        SILVER_TOP[3] + (SILVER_BOTTOM[3] - SILVER_TOP[3]) * f
end

local CORNERS = {          -- the piece is drawn for the top-left corner; flipped for the others
    { "tl", 0, 1, 0, 1 }, { "tr", 1, 0, 0, 1 }, { "bl", 0, 1, 1, 0 }, { "br", 1, 0, 1, 0 },
}
local function RingPool(p)
    local pool = { n = 0, list = {} }
    function pool:Get()
        self.n = self.n + 1
        local r = self.list[self.n]
        if not r then
            r = { corner = {}, edge = {} }
            for i, c in ipairs(CORNERS) do
                local t = p.over:CreateTexture(nil, "OVERLAY", nil, 6)
                pcall(t.SetTexture, t, RING_CORNER, nil, nil, "TRILINEAR")
                t:SetTexCoord(c[2], c[3], c[4], c[5])
                r.corner[i] = t
            end
            for i = 1, 4 do r.edge[i] = p.over:CreateTexture(nil, "OVERLAY", nil, 6) end
            self.list[self.n] = r
        end
        for _, t in ipairs(r.corner) do t:Show() end
        for _, t in ipairs(r.edge) do t:Show() end
        return r
    end
    function pool:Done()
        self:Trim()
        self.n = 0
    end
    -- after drawing: hide the rings not used this time (keeps the count)
    function pool:Trim()
        for i = self.n + 1, #self.list do
            for _, t in ipairs(self.list[i].corner) do t:Hide() end
            for _, t in ipairs(self.list[i].edge) do t:Hide() end
        end
    end
    return pool
end
-- a ring round a box (x from the pane's centre line, y down from its top), its edges one pixel
-- outside the box; total: the pane's height, for the silver's shading
-- where the pane is on the screen, to put a line on whole pixels: a one-pixel line between two pixels
-- can be drawn as no pixels at all (the right-hand line of a pane went missing that way)
local function PixelSnapper(p, t)
    local okL, L = pcall(p.GetLeft, p)
    local okT, T = pcall(p.GetTop, p)
    local okW, Wp = pcall(p.GetWidth, p)
    if not (okL and okT and okW and type(L) == "number" and type(T) == "number" and type(Wp) == "number" and t > 0) then
        return function(v) return v end, function(v) return v end
    end
    local cx = L + Wp / 2
    local function SX(x) return math.floor((cx + x) / t + 0.5) * t - cx end
    local function SY(y) return T - math.floor((T - y) / t + 0.5) * t end
    return SX, SY
end

local function Ring(p, x, y, w, h, total, white)
    local r = p.rings:Get()
    local t = Px(p)
    local C = 3 * t
    local SX, SY = PixelSnapper(p, t)
    -- the box's edges, each on a pixel boundary; the lines just outside them
    local X0, Y0 = SX(x) - t, SY(y) - t
    local W, H = (SX(x + w) + t) - X0, (SY(y + h) + t) - Y0
    local function At(yy)
        if white then return 1, 1, 1 end
        return SilverAt(total > 0 and yy / total or 0)
    end
    local pos = { tl = { X0, Y0 }, tr = { X0 + W - C, Y0 }, bl = { X0, Y0 + H - C }, br = { X0 + W - C, Y0 + H - C } }
    for i, c in ipairs(CORNERS) do
        local tex = r.corner[i]
        tex:ClearAllPoints()
        tex:SetSize(C, C)
        tex:SetPoint("TOPLEFT", p, "TOP", pos[c[1]][1], -pos[c[1]][2])
        tex:SetVertexColor(At(pos[c[1]][2] + C / 2))
    end
    local e = r.edge
    -- top, bottom
    e[1]:ClearAllPoints(); e[1]:SetColorTexture(At(Y0)); e[1]:SetSize(math.max(0, W - 2 * C), t)
    e[1]:SetPoint("TOPLEFT", p, "TOP", X0 + C, -Y0)
    e[2]:ClearAllPoints(); e[2]:SetColorTexture(At(Y0 + H)); e[2]:SetSize(math.max(0, W - 2 * C), t)
    e[2]:SetPoint("TOPLEFT", p, "TOP", X0 + C, -(Y0 + H - t))
    -- left, right: shaded down their length
    for i, ex in ipairs({ X0, X0 + W - t }) do
        local s = e[2 + i]
        s:ClearAllPoints()
        s:SetColorTexture(1, 1, 1, 1)
        local r0, g0, b0 = At(Y0 + C); local r1, g1, b1 = At(Y0 + H - C)
        if not (s.SetGradient and _G.CreateColor and pcall(s.SetGradient, s, "VERTICAL",
            CreateColor(r1, g1, b1, 1), CreateColor(r0, g0, b0, 1))) then s:SetColorTexture(r0, g0, b0, 1) end
        s:SetSize(t, math.max(0, H - 2 * C))
        s:SetPoint("TOPLEFT", p, "TOP", ex, -(Y0 + C))
    end
    r.geo = { X0 = X0, Y0 = Y0, W = W, C = C, t = t, SX = SX }
    return r
end
-- rings for a stack of rows ({ w, h, y } each, centred): one per run of equal-width rows
-- a fine dark seam across a pane at y (between bars), or down it at x (between icons)
local function Seam(p, x, y, w, h)
    local t = p.lines:Get()
    t:SetTexture(nil); t:SetColorTexture(0, 0, 0, 0.6); t:SetTexCoord(0, 1, 0, 1)
    t:SetPoint("TOPLEFT", p, "TOP", x, -y); t:SetSize(w, h)
end

----------------------------------------------------------------------
-- Icons
----------------------------------------------------------------------

-- the resource frame: five little bars round the edge, filling clockwise from 12 o'clock. Each covers
-- a share of the cost, so given your power (even hidden) the frame fills as far as you have.
local FRAME_SEGS = {
    -- share of the perimeter, where it sits, how it fills
    { 0.125, "top-right" }, { 0.25, "right" }, { 0.25, "bottom" }, { 0.25, "left" }, { 0.125, "top-left" },
}
local function MakeResourceFrame(f)
    local rf = CreateFrame("Frame", nil, f)
    rf:SetAllPoints()
    rf:SetFrameLevel(f:GetFrameLevel() + 4)
    rf.segs = {}
    for i, sg in ipairs(FRAME_SEGS) do
        local b = CreateFrame("StatusBar", nil, rf)
        b:SetStatusBarTexture(BAR_TEX)
        b.track = b:CreateTexture(nil, "BACKGROUND")
        b.track:SetAllPoints()
        b.track:SetColorTexture(0, 0, 0, 0.75)                -- the part not yet filled: black, 75%
        b.where = sg[2]
        if b.where == "right" or b.where == "left" then b:SetOrientation("VERTICAL") end
        -- clockwise: the right edge fills downwards, the bottom leftwards
        if b.where == "right" or b.where == "bottom" then b:SetReverseFill(true) end
        b:SetMinMaxValues(0, 1)
        b:SetValue(0)
        rf.segs[i] = b
    end
    rf:Hide()
    return rf
end
local function LayoutResourceFrame(rf, s)
    local t = math.max(1.5, s * 2 / 36)                       -- on the icon's own edge
    for _, b in ipairs(rf.segs) do
        b:ClearAllPoints()
        if b.where == "top-right" then b:SetPoint("TOPLEFT", rf, "TOP", 0, 0); b:SetPoint("TOPRIGHT", rf, "TOPRIGHT", 0, 0); b:SetHeight(t)
        elseif b.where == "right" then b:SetPoint("TOPRIGHT"); b:SetPoint("BOTTOMRIGHT"); b:SetWidth(t)
        elseif b.where == "bottom" then b:SetPoint("BOTTOMLEFT"); b:SetPoint("BOTTOMRIGHT"); b:SetHeight(t)
        elseif b.where == "left" then b:SetPoint("TOPLEFT"); b:SetPoint("BOTTOMLEFT"); b:SetWidth(t)
        else b:SetPoint("TOPLEFT"); b:SetPoint("TOPRIGHT", rf, "TOP", 0, 0); b:SetHeight(t) end
    end
end
-- have / cost: given the cost and your power (plain or hidden), each segment covers its share of it
local function FillResourceFrame(rf, power, cost, color)
    local at = 0
    for i, b in ipairs(rf.segs) do
        local share = FRAME_SEGS[i][1]
        b:SetMinMaxValues(cost * at, cost * (at + share))
        at = at + share
        if not pcall(b.SetValue, b, power) then b:SetValue(0) end
        b:SetStatusBarColor(color[1], color[2], color[3], 1)
    end
    rf:Show()
end

local function MakeIcon(parent)
    local f = CreateFrame("Frame", nil, parent)
    f.tex = f:CreateTexture(nil, "ARTWORK")
    f.tex:SetAllPoints()
    f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- rounded corners on the picture (and the cooldown sweep below), so nothing square shows past the
    -- frame's rounded corners; made once, its texture picked by the icon's size in SizeIcon
    if f.CreateMaskTexture and f.tex.AddMaskTexture then
        local okM, m = pcall(f.CreateMaskTexture, f)
        if okM and m then
            m:SetAllPoints(f.tex)
            pcall(f.tex.AddMaskTexture, f.tex, m)
            f.mask = m
        end
    end
    local ok, cd = pcall(CreateFrame, "Cooldown", nil, f, "CooldownFrameTemplate")
    if ok and cd then
        cd:SetAllPoints()
        if cd.SetDrawEdge then cd:SetDrawEdge(false) end
        if cd.SetDrawBling then cd:SetDrawBling(false) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(false) end   -- the number in the middle
        if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.62) end
        f.cd = cd
    end
    f.top = CreateFrame("Frame", nil, f)
    f.top:SetAllPoints()
    f.top:SetFrameLevel(f:GetFrameLevel() + 6)
    f.stack = f.top:CreateFontString(nil, "OVERLAY")
    f.stack:SetPoint("TOPRIGHT", -2, -2)
    f.stack:SetJustifyH("RIGHT")
    -- reagents carried (Rebirth's seeds), top left
    f.reagent = f.top:CreateFontString(nil, "OVERLAY")
    f.reagent:SetFont(FONT, 11, "OUTLINE")
    f.reagent:SetPoint("TOPLEFT", 2, -2)
    f.reagent:SetJustifyH("LEFT")
    f.res = MakeResourceFrame(f)
    -- the "use it now" glow (Blizzard's spell alert on its icon): a pulsing gold glow round ours
    f.glow = f.top:CreateTexture(nil, "OVERLAY", nil, -1)
    f.glow:SetTexture(ns.MEDIA .. "IconGlow")
    f.glow:SetBlendMode("ADD")
    f.glow:SetVertexColor(1, 0.85, 0.35, 1)
    f.glow:SetPoint("CENTER")
    f.glow:Hide()
    if f.glow.CreateAnimationGroup or f.CreateAnimationGroup then
        local ok, ag = pcall(function() return (f.top.CreateAnimationGroup and f.top:CreateAnimationGroup()) end)
        if ok and ag then
            ag:SetLooping("BOUNCE")
            local a = ag:CreateAnimation("Alpha")
            a:SetFromAlpha(1); a:SetToAlpha(0.45); a:SetDuration(0.5)
            a:SetTarget(f.glow)
            f.glowAnim = ag
        end
    end
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
        if not _G.GameTooltip or not self.spellID then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if not pcall(GameTooltip.SetSpellByID, GameTooltip, self.spellID) then GameTooltip:SetText(tostring(self.name or "")) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
    return f
end
-- the rounded-corner mask for an icon s units wide: a corner of about 3.5 screen pixels at any size
local function IconMask(f, s)
    local px = s / math.max(Px(f), 0.01)
    local r = math.max(3, math.min(12, math.floor(3.5 * 64 / math.max(px, 1) + 0.5)))
    return ns.MEDIA .. "IconMask" .. r
end

local function SizeIcon(f, s)
    f:SetSize(s, s)
    local mask = IconMask(f, s)
    if f.maskPath ~= mask then
        f.maskPath = mask
        if f.mask then pcall(f.mask.SetTexture, f.mask, mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
        if f.cd and f.cd.SetSwipeTexture then pcall(f.cd.SetSwipeTexture, f.cd, mask) end
    end
    f.glow:SetSize(s * 1.6, s * 1.6)
    f.stack:SetFont(FONT, math.max(8, math.floor(s * 0.32)), "OUTLINE")
    if f.reagent then f.reagent:SetFont(FONT, math.max(8, math.floor(s * 0.32)), "OUTLINE") end
    LayoutResourceFrame(f.res, s)
    if f.cd and f.cd.GetRegions then
        -- the countdown number: sized to the icon
        for _, r in ipairs({ f.cd:GetRegions() }) do
            if r.GetObjectType and r:GetObjectType() == "FontString" and r.SetFont then
                pcall(r.SetFont, r, FONT, math.max(8, math.floor(s * 0.36)), "OUTLINE")
            end
        end
    end
end

----------------------------------------------------------------------
-- Mirroring Blizzard's icons
----------------------------------------------------------------------

local mirrorOf = setmetatable({}, { __mode = "k" })   -- Blizzard's widget -> our icon or bar currently fed by it
local hooked = setmetatable({}, { __mode = "k" })

local function Hook(obj, method, fn)
    if type(obj) ~= "table" or type(obj[method]) ~= "function" then return end
    hooked[obj] = hooked[obj] or {}
    if hooked[obj][method] then return end
    hooked[obj][method] = true
    pcall(hooksecurefunc, obj, method, fn)
end

local function ItemCall(item, method)
    if type(item[method]) ~= "function" then return nil end
    local ok, r = pcall(item[method], item)
    return ok and r or nil
end
local function ItemSpell(item)
    local id = Plain(ItemCall(item, "GetSpellID"))
    if id then return id end
    local info = item.cooldownInfo or ItemCall(item, "GetCooldownInfo")
    if type(info) == "table" then
        return Plain(info.overrideSpellID) or Plain(info.spellID)
    end
    return nil
end
local function ItemActive(item)
    local a = Plain(item.isActive)
    if a ~= nil then return a end
    if item.auraDataCached ~= nil or item.totemData ~= nil then return true end
    local c = ItemCall(item, "GetAuraDataCached")
    return c ~= nil
end

-- one of Blizzard's widgets feeds one of our icons or bars. An icon of ours can be handed another of
-- Blizzard's (the tracked buffs come and go): the widget it had before is let go, so it can no longer
-- clear or overwrite what the icon shows now. Returns true when the link is new.
local function Link(target, slot, widget)
    target.src = target.src or {}
    local old = target.src[slot]
    if old == widget and (widget == nil or mirrorOf[widget] == target) then return false end
    if old ~= nil and mirrorOf[old] == target then mirrorOf[old] = nil end
    target.src[slot] = widget
    if widget ~= nil then mirrorOf[widget] = target end
    return true
end

-- Blizzard's spell alerts ("use it now"): which item frames have one, shown on the icon fed by each
local alertOn = setmetatable({}, { __mode = "k" })
local itemIcon = setmetatable({}, { __mode = "k" })         -- Blizzard's item frame -> our icon
local function ShowGlow(icon, on)
    if not icon or not icon.glow then return end
    icon.glow:SetShown(on and true or false)
    if icon.glowAnim then if on then icon.glowAnim:Play() else icon.glowAnim:Stop() end end
end
local alertsHooked = false
local function HookAlerts()
    if alertsHooked then return end
    local m = _G.ActionButtonSpellAlertManager
    if type(m) ~= "table" then return end
    alertsHooked = true
    Hook(m, "ShowAlert", function(_, frame) if type(frame) == "table" then alertOn[frame] = true; ShowGlow(itemIcon[frame], true) end end)
    Hook(m, "HideAlert", function(_, frame) if type(frame) == "table" then alertOn[frame] = nil; ShowGlow(itemIcon[frame], false) end end)
end

-- In combat the game hides cooldown and buff times from addons, and a cooldown spiral will not take
-- them from us. What it does take is the game's own duration objects: one for the buff (while it is
-- up) or for the spell's cooldown, asked for by spell and by aura.
local function Hidden(...)
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if v ~= nil and Plain(v) == nil then return true end
    end
    return false
end
local function DurationFallback(cd, item)
    if not (cd and cd.SetCooldownFromDurationObject and item) then return false end
    -- the buff, while it is up
    local aura = item.auraDataCached
    if aura == nil then aura = ItemCall(item, "GetAuraDataCached") end
    local api = _G.C_UnitAuras
    if type(aura) == "table" and aura.auraInstanceID ~= nil and api and api.GetAuraDuration then
        local unit = ItemCall(item, "GetAuraDataUnit") or "player"
        local ok, d = pcall(api.GetAuraDuration, unit, aura.auraInstanceID)
        if ok and d ~= nil and pcall(cd.SetCooldownFromDurationObject, cd, d) then return true end
    end
    -- the spell's cooldown (or the cooldown of its next charge)
    local id = ItemSpell(item)
    local sp = _G.C_Spell
    if id and sp then
        for _, fn in ipairs({ sp.GetSpellCooldownDuration, sp.GetSpellChargeDuration }) do
            if fn then
                local ok, d = pcall(fn, id)
                if ok and d ~= nil and pcall(cd.SetCooldownFromDurationObject, cd, d) then return true end
            end
        end
    end
    return false
end

-- the cooldown an item shows right now, put on our icon when the icon is first given it (the game's
-- numbers may be hidden from us: they are handed on as they are, never worked with)
local function Seed(item, cd, cdf)
    -- a spell: the values Blizzard worked out for its own icon
    if item.cooldownStartTime ~= nil then
        if Plain(item.cooldownStartTime) == 0 or item.cooldownEnabled == false then pcall(cd.Clear, cd); return end
        if Hidden(item.cooldownStartTime, item.cooldownDuration) and DurationFallback(cd, item) then return end
        if pcall(cd.SetCooldown, cd, item.cooldownStartTime, item.cooldownDuration, item.cooldownModRate or 1) then return end
    end
    -- a buff: when it runs out, and how long it lasts
    if type(item.GetCooldownValues) == "function" then
        local ok, exp, dur, mod = pcall(item.GetCooldownValues, item)
        if ok and exp ~= nil and dur ~= nil then
            local pe, pd = Plain(exp), Plain(dur)
            if pe and pd then
                if pe - GetTime() > 0 and pd > 0 then pcall(cd.SetCooldown, cd, pe - pd, pd, Plain(mod) or 1) else pcall(cd.Clear, cd) end
                return
            end
            if DurationFallback(cd, item) then return end
            if cd.SetCooldownFromExpirationTime and pcall(cd.SetCooldownFromExpirationTime, cd, exp, dur, mod) then return end
        end
    end
    -- what Blizzard's own cooldown frame shows
    if cdf.GetCooldownTimes then
        local ok, start, dur = pcall(cdf.GetCooldownTimes, cdf)
        if ok and start ~= nil and dur ~= nil then
            local ps, pd = Plain(start), Plain(dur)
            if ps and pd then
                if pd > 0 then pcall(cd.SetCooldown, cd, ps / 1000, pd / 1000) else pcall(cd.Clear, cd) end
            end
        end
    end
end

-- feed one of our icons from one of Blizzard's: its cooldown (and how it is drawn), its count text,
-- and its spell alert, as the game sets them
-- Once an icon is linked to an item, the hooks carry everything over as Blizzard sets it: nothing to
-- do again each pass but the glow. The full setup runs again when the icon gets another item, or
-- every couple of seconds as a safety net.
local mirroredBy = {}         -- [item] = the icon it was last set up on
local function Mirror(item, icon)
    local now = GetTime()
    if icon.mirrored == item and mirroredBy[item] == icon and now - (icon.mirrorAt or 0) < 2 then
        HookAlerts()                                    -- (one check, until the alerts are hooked)
        itemIcon[item] = icon
        ShowGlow(icon, alertOn[item])
        return
    end
    if mirroredBy[item] and mirroredBy[item] ~= icon then mirroredBy[item].mirrored = nil end
    mirroredBy[item], icon.mirrored, icon.mirrorAt = icon, item, now
    HookAlerts()
    -- this icon now stands for this item
    if icon.item ~= item then
        if icon.item and itemIcon[icon.item] == icon then itemIcon[icon.item] = nil end
        icon.item = item
    end
    itemIcon[item] = icon
    ShowGlow(icon, alertOn[item])
    local cdf = ItemCall(item, "GetCooldownFrame") or item.Cooldown
    if type(cdf) == "table" then
        local fresh = Link(icon, "cd", cdf)
        local function Pass(method)
            Hook(cdf, method, function(self, ...)
                local m = mirrorOf[self]
                if m and m.cd and m.cd[method] then pcall(m.cd[method], m.cd, ...) end
            end)
        end
        -- Blizzard setting its spiral from times: hidden ones (in combat) go by the game's duration objects
        for _, method in ipairs({ "SetCooldown", "SetCooldownFromExpirationTime" }) do
            Hook(cdf, method, function(self, ...)
                local m = mirrorOf[self]
                if not (m and m.cd and m.cd[method]) then return end
                if Hidden(...) and DurationFallback(m.cd, m.item) then return end
                pcall(m.cd[method], m.cd, ...)
            end)
        end
        for _, method in ipairs({ "SetCooldownFromDurationObject", "SetCooldownDuration", "Clear", "Pause", "Resume",
            "SetSwipeColor", "SetUseAuraDisplayTime", "SetReverse" }) do
            Pass(method)
        end
        if fresh and icon.cd then
            -- how it is drawn: a buff's time (gold) or a cooldown (dark), as Blizzard has it
            local c = item.cooldownSwipeColor
            if type(c) == "table" and c.r then pcall(icon.cd.SetSwipeColor, icon.cd, c.r, c.g, c.b, c.a or 0.7)
            elseif not item.cooldownStartTime and type(item.GetCooldownValues) == "function" then
                pcall(icon.cd.SetSwipeColor, icon.cd, 0, 0, 0, 0.7)
            end
            if item.cooldownUseAuraDisplayTime ~= nil and icon.cd.SetUseAuraDisplayTime then
                pcall(icon.cd.SetUseAuraDisplayTime, icon.cd, item.cooldownUseAuraDisplayTime == true)
            end
            Seed(item, icon.cd, cdf)
        end
    end
    -- stacks (buffs) or charges (cooldowns)
    local fs = ItemCall(item, "GetApplicationsFontString")
    if not fs then
        local cf = ItemCall(item, "GetChargeCountFrame") or item.ChargeCount
        fs = type(cf) == "table" and cf.Current or nil
    end
    if type(fs) == "table" and fs.SetText then
        local fresh = Link(icon, "stack", fs)
        Hook(fs, "SetText", function(self, text) local m = mirrorOf[self]; if m and m.stack then pcall(m.stack.SetText, m.stack, text) end end)
        if fresh then
            local okT, txt = pcall(fs.GetText, fs)
            if okT then pcall(icon.stack.SetText, icon.stack, txt) end
        end
    end
end

-- a tracked bar: its fill, name and time left, as the game sets them
local function MirrorBar(item, bar)
    local sb = ItemCall(item, "GetBarFrame") or item.Bar
    if type(sb) == "table" then
        Link(bar, "bar", sb)
        Hook(sb, "SetMinMaxValues", function(self, ...) local m = mirrorOf[self]; if m then pcall(m.bar.SetMinMaxValues, m.bar, ...) end end)
        Hook(sb, "SetValue", function(self, v) local m = mirrorOf[self]; if m then pcall(m.bar.SetValue, m.bar, v) end end)
        if sb.GetMinMaxValues then
            local ok, lo, hi = pcall(sb.GetMinMaxValues, sb)
            if ok then pcall(bar.bar.SetMinMaxValues, bar.bar, lo, hi) end
            local okV, v = pcall(sb.GetValue, sb)
            if okV then pcall(bar.bar.SetValue, bar.bar, v) end
        end
    end
    for _, pair in ipairs({ { "GetNameFontString", "name" }, { "GetDurationFontString", "time" } }) do
        local fs = ItemCall(item, pair[1])
        if type(fs) == "table" and fs.SetText then
            local key = pair[2]
            Link(bar, key, fs)
            Hook(fs, "SetText", function(self, text) local m = mirrorOf[self]; if m then pcall(m[key].SetText, m[key], text) end end)
            local ok, t = pcall(fs.GetText, fs)
            if ok then pcall(bar[key].SetText, bar[key], t) end
        end
    end
end

-- Is a spell one this character has? (A spell can be set up in Blizzard's Cooldown Manager before the
-- character learns it; for a few seconds after logging in Blizzard shows its frame, empty.) Asked of
-- every way the game has; a spell any of them knows counts, and with none to ask it counts too.
local function Known(id)
    if not id then return false end
    local asked = false
    -- (a fixed count: a missing one must not end the list early, as ipairs would)
    local fns = { _G.IsPlayerSpell, _G.IsSpellKnownOrOverridesKnown, _G.IsSpellKnown,
                  C_SpellBook and C_SpellBook.IsSpellKnown or nil }
    for i = 1, 4 do
        local fn = fns[i]
        if type(fn) == "function" then
            asked = true
            local ok, v = pcall(fn, id)
            if ok and Plain(v) then return true end
        end
    end
    if _G.IsSpellKnown then                               -- pet spells
        local ok, v = pcall(IsSpellKnown, id, true)
        if ok and Plain(v) then return true end
    end
    return not asked
end
local function ItemKnown(it)
    if Known(ItemSpell(it)) then return true end
    local info = it.cooldownInfo or ItemCall(it, "GetCooldownInfo")
    if type(info) == "table" then
        if Known(Plain(info.spellID)) or Known(Plain(info.overrideSpellID)) then return true end
    end
    return false
end
-- the picture on Blizzard's own icon: nil while it has none (not set up yet), "?" when it can't be told
local function BlizzTexture(it)
    local ic = it.Icon
    if type(ic) == "table" and type(ic.GetTexture) ~= "function" and type(ic.Icon) == "table" then ic = ic.Icon end
    if type(ic) ~= "table" or type(ic.GetTexture) ~= "function" then return "?" end
    local ok, t = pcall(ic.GetTexture, ic)
    if not ok then return "?" end
    return t
end

-- Blizzard's icons of one pane, in their order
local function Items(viewerName)
    local v = _G[viewerName]
    if type(v) ~= "table" or not v.GetItemFrames then return nil end
    local ok, items = pcall(v.GetItemFrames, v)
    if not ok or type(items) ~= "table" then return {} end
    local list = {}
    for _, it in ipairs(items) do
        -- only the ones Blizzard shows: a spell set up in the Cooldown Manager that this character
        -- has not learned yet (or a spare frame) is kept hidden there, and would be an empty frame here
        local shown = true
        if type(it) == "table" and it.IsShown then
            local ok, v = pcall(it.IsShown, it)
            if ok and v == false then shown = false end
        end
        -- and not one with no picture yet, or (cooldowns only: buffs come from anywhere) a spell this
        -- character does not have
        if shown and type(it) == "table" and (it.cooldownID or it.cooldownInfo or ItemSpell(it))
            and BlizzTexture(it) ~= nil
            and (viewerName == VIEWERS.buffs or viewerName == VIEWERS.bars or ItemKnown(it)) then
            list[#list + 1] = it
        end
    end
    table.sort(list, function(a, b) return (Plain(a.layoutIndex) or 0) < (Plain(b.layoutIndex) or 0) end)
    return list
end

-- Blizzard's panes: invisible (and not catching the mouse) while ours show
local blizzHidden = {}
local function HideBlizzard(on)
    for key, name in pairs(VIEWERS) do
        local v = _G[name]
        if type(v) == "table" and v.SetAlpha then
            if on then
                if v:GetAlpha() ~= 0 then pcall(v.SetAlpha, v, 0) end
                local list = Items(name) or {}
                for _, it in ipairs(list) do if it.EnableMouse then pcall(it.EnableMouse, it, false) end end
                blizzHidden[name] = true
            elseif blizzHidden[name] then
                pcall(v.SetAlpha, v, 1)
                for _, it in ipairs(Items(name) or {}) do if it.EnableMouse then pcall(it.EnableMouse, it, true) end end
                blizzHidden[name] = nil
            end
        end
    end
end

----------------------------------------------------------------------
-- Range and resource for a spell
----------------------------------------------------------------------

local targetAt, targetThere
local function SpellRange(spellID)
    if not spellID then return nil end
    local now = GetTime()
    if targetAt ~= now then
        targetAt = now
        local ok, e = pcall(UnitExists, "target")
        targetThere = ok and Plain(e) and true or false
    end
    if not targetThere then return nil end
    local fn = (C_Spell and C_Spell.IsSpellInRange) or _G.IsSpellInRange
    local r = Plain(Ask(fn, spellID, "target"))
    if r == false or r == 0 then return false end
    if r == true or r == 1 then return true end
    return nil
end
-- short of power for it? returns the cost, your power (maybe hidden) and its colour key; nil when not short
local costCache = {}           -- [spellID] = { at, costs }: a spell's costs change rarely (forms, talents)
local function SpellShort(spellID)
    if not spellID then return nil end
    local now = GetTime()
    local cc = costCache[spellID]
    if not cc or now - cc[1] > 1 then
        local fn = (C_Spell and C_Spell.GetSpellPowerCost) or _G.GetSpellPowerCost
        cc = { now, Plain(Ask(fn, spellID)) }
        costCache[spellID] = cc
    end
    local costs = cc[2]
    if type(costs) ~= "table" then return nil end
    for _, c in ipairs(costs) do
        local cost, ptype = Plain(c.cost), Plain(c.type)
        if cost and cost > 0 and ptype then
            local ok, raw = pcall(UnitPower, "player", ptype)
            if not ok then return nil end
            local have = Plain(raw)
            if have and have >= cost then return nil end
            if have == nil then
                -- hidden: the game's own "not enough" flag says whether to show it
                local usable = (C_Spell and C_Spell.IsSpellUsable) or _G.IsUsableSpell
                local _, noPower = Ask(usable, spellID)
                if Plain(noPower) ~= true then return nil end
            end
            return cost, raw, POWER_KEY[ptype] or "other"
        end
    end
    return nil
end

----------------------------------------------------------------------
-- Panes
----------------------------------------------------------------------

local function Settings(key) return db and db[key] end

local function MakeMover(p, key, label)
    p.mover = CreateFrame("Frame", nil, p)
    p.mover:SetFrameLevel(p:GetFrameLevel() + 50)
    ns.W.Fill(p.mover, 0.1, 0.4, 0.6, 0.18)
    ns.W.Border(p.mover, 0.4, 0.8, 1, 0.9, 1)
    p.mover.text = p.mover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.mover.text:SetPoint("BOTTOM", p.mover, "TOP", 0, 2)
    p.mover.text:SetText(label)
    p.mover:EnableMouse(true)
    p.mover:RegisterForDrag("LeftButton")
    p:SetMovable(true)
    p:SetClampedToScreen(true)
    -- dragging moves the pane box by box: it follows the cursor in grid steps, its frame lines on grid
    -- lines, so where it shows while dragging is where it stays
    local function Moved()
        local d = p.drag
        local s = Settings(key)
        if not (d and s) then return end
        local cx, cy = GetCursorPosition()
        local sc = UIParent:GetEffectiveScale() or 1
        local dx, dy = (cx - d.cx) / sc, (cy - d.cy) / sc
        local onePx = Px(p)
        local w, h = p:GetWidth() or 0, p:GetHeight() or 0
        local half = w / 2
        -- the frame's left line onto a grid line (it sits a pixel left of the pane; a grid line starts
        -- at its position), and the frame line along the fixed edge
        local left = SnapOne(d.x - half + dx - onePx) + onePx
        local x = left + half
        local e = d.y + dy
        local y
        if p.fixed == "bottom" then y = SnapOne(e - onePx) + onePx else y = SnapOne(e) end
        -- other panes win over the grid: within a few pixels of one's top or bottom it sits flush (the two
        -- frames sharing a line); within a few of its centre line, it lines up on it
        if db and db.snap ~= false then
            local ux, uy = UIParent:GetCenter()
            -- measured from where the cursor has it (not the grid's step)
            local rx, ry = d.x + dx, e
            local me = { l = rx - half, r = rx + half }
            if p.fixed == "bottom" then me.b = ry; me.t = ry + h else me.t = ry + (p.drop or 0); me.b = me.t - h end
            local NEAR = 3
            local bdx, bdy
            for _, q in pairs(panes) do
                if q ~= p and q:IsShown() and q.GetLeft then
                    local l, r, t, b = q:GetLeft(), q:GetRight(), q:GetTop(), q:GetBottom()
                    if l and r and t and b and ux then
                        local fk = (q:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
                        local o = { l = l * fk - ux, r = r * fk - ux, t = t * fk - uy, b = b * fk - uy }
                        local below = (o.t + onePx) - me.b                -- sitting on top of it
                        local above = (o.b - onePx) - me.t                -- hanging under it
                        if math.abs(below) <= NEAR and (not bdy or math.abs(below) < math.abs(bdy)) then bdy = below end
                        if math.abs(above) <= NEAR and (not bdy or math.abs(above) < math.abs(bdy)) then bdy = above end
                        local oc = ((o.l + o.r) / 2) - rx
                        if math.abs(oc) <= NEAR and (not bdx or math.abs(oc) < math.abs(bdx)) then bdx = oc end
                    end
                end
            end
            if bdx then x = rx + bdx end
            if bdy then y = ry + bdy end
        end
        s.x, s.y = x, y
        p:ClearAllPoints()
        if p.fixed == "bottom" then p:SetPoint("BOTTOM", UIParent, "CENTER", x, y)
        else p:SetPoint("TOP", UIParent, "CENTER", x, y + (p.drop or 0)) end
    end
    p.mover:SetScript("OnDragStart", function()
        local s = Settings(key)
        if not s then return end
        local cx, cy = GetCursorPosition()
        p.drag = { cx = cx, cy = cy, x = s.x or 0, y = s.y or 0 }
        p.moving = true
    end)
    p.mover:SetScript("OnUpdate", function() if p.drag then Moved() end end)
    p.mover:SetScript("OnDragStop", function()
        if p.drag then Moved() end
        p.drag, p.moving = nil, nil
        ns.Cooldowns.Refresh()
    end)
    p.mover:SetScript("OnHide", function() p.drag, p.moving = nil, nil end)
    p.mover:Hide()
end

local function MakePane(key, label)
    local p = CreateFrame("Frame", "SKToolsCD" .. key:gsub("^%l", string.upper), UIParent)
    p:SetFrameStrata("MEDIUM")
    p:SetSize(10, 10)
    p.key = key
    p.icons = {}
    -- the outline sits on its own layer above the icons and bars
    p.over = CreateFrame("Frame", nil, p)
    p.over:SetAllPoints()
    p.over:SetFrameLevel(p:GetFrameLevel() + 40)
    p.lines = LinePool(p.over)
    p.rings = RingPool(p)
    p.back = p:CreateTexture(nil, "BACKGROUND")
    p.back:SetColorTexture(0, 0, 0, 0.5)
    p.back:Hide()
    MakeMover(p, key, label)
    panes[key] = p
    return p
end

-- place a pane by its fixed edge (so rows grow away from it): fixed = "top" or "bottom"; drop: how far
-- below the top the fixed line is (the main block's line between icons and bars)
local function Place(p, s, w, h, fixed, drop)
    p:SetSize(math.max(1, w), math.max(1, h))
    p.fixed, p.drop = fixed, drop or 0
    if not p.moving then
        p:ClearAllPoints()
        if fixed == "bottom" then
            p:SetPoint("BOTTOM", UIParent, "CENTER", s.x or 0, s.y or 0)
        else
            p:SetPoint("TOP", UIParent, "CENTER", s.x or 0, (s.y or 0) + (drop or 0))
        end
    end
    p.mover:ClearAllPoints()
    p.mover:SetAllPoints(p)                                   -- exactly what you see
    p.mover:SetShown(db.unlocked == true)
end

-- the icons of one pane (entries from Blizzard's, or examples while unlocked), a fixed size, rows
-- centred on the pane's centre line, laid out from its top edge; returns the rows (for the outline),
-- the height used and the widest row
local function LayIcons(p, entries, size, cap, grow, top)
    local sizes, widest = Rows(#entries, cap, grow)
    local s = size
    local rows = {}
    local cells = {}
    p.cells = cells
    local k, y = 0, top
    local px = Px(p)
    local trim = Trim(p)
    -- the row farthest from the pane's fixed edge is a pixel shorter, the last icon of each row a pixel
    -- narrower: then the pane's far frame lines land on grid lines too
    local far = (grow == "up") and 1 or #sizes
    for r, n in ipairs(sizes) do
        local rw = n * s - trim
        local rh = (r == far) and (s - trim) or s
        -- a row of another width gets its own frame: leave a pixel for the line the two share
        if r > 1 and n ~= sizes[r - 1] then y = y + px end
        for c = 1, n do
            k = k + 1
            local e = entries[k]
            local f = p.icons[k]
            if not f then f = MakeIcon(p); p.icons[k] = f end
            SizeIcon(f, s)
            f:SetSize((c == n) and (s - trim) or s, rh)
            f:ClearAllPoints()
            f:SetPoint("TOPLEFT", p, "TOP", -rw / 2 + (c - 1) * s, -y)
            f:Show()
            e.icon = f
            -- its frame (drawn once the pane is placed): the left and top lines a pixel outside the
            -- icon, the right and bottom ones on its last pixel, which is where the next icon's left
            -- (or the next row's top) line falls: neighbours share one line. The row's last icon, and
            -- the last row (or one above a row of another width, a pixel apart), keep theirs outside.
            local cw = (c == n) and (s - trim) or s
            local sharedBelow = sizes[r + 1] ~= nil and sizes[r + 1] == n
            cells[#cells + 1] = { -rw / 2 + (c - 1) * s, y, (c == n) and cw or (cw - px), sharedBelow and (rh - px) or rh }
        end
        rows[#rows + 1] = { rw, rh, y }
        y = y + rh
    end
    for i = k + 1, #p.icons do p.icons[i]:Hide(); p.icons[i].spellID = nil end
    return rows, y - top, widest * s - trim
end

-- reagents: spells whose icon shows how many of their reagent you carry. Each rank its own reagent;
-- the one counted is the highest rank you know (the one the game casts).
local REAGENT_SPELLS = {
    -- Rebirth, ranks 1 to 5: Maple, Stranglethorn, Ashwood, Hornbeam, Ironwood Seed
    rebirth = { ranks = { 20484, 20739, 20742, 20747, 20748 }, items = { 17034, 17035, 17036, 17037, 17038 } },
}
local reagentOf = {}            -- [any rank's spellID] = its entry above
for _, r in pairs(REAGENT_SPELLS) do for _, id in ipairs(r.ranks) do reagentOf[id] = r end end

local function ReagentsOn()
    if not db then return false end
    if ns.BerryMode and ns.BerryMode() then return db.reagentsBerry == true end
    return db.reagents ~= false
end

local function KnownSpell(id)
    return Ask(_G.IsPlayerSpell, id) == true or Ask(_G.IsSpellKnown, id) == true
end

-- the reagent for a spell's highest known rank, and how many you carry; nil for other spells
local rankCache = {}            -- [entry] = { at, index }
local function ReagentCount(spellID)
    local r = spellID and reagentOf[spellID]
    if not r then return nil end
    local c, now = rankCache[r], GetTime()
    if not c or now - c[1] > 5 then
        local best
        for i = #r.ranks, 1, -1 do if KnownSpell(r.ranks[i]) then best = i; break end end
        if not best then for i, id in ipairs(r.ranks) do if id == spellID then best = i end end end
        c = { now, best }; rankCache[r] = c
    end
    local item = c[2] and r.items[c[2]]
    if not item then return nil end
    local fn = (C_Item and C_Item.GetItemCount) or _G.GetItemCount
    return Ask(fn, item) or 0
end

-- one icon's look from its entry: texture, dimmed, range, resource
local function Paint(e)
    local f = e.icon
    f.spellID, f.name = e.spellID, e.name
    -- the picture: looked up and set only when the icon shows another spell (or once a second)
    local texFor = tostring(e.texture or e.spellID)
    if f.texFor ~= texFor or GetTime() - (f.texAt or 0) > 1 then
        f.texFor, f.texAt = texFor, GetTime()
        local tex = e.texture
        if not tex and e.spellID then
            local fn = (C_Spell and C_Spell.GetSpellTexture) or _G.GetSpellTexture
            tex = Ask(fn, e.spellID)
        end
        pcall(f.tex.SetTexture, f.tex, tex or "Interface\\Icons\\INV_Misc_QuestionMark")
    end
    local dim = e.inactive == true
    local inRange = (not dim) and SpellRange(e.spellID)
    local cost, power, pkey
    if not dim and not e.sample then cost, power, pkey = SpellShort(e.spellID) end
    if e.sample and e.sampleFill then cost, power, pkey = 1, e.sampleFill, "energy" end
    local red = (inRange == false) or e.sampleRed
    local look = (red and "r" or "-") .. (dim and "d" or "-") .. (cost and "c" or "-")
    if f.look ~= look then
        f.look = look
        f.tex:SetDesaturated(dim or cost ~= nil)
        if red then f.tex:SetVertexColor(1, 0.3, 0.3)
        elseif dim then f.tex:SetVertexColor(0.45, 0.45, 0.45)
        elseif cost then f.tex:SetVertexColor(0.7, 0.7, 0.7)
        else f.tex:SetVertexColor(1, 1, 1) end
        f:SetAlpha(dim and 0.75 or 1)
    end
    if cost then
        FillResourceFrame(f.res, power, cost, red and COLORS.range or COLORS[pkey] or COLORS.other)
    else
        if f.res:IsShown() then f.res:Hide() end
    end
    if not e.item then ShowGlow(f, false) end
    local n = (not e.sample) and ReagentsOn() and ReagentCount(e.spellID) or nil
    local rtext = n and tostring(n) or ""
    if f.reagentText ~= rtext then
        f.reagentText = rtext
        f.reagent:SetText(rtext)
        if n == 0 then f.reagent:SetTextColor(1, 0.3, 0.3) else f.reagent:SetTextColor(1, 1, 1) end
    end
    if e.sample then
        f.stack:SetText(e.sampleStack or "")
        if f.cd then if e.sampleCd then pcall(f.cd.SetCooldown, f.cd, GetTime() - e.sampleCd * 20, 20) else pcall(f.cd.Clear, f.cd) end end
    end
end

-- entries of an icon pane: from Blizzard's pane, or examples while unlocked
local function Entries(key)
    local list = {}
    if key == "items" or key == "gear" then
        -- items: the trinkets; gear: everything else you wear with a Use: (a weapon such as the Manual
        -- Crown Pummeler, a helm, gloves...). Blizzard's Cooldown Manager tracks none of these.
        local slots = (key == "items") and { 13, 14 } or GEAR_SLOTS
        for _, slot in ipairs(slots) do
            local id = Plain(Ask(GetInventoryItemID, "player", slot))
            if id then
                local spell = C_Item and C_Item.GetItemSpell and Plain(Ask(C_Item.GetItemSpell, id)) or (_G.GetItemSpell and Plain(Ask(GetItemSpell, id)))
                if spell then
                    list[#list + 1] = { slot = slot, texture = Ask(GetInventoryItemTexture, "player", slot), name = spell }
                end
            end
        end
    else
        local items = Items(VIEWERS[key])
        for _, it in ipairs(items or {}) do
            local id = ItemSpell(it)
            -- shown elsewhere: Lightning Shield's charges on the nameplate
            local elsewhere = ns.Totems and ns.Totems.ShowsShield and ns.Totems.ShowsShield(id)
            -- tracked buffs: only the ones up right now
            local skip = elsewhere or (key == "buffs" and not ItemActive(it))
            if not skip then
                list[#list + 1] = { item = it, spellID = id }
            end
        end
    end
    if #list == 0 and db.unlocked then
        local n = ({ essential = 6, buffs = 5, utility = 7, items = 2, gear = 1 })[key] or 4
        for i = 1, n do
            list[i] = { sample = true, texture = "Interface\\Icons\\INV_Misc_QuestionMark",
                sampleCd = (i == 2) and 0.6 or nil, sampleStack = (i == 4) and "2" or nil,
                sampleFill = (key == "essential" and i == 3) and 0.6 or nil, inactive = (key == "buffs" and i % 2 == 0) or nil }
        end
    end
    return list
end

local function FeedIcons(key, entries)
    for _, e in ipairs(entries) do
        if e.item then Mirror(e.item, e.icon) end
        if e.slot and e.icon.cd then
            local start, dur, enable = Ask(GetInventoryItemCooldown, "player", e.slot)
            local pd = Plain(dur)
            if pd ~= nil and pd <= 0 then pcall(e.icon.cd.Clear, e.icon.cd)
            elseif dur ~= nil then pcall(e.icon.cd.SetCooldown, e.icon.cd, start, dur) end
            e.icon.stack:SetText("")
        end
        Paint(e)
    end
end

----------------------------------------------------------------------
-- The main block's bars
----------------------------------------------------------------------

local function MakeBar(parent, withText)
    local b = CreateFrame("StatusBar", nil, parent)
    b:SetStatusBarTexture(BAR_TEX)
    b:SetMinMaxValues(0, 1); b:SetValue(0)
    b.bg = b:CreateTexture(nil, "BACKGROUND")
    b.bg:SetAllPoints()
    b.bg:SetTexture(BAR_TEX)
    Gradient(b.bg, { 0.25, 0.25, 0.25 }, 0.5)                 -- the dark track, as on the nameplates
    -- the resource display's shading, over the fill (it follows the fill as it grows and shrinks)
    local fill = b:GetStatusBarTexture()
    b.shade = b:CreateTexture(nil, "ARTWORK", nil, 6)
    b.shade:SetTexture(GRADIENT_TEXTURE); b.shade:SetAllPoints(fill); b.shade:Hide()
    b.cyl = b:CreateTexture(nil, "ARTWORK", nil, 7)
    b.cyl:SetTexture(CYLINDER_TEXTURE); b.cyl:SetAllPoints(fill); b.cyl:Hide()
    -- (fonts at once: the game refuses text on a font string without one; BarFonts sizes them later)
    b.left = b:CreateFontString(nil, "OVERLAY"); b.left:SetFont(FONT_THIN, 10, "")
    b.left:SetPoint("LEFT", 3, 0); b.left:SetJustifyH("LEFT")
    b.right = b:CreateFontString(nil, "OVERLAY"); b.right:SetFont(FONT_THIN, 10, "")
    b.right:SetPoint("RIGHT", -3, 0); b.right:SetJustifyH("RIGHT")
    return b
end
-- the bar numbers: no outline (at this size the game draws it unevenly round each figure and it
-- clogs the gaps in 6, 8 and 9), a crisp drop shadow instead, one step down and right; the text set
-- on whole pixels (a figure between two pixels is drawn soft)
local function BarFonts(b, h)
    local size = math.max(8, math.floor(h * 0.68 + 0.5))
    local px = Px(b)
    local inset = math.floor(3 / px + 0.5) * px
    for i, fs in ipairs({ b.left, b.right }) do
        fs:SetFont(FONT_THIN, size, "")
        fs:SetShadowColor(0, 0, 0, 1)
        fs:SetShadowOffset(1, -1)
        fs:SetTextColor(1, 1, 1, 1)
        fs:ClearAllPoints()
        if i == 1 then fs:SetPoint("LEFT", b, "LEFT", inset, 0) else fs:SetPoint("RIGHT", b, "RIGHT", -inset, 0) end
        if fs.SetSnapToPixelGrid then pcall(fs.SetSnapToPixelGrid, fs, true) end
    end
end
local function SetColor(b, c)
    if b.color and b.color[1] == c[1] and b.color[2] == c[2] and b.color[3] == c[3] then return end
    b.color = { c[1], c[2], c[3] }
    b:SetStatusBarColor(1, 1, 1, 1)
    Gradient(b:GetStatusBarTexture(), c)
end

-- the resource display's settings: a colour of your own, the track's opacity and the shading
local function Res() return (db and db.res) or ns.CDM_DEFAULTS.res end
local function ResColor(key)
    local c = Res().colors and Res().colors[key]
    if type(c) == "table" and c.r then return { c.r, c.g, c.b } end
    return COLORS[key] or COLORS.other
end
local function ResStyle(b)
    local r = Res()
    b.bg:SetAlpha(math.max(0, math.min(1, r.alpha or 1)))
    local g = math.max(0, math.min(GRADIENT_MAX, r.gradient or 0))
    local c = math.max(0, math.min(CYLINDER_MAX, r.cylinder or 0))
    b.shade:SetVertexColor(1, 1, 1, g); b.shade:SetShown(g > 0)
    b.cyl:SetVertexColor(1, 1, 1, c); b.cyl:SetShown(c > 0)
end

-- a value and its percentage on a bar: plain numbers are written out; hidden ones go to the bar,
-- and to the text as far as the game allows
local function FillBar(b, cur, max, pct)
    pcall(b.SetMinMaxValues, b, 0, max)
    pcall(b.SetValue, b, cur)
    local pc, pm = Plain(cur), Plain(max)
    if pc and pm then
        b.right:SetText(tostring(pc))
        b.left:SetText(pm > 0 and (math.floor(pc / pm * 100 + 0.5) .. "%") or "")
    else
        if not pcall(b.right.SetText, b.right, cur) then b.right:SetText("") end
        if pct == nil or not pcall(b.left.SetFormattedText, b.left, "%d%%", pct) then b.left:SetText("") end
    end
end

local function HealthPercent()
    if _G.UnitHealthPercent then
        local curve = _G.CurveConstants and CurveConstants.ScaleTo100
        local ok, r = pcall(UnitHealthPercent, "player", true, curve)
        if ok then return r end
    end
    return nil
end
local function PowerPercent(ptype)
    if _G.UnitPowerPercent then
        local curve = _G.CurveConstants and CurveConstants.ScaleTo100
        local ok, r = pcall(UnitPowerPercent, "player", ptype, true, curve)
        if ok then return r end
    end
    return nil
end

-- the powers to show: the class's main one (mana for any class that has it), and the current form's
-- when that is another one (a Druid in Cat or Bear Form)
local function Powers()
    local main
    local okM, mm = pcall(UnitPowerMax, "player", MANA)
    if okM and (Plain(mm) or 0) > 0 then main = MANA end
    local okT, cur = pcall(UnitPowerType, "player")
    cur = okT and Plain(cur) or nil
    if not main then main = cur or MANA end
    local extra = (cur and cur ~= main) and cur or nil
    -- Druid: the energy bar in caster and Travel Form too, when that is chosen
    if not extra and main == MANA and Res().druidEnergy then
        local okC, _, class = pcall(UnitClass, "player")
        if okC and class == "DRUID" then extra = ENERGY end
    end
    return main, extra
end

----------------------------------------------------------------------
-- The cast bar
----------------------------------------------------------------------

local cast = { active = false }
local CastFrame
local function ReadCast()
    local name, _, texture, startMS, endMS, spellID
    if UnitCastingInfo then
        local r = { pcall(UnitCastingInfo, "player") }
        if r[1] then name, texture, startMS, endMS, spellID = r[2], r[4], r[5], r[6], r[10] end
    end
    local channel = false
    cast.spellID = (name ~= nil) and spellID or nil      -- a cast (not a channel): its cost is paid at the end
    if name == nil then
        name, _, texture, startMS, endMS = Ask(UnitChannelInfo, "player")
        channel = name ~= nil
    end
    if name == nil then cast.active = false; return end
    local start, stop = Plain(startMS), Plain(endMS)
    if not cast.active or start ~= cast.start or stop ~= cast.stop or channel ~= cast.channel then
        cast.id = (cast.id or 0) + 1                    -- a new cast (or a pushed-back one)
    end
    cast.active, cast.name, cast.channel = true, name, channel
    cast.start, cast.stop = start, stop
end

-- the cast bar's fill, worked out afresh every frame (smooth at any frame rate)
CastFrame = function(bar)
    if not (cast.active and cast.start and cast.stop and cast.stop > cast.start) then return end
    local now = GetTime() * 1000
    local f = (now - cast.start) / (cast.stop - cast.start)
    if cast.channel then f = 1 - f end
    bar:SetMinMaxValues(0, 1); bar:SetValue(math.max(0, math.min(1, f)))
    bar.right:SetText(("%.1f"):format(math.max(0, (cast.stop - now) / 1000)))
end

-- a tracked bar's fill and time, every frame, from Blizzard's own numbers where they can be read
-- (where they are hidden, the copy of Blizzard's bar, which it also sets every frame, does it)
local function TrackedFrame(b)
    local it = b.item
    if not (it and it.GetCooldownValues) then return end
    local ok, exp, dur = pcall(it.GetCooldownValues, it)
    if not ok then return end
    local pe, pd = Plain(exp), Plain(dur)
    if not (pe and pd and pd > 0) then return end
    local left = pe - GetTime()
    if left <= 0 then return end
    b.bar:SetMinMaxValues(0, pd); b.bar:SetValue(left)
    b.time:SetText(("%.1f"):format(left))
end

----------------------------------------------------------------------
-- Drawing it all
----------------------------------------------------------------------

-- Layout only when it changes. Each pane remembers what its layout was built from (sizes, place,
-- the icons in it, the pixel size); the same again, and only the icons' contents are refreshed. Built
-- again anyway every few seconds, and at once after a settings change or a UI scale change.
local layoutGen = 0
local RELAYOUT = 5
local function NeedsLayout(p, s, ...)
    local parts = { layoutGen, Px(p), tostring(db.snap), tostring(db.grid), tostring(db.unlocked),
        s.x or 0, s.y or 0, tostring(p.moving), ... }
    for i = 1, #parts do parts[i] = tostring(parts[i]) end
    local key = table.concat(parts, "|")
    local now = GetTime()
    if p.layoutKey == key and now - (p.layoutAt or 0) < RELAYOUT then return false end
    p.layoutKey, p.layoutAt = key, now
    state.layouts = (state.layouts or 0) + 1
    return true
end
local function Forget(p) p.lines:Done(); p.rings:Done(); p.layoutKey = nil end

local function DrawIconPane(key, label)
    local p = panes[key] or MakePane(key, label)
    local s = Settings(key)
    if not PaneOn(key) then Forget(p); p:Hide(); state.panes[key] = On() and "switched off" or nil; return end
    local entries = Entries(key)
    if #entries == 0 then Forget(p); p:Hide(); state.panes[key] = "nothing to show (none tracked, or none up)"; return end
    local ids = {}
    for i, e in ipairs(entries) do
        ids[i] = tostring(e.spellID or e.slot or "-") .. ":" .. tostring(e.item or "") .. (e.sample and "s" or "")
    end
    -- (the gear row sits on the items row: built again when that one moves, shows or hides)
    local under = ""
    if key == "gear" then
        local ip, is = panes.items, Settings("items") or {}
        under = table.concat({ tostring(is.x), tostring(is.y), tostring(ip and ip:IsShown()), tostring(ip and ip:GetHeight()) }, "/")
    end
    if NeedsLayout(p, s, s.size, s.cap, table.concat(ids, ","), under) then
        p.lines:Done(); p.rings:Done()
        local rows, h, w = LayIcons(p, entries, Boxes(s.size or 32), s.cap, GROW[key], 0)
        if key == "gear" then
            -- fixed on top of the items row, moving with it: by the row itself when it is up, else
            -- where its top line would be
            local ip, is = panes.items, Settings("items") or {}
            Place(p, { x = is.x, y = is.y }, w, h, "bottom")
            if ip and ip:IsShown() and ip:GetNumPoints() > 0 then
                p:ClearAllPoints()
                p:SetPoint("BOTTOM", ip, "TOP", 0, 2)
            end
            p.mover:Hide()                                  -- moved with the items row
        else
            Place(p, s, w, h, GROW[key] == "up" and "bottom" or "top")
        end
        -- after placing (the lines are put on whole pixels): a white frame round each icon, rounded at
        -- all four corners, neighbours sharing a line
        for _, c in ipairs(p.cells or {}) do Ring(p, c[1], c[2], c[3], c[4], h, true) end
        p.rowCount = #rows
        -- and the frames left over from a bigger layout go (the pools hide all past what was just drawn)
        p.lines:Trim(); p.rings:Trim()
    else
        for k, e in ipairs(entries) do e.icon = p.icons[k] end      -- the same icons as last time
    end
    FeedIcons(key, entries)
    p:Show()
    state.panes[key] = #entries .. " icons in " .. (p.rowCount or 0) .. " rows"
end

-- how much healing is on its way to you. The game's own heal prediction calculator first (what
-- Blizzard's bars use since Midnight): it takes heal absorbs off the incoming heals and stops them
-- at your missing health. The raw incoming number only when it is missing: that one counts every
-- heal in full, so it can show more than you will get.
local healCalc, healHow = nil, "-"

-- Your own heal, while you cast it on yourself: the middle of the spell's tooltip range ("Heals ...
-- for 649 to 781"). The game's own prediction for some spells overshoots (Healing Touch rank 6
-- predicted 826 for a 649-781 heal; rank 3 was about right), while the tooltip matches what lands.
-- Cast on someone else, or a spell whose tooltip has no heal range: the game's number as before.
local tipCache = {}           -- [spellID] = middle of the range, or false (no heal range)
local function TooltipHeal(id)
    if not id then return nil end
    if tipCache[id] ~= nil then return tipCache[id] or nil end
    local fn = (C_Spell and C_Spell.GetSpellDescription) or _G.GetSpellDescription
    local desc = fn and Plain(Ask(fn, id))
    if type(desc) ~= "string" or desc == "" then return nil end       -- not loaded yet: ask again later
    local lo, hi = desc:lower():match("heal[^%d]-(%d[%d,]*) to (%d[%d,]*)")
    lo = lo and tonumber((lo:gsub(",", ""))); hi = hi and tonumber((hi:gsub(",", "")))
    tipCache[id] = (lo and hi and hi >= lo) and (lo + hi) / 2 or false
    return tipCache[id] or nil
end
-- who your cast is on: told by the game as you send it (a name, or nothing for yourself)
local sent = {}
local sentFrame = CreateFrame("Frame")
pcall(sentFrame.RegisterUnitEvent or sentFrame.RegisterEvent, sentFrame, "UNIT_SPELLCAST_SENT", "player")
sentFrame:SetScript("OnEvent", function(_, _, unit, target, castGUID, spellID)
    if unit ~= "player" then return end
    sent.target, sent.spell = Plain(target), Plain(spellID)
end)
local function OnYourself()
    local me = UnitName and Plain(Ask(UnitName, "player"))
    local t = sent.target
    if type(t) == "string" then
        if t == "" then return true end
        if me and (t == me or t:match("^" .. me .. "%-")) then return true end
        return false
    end
    -- not told: you heal your target when it is friendly and not you; yourself otherwise
    local okE, ex = pcall(UnitExists, "target")
    if not (okE and Plain(ex)) then return true end
    local okU, isMe = pcall(UnitIsUnit, "target", "player")
    if okU and Plain(isMe) then return true end
    local okF, friend = pcall(UnitIsFriend, "player", "target")
    return not (okF and Plain(friend))
end
local function OwnCastHeal()
    if not (cast.active and not cast.channel and cast.spellID) then return nil end
    local id = Plain(cast.spellID)
    local mid = TooltipHeal(id)
    if not mid or not OnYourself() then return nil end
    return mid, id
end

local function IncomingHeal()
    local mid, id = OwnCastHeal()
    if mid then
        healHow = ("your cast, the middle of its tooltip range (spell %s)"):format(tostring(id))
        return mid
    end
    if _G.CreateUnitHealPredictionCalculator and _G.UnitGetDetailedHealPrediction then
        if healCalc == nil then
            local ok, c = pcall(CreateUnitHealPredictionCalculator)
            healCalc = ok and c or false
        end
        if healCalc and pcall(UnitGetDetailedHealPrediction, "player", nil, healCalc) then
            local ok, amount = pcall(healCalc.GetIncomingHeals, healCalc)
            if ok and amount ~= nil then healHow = "the game's calculator"; return amount end
        end
    end
    healHow = "raw incoming heals"
    return _G.UnitGetIncomingHeals and Ask(UnitGetIncomingHeals, "player")
end

-- healing on its way (a heal being cast on you, yours or anyone's), as on Blizzard's bars: a lighter
-- segment starting where the health fill ends, as long as the heal is, cut off at the bar's end. It
-- works on hidden numbers too: a bar as wide as the health bar, on the same scale, filled to the heal.
local function HealPrediction(p, maxHP)
    local hb = p.health
    if not p.heal then
        -- the bar's text above the heal segment
        p.healthText = CreateFrame("Frame", nil, hb)
        p.healthText:SetAllPoints(hb)
        p.healthText:SetFrameLevel(hb:GetFrameLevel() + 3)
        pcall(hb.left.SetParent, hb.left, p.healthText)
        pcall(hb.right.SetParent, hb.right, p.healthText)
        -- the segment, clipped to the bar
        p.healClip = CreateFrame("Frame", nil, hb)
        p.healClip:SetAllPoints(hb)
        p.healClip:SetFrameLevel(hb:GetFrameLevel() + 1)
        if p.healClip.SetClipsChildren then pcall(p.healClip.SetClipsChildren, p.healClip, true) end
        p.heal = CreateFrame("StatusBar", nil, p.healClip)
        p.heal:SetStatusBarTexture(BAR_TEX)
        p.heal:SetPoint("LEFT", hb:GetStatusBarTexture(), "RIGHT", 0, 0)
        p.heal:SetMinMaxValues(0, 1); p.heal:SetValue(0)
    end
    local c = ResColor("health")
    local light = { c[1] * 0.45 + 0.55, c[2] * 0.45 + 0.55, c[3] * 0.45 + 0.55 }
    if not (p.heal.color and p.heal.color[1] == light[1] and p.heal.color[2] == light[2] and p.heal.color[3] == light[3]) then
        p.heal.color = light
        p.heal:SetStatusBarColor(1, 1, 1, 1)
        Gradient(p.heal:GetStatusBarTexture(), light)
    end
    p.heal:SetAlpha(0.75)
    p.heal:SetSize(hb:GetWidth(), hb:GetHeight())
    pcall(p.heal.SetMinMaxValues, p.heal, 0, maxHP)
    local incoming = IncomingHeal()
    if incoming == nil or not pcall(p.heal.SetValue, p.heal, incoming) then p.heal:SetValue(0) end
end

-- what a cast will spend, as on Blizzard's bars: the end of the power fill picked out in a lighter
-- shade, as long as the cost, while you cast a spell that costs that power. A bar on the power bar's
-- scale, filling right to left from the fill's end (works on hidden numbers), cut off at the bar.
local function CostOverlay(bar)
    if bar.costBar then return bar.costBar end
    bar.textF = CreateFrame("Frame", nil, bar)
    bar.textF:SetAllPoints(bar)
    bar.textF:SetFrameLevel(bar:GetFrameLevel() + 3)
    pcall(bar.left.SetParent, bar.left, bar.textF)
    pcall(bar.right.SetParent, bar.right, bar.textF)
    local clip = CreateFrame("Frame", nil, bar)
    clip:SetAllPoints(bar)
    clip:SetFrameLevel(bar:GetFrameLevel() + 1)
    if clip.SetClipsChildren then pcall(clip.SetClipsChildren, clip, true) end
    local c = CreateFrame("StatusBar", nil, clip)
    c:SetStatusBarTexture(BAR_TEX)
    if c.SetReverseFill then pcall(c.SetReverseFill, c, true) end
    c:SetPoint("RIGHT", bar:GetStatusBarTexture(), "RIGHT", 0, 0)
    c:SetMinMaxValues(0, 1); c:SetValue(0)
    c:Hide()
    bar.costBar = c
    return c
end

local function CostPrediction(bar, ptype)
    local c = CostOverlay(bar)
    local cost
    if cast.active and not cast.channel and cast.spellID and ptype then
        local fn = (C_Spell and C_Spell.GetSpellPowerCost) or _G.GetSpellPowerCost
        local costs = Ask(fn, cast.spellID)
        if type(costs) == "table" then
            for _, e in ipairs(costs) do
                if type(e) == "table" and Plain(e.type) == ptype then cost = e.cost; break end
            end
        end
    end
    if cost == nil or Plain(cost) == 0 then c:Hide(); return end
    local col = bar.color or COLORS.mana
    local light = { col[1] * 0.4 + 0.6, col[2] * 0.4 + 0.6, col[3] * 0.4 + 0.6 }
    if not (c.color and c.color[1] == light[1] and c.color[2] == light[2] and c.color[3] == light[3]) then
        c.color = light
        c:SetStatusBarColor(1, 1, 1, 1)
        Gradient(c:GetStatusBarTexture(), light)
    end
    c:SetAlpha(0.8)
    c:SetSize(bar:GetWidth(), bar:GetHeight())
    local okM, mx = pcall(UnitPowerMax, "player", ptype)
    pcall(c.SetMinMaxValues, c, 0, okM and mx or 1)
    if not pcall(c.SetValue, c, cost) then c:Hide(); return end
    c:Show()
end

----------------------------------------------------------------------
-- Swing timer along the block's top line: the nameplate swing timer's diamond runs along it, left to
-- right for melee, right to left for ranged. For ranged, a thin white arrow inside the top of the
-- health bar points up at the line where the last half second starts (stand still from there for the
-- shot). The timing is the nameplate timer's own (ns.Plates.SwingNow), so the two always agree.
-- Berry Mode keeps its own on / off (off until turned on).
----------------------------------------------------------------------

local function SwingTopOn()
    if not db then return false end
    if ns.BerryMode and ns.BerryMode() then return db.swingTopBerry == true end
    return db.swingTop ~= false
end

local ARROW_HEAD = 3              -- the arrow head's steps, in pixels each side

local function SwingFrame(p)
    local sf = p.swingF
    if sf then return sf end
    sf = CreateFrame("Frame", nil, p.over)
    sf:SetAllPoints(p.over)
    sf:SetFrameLevel(p.over:GetFrameLevel() + 2)
    -- the arrow: a one-pixel shaft and a head of one-pixel steps, so it stays sharp at any size
    sf.arrow = {}
    for i = 1, 1 + 2 * ARROW_HEAD do
        local t = sf:CreateTexture(nil, "OVERLAY", nil, 6)
        t:SetColorTexture(1, 1, 1, 1)
        sf.arrow[i] = t
    end
    sf.pip = sf:CreateTexture(nil, "OVERLAY", nil, 7)
    pcall(sf.pip.SetTexture, sf.pip, ns.MEDIA .. "SwingDiamond", nil, nil, "TRILINEAR")
    if not sf.pip.GetTexture or sf.pip:GetTexture() == nil then sf.pip:SetTexture(ns.MEDIA .. "SwingDiamond") end
    if sf.pip.SetSnapToPixelGrid then pcall(sf.pip.SetSnapToPixelGrid, sf.pip, false) end
    if sf.pip.SetTexelSnappingBias then pcall(sf.pip.SetTexelSnappingBias, sf.pip, 0) end
    local function ArrowShown(v) for _, t in ipairs(sf.arrow) do t:SetShown(v) end end
    sf:SetScript("OnUpdate", function(self)
        local g = self.geo
        local SN = ns.Plates and ns.Plates.SwingNow
        local what, at, red
        if g and SN then
            local ok, a1, a2, a3 = pcall(SN)
            if ok then what, at, red = a1, a2, a3 end
        end
        if not what then self.pip:Hide(); ArrowShown(false); self.state = "nothing to show"; return end
        local L = g.W - 2 * g.C                       -- the straight part of the line
        if what == "ranged" and (red or 0) > 0 then
            -- the arrow's tip touches the line from below, at the start of the last half second
            local t = g.t
            local x = (g.SX and g.SX(g.X0 + g.C + L * red)) or (g.X0 + g.C + L * red)
            local tipY = g.Y0 + t                     -- the first row under the line
            local A = self.arrow
            A[1]:ClearAllPoints(); A[1]:SetSize(t, math.max(t, self.shaft or 8 * t))
            A[1]:SetPoint("TOPLEFT", p, "TOP", x, -tipY)
            for k = 1, ARROW_HEAD do
                for side = 0, 1 do
                    local tx = A[1 + 2 * (k - 1) + side + 1]
                    tx:ClearAllPoints(); tx:SetSize(t, t)
                    tx:SetPoint("TOPLEFT", p, "TOP", x + (side == 0 and -k or k) * t, -(tipY + k * t))
                end
            end
            ArrowShown(true)
            self.arrowX = x
        else
            ArrowShown(false)
        end
        self.pip:ClearAllPoints()
        self.pip:SetPoint("CENTER", p, "TOP", g.X0 + g.C + L * at, -(g.Y0 + g.t / 2))
        self.pip:Show()
        self.state, self.at = what, at
    end)
    p.swingF = sf
    return sf
end

-- after the ring is drawn: the swing frame placed on its top line (or put away). hh: the health bar's height
local function SwingTop(p, r, hh)
    local on = SwingTopOn() and r and r.geo
    if not on then
        if p.swingF then p.swingF:Hide(); p.swingF.geo = nil end
        state.swingTop = SwingTopOn() and "waiting for the bars" or "off"
        return
    end
    local g = r.geo
    local sf = SwingFrame(p)
    sf.geo = g
    -- the arrow's shaft: about two thirds of the health bar, in whole pixels
    sf.shaft = math.max(4, math.floor((hh or 16) * 2 / 3 / g.t + 0.5)) * g.t
    -- the size the nameplate's diamond is on your target at 80% overall size (UIParent units, made the pane's)
    local pw, ph = 4 * g.t, 9 * g.t
    if ns.Plates and ns.Plates.SwingPipSize then
        local okS, w0, h0 = pcall(ns.Plates.SwingPipSize, 0.8)
        local ue = UIParent and UIParent:GetEffectiveScale() or 1
        local pe = p:GetEffectiveScale() or 1
        if okS and type(w0) == "number" and pe > 0 then pw, ph = w0 * ue / pe, h0 * ue / pe end
    end
    sf.pip:SetSize(pw, ph)
    sf:Show()
    state.swingTop = "on"
end

local function DrawBlock()
    local p = panes.block or MakePane("block", "Cooldowns: health, power, cast bar")
    local s = Settings("block")
    if not ResOn() then Forget(p); p:Hide(); return end
    if not p.cast then
        p.cast = MakeBar(p)
        p.cast:SetScript("OnUpdate", ns.Timed("Cooldown panes", function(self) if cast.active then CastFrame(self) end end))
        p.health = MakeBar(p)
        p.power = MakeBar(p)
        p.extra = MakeBar(p)
    end
    SetColor(p.cast, ResColor("cast")); SetColor(p.health, ResColor("health"))
    for _, b in ipairs({ p.health, p.power, p.extra, p.cast }) do ResStyle(b) end
    local main, extra = Powers()
    ReadCast()
    local geo = NeedsLayout(p, s, s.width, s.health, s.power, s.cast, extra and 1 or 0, (cast.active or db.unlocked) and 1 or 0)
    if geo then p.lines:Done(); p.rings:Done() end
    local trim = Trim(p)
    local w = Boxes(s.width) - trim
    local px = Px(p)
    local y = 0
    local n = 0
    local lastStrip
    local function Strip(b, h)
        n = n + 1
        lastStrip = b
        if not geo then y = y + h; return end              -- in place already
        if n > 1 then Seam(p, -w / 2, y - px / 2, w, px) end
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", p, "TOP", -w / 2, -y)
        b:SetSize(w, h)
        BarFonts(b, h)
        b:Show()
        y = y + h
    end
    Strip(p.health, Boxes(s.health or 16))
    local okH, hp = pcall(UnitHealth, "player")
    local okHM, hm = pcall(UnitHealthMax, "player")
    FillBar(p.health, okH and hp or 0, okHM and hm or 1, HealthPercent())
    HealPrediction(p, okHM and hm or 1)
    Strip(p.power, Boxes(s.power or 8))
    SetColor(p.power, ResColor(POWER_KEY[main] or "other"))
    local okP, pw = pcall(UnitPower, "player", main)
    local okPM, pm = pcall(UnitPowerMax, "player", main)
    FillBar(p.power, okP and pw or 0, okPM and pm or 1, PowerPercent(main))
    if extra then
        Strip(p.extra, Boxes(s.power or 8))
        SetColor(p.extra, ResColor(POWER_KEY[extra] or "other"))
        local okE, ev = pcall(UnitPower, "player", extra)
        local okEM, em = pcall(UnitPowerMax, "player", extra)
        FillBar(p.extra, okE and ev or 0, okEM and em or 1, PowerPercent(extra))
    else
        p.extra:Hide()
    end
    -- the cast bar: along the bottom, below whatever bars there are; only while casting (or moving it)
    -- what the cast will spend, on the bar of its power
    CostPrediction(p.power, main)
    if extra then CostPrediction(p.extra, extra) elseif p.extra.costBar then p.extra.costBar:Hide() end
    if cast.active or db.unlocked then
        Strip(p.cast, Boxes(s.cast or 16))
        if cast.active then
            p.cast.left:SetText("")
            pcall(p.cast.left.SetText, p.cast.left, cast.name)
            if cast.start and cast.stop and cast.stop > cast.start then
                CastFrame(p.cast)                       -- and every frame after, from its own OnUpdate
            elseif p.cast.timerId ~= cast.id then
                -- hidden times: the game's own timer drives the bar, started once per cast
                p.cast.timerId = cast.id
                p.cast.right:SetText("")
                local dur = Ask(_G.UnitCastingDuration, "player") or Ask(_G.UnitChannelDuration, "player")
                if not (dur and p.cast.SetTimerDuration and pcall(p.cast.SetTimerDuration, p.cast, dur)) then
                    p.cast:SetMinMaxValues(0, 1); p.cast:SetValue(0.5)
                end
            end
        else
            p.cast.left:SetText("Cast bar"); p.cast.right:SetText("")
            p.cast:SetMinMaxValues(0, 1); p.cast:SetValue(0.6)
        end
    else
        p.cast:Hide()
    end
    if geo then
        -- the bottom bar a pixel shorter: the frame's bottom line lands on a grid line
        if trim > 0 and lastStrip then
            lastStrip:SetHeight(lastStrip:GetHeight() - trim)
            y = y - trim
        end
        -- placed by its top: the bars grow down
        Place(p, s, w, y, "top")
        SwingTop(p, Ring(p, -w / 2, 0, w, y, y), p.health:GetHeight())
        p.lines:Trim(); p.rings:Trim()              -- leftovers from a taller layout go
    end
    p:Show()
    state.panes.block = (extra and "form power shown" or "health and power") .. (cast.active and ", casting" or "")
end

local TimedTracked
local function DrawBars()
    TimedTracked = TimedTracked or ns.Timed("Cooldown panes", TrackedFrame)
    local p = panes.bars or MakePane("bars", "Cooldowns: tracked bars")
    local s = Settings("bars")
    if not PaneOn("bars") then Forget(p); p:Hide(); return end
    p.bars = p.bars or {}
    local list = {}
    -- only the bars whose buff is up right now
    for _, it in ipairs(Items(VIEWERS.bars) or {}) do
        if ItemActive(it) then list[#list + 1] = { item = it, spellID = ItemSpell(it) } end
    end
    if #list == 0 and db.unlocked then
        for i = 1, 3 do list[i] = { sample = true, name = "Tracked bar " .. i, inactive = (i == 3) } end
    end
    if #list == 0 then Forget(p); p:Hide(); state.panes.bars = "nothing to show (none tracked, or none up)"; return end
    local geo = NeedsLayout(p, s, s.width, s.height, #list)
    if geo then p.lines:Done(); p.rings:Done() end
    local trim = Trim(p)
    local w, h = Boxes(s.width) - trim, Boxes(s.height or 16)
    for i, e in ipairs(list) do
        local b = p.bars[i]
        if not b then
            b = CreateFrame("Frame", nil, p)
            -- the icon has a frame of its own, so its rounded corners are cut to the icon (not the row)
            b.iconF = CreateFrame("Frame", nil, b)
            b.icon = b.iconF:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints(); b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            b.bar = MakeBar(b); SetColor(b.bar, COLORS.mana)
            b.name, b.time = b.bar.left, b.bar.right
            b:SetScript("OnUpdate", TimedTracked)
            p.bars[i] = b
        end
        b.item = (not e.inactive) and e.item or nil
        if geo then
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", p, "TOP", -w / 2, -(i - 1) * h)
            b:SetSize(w, h)
            b.iconF:ClearAllPoints(); b.iconF:SetPoint("TOPLEFT"); b.iconF:SetSize(h, h)
            b.bar:ClearAllPoints(); b.bar:SetPoint("TOPLEFT", h, 0); b.bar:SetSize(w - h, h)
            BarFonts(b.bar, h)
        end
        local tex = e.spellID and Ask((C_Spell and C_Spell.GetSpellTexture) or _G.GetSpellTexture, e.spellID)
        pcall(b.icon.SetTexture, b.icon, tex or "Interface\\Icons\\INV_Misc_QuestionMark")
        b.icon:SetDesaturated(e.inactive == true)
        b:SetAlpha(e.inactive and 0.6 or 1)
        if e.item then MirrorBar(e.item, b)
        else b.name:SetText(e.name or ""); b.time:SetText(""); b.bar:SetMinMaxValues(0, 1); b.bar:SetValue(e.inactive and 0 or 0.6) end
        if e.inactive and e.item then b.bar:SetValue(0); b.time:SetText("") end
        b:Show()
        if geo and i > 1 then local px = Px(p); Seam(p, -w / 2, (i - 1) * h - px / 2, w, px) end
    end
    for i = #list + 1, #p.bars do p.bars[i]:Hide() end
    if geo then
        -- the last bar a pixel shorter: the frame's bottom line lands on a grid line
        local total = #list * h - trim
        if trim > 0 and p.bars[#list] then p.bars[#list]:SetHeight(h - trim); p.bars[#list].bar:SetHeight(h - trim) end
        Place(p, s, w, total, "top")
        Ring(p, -w / 2, 0, w, total, total)
        p.lines:Trim(); p.rings:Trim()              -- leftovers from a longer layout go
    end
    p:Show()
    state.panes.bars = #list .. " bars"
end

----------------------------------------------------------------------
-- The pet frame: the resource bars' look for your pet. Its name above; health (its level at the left
-- end, its mood at the right: a face whose mouth smiles, is straight or frowns, pulsing when unhappy),
-- its power, and a thin experience bar while it can still level. Its debuffs in a row above, its
-- skills (from the pet bar) with their cooldowns below; hovering any of them shows the game's tooltip.
-- Nothing on it is clicked: the pet bar stays as it is. The game's pet frame steps aside meanwhile
-- (made see-through; its mouse turned off out of fights only).
----------------------------------------------------------------------

local MOOD = {
    [1] = { tex = "PetMoodUnhappy", color = { 1, 0.29, 0.24 }, text = "Unhappy", pulse = true },
    [2] = { tex = "PetMoodContent", color = { 0.95, 0.82, 0.23 }, text = "Content" },
    [3] = { tex = "PetMoodHappy",   color = { 0.37, 0.83, 0.37 }, text = "Happy" },
}
local DEBUFF_COLORS = {
    Magic = { 0.2, 0.6, 1 }, Curse = { 0.6, 0, 1 }, Disease = { 0.6, 0.4, 0 }, Poison = { 0, 0.6, 0 },
    none = { 0.8, 0, 0 },
}
local NUM_PET_SLOTS = _G.NUM_PET_ACTION_SLOTS or 10

local function PetOn()
    if not db then return false end
    local s = db.pet
    if type(s) ~= "table" then return false end
    if ns.BerryMode and ns.BerryMode() then return s.showBerry == true end
    return s.show ~= false
end

-- the game's pet frame: see-through (and not taking the mouse) while ours shows; back after
local blizzPetHidden = false
local function BlizzardPet(hide)
    local f = _G.PetFrame
    if not f then return end
    if hide then
        if (f:GetAlpha() or 1) ~= 0 then pcall(f.SetAlpha, f, 0) end
        if not InCombat() and f.IsMouseEnabled and f:IsMouseEnabled() then pcall(f.EnableMouse, f, false) end
        blizzPetHidden = true
    elseif blizzPetHidden then
        if InCombat() then return end
        pcall(f.SetAlpha, f, 1); pcall(f.EnableMouse, f, true)
        blizzPetHidden = false
    end
end

-- the pet's mood (1 unhappy, 2 content, 3 happy), its damage share, and where it was read: the game's
-- happiness call; else the game's own pet frame's happiness icon (which part of its picture it shows);
-- else a buff on the pet named for its mood
local moodSeen, xpSeen = {}, {}
local function PetMood()
    local m, dmg = Ask(_G.GetPetHappiness)
    m, dmg = Plain(m), Plain(dmg)
    moodSeen.call = _G.GetPetHappiness and tostring(m) or "no such call"
    if type(m) == "number" and MOOD[m] then return m, dmg, "GetPetHappiness" end
    local function Obj(v) return type(v) == "table" and v or nil end
    local pf = Obj(_G.PetFrame)
    local icon = Obj(_G.PetFrameHappiness) or (pf and (Obj(rawget(pf, "Happiness")) or Obj(rawget(pf, "happiness"))))
    local tex
    if icon then
        tex = Obj(_G.PetFrameHappinessTexture) or Obj(rawget(icon, "texture")) or Obj(rawget(icon, "Texture"))
        if not tex and icon.GetObjectType and icon:GetObjectType() == "Texture" then tex = icon end
    end
    moodSeen.icon = icon and "found" or "none"
    if tex and tex.GetTexCoord and (not icon.IsShown or icon:IsShown()) then
        local l = Plain((tex:GetTexCoord()))
        if type(l) == "number" then
            moodSeen.icon = ("left %.3f"):format(l)
            -- the picture holds the three faces side by side: happy, content, unhappy
            if l < 0.1 then return 3, nil, "pet frame icon" elseif l < 0.3 then return 2, nil, "pet frame icon" elseif l < 0.5 then return 1, nil, "pet frame icon" end
        end
    end
    local WORDS = { { "unhappy", 1 }, { "content", 2 }, { "happy", 3 } }
    for i = 1, 40 do
        local name
        if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
            local a = Ask(C_UnitAuras.GetBuffDataByIndex, "pet", i)
            if type(a) ~= "table" then break end
            name = Plain(a.name)
        elseif _G.UnitBuff then
            name = Plain((Ask(UnitBuff, "pet", i)))
            if not name then break end
        else
            break
        end
        if type(name) == "string" then
            local low = name:lower()
            for _, w in ipairs(WORDS) do
                if low:find(w[1], 1, true) then moodSeen.buff = name; return w[2], nil, "buff: " .. name end
            end
        end
    end
    moodSeen.buff = "none"
    return nil, nil, nil
end

-- Dead or just not called? When a pet dies the game mostly just takes it away, as when it is dismissed;
-- so what we saw of it last decides: dead (or at no health) when it went -> dead, shown as such until a
-- living pet is back; alive when it went -> dismissed or stabled, nothing shown. Kept per character
-- (SKToolsCharDB.petDead), so a reload or logout keeps it.
local lastPet
local function CharDB() return type(_G.SKToolsCharDB) == "table" and _G.SKToolsCharDB or nil end
local function DeadPet()
    local c = CharDB()
    return c and type(c.petDead) == "table" and c.petDead or nil
end
local function SetDeadPet(v)
    local c = CharDB()
    if c then c.petDead = v end
end

-- what there is to show of the pet, or a sample while the panes are unlocked
local function PetData()
    if not Plain(Ask(UnitExists, "pet")) then
        if lastPet then
            if lastPet.dead then SetDeadPet({ name = lastPet.name, level = lastPet.level }) else SetDeadPet(nil) end
            lastPet = nil
        end
        local dp = DeadPet()
        if dp then
            return { dead = true, name = dp.name, level = dp.level, hp = 0, hpMax = 1, pw = 0, pwMax = 1, ptype = FOCUS,
                skills = {}, debuffs = {} }
        end
        if not db.unlocked then return nil end
        return { sample = true, name = "Pet", level = 27, hp = 1104, hpMax = 1490, pw = 55, pwMax = 100, ptype = FOCUS,
            mood = 3, xp = 6120, xpMax = 9800, skills = {}, debuffs = {} }
    end
    local d = { name = Ask(UnitName, "pet"), level = Ask(UnitLevel, "pet") }
    d.hp, d.hpMax = Ask(UnitHealth, "pet"), Ask(UnitHealthMax, "pet")
    -- dead while still there (its corpse), or at no health
    d.dead = Plain(Ask(UnitIsDead, "pet")) == true or Plain(d.hp) == 0
    lastPet = { name = Plain(d.name), level = Plain(d.level), dead = d.dead }
    if d.dead then
        SetDeadPet({ name = lastPet.name, level = lastPet.level })
        return { dead = true, name = d.name, level = d.level, hp = 0, hpMax = 1, pw = 0, pwMax = 1, ptype = FOCUS,
            skills = {}, debuffs = {} }
    end
    SetDeadPet(nil)
    d.ptype = Plain(Ask(UnitPowerType, "pet")) or FOCUS
    d.pw, d.pwMax = Ask(UnitPower, "pet", d.ptype), Ask(UnitPowerMax, "pet", d.ptype)
    d.mood, d.dmg, d.moodFrom = PetMood()
    -- its experience: the game's call; else the game's own pet experience bar (on the pet's page of the
    -- character window), read as it stands. Shown whenever there is any (also when level with you)
    local xp, xpMax = Ask(_G.GetPetExperience)
    xp, xpMax = Plain(xp), Plain(xpMax)
    xpSeen.call = _G.GetPetExperience and (tostring(xp) .. " / " .. tostring(xpMax)) or "no such call"
    d.xpFrom = "GetPetExperience"
    if not (type(xpMax) == "number" and xpMax > 0) then
        local bar = _G.PetPaperDollFrameExpBar
        xpSeen.bar = type(bar) == "table" and "found" or "none"
        if type(bar) == "table" and bar.GetMinMaxValues then
            local okM, _, mx = pcall(bar.GetMinMaxValues, bar)
            local okV, v = pcall(bar.GetValue, bar)
            mx, v = okM and Plain(mx), okV and Plain(v)
            if type(mx) == "number" and mx > 0 then xp, xpMax, d.xpFrom = v or 0, mx, "the game's pet experience bar" end
            xpSeen.bar = tostring(v) .. " / " .. tostring(mx)
        end
    end
    if type(xpMax) == "number" and xpMax > 0 then d.xp, d.xpMax = math.min(xp or 0, xpMax), xpMax else d.xpFrom = nil end
    d.loyalty = Plain(Ask(_G.GetPetLoyalty))
    -- skills: the spells on the pet bar, in its order (arranging the pet bar arranges these), packed
    -- together without its commands (Attack, Follow, Stay, the stances) or empty slots
    d.skills = {}
    if _G.GetPetActionInfo then
        for i = 1, NUM_PET_SLOTS do
            local ok, name, tex, isToken, _, autoAllowed, autoOn, spellID = pcall(GetPetActionInfo, i)
            if ok and Plain(name) and not Plain(isToken) then
                d.skills[#d.skills + 1] = { slot = i, name = name, tex = tex, spellID = Plain(spellID),
                    autoAllowed = Plain(autoAllowed) and true or false,
                    auto = Plain(autoAllowed) and Plain(autoOn) and true or false }
            end
        end
    end
    -- debuffs
    d.debuffs = {}
    for i = 1, 16 do
        local name, icon, count, dtype, dur, expires, instance
        if C_UnitAuras and C_UnitAuras.GetDebuffDataByIndex then
            local a = Ask(C_UnitAuras.GetDebuffDataByIndex, "pet", i)
            if type(a) ~= "table" then break end
            name, icon, count, dtype, dur, expires, instance = a.name, a.icon, a.applications, a.dispelName, a.duration, a.expirationTime, a.auraInstanceID
        elseif _G.UnitDebuff then
            local ok
            ok, name, icon, count, dtype, dur, expires = pcall(UnitDebuff, "pet", i)
            if not (ok and name) then break end
        else
            break
        end
        d.debuffs[#d.debuffs + 1] = { index = i, icon = icon, count = Plain(count), type = Plain(dtype),
            duration = Plain(dur), expires = Plain(expires), instance = Plain(instance) }
    end
    return d
end

local function PetTooltip(self)
    if not _G.GameTooltip then return end
    local d = self.data
    if not d then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    GameTooltip:SetText(Plain(d.name) or "Pet", 1, 1, 1)
    local m = d.mood and MOOD[d.mood]
    if m then
        GameTooltip:AddLine(m.text .. (d.dmg and (": " .. d.dmg .. "% damage") or ""), m.color[1], m.color[2], m.color[3])
    end
    if type(d.loyalty) == "string" and d.loyalty ~= "" then GameTooltip:AddLine(d.loyalty, 0.85, 0.85, 0.85) end
    if d.xpMax then
        GameTooltip:AddLine(("Experience: %d / %d (%d%%)"):format(d.xp, d.xpMax, math.floor(d.xp / d.xpMax * 100 + 0.5)), 0.77, 0.55, 0.94)
    end
    GameTooltip:Show()
end
local function HideTip() if _G.GameTooltip then GameTooltip:Hide() end end

-- the autocast sparkles: SPARKS stars spaced evenly round a square just inside the icon, going round
-- once every SPARK_LAP seconds, each about a fifth of the icon
local SPARKS, SPARK_LAP = 8, 2.4
local function Sparkle(fr, now)
    local size = fr.size or fr:GetWidth() or 22
    if size <= 0 then return end
    local star = math.max(6, size * 0.22)
    local inset = star * 0.5 + 1                       -- the star's middle this far in: wholly inside
    local side = size - 2 * inset                      -- the square the stars run round
    for i = 1, SPARKS do
        local t = fr[i]
        local u = ((now / SPARK_LAP) + (i - 1) / SPARKS) % 1
        local d = u * 4 * side                         -- distance along the square, clockwise from top left
        local x, y
        if d < side then x, y = d, 0
        elseif d < 2 * side then x, y = side, d - side
        elseif d < 3 * side then x, y = 3 * side - d, side
        else x, y = 0, 4 * side - d end
        -- alternate stars a little smaller, and each one twinkling, as the game's shine does
        local k = (i % 2 == 0) and 0.75 or 1
        t:SetSize(star * k, star * k)
        t:SetAlpha(0.75 + 0.25 * math.sin(now * 9 + i))
        t:ClearAllPoints()
        t:SetPoint("CENTER", fr, "TOPLEFT", inset + x, -(inset + y))
    end
end

local function PetSkillIcon(p, i)
    p.skills = p.skills or {}
    local f = p.skills[i]
    if f then return f end
    f = MakeIcon(p)
    f.auto = f.top:CreateTexture(nil, "OVERLAY", nil, 2)
    f.auto:SetTexture(ns.MEDIA .. "PetAutocast")
    f.auto:SetVertexColor(1, 0.82, 0, 1)
    f.auto:SetPoint("CENTER")
    -- autocast: bright sparkles running round just inside the icon's frame (the game's star, added on
    -- top, like its autocast shine but bigger and brighter, and never past the icon's edge)
    f.sparks = CreateFrame("Frame", nil, f.top)
    f.sparks:SetAllPoints(f)
    f.sparks:SetFrameLevel(f.top:GetFrameLevel() + 2)
    for i = 1, SPARKS do
        local t = f.sparks:CreateTexture(nil, "OVERLAY", nil, 3)
        t:SetTexture("Interface\\Cooldown\\star4")
        if t.SetBlendMode then t:SetBlendMode("ADD") end
        t:SetVertexColor(1, 0.9, 0.45, 1)
        f.sparks[i] = t
    end
    f.sparks:SetScript("OnUpdate", function(self) Sparkle(self, GetTime()) end)
    f.sparks:Hide()
    f:SetScript("OnEnter", function(self)
        if not (_G.GameTooltip and self.slot) then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        if not pcall(GameTooltip.SetPetAction, GameTooltip, self.slot) then
            if not (self.spellID and pcall(GameTooltip.SetSpellByID, GameTooltip, self.spellID)) then GameTooltip:SetText(tostring(Plain(self.name) or "")) end
        end
        GameTooltip:Show()
    end)
    p.skills[i] = f
    return f
end

local function PetDebuffIcon(p, i)
    p.debuffs = p.debuffs or {}
    local f = p.debuffs[i]
    if f then return f end
    f = CreateFrame("Frame", nil, p)
    f.border = f:CreateTexture(nil, "BACKGROUND"); f.border:SetAllPoints(); f.border:SetColorTexture(1, 1, 1, 1)
    f.tex = f:CreateTexture(nil, "ARTWORK"); f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.time = f:CreateFontString(nil, "OVERLAY"); f.time:SetFont(FONT_THIN, 9, "OUTLINE")
    f.time:SetPoint("TOP", f, "BOTTOM", 0, -1)
    f.count = f:CreateFontString(nil, "OVERLAY"); f.count:SetFont(FONT, 9, "OUTLINE")
    f.count:SetPoint("BOTTOMRIGHT", -1, 1)
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
        if not _G.GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local ok = false
        if self.instance and GameTooltip.SetUnitDebuffByAuraInstanceID then
            ok = pcall(GameTooltip.SetUnitDebuffByAuraInstanceID, GameTooltip, "pet", self.instance)
        end
        if not ok and self.index then pcall(GameTooltip.SetUnitDebuff, GameTooltip, "pet", self.index) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", HideTip)
    p.debuffs[i] = f
    return f
end

-- The pet's right-click menu (Dismiss, Rename, Abandon...) on the mood face, as on the game's pet frame
-- portrait. It has to be the game's secure unit button, or the menu's actions are blocked. A secure
-- button can't be moved in a fight, and one inside our frame would stop it updating in fights; so it
-- is a frame of its own over the face, lined up out of fights, shown with your pet by the game itself
-- (RegisterUnitWatch). Left click does nothing; the pet's tooltip shows on hover.
local menuBtn, menuWanted, menuAt
local function PetMenuButton()
    if menuBtn ~= nil then return menuBtn or nil end
    local ok, b = pcall(CreateFrame, "Button", "SKToolsPetMenuButton", UIParent, "SecureUnitButtonTemplate")
    if not (ok and b) then menuBtn = false; return nil end
    b:SetAttribute("unit", "pet")
    b:SetAttribute("*type2", "togglemenu")
    b:SetAttribute("type2", "togglemenu")
    b:RegisterForClicks("RightButtonUp")
    b:SetFrameStrata("MEDIUM")
    b:HookScript("OnEnter", function(self) if panes.pet and panes.pet:IsShown() then PetTooltip(panes.pet) end end)
    b:HookScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
    b:Hide()
    menuBtn = b
    return b
end
-- out of fights: over the face (in UIParent's units), watched by the game while wanted; else put away
local function PlaceMenuButton(p)
    local want = p and p:IsShown() and p.disc and true or false
    if InCombat() then return end
    local b = want and PetMenuButton() or (menuBtn or nil)
    if not b then return end
    if want then
        local l, bt, w, h = p.disc:GetLeft(), p.disc:GetBottom(), p.disc:GetWidth(), p.disc:GetHeight()
        local ue, de = UIParent:GetEffectiveScale() or 1, p.disc:GetEffectiveScale() or 1
        if not (l and bt and w and h) then return end
        local k = de / ue
        local key = ("%.2f|%.2f|%.2f|%.2f|%d"):format(l * k, bt * k, w * k, h * k, p:GetFrameLevel() or 0)
        if menuAt ~= key then
            menuAt = key
            b:ClearAllPoints()
            b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l * k, bt * k)
            b:SetSize(w * k, h * k)
            b:SetFrameLevel((p:GetFrameLevel() or 0) + 40)       -- under the mover (+50) while unlocked
        end
        if not menuWanted then
            menuWanted = true
            if _G.RegisterUnitWatch then pcall(RegisterUnitWatch, b) else b:Show() end
        end
    elseif menuWanted then
        menuWanted = false
        if _G.UnregisterUnitWatch then pcall(UnregisterUnitWatch, b) end
        b:Hide()
    end
end

-- Clicking a skill on the pet frame turns its autocast on or off (nothing else). That is protected, so
-- each icon gets a secure button of its own over it running the game's /petautocasttoggle for that
-- skill: frames of their own (one inside ours would stop it updating in fights), lined up and labelled
-- out of fights (a pet called mid-fight: clickable once it ends), shown with your pet by the game
-- itself. Hovering shows the skill's tooltip as before.
local autoBtns, autoAt = {}, {}
local function AutoButton(i)
    local b = autoBtns[i]
    if b ~= nil then return b or nil end
    local ok, nb = pcall(CreateFrame, "Button", "SKToolsPetAutocast" .. i, UIParent, "SecureActionButtonTemplate")
    if not (ok and nb) then autoBtns[i] = false; return nil end
    nb:RegisterForClicks("AnyUp", "AnyDown")
    nb:SetAttribute("type", "macro")
    -- the game's unit watch shows it while this unit exists: without it, it stays hidden for good
    nb:SetAttribute("unit", "pet")
    nb:SetFrameStrata("MEDIUM")
    nb:HookScript("OnEnter", function(self)
        local f = self.icon
        local fn = f and f:GetScript("OnEnter")
        if fn then fn(f) end
    end)
    nb:HookScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
    nb:Hide()
    nb.watched = false
    autoBtns[i] = nb
    return nb
end
local function AutoWatch(b, on)
    if on == b.watched then return end
    b.watched = on
    if on then
        if _G.RegisterUnitWatch then pcall(RegisterUnitWatch, b) else b:Show() end
    else
        if _G.UnregisterUnitWatch then pcall(UnregisterUnitWatch, b) end
        b:Hide()
    end
end
-- out of fights: one over each skill that can autocast, labelled with its toggle; the rest put away
local function PlaceAutoButtons(p, skills)
    if InCombat() then return end
    local n = (p and p:IsShown() and skills) and #skills or 0
    local ue = UIParent:GetEffectiveScale() or 1
    for i = 1, math.max(n, #autoBtns) do
        local e = i <= n and skills[i] or nil
        local f = e and p.skills and p.skills[i]
        local name = e and e.autoAllowed and Plain(e.name)
        local b = (name and f) and AutoButton(i) or autoBtns[i] or nil
        if b then
            if name and f and f:IsShown() and f:GetLeft() then
                local k = (f:GetEffectiveScale() or 1) / ue
                local key = ("%.2f|%.2f|%.2f|%s"):format(f:GetLeft() * k, f:GetBottom() * k, f:GetWidth() * k, name)
                if autoAt[i] ~= key then
                    autoAt[i] = key
                    b:ClearAllPoints()
                    b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", f:GetLeft() * k, f:GetBottom() * k)
                    b:SetSize(f:GetWidth() * k, f:GetHeight() * k)
                    b:SetFrameLevel((p:GetFrameLevel() or 0) + 40)
                    b:SetAttribute("macrotext", "/petautocasttoggle " .. name)
                end
                b.icon = f
                AutoWatch(b, true)
            else
                AutoWatch(b, false)
                autoAt[i] = nil
            end
        end
    end
end

local function TimeLeft(v)
    if v >= 60 then return math.floor(v / 60 + 0.5) .. "m" end
    return math.floor(v + 0.5) .. "s"
end

local function DrawPet()
    local p = panes.pet or MakePane("pet", "Pet frame")
    local s = Settings("pet")
    local on = PetOn()
    local d = on and PetData() or nil
    BlizzardPet(on and s.hideBlizzard ~= false)
    if not d or d.sample then PlaceMenuButton(nil); PlaceAutoButtons(nil) end
    if not d then Forget(p); p:Hide(); state.panes.pet = on and "no pet" or "off"; return end
    if not p.health then
        p.health = MakeBar(p); p.power = MakeBar(p); p.xp = MakeBar(p)
        SetColor(p.xp, { 0.62, 0.40, 0.85 })
        p.top = CreateFrame("Frame", nil, p)
        p.top:SetAllPoints(); p.top:SetFrameLevel(p:GetFrameLevel() + 45)   -- over the ring's layer
        -- (each given a font at once: the game refuses text on a font string without one)
        p.name = p:CreateFontString(nil, "OVERLAY"); p.name:SetFont(FONT, 12, "OUTLINE")
        p.name:SetJustifyH("LEFT")
        p.lvl = p.top:CreateFontString(nil, "OVERLAY"); p.lvl:SetFont(FONT, 12, "OUTLINE")
        p.hpText = p.top:CreateFontString(nil, "OVERLAY"); p.hpText:SetFont(FONT_THIN, 10, "")
        p.pwText = p.top:CreateFontString(nil, "OVERLAY"); p.pwText:SetFont(FONT_THIN, 8, "")
        p.disc = p.top:CreateTexture(nil, "ARTWORK")
        p.disc:SetTexture(ns.MEDIA .. "Circle"); p.disc:SetVertexColor(0.07, 0.07, 0.07, 0.85)
        p.mood = p.top:CreateTexture(nil, "OVERLAY")
        p.mood:SetPoint("CENTER", p.disc, "CENTER")
        -- "DEAD" across the whole frame, over everything on it
        p.deadF = CreateFrame("Frame", nil, p)
        p.deadF:SetAllPoints(); p.deadF:SetFrameLevel(p:GetFrameLevel() + 48)
        p.deadTex = p.deadF:CreateTexture(nil, "OVERLAY")
        p.deadTex:SetTexture(ns.MEDIA .. "PetDead")
        p.deadF:Hide()
        -- the unhappy face pulses
        p.top:SetScript("OnUpdate", function()
            if p.moodPulse then
                p.mood:SetAlpha(0.55 + 0.45 * (0.5 + 0.5 * math.sin(GetTime() * 2 * math.pi / 1.2)))
            elseif p.mood:GetAlpha() ~= 1 then p.mood:SetAlpha(1) end
        end)
        p:EnableMouse(true)
        p:SetScript("OnEnter", PetTooltip); p:SetScript("OnLeave", HideTip)
    end
    p.data = d
    SetColor(p.health, ResColor("health"))
    SetColor(p.power, ResColor(POWER_KEY[d.ptype] or "other"))
    for _, b in ipairs({ p.health, p.power, p.xp }) do ResStyle(b); b.left:SetText(""); b.right:SetText("") end
    local hasXP = d.xpMax ~= nil
    local nd, nk = #d.debuffs, #d.skills
    local geo = NeedsLayout(p, s, s.width, s.health, s.power, s.xp, s.icon, s.debuff, hasXP and 1 or 0, nd, nk)
    if geo then p.lines:Done(); p.rings:Done() end
    -- sizes as set, in whole screen pixels (not whole grid boxes like the cooldown panes: a slider step
    -- then did nothing for several steps and jumped a box at once); only its place snaps to the grid
    local px = Px(p)
    local function Pix(v, def) return math.max(px, math.floor((tonumber(v) or def) / px + 0.5) * px) end
    local w = Pix(s.width, 160)
    local hh, ph, xh = Pix(s.health, 16), Pix(s.power, 8), Pix(s.xp, 3)
    local ds, ks = Pix(s.debuff, 20), Pix(s.icon, 22)
    local fs = math.max(9, math.floor(hh * 0.68 + 0.5))
    local y = 0
    -- debuffs above
    local rowD = nd > 0 and (ds + 12) or 0
    -- the name line
    local nameH = fs + 4
    local barsTop = rowD + nameH
    local now = GetTime()
    for i, e in ipairs(d.debuffs) do
        local f = PetDebuffIcon(p, i)
        f.index, f.instance = e.index, e.instance
        if geo then
            f:ClearAllPoints(); f:SetSize(ds, ds)
            f:SetPoint("TOPLEFT", p, "TOP", -w / 2 + (i - 1) * (ds + 4), 0)
            f.tex:ClearAllPoints(); f.tex:SetPoint("TOPLEFT", px, -px); f.tex:SetPoint("BOTTOMRIGHT", -px, px)
            f.time:SetFont(FONT_THIN, math.max(8, math.floor(ds * 0.45)), "OUTLINE")
            f.count:SetFont(FONT, math.max(8, math.floor(ds * 0.42)), "OUTLINE")
        end
        pcall(f.tex.SetTexture, f.tex, e.icon)
        local c = DEBUFF_COLORS[e.type or "none"] or DEBUFF_COLORS.none
        f.border:SetColorTexture(c[1], c[2], c[3], 1)
        local left = type(e.expires) == "number" and e.expires > 0 and (e.expires - now) or nil
        f.time:SetText(left and left > 0 and TimeLeft(left) or "")
        f.count:SetText(type(e.count) == "number" and e.count > 1 and tostring(e.count) or "")
        f:Show()
    end
    for i = nd + 1, #(p.debuffs or {}) do p.debuffs[i]:Hide() end
    -- the bars
    y = barsTop
    local function Strip(b, h, n)
        if geo then
            if n > 1 then Seam(p, -w / 2, y - px / 2, w, px) end
            b:ClearAllPoints(); b:SetPoint("TOPLEFT", p, "TOP", -w / 2, -y); b:SetSize(w, h); b:Show()
        end
        y = y + h
    end
    Strip(p.health, hh, 1)
    pcall(p.health.SetMinMaxValues, p.health, 0, d.hpMax or 1); pcall(p.health.SetValue, p.health, d.hp or 0)
    Strip(p.power, ph, 2)
    pcall(p.power.SetMinMaxValues, p.power, 0, d.pwMax or 1); pcall(p.power.SetValue, p.power, d.pw or 0)
    if hasXP then
        Strip(p.xp, xh, 3)
        p.xp:SetMinMaxValues(0, d.xpMax); p.xp:SetValue(d.xp or 0)
    else
        p.xp:Hide()
    end
    local barsBottom = y
    -- texts and the mood on the bars
    if d.dead then
        p.hpText:SetText(""); p.pwText:SetText("")
    else
        if not pcall(p.hpText.SetFormattedText, p.hpText, "%s / %s", d.hp, d.hpMax) then p.hpText:SetText("") end
        if not pcall(p.pwText.SetFormattedText, p.pwText, "%s / %s", d.pw, d.pwMax) then p.pwText:SetText("") end
    end
    p.lvl:SetText(Plain(d.level) and tostring(Plain(d.level)) or "")
    p.name:SetText(Plain(d.name) or "")
    -- dead: name and level greyed, "DEAD" over it all (the bars are empty, the rest gone)
    local grey = d.dead and 0.55 or nil
    if grey then p.name:SetTextColor(grey, grey, grey); p.lvl:SetTextColor(grey, grey, grey)
    else p.name:SetTextColor(1, 1, 1); p.lvl:SetTextColor(1, 0.82, 0) end
    p.deadF:SetShown(d.dead == true)
    local m = (not d.dead) and d.mood and MOOD[d.mood]
    if m then
        p.mood:SetTexture(ns.MEDIA .. m.tex)
        p.mood:SetVertexColor(m.color[1], m.color[2], m.color[3], 1)
        p.mood:Show(); p.disc:Show()
    else
        p.mood:Hide(); p.disc:Hide()
    end
    p.moodPulse = m and m.pulse or nil
    if geo then
        p.name:SetFont(FONT, fs, "OUTLINE")
        p.name:ClearAllPoints(); p.name:SetPoint("BOTTOMLEFT", p, "TOP", -w / 2 + 1, -(barsTop - 2))
        p.lvl:SetFont(FONT, fs, "OUTLINE")
        p.lvl:ClearAllPoints(); p.lvl:SetPoint("LEFT", p.health, "LEFT", 4, 0)
        for t, b in pairs({ [p.hpText] = p.health, [p.pwText] = p.power }) do
            t:SetFont(FONT_THIN, math.max(8, math.floor(b:GetHeight() * 0.68 + 0.5)), "")
            t:SetShadowColor(0, 0, 0, 1); t:SetShadowOffset(1, -1); t:SetTextColor(1, 1, 1)
            t:ClearAllPoints(); t:SetPoint("CENTER", b, "CENTER", 0, 0)
        end
        local ms = math.max(8, hh - 2 * px)
        p.disc:ClearAllPoints(); p.disc:SetSize(ms, ms); p.disc:SetPoint("RIGHT", p.health, "RIGHT", -2 * px, 0)
        p.mood:SetSize(ms, ms)
        Ring(p, -w / 2, barsTop, w, barsBottom - barsTop, barsBottom - barsTop)
        -- "DEAD": the frame's width (the picture is four times as wide as tall), centred on the bars
        local dw = w * 1.05
        p.deadTex:ClearAllPoints(); p.deadTex:SetSize(dw, dw / 4)
        p.deadTex:SetPoint("CENTER", p, "TOP", 0, -(barsTop + barsBottom) / 2)
    end
    -- skills below
    y = barsBottom + 5
    for i, e in ipairs(d.skills) do
        local f = PetSkillIcon(p, i)
        f.slot, f.spellID, f.name = e.slot, e.spellID, e.name
        if geo then
            f:ClearAllPoints(); SizeIcon(f, ks)
            f:SetPoint("TOPLEFT", p, "TOP", -w / 2 + (i - 1) * (ks + 4), -y)
            f.auto:SetSize(ks + 4, ks + 4)
            f.sparks.size = ks
            Ring(p, -w / 2 + (i - 1) * (ks + 4), y, ks, ks, ks)
        end
        pcall(f.tex.SetTexture, f.tex, e.tex)
        -- autocast on: the sparkles (the dashed ring stands in where the star texture will not load)
        f.sparkling = e.auto
        local starOK = f.sparks[1] and f.sparks[1]:GetTexture() ~= nil
        f.sparks:SetShown(e.auto and starOK)
        f.auto:SetShown(e.auto and not starOK)
        if f.cd and _G.GetPetActionCooldown then
            local st, dur, en = Ask(GetPetActionCooldown, e.slot)
            if st and dur then pcall(f.cd.SetCooldown, f.cd, st, dur) end
            if Plain(en) == 0 or Plain(dur) == 0 then pcall(f.cd.Clear, f.cd) end
        end
        f:Show()
    end
    for i = nk + 1, #(p.skills or {}) do p.skills[i]:Hide() end
    if nk > 0 then y = y + ks end
    if geo then
        Place(p, s, w, math.max(y, barsBottom), "top", barsTop)
        p.lines:Trim(); p.rings:Trim()
    end
    p:Show()
    if not d.sample then PlaceMenuButton(p); PlaceAutoButtons(p, d.dead and {} or d.skills) end
    state.panes.pet = (d.sample and "sample" or "pet") .. (" %d skills, %d debuffs%s"):format(nk, nd, hasXP and ", experience" or "")
end


----------------------------------------------------------------------
-- The focus frame: the pet frame's look for your focus. Its name above (right-aligned), health (its
-- level at the left end) and power; a cast bar under them only while it casts, as on the nameplates
-- (yellow, deep orange when aimed at you; the spell's icon at the right end, the colour receding
-- towards it); your debuffs on it above and the buffs it cast on itself below, both right-aligned.
-- A buff that makes it immune, or turns your damage away, gets a gold border and a gold shield.
----------------------------------------------------------------------

local FOCUS_SHIELD = {      -- by spell ID, and by name for ranks and clients not listed
    ids = { [642] = true, [1020] = true, [498] = true, [5573] = true, [1022] = true, [5599] = true, [10278] = true,
        [11958] = true, [45438] = true, [19263] = true, [31224] = true, [23920] = true, [19752] = true,
        [48707] = true, [710] = true, [18647] = true },
    names = { ["Divine Shield"] = true, ["Divine Protection"] = true, ["Blessing of Protection"] = true,
        ["Hand of Protection"] = true, ["Ice Block"] = true, ["Deterrence"] = true, ["Cloak of Shadows"] = true,
        ["Spell Reflection"] = true, ["Divine Intervention"] = true, ["Anti-Magic Shell"] = true, ["Banish"] = true,
        ["Invulnerability"] = true, ["Immune"] = true },
}
local function FocusShield(id, name)
    id, name = Plain(id), Plain(name)
    return (type(id) == "number" and FOCUS_SHIELD.ids[id]) or (type(name) == "string" and FOCUS_SHIELD.names[name]) or false
end

local function FocusOn()
    if not db then return false end
    local s = db.focus
    if type(s) ~= "table" then return false end
    if ns.BerryMode and ns.BerryMode() then return s.showBerry == true end
    return s.show ~= false
end

-- the game's focus frame: see-through (and not taking the mouse) while ours shows; back after
local blizzFocusHidden = false
local function BlizzardFocus(hide)
    local f = _G.FocusFrame
    if type(f) ~= "table" or not f.SetAlpha then return end
    if hide then
        if (f:GetAlpha() or 1) ~= 0 then pcall(f.SetAlpha, f, 0) end
        if not InCombat() and f.IsMouseEnabled and f:IsMouseEnabled() then pcall(f.EnableMouse, f, false) end
        blizzFocusHidden = true
    elseif blizzFocusHidden then
        if InCombat() then return end
        pcall(f.SetAlpha, f, 1); pcall(f.EnableMouse, f, true)
        blizzFocusHidden = false
    end
end

-- one unit's auras by filter: the modern call, else the old one
local function FocusAuras(filter, limit, keep)
    local out = {}
    for i = 1, 40 do
        local a
        if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
            a = Ask(C_UnitAuras.GetAuraDataByIndex, "focus", i, filter)
            if type(a) ~= "table" then break end
        elseif _G.UnitAura then
            local ok, name, icon, count, dtype, dur, expires, source, _, _, spellID = pcall(UnitAura, "focus", i, filter)
            if not (ok and name) then break end
            a = { name = name, icon = icon, applications = count, dispelName = dtype, duration = dur,
                expirationTime = expires, sourceUnit = source, spellId = spellID }
        else
            break
        end
        if keep == nil or keep(a) then
            out[#out + 1] = { index = i, icon = a.icon, count = Plain(a.applications), type = Plain(a.dispelName),
                duration = Plain(a.duration), expires = Plain(a.expirationTime), instance = Plain(a.auraInstanceID),
                filter = filter, shield = FocusShield(a.spellId, a.name) }
            if #out >= limit then break end
        end
    end
    return out
end

-- its own buffs: cast by itself (where the game says who cast it; where it will not say, kept)
local function SelfCast(a)
    local src = a.sourceUnit
    if src == nil then return true end
    local ok, same = pcall(UnitIsUnit, src, "focus")
    if not ok or issecret(same) then return true end
    if same == true then return true end
    return FocusShield(a.spellId, a.name) and true or false     -- a shield on it counts, whoever cast it
end

-- what there is to show of the focus, or a sample while the panes are unlocked
local function FocusData()
    if not Plain(Ask(UnitExists, "focus")) then
        if not db.unlocked then return nil end
        return { sample = true, name = "Focus", level = 18, hp = 412, hpMax = 588, pw = 220, pwMax = 300, ptype = 0,
            cast = { name = "Lightning Bolt", tex = "Interface\\Icons\\Spell_Nature_Lightning", sample = true },
            debuffs = { { icon = "Interface\\Icons\\Ability_Rogue_Rupture", expires = 0 } },
            buffs = { { icon = "Interface\\Icons\\Spell_Holy_DivineIntervention", shield = true } } }
    end
    local d = { name = Ask(UnitName, "focus"), level = Ask(UnitLevel, "focus") }
    d.hp, d.hpMax = Ask(UnitHealth, "focus"), Ask(UnitHealthMax, "focus")
    d.dead = Plain(Ask(UnitIsDead, "focus")) == true
    d.ptype = Plain(Ask(UnitPowerType, "focus")) or 0
    d.pw, d.pwMax = Ask(UnitPower, "focus", d.ptype), Ask(UnitPowerMax, "focus", d.ptype)
    d.debuffs = FocusAuras("HARMFUL|PLAYER", 8)
    d.buffs = FocusAuras("HELPFUL", 8, SelfCast)
    -- its cast or channel
    local name, tex, startMs, endMs, channel
    local r = { pcall(UnitCastingInfo or function() end, "focus") }
    if r[1] and r[2] ~= nil then name, tex, startMs, endMs = r[2], r[4], r[5], r[6] end
    if name == nil and UnitChannelInfo then
        r = { pcall(UnitChannelInfo, "focus") }
        if r[1] and r[2] ~= nil then name, tex, startMs, endMs, channel = r[2], r[4], r[5], r[6], true end
    end
    if name ~= nil then d.cast = { name = name, tex = tex, start = Plain(startMs), stop = Plain(endMs), channel = channel } end
    return d
end

local function FocusTooltip(self)
    if not _G.GameTooltip then return end
    GameTooltip:SetOwner(self, "ANCHOR_TOP")
    if not (Plain(Ask(UnitExists, "focus")) and pcall(GameTooltip.SetUnit, GameTooltip, "focus")) then
        GameTooltip:SetText("Focus", 1, 1, 1)
    end
    GameTooltip:Show()
end

local function FocusAuraIcon(p, list, i)
    p[list] = p[list] or {}
    local f = p[list][i]
    if f then return f end
    f = CreateFrame("Frame", nil, p)
    f.border = f:CreateTexture(nil, "BACKGROUND"); f.border:SetAllPoints(); f.border:SetColorTexture(1, 1, 1, 1)
    f.tex = f:CreateTexture(nil, "ARTWORK"); f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.time = f:CreateFontString(nil, "OVERLAY"); f.time:SetFont(FONT_THIN, 9, "OUTLINE")
    f.time:SetPoint("TOP", f, "BOTTOM", 0, -1)
    f.count = f:CreateFontString(nil, "OVERLAY"); f.count:SetFont(FONT, 9, "OUTLINE")
    f.count:SetPoint("BOTTOMRIGHT", -1, 1)
    -- the gold shield (a shape, not only a colour): immune, or your damage turned away
    f.shield = f:CreateTexture(nil, "OVERLAY", nil, 2)
    f.shield:SetTexture("Interface\\Icons\\INV_Shield_06"); f.shield:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.shieldBack = f:CreateTexture(nil, "OVERLAY", nil, 1); f.shieldBack:SetColorTexture(1, 0.82, 0.2, 1)
    f.shield:Hide(); f.shieldBack:Hide()
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
        if not _G.GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        local ok = false
        local harm = self.filter and self.filter:find("HARMFUL")
        if self.instance then
            local fn = harm and GameTooltip.SetUnitDebuffByAuraInstanceID or GameTooltip.SetUnitBuffByAuraInstanceID
            if fn then ok = pcall(fn, GameTooltip, "focus", self.instance) end
        end
        if not ok and self.index then pcall(GameTooltip.SetUnitAura, GameTooltip, "focus", self.index, self.filter) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", HideTip)
    p[list][i] = f
    return f
end

-- the cast bar's fill where the game gives only start and end times: worked out every frame
local function FocusCastFrame(c)
    local fb = c.fallback
    if not fb then return end
    local now = GetTime() * 1000
    local left = math.max(0, fb.e - now)
    c.yellow:SetValue(left); c.orange:SetValue(left)
    c.time:SetText(("%.1f"):format(left / 1000))
end

local function DrawFocus()
    local p = panes.focus or MakePane("focus", "Focus frame")
    local s = Settings("focus")
    local on = FocusOn()
    local d = on and FocusData() or nil
    BlizzardFocus(on and s.hideBlizzard ~= false)
    if not d then Forget(p); p:Hide(); state.panes.focus = on and "no focus" or "off"; return end
    if not p.health then
        p.health = MakeBar(p); p.power = MakeBar(p)
        p.top = CreateFrame("Frame", nil, p)
        p.top:SetAllPoints(); p.top:SetFrameLevel(p:GetFrameLevel() + 45)
        p.name = p:CreateFontString(nil, "OVERLAY"); p.name:SetFont(FONT, 12, "OUTLINE")
        p.name:SetJustifyH("RIGHT")
        p.lvl = p.top:CreateFontString(nil, "OVERLAY"); p.lvl:SetFont(FONT, 12, "OUTLINE")
        p.hpText = p.top:CreateFontString(nil, "OVERLAY"); p.hpText:SetFont(FONT_THIN, 10, "")
        p.pwText = p.top:CreateFontString(nil, "OVERLAY"); p.pwText:SetFont(FONT_THIN, 8, "")
        -- the cast bar: dark behind, the colour running from the icon at the right end and receding to it
        local c = CreateFrame("Frame", nil, p)
        c.back = c:CreateTexture(nil, "BACKGROUND"); c.back:SetAllPoints(); c.back:SetColorTexture(0.06, 0.06, 0.07, 0.95)
        c.icon = c:CreateTexture(nil, "ARTWORK"); c.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        c.yellow = CreateFrame("StatusBar", nil, c); c.orange = CreateFrame("StatusBar", nil, c)
        for _, b in ipairs({ c.yellow, c.orange }) do
            b:SetStatusBarTexture("Interface\\Buttons\\WHITE8x8")
            if b.SetReverseFill then b:SetReverseFill(true) end
            b:SetMinMaxValues(0, 1); b:SetValue(1)
        end
        c.orange:SetFrameLevel(c.yellow:GetFrameLevel() + 1)
        c.text = CreateFrame("Frame", nil, c); c.text:SetAllPoints(); c.text:SetFrameLevel(c.orange:GetFrameLevel() + 1)
        c.name = c.text:CreateFontString(nil, "OVERLAY"); c.name:SetFont(FONT_THIN, 9, "OUTLINE"); c.name:SetJustifyH("RIGHT")
        c.time = c.text:CreateFontString(nil, "OVERLAY"); c.time:SetFont(FONT_THIN, 9, "OUTLINE")
        c:SetScript("OnUpdate", FocusCastFrame)
        c:Hide()
        p.cast = c
        p:EnableMouse(true)
        p:SetScript("OnEnter", FocusTooltip); p:SetScript("OnLeave", HideTip)
    end
    p.data = d
    SetColor(p.health, ResColor("health"))
    SetColor(p.power, ResColor(POWER_KEY[d.ptype] or "other"))
    for _, b in ipairs({ p.health, p.power }) do ResStyle(b); b.left:SetText(""); b.right:SetText("") end
    local nd, nb = #d.debuffs, #d.buffs
    local casting = d.cast ~= nil
    local geo = NeedsLayout(p, s, s.width, s.health, s.power, s.cast, s.debuff, s.buff, nd, nb, casting and 1 or 0)
    if geo then p.lines:Done(); p.rings:Done() end
    local px = Px(p)
    local function Pix(v, def) return math.max(px, math.floor((tonumber(v) or def) / px + 0.5) * px) end
    local w = Pix(s.width, 160)
    local hh, ph, ch = Pix(s.health, 16), Pix(s.power, 8), Pix(s.cast, 14)
    local ds, bs = Pix(s.debuff, 20), Pix(s.buff, 20)
    local fs = math.max(9, math.floor(hh * 0.68 + 0.5))
    local now = GetTime()
    -- an aura row, right-aligned from the frame's right edge
    local function Row(list, key, size, top)
        for i, e in ipairs(list) do
            local f = FocusAuraIcon(p, key, i)
            f.index, f.instance, f.filter = e.index, e.instance, e.filter
            if geo then
                f:ClearAllPoints(); f:SetSize(size, size)
                f:SetPoint("TOPRIGHT", p, "TOP", w / 2 - (i - 1) * (size + 4), -top)
                f.tex:ClearAllPoints(); f.tex:SetPoint("TOPLEFT", px, -px); f.tex:SetPoint("BOTTOMRIGHT", -px, px)
                f.time:SetFont(FONT_THIN, math.max(8, math.floor(size * 0.45)), "OUTLINE")
                f.count:SetFont(FONT, math.max(8, math.floor(size * 0.42)), "OUTLINE")
                local sh = math.max(8, math.floor(size * 0.5 + 0.5))
                f.shieldBack:ClearAllPoints(); f.shieldBack:SetSize(sh + 2 * px, sh + 2 * px)
                f.shieldBack:SetPoint("CENTER", f, "TOPRIGHT", -px, -px)
                f.shield:ClearAllPoints(); f.shield:SetSize(sh, sh); f.shield:SetPoint("CENTER", f.shieldBack, "CENTER")
            end
            pcall(f.tex.SetTexture, f.tex, e.icon)
            local c
            if e.shield then c = { 1, 0.82, 0.2 }
            elseif key == "debuffs" then c = DEBUFF_COLORS[e.type or "none"] or DEBUFF_COLORS.none
            else c = { 0.55, 0.55, 0.58 } end
            f.border:SetColorTexture(c[1], c[2], c[3], 1)
            f.shield:SetShown(e.shield == true); f.shieldBack:SetShown(e.shield == true)
            local left = type(e.expires) == "number" and e.expires > 0 and (e.expires - now) or nil
            f.time:SetText(left and left > 0 and TimeLeft(left) or "")
            f.count:SetText(type(e.count) == "number" and e.count > 1 and tostring(e.count) or "")
            f:Show()
        end
        for i = #list + 1, #(p[key] or {}) do p[key][i]:Hide() end
    end
    -- your debuffs above
    local rowD = nd > 0 and (ds + 12) or 0
    Row(d.debuffs, "debuffs", ds, 0)
    local nameH = fs + 4
    local barsTop = rowD + nameH
    local y = barsTop
    local function Strip(b, h, n)
        if geo then
            if n > 1 then Seam(p, -w / 2, y - px / 2, w, px) end
            b:ClearAllPoints(); b:SetPoint("TOPLEFT", p, "TOP", -w / 2, -y); b:SetSize(w, h); b:Show()
        end
        y = y + h
    end
    Strip(p.health, hh, 1)
    pcall(p.health.SetMinMaxValues, p.health, 0, d.hpMax or 1); pcall(p.health.SetValue, p.health, d.hp or 0)
    Strip(p.power, ph, 2)
    pcall(p.power.SetMinMaxValues, p.power, 0, d.pwMax or 1); pcall(p.power.SetValue, p.power, d.pw or 0)
    -- the cast bar, only while it casts
    local c = p.cast
    if casting then
        if geo then
            Seam(p, -w / 2, y - px / 2, w, px)
            c:ClearAllPoints(); c:SetPoint("TOPLEFT", p, "TOP", -w / 2, -y); c:SetSize(w, ch)
            c.icon:ClearAllPoints(); c.icon:SetPoint("TOPRIGHT"); c.icon:SetPoint("BOTTOMRIGHT"); c.icon:SetWidth(ch)
            for _, b in ipairs({ c.yellow, c.orange }) do
                b:ClearAllPoints(); b:SetPoint("TOPLEFT", c, "TOPLEFT"); b:SetPoint("BOTTOMRIGHT", c.icon, "BOTTOMLEFT")
            end
            local tf = math.max(8, math.floor(ch * 0.66 + 0.5))
            c.name:SetFont(FONT_THIN, tf, "OUTLINE"); c.time:SetFont(FONT_THIN, tf, "OUTLINE")
            c.name:ClearAllPoints(); c.name:SetPoint("RIGHT", c.icon, "LEFT", -4, 0); c.name:SetWidth(math.max(10, w - ch - 36))
            c.time:ClearAllPoints(); c.time:SetPoint("LEFT", c, "LEFT", 4, 0)
        end
        local cc = (db.res and db.res.castColor) or { 0.95, 0.78, 0.25 }
        local mc = { 0.88, 0.30, 0.06 }
        local pdb = ns.Plates and ns.Plates.Settings and ns.Plates.Settings()
        if pdb then cc, mc = pdb.castColor or cc, pdb.castMeColor or mc end
        c.yellow:SetStatusBarColor(cc[1], cc[2], cc[3], 1); c.orange:SetStatusBarColor(mc[1], mc[2], mc[3], 1)
        local e = d.cast
        pcall(c.name.SetText, c.name, e.name)
        pcall(c.icon.SetTexture, c.icon, e.tex)
        local key = tostring(e.name) .. "|" .. tostring(e.start) .. "|" .. tostring(e.stop)
        if key ~= c.key then
            c.key = key
            c.fallback = nil
            local done = false
            if not e.sample then
                local fn = e.channel and _G.UnitChannelDuration or _G.UnitCastingDuration
                if fn and c.yellow.SetTimerDuration then
                    local ok, dur = pcall(fn, "focus")
                    if ok and dur ~= nil then
                        local E = _G.Enum
                        local interp = E and E.StatusBarInterpolation and E.StatusBarInterpolation.Immediate
                        local dir = E and E.StatusBarTimerDirection and E.StatusBarTimerDirection.RemainingTime
                        done = pcall(c.yellow.SetTimerDuration, c.yellow, dur, interp, dir)
                        pcall(c.orange.SetTimerDuration, c.orange, dur, interp, dir)
                        c.time:SetText("")
                    end
                end
            end
            if not done then
                if type(e.start) == "number" and type(e.stop) == "number" and e.stop > e.start then
                    c.fallback = { s = e.start, e = e.stop }
                    for _, b in ipairs({ c.yellow, c.orange }) do b:SetMinMaxValues(0, e.stop - e.start) end
                    FocusCastFrame(c)
                else
                    -- a sample (or no times given): two thirds left
                    for _, b in ipairs({ c.yellow, c.orange }) do b:SetMinMaxValues(0, 1); b:SetValue(e.sample and 0.65 or 1) end
                    c.time:SetText(e.sample and "1.4" or "")
                end
            end
        end
        -- deep orange when it is aiming at you (a yes / no the game may keep hidden)
        local ok2, aimed = pcall(UnitIsUnit, "focustarget", "player")
        if e.sample then c.orange:SetAlpha(0)
        elseif ok2 and issecret(aimed) and c.orange.SetAlphaFromBoolean then pcall(c.orange.SetAlphaFromBoolean, c.orange, aimed, 1, 0)
        else c.orange:SetAlpha(ok2 and aimed == true and 1 or 0) end
        c:Show()
        y = y + ch
    else
        c:Hide(); c.key = nil; c.fallback = nil
    end
    local barsBottom = y
    -- texts on the bars
    if d.dead then
        p.hpText:SetText(""); p.pwText:SetText("")
    else
        if not pcall(p.hpText.SetFormattedText, p.hpText, "%s / %s", d.hp, d.hpMax) then p.hpText:SetText("") end
        if not pcall(p.pwText.SetFormattedText, p.pwText, "%s / %s", d.pw, d.pwMax) then p.pwText:SetText("") end
    end
    p.lvl:SetText(Plain(d.level) and tostring(Plain(d.level)) or "")
    p.name:SetText(Plain(d.name) or "")
    local grey = d.dead and 0.55 or nil
    if grey then p.name:SetTextColor(grey, grey, grey); p.lvl:SetTextColor(grey, grey, grey)
    else p.name:SetTextColor(1, 1, 1); p.lvl:SetTextColor(1, 0.82, 0) end
    if geo then
        p.name:SetFont(FONT, fs, "OUTLINE")
        p.name:ClearAllPoints(); p.name:SetPoint("BOTTOMRIGHT", p, "TOP", w / 2 - 1, -(barsTop - 2))
        p.lvl:SetFont(FONT, fs, "OUTLINE")
        p.lvl:ClearAllPoints(); p.lvl:SetPoint("LEFT", p.health, "LEFT", 4, 0)
        for t, b in pairs({ [p.hpText] = p.health, [p.pwText] = p.power }) do
            t:SetFont(FONT_THIN, math.max(8, math.floor(b:GetHeight() * 0.68 + 0.5)), "")
            t:SetShadowColor(0, 0, 0, 1); t:SetShadowOffset(1, -1); t:SetTextColor(1, 1, 1)
            t:ClearAllPoints(); t:SetPoint("CENTER", b, "CENTER", 0, 0)
        end
        Ring(p, -w / 2, barsTop, w, barsBottom - barsTop, barsBottom - barsTop)
    end
    -- its own buffs below, right-aligned
    y = barsBottom + 5
    Row(d.buffs, "buffs", bs, y)
    if nb > 0 then y = y + bs + 12 end
    if geo then
        Place(p, s, w, math.max(y, barsBottom), "top", barsTop)
        p.lines:Trim(); p.rings:Trim()
    end
    p:Show()
    state.panes.focus = (d.sample and "sample" or "focus") .. (" %d debuffs, %d buffs%s"):format(nd, nb, casting and ", casting" or "")
end

-- Blizzard's personal resource display: off while our block shows health and power
local prdOff = false
local function PRD()
    local want = ResOn() and db.replacePRD
    if InCombat() then return end
    if want and not prdOff then
        if pcall(SetCVar, "nameplateShowSelf", "0") then prdOff = true end
    elseif not want and prdOff then
        if pcall(SetCVar, "nameplateShowSelf", "1") then prdOff = false end
    end
end

-- Blizzard's player cast bar: off while ours shows. It is told it has no unit to follow (so it hears
-- no casts and stays hidden) and given the player back when ours goes; changed out of combat only
local castHidden = false
local function CastBar()
    local f = _G.PlayerCastingBarFrame
    if type(f) ~= "table" or not f.SetUnit or InCombat() then return end
    local want = ResOn() and db.hideCastBar ~= false
    if want and not castHidden then
        if pcall(f.SetUnit, f, nil) then castHidden = true; pcall(f.Hide, f) end
    elseif not want and castHidden then
        if pcall(f.SetUnit, f, "player", true, false) then castHidden = false end
    end
end

-- each pane drawn on its own: one that errors is reported once (chat and the report log) and the
-- rest keep going, instead of the same error ten times a second
local failed = {}
local function Safe(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if ok or failed[name] then return end
    failed[name] = true
    state.errors = (state.errors or "") .. name .. ": " .. tostring(err) .. "; "
    ns.Print("|cffff5555the " .. name .. " ran into an error:|r " .. tostring(err))
    if ns.LogAdd then pcall(ns.LogAdd, "Cooldown panes error", { name .. ": " .. tostring(err) }) end
end

local function Update()
    if not db then return end
    local bw = ns.Buffs and ns.Buffs.Settings and ns.Buffs.Settings()
    ShowGrid(db.unlocked == true or (bw and bw.unlocked == true) or false)
    -- one switch: our cooldown panes on, Blizzard's invisible (they keep running: ours read them); off, theirs back
    HideBlizzard(On())
    state.blizzard = _G.EssentialCooldownViewer and (On() and "made invisible" or "left showing") or "no Cooldown Manager found"
    Safe("resource bars", DrawBlock)
    Safe("essential pane", DrawIconPane, "essential", "Cooldowns: essential")
    Safe("tracked buffs pane", DrawIconPane, "buffs", "Cooldowns: tracked buffs")
    Safe("utility pane", DrawIconPane, "utility", "Cooldowns: utility")
    Safe("items pane", DrawIconPane, "items", "Cooldowns: items")
    Safe("gear pane", DrawIconPane, "gear", "Cooldowns: gear")              -- after the items row: it sits on top of it
    Safe("tracked bars pane", DrawBars)
    Safe("pet frame", DrawPet)
    Safe("focus frame", DrawFocus)
    PRD()
    CastBar()
end

----------------------------------------------------------------------
-- Driving
----------------------------------------------------------------------

local driver = CreateFrame("Frame")
local acc = 0
driver:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + elapsed
    if acc < 0.1 then return end
    acc = 0
    Update()
end)
driver:Hide()
driver:RegisterEvent("PLAYER_LOGIN")
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_HEAL_PREDICTION" }) do
    pcall(driver.RegisterUnitEvent or driver.RegisterEvent, driver, e, "player")
end
-- the focus frame's cast bar: at once when the focus starts or stops casting (any unit's casts are
-- heard; the frame is drawn ten times a second anyway)
for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
    if driver.RegisterUnitEvent then pcall(driver.RegisterUnitEvent, driver, e, "player", "focus") end
end
pcall(driver.RegisterEvent, driver, "PLAYER_FOCUS_CHANGED")
pcall(driver.RegisterEvent, driver, "PLAYER_REGEN_ENABLED")
for _, e in ipairs({ "SPELLS_CHANGED", "UPDATE_SHAPESHIFT_FORM", "PLAYER_TALENT_UPDATE", "TRAIT_CONFIG_UPDATED" }) do
    pcall(driver.RegisterEvent, driver, e)
end
pcall(driver.RegisterEvent, driver, "UI_SCALE_CHANGED")
pcall(driver.RegisterEvent, driver, "DISPLAY_SIZE_CHANGED")
driver:SetScript("OnEvent", function(_, event)
    if event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then layoutGen = layoutGen + 1 end
    -- spells, form or talents changed: costs are looked up afresh
    if event == "SPELLS_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" or event == "PLAYER_TALENT_UPDATE"
        or event == "TRAIT_CONFIG_UPDATED" then wipe(costCache); return end
    if event == "PLAYER_LOGIN" then
        local root = ns.InitDB().range
        root.cooldowns = root.cooldowns or {}
        local old = root.cooldowns.block
        if type(old) == "table" and old.size and not root.cooldowns.essential then
            -- 2.24: the Essential icons were part of the block; they are a pane of their own now
            root.cooldowns.essential = { size = old.size, cap = old.cap }
            old.size, old.cap = nil, nil
        end
        -- the gear row (3.11) starts at the items row's icon size
        if type(root.cooldowns.gear) ~= "table" and type(root.cooldowns.items) == "table" then
            root.cooldowns.gear = { size = root.cooldowns.items.size, cap = 6 }
        end
        -- 3.28.0: the resource bars got their own on / off (they showed with the cooldown panes): it
        -- starts as they were; Blizzard's panes are made invisible whenever ours show (no switch of its own)
        local cdb = root.cooldowns
        if type(cdb.block) == "table" and cdb.block.showBerry == nil and cdb.enabled ~= nil then
            local was = cdb.block.show ~= false
            cdb.block.show = was and cdb.enabled ~= false
            cdb.block.showBerry = was and cdb.berryEnabled == true
        end
        cdb.hideBlizzard = nil
        DeepFill(root.cooldowns, ns.CDM_DEFAULTS)
        db = root.cooldowns
        driver:Show()
    end
    Update()
end)

ns.Cooldowns = {
    Settings = function() return db end,
    -- the pet's mood (1 unhappy, 2 content, 3 happy) or nil, read the pet frame's way (the buff widgets' Feed Pet)
    PetMood = function() return (PetMood()) end,
    SwingTopOn = function() return SwingTopOn() end,
    -- the resource bars' own on / off (Berry Mode keeps its own)
    ResOn = function() return ResOn() end,
    SetResOn = function(v)
        if not db then return end
        db.block = db.block or {}
        if ns.BerryMode and ns.BerryMode() then db.block.showBerry = v and true or false else db.block.show = v and true or false end
        layoutGen = layoutGen + 1; Update()
    end,
    ReagentsOn = function() return ReagentsOn() end,
    SetReagentsOn = function(v)
        if not db then return end
        if ns.BerryMode and ns.BerryMode() then db.reagentsBerry = v and true or false else db.reagents = v and true or false end
        Update()
    end,
    SetSwingTopOn = function(v)
        if not db then return end
        if ns.BerryMode and ns.BerryMode() then db.swingTopBerry = v and true or false else db.swingTop = v and true or false end
        layoutGen = layoutGen + 1; Update()
    end,
    Refresh = function() layoutGen = layoutGen + 1; Update() end,
    On = function() return On() end,
    ResColor = ResColor,
    GRADIENT_MAX = GRADIENT_MAX, CYLINDER_MAX = CYLINDER_MAX,
    GRADIENT_TEXTURE = GRADIENT_TEXTURE, CYLINDER_TEXTURE = CYLINDER_TEXTURE,
    -- the resource display's settings back to how they came
    ResetResources = function()
        if not db then return end
        db.res = {}
        DeepFill(db.res, ns.CDM_DEFAULTS.res)
        Update()
    end,
    Panes = function() return panes end,
    Layouts = function() return state.layouts or 0 end,
    Rows = Rows,
    ResetPositions = function()
        if not db then return end
        for k, d in pairs(ns.CDM_DEFAULTS) do
            if type(d) == "table" and db[k] then db[k].x, db[k].y = d.x, d.y end
        end
        Update()
    end,
    Debug = function(print)
        print(("cooldown panes: %s; Blizzard's Cooldown Manager %s"):format((On() and "on" or "off") .. (ns.BerryMode() and " (Berry Mode)" or ""), state.blizzard))
        print(("  layouts built so far: %d (only when something changes)"):format(state.layouts or 0))
        print("  pet frame: " .. tostring(state.panes.pet or "-"))
        print("  focus frame: " .. tostring(state.panes.focus or "-"))
        print(("  pet mood: GetPetHappiness says %s; the game's pet frame icon: %s; mood buff: %s; using: %s"):format(
            tostring(moodSeen.call or "-"), tostring(moodSeen.icon or "-"), tostring(moodSeen.buff or "-"),
            tostring(panes.pet and panes.pet.data and panes.pet.data.moodFrom or "nothing")))
        -- where this client keeps the mood: every aura on the pet, every named part of the game's pet frame
        do
            local names = {}
            for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
                for i = 1, 40 do
                    local n, sid
                    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
                        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, "pet", i, filter)
                        if not (ok and type(a) == "table") then break end
                        n, sid = Plain(a.name), Plain(a.spellId)
                    elseif _G.UnitAura then
                        local ok, a1, _, _, _, _, _, _, _, _, a10 = pcall(UnitAura, "pet", i, filter)
                        if not (ok and a1) then break end
                        n, sid = Plain(a1), Plain(a10)
                    else
                        break
                    end
                    names[#names + 1] = tostring(n) .. (sid and ("#" .. sid) or "")
                end
            end
            print("  pet auras: " .. (#names > 0 and table.concat(names, ", ") or "none"))
            local parts = {}
            local function Walk(f, depth)
                if type(f) ~= "table" or depth > 4 then return end
                local okN, n = pcall(f.GetName, f)
                n = okN and Plain(n)
                if type(n) == "string" and n:lower():find("happ") or (type(n) == "string" and n:lower():find("mood")) or (type(n) == "string" and n:lower():find("loyal")) then
                    local shown = f.IsShown and f:IsShown() and "shown" or "hidden"
                    local tc = ""
                    if f.GetTexCoord then local ok, l, t = pcall(f.GetTexCoord, f); if ok then tc = (" coords %.3f,%.3f"):format(Plain(l) or -1, Plain(t) or -1) end end
                    local tx = ""
                    if f.GetTexture then local ok, t = pcall(f.GetTexture, f); if ok and t then tx = " tex " .. tostring(Plain(t)) end end
                    local at = ""
                    if f.GetAtlas then local ok, a = pcall(f.GetAtlas, f); if ok and a then at = " atlas " .. tostring(Plain(a)) end end
                    parts[#parts + 1] = n .. " (" .. shown .. tc .. tx .. at .. ")"
                end
                if f.GetRegions then for _, r in ipairs({ f:GetRegions() }) do Walk(r, depth + 1) end end
                if f.GetChildren then for _, c in ipairs({ f:GetChildren() }) do Walk(c, depth + 1) end end
            end
            Walk(_G.PetFrame, 0)
            for k, v in pairs(_G) do
                if type(k) == "string" and k:find("^Pet") and (k:lower():find("happ") or k:lower():find("mood")) then
                    parts[#parts + 1] = "global " .. k .. " = " .. type(v)
                end
            end
            print("  pet frame mood parts: " .. (#parts > 0 and table.concat(parts, "; ") or "none found"))
        end
        print(("  pet experience: GetPetExperience says %s; the game's pet experience bar: %s; using: %s"):format(
            tostring(xpSeen.call or "-"), tostring(xpSeen.bar or "-"),
            tostring(panes.pet and panes.pet.data and panes.pet.data.xpFrom or "nothing")))
        if state.errors then print("  errors (each reported once): " .. state.errors) end
        do
            local sf = panes.block and panes.block.swingF
            print(("  swing timer on the bars: %s; now: %s"):format(tostring(state.swingTop or "-"),
                sf and sf:IsShown() and (tostring(sf.state) .. (sf.at and (" at %.2f"):format(sf.at) or "")) or "-"))
        end
        for _, k in ipairs({ "block", "essential", "buffs", "utility", "items", "gear", "bars" }) do
            print(("  %s: %s"):format(k, state.panes[k] or "-"))
        end
        do
            local function Show(v) if v == nil then return "-" end; local pv = Plain(v); return pv and tostring(math.floor(pv + 0.5)) or "hidden" end
            local amount = IncomingHeal()
            local raw = _G.UnitGetIncomingHeals and Ask(UnitGetIncomingHeals, "player")
            local absorbs = _G.UnitGetTotalHealAbsorbs and Ask(UnitGetTotalHealAbsorbs, "player")
            print(("  heal prediction: %s (from %s); raw incoming %s, heal absorbs %s"):format(Show(amount), healHow, Show(raw), Show(absorbs)))
        end
        local main, extra = Powers()
        print(("  powers: %s%s; casting: %s"):format(POWER_KEY[main] or tostring(main), extra and (" + " .. (POWER_KEY[extra] or tostring(extra))) or "", tostring(cast.active)))
        -- what Blizzard's Cooldown Manager is tracking, one line a spell
        local function Show(v)
            if v == nil then return "-" end
            local pv = Plain(v)
            if pv == nil then return "hidden" end
            if type(pv) == "number" then return ("%.1f"):format(pv) end
            return tostring(pv)
        end
        -- every frame Blizzard has in each pane, before our filter: what we see of it and whether it is kept
        for _, key in ipairs({ "essential", "utility", "buffs", "bars" }) do
            local v = _G[VIEWERS[key]]
            local raw = {}
            if type(v) == "table" and v.GetItemFrames then
                local ok, list = pcall(v.GetItemFrames, v)
                if ok and type(list) == "table" then raw = list end
            end
            local kept = {}
            for _, it in ipairs(Items(VIEWERS[key]) or {}) do kept[it] = true end
            print(("  %s: Blizzard has %d frames"):format(key, #raw))
            for i, it in ipairs(raw) do
                if type(it) == "table" then
                    local id = ItemSpell(it)
                    local nm = id and Ask((C_Spell and C_Spell.GetSpellName) or _G.GetSpellInfo, id)
                    local okS, shownB = pcall(function() return it:IsShown() end)
                    local tex = BlizzTexture(it)
                    print(("    %d. %s (%s): Blizzard shows %s, picture %s, known %s, active %s, layout %s -> %s"):format(i,
                        tostring(Plain(nm) or "?"), tostring(id), okS and tostring(shownB) or "?",
                        tex == nil and "none" or (tex == "?" and "can't tell" or tostring(Plain(tex) or "hidden")),
                        tostring(ItemKnown(it)), tostring(ItemActive(it)), tostring(Plain(it.layoutIndex)),
                        kept[it] and "KEPT" or "left out"))
                end
            end
        end
        -- what each of our icon panes shows, icon by icon
        for _, key in ipairs({ "essential", "utility", "buffs", "items", "gear" }) do
            local p = panes[key]
            if p and p.icons then
                for i, f in ipairs(p.icons) do
                    if f:IsShown() then
                        local okT, t = pcall(f.tex.GetTexture, f.tex)
                        print(("  ours [%s] %d: spell %s, picture %s, from %s, frame %s"):format(key, i, tostring(f.spellID),
                            okT and tostring(Plain(t) or (t == nil and "none" or "hidden")) or "?", tostring(f.texFor),
                            p:IsShown() and "pane shown" or "pane hidden"))
                    end
                end
            end
        end
        for key, name in pairs(VIEWERS) do
            for _, it in ipairs(Items(name) or {}) do
                local id = ItemSpell(it)
                local nm = id and Ask((C_Spell and C_Spell.GetSpellName) or _G.GetSpellInfo, id)
                print(("  [%s] %s (%s): active %s, cd start %s for %s, ours %s%s"):format(key, tostring(Plain(nm) or "?"), tostring(id),
                    tostring(ItemActive(it)), Show(it.cooldownStartTime), Show(it.cooldownDuration),
                    itemIcon[it] and (itemIcon[it]:IsShown() and "shown" or "hidden") or "none",
                    alertOn[it] and ", alert on" or ""))
            end
        end
    end,
}

-- timed by /skt cpu
ns.Profile("Cooldown panes", driver)
