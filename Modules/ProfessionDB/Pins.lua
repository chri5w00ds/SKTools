-- SKTools - Profession DB map pins: world map and minimap icons for
-- tracked items and mobs. Minimap pins go through SKTools' own minimap-only copy
-- of HereBeDragons-Pins. World map pins are drawn here, on a layer of our own over
-- the map: never through the map's own pin providers, whose refresh in a fight the
-- game blocks (and blames on SKTools) once an addon's code runs inside it.
-- Also tells the database window when the world map opens and closes, so it can
-- sit beside it.

local ADDON, ns = ...
local DB = SKToolsProfessionDB

local HBDPins = LibStub("SKTools-HereBeDragons-Pins-Minimap")
local Pins = {}
DB.Pins = Pins

local MAX_PINS = 1500     -- per map, protects against tracking e.g. Runecloth at 0%
local SKULL = "Interface\\TargetingFrame\\UI-TargetingFrame-Skull"
local VENDOR = "Interface\\GossipFrame\\VendorGossipIcon"

local worldPool, miniPool = {}, {}
local worldUsed, miniUsed = {}, {}

----------------------------------------------------------------------
-- Pin frames
----------------------------------------------------------------------

local function PinOnEnter(self)
    local e, mob = self.entry, DB.mobs[self.npc]
    if not mob then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    local c = (mob.r == 1 or mob.r == 2 or mob.r == 3) and { 1, 0.82, 0 } or { 1, 1, 1 }
    GameTooltip:AddDoubleLine(mob.n, "Level " .. DB:FormatLevel(mob), c[1], c[2], c[3], 0.8, 0.8, 0.8)
    if mob.t then GameTooltip:AddLine("<" .. mob.t .. ">", 0.8, 0.8, 0.8) end
    if mob.dg then GameTooltip:AddLine("Inside " .. mob.dg .. " (pin marks the entrance)", 1, 0.5, 0.25) end
    for i, r in ipairs(e.reasons) do
        if i > 8 then
            GameTooltip:AddLine("  ...and " .. (#e.reasons - 8) .. " more", 0.7, 0.7, 0.7)
            break
        end
        local module, itemID, kind, chance = r[1], r[2], r[3], r[4]
        local item = module.items[itemID]
        local q = DB.QUALITY[item.q or 1] or DB.QUALITY[1]
        local k = DB.KIND[kind]
        GameTooltip:AddDoubleLine("|T" .. DB:ItemIcon(itemID) .. ":14|t " .. item.n,
            k.label .. "  " .. DB:FormatChance(kind, chance),
            q[1], q[2], q[3], k.color[1], k.color[2], k.color[3])
    end
    if e.direct then GameTooltip:AddLine("Tracked mob", 0.6, 0.6, 0.6) end
    GameTooltip:AddLine("Click to open in the Profession DB", 0.5, 0.5, 0.5)
    GameTooltip:Show()
end

local function PinOnLeave() GameTooltip:Hide() end

local function PinOnClick(self)
    if DB.UI then DB.UI:Show(); DB.UI:ShowMob(self.npc) end
end

local function NewPin(parentName)
    local p = CreateFrame("Button", nil, UIParent)
    p:SetSize(14, 14)
    p:EnableMouse(true)
    p.ring = p:CreateTexture(nil, "BACKGROUND")
    p.ring:SetAllPoints()
    p.ring:SetColorTexture(0, 0, 0, 1)
    p.icon = p:CreateTexture(nil, "ARTWORK")
    p.icon:SetPoint("TOPLEFT", 1.5, -1.5)
    p.icon:SetPoint("BOTTOMRIGHT", -1.5, 1.5)
    p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    p:SetScript("OnEnter", PinOnEnter)
    p:SetScript("OnLeave", PinOnLeave)
    p:SetScript("OnClick", PinOnClick)
    return p
end

local function Acquire(pool, used)
    local p = table.remove(pool) or NewPin()
    used[#used + 1] = p
    return p
end

local function Style(p, npc, entry, size)
    p.npc, p.entry = npc, entry
    p:SetSize(size, size)
    local r = entry.reasons[1]
    if r then
        local k = DB.KIND[r[3]].color
        p.ring:SetColorTexture(k[1], k[2], k[3], 1)
        if r[3] == "V" then
            p.icon:SetTexture(VENDOR); p.icon:SetTexCoord(0, 1, 0, 1)
        else
            p.icon:SetTexture(DB:ItemIcon(r[2])); p.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
    else
        p.ring:SetColorTexture(0.85, 0.2, 0.2, 1)
        p.icon:SetTexture(SKULL); p.icon:SetTexCoord(0, 1, 0, 1)
    end
    p:Show()
end

----------------------------------------------------------------------
-- Refresh. Pins are only created for the map being looked at (world map)
-- and the zone the player is in (minimap), so tracking something common
-- like Light Leather doesn't create thousands of frames.
----------------------------------------------------------------------

local byMap = {}      -- uiMapID -> { {npc, entry, x, y}, ... }
local worldShownMap, miniShownMap

local function ReleaseAll(pool, used)
    for i = #used, 1, -1 do
        local p = used[i]; p:Hide(); p:ClearAllPoints(); pool[#pool + 1] = p; used[i] = nil
    end
end

local function ParentOf(mapID)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    return info and info.parentMapID
end

-- the world map layer: a frame of ours on the map's canvas, so pins pan and zoom with it.
-- Pins keep their size on screen however far in the map is zoomed.
local layer, layerScale, layerW, layerH

local function Canvas()
    local wm = WorldMapFrame
    if not wm then return nil end
    if wm.GetCanvas then
        local ok, c = pcall(wm.GetCanvas, wm)
        if ok and type(c) == "table" then return c end
    end
    local c = wm.ScrollContainer and wm.ScrollContainer.Child
    return type(c) == "table" and c or nil
end

local function CanvasScale()
    local sc = WorldMapFrame and WorldMapFrame.ScrollContainer
    if sc and sc.GetCanvasScale then
        local ok, v = pcall(sc.GetCanvasScale, sc)
        if ok and type(v) == "number" and v > 0 then return v end
    end
    return 1
end

local function Layer()
    if layer then return layer end
    local canvas = Canvas()
    if not canvas then return nil end
    layer = CreateFrame("Frame", nil, canvas)
    layer:SetAllPoints(canvas)
    layer:SetFrameLevel(math.min((canvas:GetFrameLevel() or 0) + 2000, 9000))
    return layer
end

-- put a pin at x, y (0 to 1 across the shown map)
local function PlaceWorld(p)
    local s = 1 / (layerScale or 1)
    p:SetScale(s)
    p:ClearAllPoints()
    p:SetPoint("CENTER", layer, "TOPLEFT", p.mx * (layerW or 0) / s, -p.my * (layerH or 0) / s)
end

local function Measure()
    layerScale = CanvasScale()
    local c = layer:GetParent()
    layerW, layerH = c:GetWidth() or 0, c:GetHeight() or 0
end

-- a zone's x, y on its continent's map
local function OnParent(zone, mapID, x, y)
    if not (C_Map and C_Map.GetMapRectOnMap) then return nil end
    local ok, left, right, top, bottom = pcall(C_Map.GetMapRectOnMap, zone, mapID)
    if not ok or not left or not right or not top or not bottom then return nil end
    return left + x * (right - left), top + y * (bottom - top)
end

function Pins:DrawWorld()
    ReleaseAll(worldPool, worldUsed)
    worldShownMap = nil
    if not DB.db.worldmap or not WorldMapFrame or not WorldMapFrame:IsShown() then return end
    local mapID = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    if not mapID or not Layer() then return end
    worldShownMap = mapID
    Measure()
    local n = 0
    local function add(list, zone)
        for _, e in ipairs(list) do
            if n >= MAX_PINS then return end
            local x, y = e[3], e[4]
            if zone then x, y = OnParent(zone, mapID, x, y) end
            if x and y then
                local p = Acquire(worldPool, worldUsed)
                p:SetParent(layer)
                p:SetFrameLevel(layer:GetFrameLevel() + 1)
                Style(p, e[1], e[2], DB.db.pinSize)
                p.mx, p.my = x, y
                PlaceWorld(p)
                n = n + 1
            end
        end
    end
    if byMap[mapID] then add(byMap[mapID]) end
    if DB.db.continent then
        -- viewing a continent: add the pins of its zones, shown on the parent map
        for zone, list in pairs(byMap) do
            if zone ~= mapID and ParentOf(zone) == mapID then add(list, zone) end
        end
    end
end

-- the world map pins drawn now (for /skt debug and the tests)
function Pins:WorldShown() return worldUsed, layer end

-- the map zoomed or resized: the pins kept where they are on it, and their size on screen
function Pins:FollowZoom()
    if not layer or #worldUsed == 0 then return end
    local c = layer:GetParent()
    local sc, w, h = CanvasScale(), c:GetWidth() or 0, c:GetHeight() or 0
    if sc == layerScale and w == layerW and h == layerH then return end
    Measure()
    for _, p in ipairs(worldUsed) do PlaceWorld(p) end
end

function Pins:DrawMinimap()
    HBDPins:RemoveAllMinimapIcons(Pins)
    ReleaseAll(miniPool, miniUsed)
    miniShownMap = nil
    if not DB.db.minimap then return end
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not mapID then return end
    miniShownMap = mapID
    -- inside a sub-map (city, cave): use the zone it belongs to as well
    local maps = { mapID }
    local parent = ParentOf(mapID)
    if parent and byMap[parent] then maps[2] = parent end
    local n = 0
    for _, m in ipairs(maps) do
        for _, e in ipairs(byMap[m] or {}) do
            if n >= MAX_PINS then return end
            local p = Acquire(miniPool, miniUsed)
            Style(p, e[1], e[2], DB.db.minimapPinSize)
            HBDPins:AddMinimapIconMap(Pins, p, e[5], e[3], e[4], false, false)
            n = n + 1
        end
    end
end

function Pins:Refresh()
    if not self.ready or not DB.db then return end
    wipe(byMap)
    local total = 0
    for npc, entry in pairs(DB:CollectPinned()) do
        local mob = DB.mobs[npc]
        for mapID, pts in pairs(mob.sp or {}) do
            local list = byMap[mapID]
            if not list then list = {}; byMap[mapID] = list end
            for i = 1, #pts - 1, 2 do
                list[#list + 1] = { npc, entry, pts[i] / 100, pts[i + 1] / 100, mapID }
                total = total + 1
            end
        end
    end
    self.count = total
    self:DrawWorld()
    self:DrawMinimap()
end

function Pins:Init()
    self.ready = true
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    ev:RegisterEvent("ZONE_CHANGED")
    ev:RegisterEvent("ZONE_CHANGED_INDOORS")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", function()
        local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        if mapID ~= miniShownMap then Pins:DrawMinimap() end
    end)
    -- follow the world map: redraw when it opens or the shown map changes.
    -- Blizzard_WorldMap can load after us, so attach once it exists.
    local function attach()
        if Pins.watcher or not WorldMapFrame then return end
        local elapsed = 0
        local watcher = CreateFrame("Frame", nil, WorldMapFrame)
        Pins.watcher = watcher
        watcher:SetScript("OnShow", function()
            Pins:DrawWorld()
            if DB.UI and DB.UI.OnMapShown then DB:SafeCall("map window", function() DB.UI:OnMapShown() end) end
        end)
        watcher:SetScript("OnHide", function()
            Pins:DrawWorld()
            if DB.UI and DB.UI.OnMapHidden then DB:SafeCall("map window", function() DB.UI:OnMapHidden() end) end
        end)
        watcher:SetScript("OnUpdate", function(_, dt)
            elapsed = elapsed + dt
            if elapsed < 0.2 then return end
            elapsed = 0
            if WorldMapFrame:GetMapID() ~= worldShownMap then Pins:DrawWorld() else Pins:FollowZoom() end
        end)
        if DB.UI and DB.UI.CreateMapButton then
            DB:SafeCall("map button", function() DB.UI:CreateMapButton() end)
        end
    end
    attach()
    if not Pins.watcher then
        local wl = CreateFrame("Frame")
        wl:RegisterEvent("ADDON_LOADED")
        wl:SetScript("OnEvent", function(self, _, name)
            if name == "Blizzard_WorldMap" then attach(); self:UnregisterAllEvents() end
        end)
    end
end
