--[[-------------------------------------------------------------------------
  SKTools - game frame positions: the zone text, the message line, loot rolls

  Some of the game's own frames moved wherever you like:
    zone text      the area name in big letters as you enter it, the sub-zone
                   under it, and the PvP line (ns.ZoneText)
    message line   quest progress ("Naga Spinefin slain: 1/9"), and the red
                   errors ("Out of range") that share the line (ns.MessageLine)
    loot rolls     the Need / Greed / Pass window for group loot (ns.LootRoll)
  Only their place changes: the text, timing and fade stay the game's. The two
  texts are off to start; loot rolls are on (Berry Mode: all off). While off the
  game's frames are not touched.
  Moved with the other widgets (Widgets tab, "Unlock widgets", or the bee
  button's Ctrl+right-click).

  Kept as a shift from the game's own spot (dx, dy), so it is put back
  exactly when turned off or reset.
---------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local function Unlocked()
    local b = ns.Buffs and ns.Buffs.Settings and ns.Buffs.Settings()
    return b and b.unlocked == true
end

-- one movable game text. spec: key (settings), name (mover label), frames() -> the game's frames
-- (the first is the one the example sits over), sample(mover) -> fills the example's lines
local function Mover(spec)
    local db
    local frames, home = {}, {}
    local moved = false
    local mover

    -- the game's frames, and where the game put them (read once, before anything is moved)
    local function Frames()
        if #frames > 0 then return frames end
        for _, f in ipairs(spec.frames()) do
            if type(f) == "table" and f.GetPoint then frames[#frames + 1] = f end
        end
        for _, f in ipairs(frames) do
            local pts = {}
            for i = 1, (f:GetNumPoints() or 0) do pts[i] = { f:GetPoint(i) } end
            home[f] = pts
        end
        return frames
    end

    local placed = {}
    local function Place()
        if not db then return end
        local on = ns.FeatureOn(db)
        if not on and not moved then return end        -- never touched: left entirely to the game
        local dx, dy = on and (db.dx or 0) or 0, on and (db.dy or 0) or 0
        if spec.fixed then
            -- pinned to one spot on the screen: the game's own spot for it, plus the shift. Left to the
            -- game until it has been moved; put back on that spot when turned off or reset.
            if dx == 0 and dy == 0 and not moved then return end
            local fb = spec.fixed
            for _, f in ipairs(Frames()) do
                f:ClearAllPoints()
                f:SetPoint(fb[1], UIParent, fb[3], (fb[4] or 0) + dx, (fb[5] or 0) + dy)
                placed[f] = true
            end
            moved = on and (dx ~= 0 or dy ~= 0)
            return
        end
        for _, f in ipairs(Frames()) do
            local pts = home[f]
            if pts and #pts > 0 then
                f:ClearAllPoints()
                for _, p in ipairs(pts) do f:SetPoint(p[1], p[2], p[3], (p[4] or 0) + dx, (p[5] or 0) + dy) end
                placed[f] = true
            end
        end
        moved = on
    end

    local Update
    -- while unlocked: an example to drag, where the text shows
    local function Build()
        if mover then return mover end
        mover = CreateFrame("Frame", spec.global, UIParent)
        mover:SetFrameStrata("DIALOG")
        mover:SetMovable(true)
        mover:SetClampedToScreen(true)
        mover:EnableMouse(true)
        mover:RegisterForDrag("LeftButton")
        ns.W.Fill(mover, 0.1, 0.4, 0.6, 0.25)
        ns.W.Border(mover, 0.4, 0.8, 1, 0.9, 1)
        mover.label = mover:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        mover.label:SetPoint("BOTTOM", mover, "TOP", 0, 2)
        mover.label:SetText(spec.name)
        mover.lines = {}
        for i, look in ipairs(spec.looks) do
            local fs = mover:CreateFontString(nil, "OVERLAY")
            if _G[look.font] then fs:SetFontObject(_G[look.font]) else fs:SetFont("Fonts\\FRIZQT__.TTF", look.size, "OUTLINE") end
            fs:SetTextColor(look.r, look.g, look.b)
            if i == 1 then fs:SetPoint("TOP", 0, -6) else fs:SetPoint("TOP", mover.lines[i - 1], "BOTTOM", 0, -4) end
            mover.lines[i] = fs
        end
        mover:SetScript("OnDragStart", function(self)
            self.from = { self:GetCenter() }
            self:StartMoving()
        end)
        mover:SetScript("OnDragStop", function(self)
            self:StopMovingOrSizing()
            local x, y = self:GetCenter()
            local from = self.from
            self.from = nil
            if db and from and from[1] and x then
                local k = (self:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
                db.dx = math.floor((db.dx or 0) + (x - from[1]) * k + 0.5)
                db.dy = math.floor((db.dy or 0) + (y - from[2]) * k + 0.5)
                Place()
            end
            Update()
        end)
        mover:Hide()
        return mover
    end

    Update = function()
        if not db then return end
        Place()
        if not (ns.FeatureOn(db) and Unlocked()) then
            if mover then mover:Hide() end
            return
        end
        local first = Frames()[1]
        local m = Build()
        if not first and not spec.fixed then m:Hide(); return end
        local texts = spec.sample()
        local w, h = 0, 12
        for i, fs in ipairs(m.lines) do
            fs:SetText(texts[i] or "")
            w = math.max(w, fs:GetStringWidth() or 0)
            h = h + (fs:GetStringHeight() or 14) + 4
        end
        m:SetSize(math.max(w + 36, spec.minW or 120), math.max(h, spec.minH or 40))
        m:ClearAllPoints()
        local at = spec.over and spec.over() or first
        local edge = spec.edge or "TOP"
        if spec.fixed then
            -- the spot it is pinned to (whether or not the game has made the frame yet)
            local fb = spec.fixed
            m:SetPoint(fb[1], UIParent, fb[3], (fb[4] or 0) + (db.dx or 0), (fb[5] or 0) + (db.dy or 0))
        else
            m:SetPoint(edge, at, edge, 0, edge == "TOP" and 6 or 0)
        end
        m:Show()
    end

    local api = {
        Settings = function() return db end,
        Refresh = function() Update() end,
        ResetPosition = function()
            if not db then return end
            db.dx, db.dy = 0, 0
            Update()
        end,
        Mover = function() return mover end,
        Debug = function(out)
            local f = Frames()[1]
            local where = "none"
            if f then
                local p, rel, rp, x, y = f:GetPoint(1)
                local rn = rel and rel.GetName and rel:GetName() or tostring(rel)
                local cx, cy = f:GetCenter()
                where = ("%s (%s) at %s %s %s %s %s; centre %s, %s; %s"):format(f.GetName and f:GetName() or "?",
                    f:IsShown() and "shown" or "hidden", tostring(p), tostring(rn), tostring(rp), tostring(x), tostring(y),
                    tostring(cx and math.floor(cx)), tostring(cy and math.floor(cy)), placed[f] and "placed by us" or "not placed by us")
            end
            out(("%s: %s (Berry Mode %s); shift %s, %s; unlocked %s; example %s; frame %s"):format(spec.name,
                db and (ns.FeatureOn(db) and "on" or "off") or "not loaded", ns.BerryMode() and "on" or "off",
                tostring(db and db.dx), tostring(db and db.dy), tostring(Unlocked()),
                mover and mover:IsShown() and "shown" or "hidden", where))
        end,
        -- PLAYER_LOGIN
        Load = function(root)
            root[spec.key] = root[spec.key] or {}
            local t = root[spec.key]
            for k, v in pairs({ enabled = spec.on == true, berryEnabled = false, dx = 0, dy = 0 }) do
                if t[k] == nil then t[k] = v end
            end
            db = t
        end,
    }
    return api
end

local function Text(fn, fallback)
    local t = type(fn) == "function" and fn() or ""
    return (type(t) == "string" and t ~= "") and t or fallback
end

ns.ZoneText = Mover({
    key = "zoneText", name = "Zone text", global = "SKToolsZoneTextMover",
    frames = function()
        local zone, sub = _G.ZoneTextFrame, _G.SubZoneTextFrame
        if type(zone) ~= "table" then return {} end
        local list = { zone }
        -- the sub-zone line: moved too, unless it hangs on the zone text already
        if type(sub) == "table" and sub.GetPoint then
            local _, rel = sub:GetPoint(1)
            if rel ~= zone then list[2] = sub end
        end
        return list
    end,
    over = function()
        local zs = _G.ZoneTextString
        if type(zs) == "table" and zs.GetCenter and zs:GetCenter() then return zs end
    end,
    looks = { { font = "ZoneTextFont", size = 26, r = 1, g = 0.82, b = 0 },
              { font = "SubZoneTextFont", size = 18, r = 1, g = 0.82, b = 0 } },
    sample = function() return { Text(_G.GetZoneText, "Zone name"), Text(_G.GetSubZoneText, "Sub-zone") } end,
})

ns.MessageLine = Mover({
    key = "messages", name = "Message line", global = "SKToolsMessageLineMover",
    frames = function() return { _G.UIErrorsFrame } end,
    looks = { { font = "ErrorFont", size = 16, r = 1, g = 1, b = 0 },
              { font = "ErrorFont", size = 16, r = 1, g = 0.1, b = 0.1 } },
    sample = function() return { "Naga Spinefin slain: 1/9", "Out of range." } end,
})

-- the group loot roll window (Need / Greed / Pass): the container the rolls stack in, or the first
-- roll frame where there is no container (the others hang on it). Pinned to a spot on the screen
-- once moved; the game may put it back when the bars change, so it is pinned again as each roll starts.
ns.LootRoll = Mover({
    key = "lootRoll", name = "Loot rolls", global = "SKToolsLootRollMover", on = true,
    frames = function()
        local c = _G.GroupLootContainer
        if type(c) == "table" and c.GetPoint then return { c } end
        return { _G.GroupLootFrame1 }
    end,
    edge = "BOTTOM", minW = 250, minH = 74,
    fixed = { "BOTTOM", UIParent, "BOTTOM", 0, 152 },           -- the game's own spot for it
    looks = { { font = "GameFontNormal", size = 13, r = 1, g = 0.82, b = 0 },
              { font = "GameFontHighlight", size = 12, r = 1, g = 1, b = 1 } },
    sample = function() return { "Loot rolls", "Need  /  Greed  /  Pass" } end,
})

local driver = CreateFrame("Frame")
pcall(driver.RegisterEvent, driver, "START_LOOT_ROLL")
driver:RegisterEvent("PLAYER_LOGIN")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS" }) do
    pcall(driver.RegisterEvent, driver, e)
end
driver:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        local root = ns.InitDB().range
        ns.ZoneText.Load(root)
        ns.MessageLine.Load(root)
    end
    if event == "PLAYER_LOGIN" then ns.LootRoll.Load(ns.InitDB().range) end
    if event == "START_LOOT_ROLL" then
        ns.LootRoll.Refresh()
        -- and once more after the game has finished laying the new roll out
        if C_Timer and C_Timer.After then C_Timer.After(0, ns.LootRoll.Refresh) end
        return
    end
    ns.ZoneText.Refresh()
    ns.MessageLine.Refresh()
    ns.LootRoll.Refresh()
end)

-- timed by /skt cpu
ns.Profile("Game text positions", driver)
