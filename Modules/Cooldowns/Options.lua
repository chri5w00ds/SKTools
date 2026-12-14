-- SKTools settings tabs: Cooldowns (our own panes for Blizzard's Cooldown Manager) and Resource bars
-- (our health, power and cast bars, their colours, and the pet frame).

local ADDON, ns = ...

local W = ns.W

local function DB() return (ns.Cooldowns and ns.Cooldowns.Settings()) or ns.CDM_DEFAULTS end
local function Refresh() if ns.Cooldowns then ns.Cooldowns.Refresh() end end

-- Blizzard's Cooldown Manager settings, where what is tracked is chosen
local function OpenBlizzardSettings()
    if C_AddOns and C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, "Blizzard_CooldownViewer") end
    local s = _G.CooldownViewerSettings
    if s then
        if s.TogglePanel and pcall(s.TogglePanel, s) then return end
        if s.ShowUIPanel and pcall(s.ShowUIPanel, s) then return end
        if _G.ShowUIPanel and pcall(ShowUIPanel, s) then return end
        if pcall(s.Show, s) then return end
    end
    ns.Print("couldn't open Blizzard's Cooldown Manager settings here: try Edit Mode, or the /cdm command.")
end
ns.OpenCooldownManager = OpenBlizzardSettings

-- a pane's own on / off: a box left of its title
local function PaneHeader(panel, key, title, x, y, width)
    local c = panel:Add(W.Check(panel, "",
        function() local t = DB()[key]; return not (type(t) == "table" and t.show == false) end,
        function(v) DB()[key] = DB()[key] or {}; DB()[key].show = v and true or false; Refresh() end, 22), x, y + 3)
    c.tooltip = "Show this pane."
    c.paneKey = key
    W.Header(panel, title, x + 24, y, width - 24)
    return c
end

-- a pane size slider: every size is set in whole grid boxes (shown with its size in pixels); the count
-- per row is a plain number
local function Grid() return math.max(2, DB().grid or 8) end
local function BoxFmt(v) return ("%d (%d px)"):format(v, v * Grid()) end
local function Count(v) return tostring(v) end
local function SizedSlider(panel, key, field, label, lo, hi, x, y, width)
    local isCount = (field == "cap")
    return panel:Add(W.Slider(panel, label, lo, hi, 1,
        function()
            local v = DB()[key][field] or ns.CDM_DEFAULTS[key][field]
            if isCount then return v end
            return math.max(lo, math.floor(v / Grid() + 0.5))
        end,
        function(v) DB()[key][field] = isCount and v or v * Grid(); Refresh() end,
        isCount and Count or BoxFmt, width), x, y)
end

-- a switch kept per mode (Berry Mode has its own), as a box left of a header
local function HeaderSwitch(panel, title, get, set, tip, x, y, width)
    local c = panel:Add(W.Check(panel, "", get, set, 22), x, y + 3)
    c.tooltip = tip
    W.Header(panel, title, x + 24, y, width - 24)
    return c
end

-- the cooldown panes page
local function BuildPanes(panel)
    local L, R, CW = 24, 400, 330

    ------------------------------------------------------------------ general
    W.Header(panel, "Cooldown panes", L, -8, CW)
    local on = panel:Add(W.Check(panel, "Use our cooldown panes",
        function() return ns.FeatureOn(DB()) end,
        function(v) ns.SetFeatureOn(DB(), v); Refresh() end, CW), L, -32)
    on.tooltip = "On: our panes show and Blizzard's Cooldown Manager is made invisible (it keeps running unseen: "
        .. "ours read what it tracks). Off: Blizzard's panes are back. Move ours with the bee button's unlock. "
        .. "Berry Mode keeps its own on / off for this (off until you turn it on)."
    local sn = panel:Add(W.Check(panel, "Snap to grid",
        function() return DB().snap ~= false end,
        function(v) DB().snap = v; Refresh() end, 150), L, -66)
    sn.tooltip = "A moved pane snaps to the grid shown while unlocked (the resource bars, pet frame and buff widgets too)."
    panel:Add(W.Slider(panel, "Grid size", 2, 32, 1,
        function() return DB().grid or 8 end,
        function(v) DB().grid = v; Refresh() end, W.px, 160), L + 170, -62)
    panel:Add(W.Button(panel, "Reset positions", 130, function()
        if ns.Cooldowns then ns.Cooldowns.ResetPositions() end
        ns.Print("cooldown pane positions reset.")
    end), L, -110)
    panel:Add(W.Button(panel, "Debug to chat", 120, function()
        if ns.Cooldowns then ns.Cooldowns.Debug(function(m) print(m) end) end
    end), L + 140, -110)

    local function Sized(...) return SizedSlider(panel, ...) end
    local rg = panel:Add(W.Check(panel, "Reagent count on icons (Rebirth's seeds)",
        function() return ns.Cooldowns and ns.Cooldowns.ReagentsOn() end,
        function(v) if ns.Cooldowns then ns.Cooldowns.SetReagentsOn(v) end end, CW), L, -144)
    rg.tooltip = "At the top left of the icon: how many of the spell's reagent you carry - for Rebirth, the seed "
        .. "your highest rank uses (Maple, Stranglethorn, Ashwood, Hornbeam or Ironwood). Red at 0. "
        .. "Berry Mode keeps its own on / off for this (off until you turn it on)."
    W.Note(panel, "Sizes are in grid boxes (the pixels in brackets).", L, -174, CW)
    PaneHeader(panel, "essential", "Essential cooldowns", L, -200, CW)
    Sized("essential", "size", "Icon size", 2, 10, L, -224, 160)
    Sized("essential", "cap", "Per row (at most)", 1, 12, L + 170, -224, 160)

    ------------------------------------------------------------------ the other panes: two sliders a row
    local function Pair(key, title, y, f1, l1, lo1, hi1, f2, l2, lo2, hi2)
        PaneHeader(panel, key, title, R, y, CW)
        Sized(key, f1, l1, lo1, hi1, R, y - 24, 160)
        Sized(key, f2, l2, lo2, hi2, R + 170, y - 24, 160)
    end
    Pair("buffs", "Tracked buffs", -8, "size", "Icon size", 2, 10, "cap", "Per row (at most)", 1, 12)
    Pair("utility", "Utility", -80, "size", "Icon size", 2, 10, "cap", "Per row (at most)", 1, 12)
    Pair("gear", "Gear (on-use weapons, armour)", -152, "size", "Icon size", 2, 10, "cap", "Per row (at most)", 1, 8)
    Pair("items", "Items (on-use trinkets)", -224, "size", "Icon size", 2, 10, "cap", "Per row (at most)", 1, 6)
    Pair("bars", "Tracked bars", -296, "width", "Width", 4, 60, "height", "Bar height", 1, 6)
end

-- the resource bars' colours: one row a bar
local RES = {
    { key = "health", label = "Health" }, { key = "mana", label = "Mana" }, { key = "energy", label = "Energy" },
    { key = "rage", label = "Rage" }, { key = "focus", label = "Focus" }, { key = "other", label = "Other power" },
    { key = "cast", label = "Cast bar" },
}
local function NoneOrPercent(v) return v <= 0 and "none" or ("%d%%"):format(v) end
local function R() local d = DB(); d.res = d.res or {}; d.res.colors = d.res.colors or {}; return d.res end
local function C() return ns.Cooldowns end

local function ColorRow(panel, res)
    local row = CreateFrame("Frame", nil, panel)
    row:SetSize(330, 22)
    local label = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetPoint("LEFT", 0, 0)
    label:SetText(res.label)
    local function Current()
        local c = C() and C().ResColor(res.key) or { 1, 1, 1 }
        return c[1], c[2], c[3]
    end
    local sw = W.Swatch(row, "", Current, function() end, 80, 18)
    sw:SetPoint("LEFT", 84, 0)
    -- the swatch previews the shading
    local shade = sw:CreateTexture(nil, "OVERLAY")
    shade:SetAllPoints(sw.fill)
    shade:SetTexture(C() and C().GRADIENT_TEXTURE)
    local cyl = sw:CreateTexture(nil, "OVERLAY", nil, 1)
    cyl:SetAllPoints(sw.fill)
    cyl:SetTexture(C() and C().CYLINDER_TEXTURE)
    local state = row:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    state:SetPoint("LEFT", sw, "RIGHT", 8, 0)
    local reset = W.Button(row, "Default", 64, function()
        R().colors[res.key] = nil
        Refresh(); panel:SyncAll()
    end, 20)
    reset:SetPoint("RIGHT", 0, 0)
    sw:SetScript("OnClick", function()
        local prev = R().colors[res.key]
        local r, g, b = Current()
        W.ColorPicker(r, g, b, function(nr, ng, nb)
            R().colors[res.key] = { r = nr, g = ng, b = nb }
            Refresh(); panel:SyncAll()
        end, function()
            R().colors[res.key] = prev and { r = prev.r, g = prev.g, b = prev.b } or nil
            Refresh(); panel:SyncAll()
        end)
    end)
    function row:Sync()
        sw:Sync()
        shade:SetVertexColor(1, 1, 1, R().gradient or 0); shade:SetShown((R().gradient or 0) > 0)
        cyl:SetVertexColor(1, 1, 1, R().cylinder or 0); cyl:SetShown((R().cylinder or 0) > 0)
        local custom = R().colors[res.key] ~= nil
        state:SetText(custom and "Custom" or "Default")
        reset:SetShown(custom)
    end
    return row
end

-- the resource bars page: on / off, what they replace, extras, sizes
local function BuildResBars(panel)
    local L, RX, CW = 24, 400, 330
    HeaderSwitch(panel, "Resource bars",
        function() return C() and C().ResOn() end,
        function(v) if C() then C().SetResOn(v) end end,
        "Your health, power and cast bar in one block under your character. "
            .. "Berry Mode keeps its own on / off for this (off until you turn it on).", L, -8, CW)
    W.Note(panel, "Move them with the bee button's unlock, like the other panes.", L, -32, CW)
    local rp = panel:Add(W.Check(panel, "Replace Blizzard's personal resource display",
        function() return DB().replacePRD ~= false end,
        function(v) DB().replacePRD = v; Refresh() end, CW), L, -58)
    rp.tooltip = "Turns Blizzard's health and power bars under your character off while ours show (changed out of combat)."
    local hc = panel:Add(W.Check(panel, "Hide Blizzard's cast bar",
        function() return DB().hideCastBar ~= false end,
        function(v) DB().hideCastBar = v; Refresh() end, CW), L, -80)
    hc.tooltip = "While ours shows (it sits along the bottom of the bars while you cast). Changed out of combat."
    local de = panel:Add(W.Check(panel, "Druid: energy bar in caster and Travel Form",
        function() return R().druidEnergy == true end,
        function(v) R().druidEnergy = v; Refresh() end, CW), L, -102)
    de.tooltip = "An energy bar under mana while you are not in Cat Form (in Cat or Bear Form the form's power shows anyway)."
    local st = panel:Add(W.Check(panel, "Swing timer along the top line",
        function() return C() and C().SwingTopOn() end,
        function(v) if C() then C().SetSwingTopOn(v) end end, CW), L, -124)
    st.tooltip = "A diamond runs along the bars' top line with your swing: left to right in melee, right to "
        .. "left for ranged. For ranged, a thin white arrow points up at where the last half second starts "
        .. "(stand still from there for the shot). The same timing as the swing timer on your target's nameplate. "
        .. "Berry Mode keeps its own on / off for this (off until you turn it on)."
    W.Header(panel, "Size (in grid boxes)", RX, -8, CW)
    SizedSlider(panel, "block", "width", "Bar width", 4, 60, RX, -34, CW)
    SizedSlider(panel, "block", "health", "Health height", 1, 6, RX, -80, 104)
    SizedSlider(panel, "block", "power", "Power height", 1, 6, RX + 113, -80, 104)
    SizedSlider(panel, "block", "cast", "Cast height", 1, 6, RX + 226, -80, 104)
    W.Note(panel, "The grid size is on the Cooldowns tab.", RX, -128, CW)
end

-- the colours and shading page
local function BuildResLook(panel)
    local L, RX, CW = 24, 400, 330
    local GMAX = (C() and C().GRADIENT_MAX) or 0.7
    local CMAX = (C() and C().CYLINDER_MAX) or 0.9
    W.Header(panel, "Shading", L, -8, CW)
    panel:Add(W.Slider(panel, "Background opacity", 0, 100, 5,
        function() return math.floor((R().alpha or 1) * 100 + 0.5) end,
        function(v) R().alpha = v / 100; Refresh() end, W.percentInt, 300), L, -34)
    panel:Add(W.Slider(panel, "Bar gradient (darker on the left)", 0, 100, 5,
        function() return math.floor(math.min((R().gradient or 0) / GMAX, 1) * 100 + 0.5) end,
        function(v) R().gradient = v / 100 * GMAX; Refresh(); panel:SyncAll() end, NoneOrPercent, 300), L, -80)
    panel:Add(W.Slider(panel, "Cylinder shading (top / bottom)", 0, 100, 5,
        function() return math.floor(math.min((R().cylinder or 0) / CMAX, 1) * 100 + 0.5) end,
        function(v) R().cylinder = v / 100 * CMAX; Refresh(); panel:SyncAll() end, NoneOrPercent, 300), L, -126)
    W.Note(panel, "The pet frame uses these too.", L, -170, CW)
    panel:Add(W.Button(panel, "Reset", 120, function()
        if C() then C().ResetResources() end
        panel:SyncAll()
        ns.Print("resource bar colours and shading reset.")
    end), L, -200)

    W.Header(panel, "Bar colours", RX, -8, CW)
    for i, res in ipairs(RES) do
        panel:Add(ColorRow(panel, res), RX, -34 - (i - 1) * 28)
    end
    W.Note(panel, "Click a colour to change it. The swatch previews the gradient and cylinder shading set on the left.",
        RX, -34 - #RES * 28 - 6, CW)
end

-- the pet frame page
local function BuildPet(panel)
    local L, RX, CW = 24, 400, 330
    local function P() local d = DB(); d.pet = d.pet or {}; return d.pet end
    local on = panel:Add(W.Check(panel, "",
        function() local berry = ns.BerryMode and ns.BerryMode(); return berry and P().showBerry == true or (not berry and P().show ~= false) end,
        function(v) if ns.BerryMode and ns.BerryMode() then P().showBerry = v and true or false else P().show = v and true or false end; Refresh() end, 22), L, -5)
    on.tooltip = "Your pet in the resource bars' style: its name, health (its level at the left end, its mood at the "
        .. "right), its power and a thin experience bar; its debuffs above and its skills with their cooldowns below. "
        .. "Hover any of it for the game's tooltip; right-click the mood face for the pet's menu. "
        .. "Berry Mode keeps its own on / off for this (off until you turn it on)."
    W.Header(panel, "Pet frame", L + 24, -8, CW - 24)
    W.Note(panel, "Free-standing: move it with the bee button's unlock, like the other panes. It uses the resource "
        .. "bars' colours and shading.", L, -32, 700)
    local hb = panel:Add(W.Check(panel, "Hide the game's pet frame meanwhile",
        function() return P().hideBlizzard ~= false end,
        function(v) P().hideBlizzard = v and true or false; Refresh() end, CW), L, -72)
    hb.tooltip = "Made see-through and not taking the mouse while ours shows (the mouse is changed out of fights only)."
    W.Header(panel, "Size", L, -110, 700)
    local function S(label, key, lo, hi, def, x, y)
        panel:Add(W.Slider(panel, label, lo, hi, 1,
            function() return P()[key] or def end,
            function(v) P()[key] = v; Refresh() end, W.px, CW), x, y)
    end
    S("Width", "width", 80, 400, 160, L, -136)
    S("Health height", "health", 6, 40, 16, RX, -136)
    S("Power height", "power", 2, 30, 8, L, -190)
    S("Experience bar height", "xp", 1, 10, 3, RX, -190)
    S("Skill icon size", "icon", 12, 48, 22, L, -244)
    S("Debuff icon size", "debuff", 12, 48, 20, RX, -244)
end

-- the focus frame page
local function BuildFocus(panel)
    local L, RX, CW = 24, 400, 330
    local function P() local d = DB(); d.focus = d.focus or {}; return d.focus end
    local on = panel:Add(W.Check(panel, "",
        function() local berry = ns.BerryMode and ns.BerryMode(); return berry and P().showBerry == true or (not berry and P().show ~= false) end,
        function(v) if ns.BerryMode and ns.BerryMode() then P().showBerry = v and true or false else P().show = v and true or false end; Refresh() end, 22), L, -5)
    on.tooltip = "Your focus in the pet frame's style: its name, health (its level at the left end) and power; a cast "
        .. "bar under them while it casts (yellow, deep orange when aimed at you, as on the nameplates); your debuffs "
        .. "on it above and the buffs it cast on itself below. A buff that makes it immune or turns your damage away "
        .. "gets a gold border and a gold shield. Berry Mode keeps its own on / off for this (off until you turn it on)."
    W.Header(panel, "Focus frame", L + 24, -8, CW - 24)
    W.Note(panel, "Free-standing: move it with the bee button's unlock, like the other panes. Set a focus with /focus "
        .. "(or the unit menu).", L, -32, 700)
    local hb = panel:Add(W.Check(panel, "Hide the game's focus frame meanwhile",
        function() return P().hideBlizzard ~= false end,
        function(v) P().hideBlizzard = v and true or false; Refresh() end, CW), L, -72)
    hb.tooltip = "Made see-through and not taking the mouse while ours shows (the mouse is changed out of fights only)."
    W.Header(panel, "Size", L, -110, 700)
    local function S(label, key, lo, hi, def, x, y)
        panel:Add(W.Slider(panel, label, lo, hi, 1,
            function() return P()[key] or def end,
            function(v) P()[key] = v; Refresh() end, W.px, CW), x, y)
    end
    S("Width", "width", 80, 400, 160, L, -136)
    S("Health height", "health", 6, 40, 16, RX, -136)
    S("Power height", "power", 2, 30, 8, L, -190)
    S("Cast bar height", "cast", 8, 30, 14, RX, -190)
    S("Debuff icon size", "debuff", 12, 48, 20, L, -244)
    S("Buff icon size", "buff", 12, 48, 20, RX, -244)
end

-- pages on a tab: a row of buttons along the top, one page showing at a time
local function Pages(panel, list)
    local pages, buttons = {}, {}
    for i, e in ipairs(list) do
        local pg = CreateFrame("Frame", nil, panel)
        pg:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -34)
        pg:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
        W.Panel(pg)
        local ok, err = pcall(e.build, pg)
        if not ok then ns.Print("|cffff5555error building " .. e.title .. ":|r " .. tostring(err)) end
        pg:Hide()
        pages[e.key] = pg
        if #list > 1 then
            local b = W.Button(panel, e.title, 150, function() panel.ShowPage(e.key) end)
            b:SetPoint("TOPLEFT", panel, "TOPLEFT", 24 + (i - 1) * 156, -6)
            buttons[e.key] = b
        end
    end
    function panel.ShowPage(key)
        for k, pg in pairs(pages) do
            pg:SetShown(k == key)
            if k == key then pg:SyncAll() end
            local fs = buttons[k] and buttons[k].GetFontString and buttons[k]:GetFontString()
            if fs then fs:SetTextColor(k == key and 1 or 0.7, k == key and 0.82 or 0.7, k == key and 0 or 0.7) end
        end
        panel.page = key
    end
    panel.ShowPage(list[1].key)
    panel.OnSync = function() local pg = pages[panel.page]; if pg then pg:SyncAll() end end
end

local function Build(panel)
    Pages(panel, { { key = "panes", title = "Cooldown panes", build = BuildPanes } })
    local open = W.Button(panel, "Open Blizzard's Cooldown Manager", 240, OpenBlizzardSettings)
    open:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -24, -6)
    open.tooltip = "Choose what is tracked (Essential, Utility, Tracked Buffs, Tracked Bars). Our panes show it; "
        .. "keep its visibility on Always so it keeps updating."
    open:HookScript("OnEnter", function(self)
        if not _G.GameTooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.tooltip, 1, 1, 1, 1, true); GameTooltip:Show()
    end)
    open:HookScript("OnLeave", function() if _G.GameTooltip then GameTooltip:Hide() end end)
end

local function BuildResourceTab(panel)
    Pages(panel, {
        { key = "bars", title = "Resource bars", build = BuildResBars },
        { key = "look", title = "Colours and shading", build = BuildResLook },
        { key = "pet", title = "Pet frame", build = BuildPet },
        { key = "focus", title = "Focus frame", build = BuildFocus },
    })
end

ns.RegisterTab({ key = "cooldowns", title = "Cooldowns", order = 2.5, Build = Build })
ns.RegisterTab({ key = "resources", title = "Resource bars", order = 2.1, Build = BuildResourceTab })
