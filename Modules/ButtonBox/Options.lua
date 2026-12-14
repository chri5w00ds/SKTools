-- SKTools settings tab: Button Box (the minimap button box).

local ADDON, ns = ...

local W = ns.W
local B = ns.ButtonBox

local function db() return B.Settings() or {} end
local function Changed() B.Apply() end

local ROWS = 15            -- buttons listed per page

local function Build(panel)
    local C1, C2, C3 = 24, 278, 532
    local CW = 220

    ------------------------------------------------------------------
    -- Column 1: the box
    W.Header(panel, "Minimap button box", C1, -8, CW)

    panel:Add(W.Check(panel, "Close when the mouse leaves",
        function() return db().autoClose end,
        function(v) db().autoClose = v end, CW), C1, -34)

    panel:Add(W.Button(panel, "Reset all", 104, function()
        B.Reset()
        panel:SyncAll()
    end), C1, -68)

    -- the bee's clicks (fixed), one a line
    W.Header(panel, "Bee button", C1, -104, CW)
    local lines = {}
    for _, c in ipairs(ns.BEE_CLICKS) do lines[#lines + 1] = "|cffffffff" .. c.click .. "|r  " .. c.text end
    W.Note(panel, table.concat(lines, "\n"), C1, -128, CW)

    W.Note(panel, "Buttons are only moved, not changed: click, tooltip and menu work as before, "
        .. "and each goes back to the minimap if you untick it in the list.",
        C1, -236, CW)

    ------------------------------------------------------------------
    -- Column 2: how it looks
    W.Header(panel, "Layout", C2, -8, CW)

    panel:Add(W.Dropdown(panel, "Order",
        { { value = "alpha", text = "Alphabetical" }, { value = "manual", text = "Manual (drag)" } },
        function() return db().sort end,
        function(v) db().sort = v; Changed(); panel:SyncAll() end, 118), C2, -34)

    panel:Add(W.Dropdown(panel, "Count",
        { { value = "wide", text = "Icons wide" }, { value = "tall", text = "Icons tall" } },
        function() return db().fill end,
        function(v) db().fill = v; Changed(); panel:SyncAll() end, 118), C2, -64)

    local count = panel:Add(W.Slider(panel, "Icons wide", 1, 12, 1,
        function() return db().count end,
        function(v) db().count = v; Changed() end, function(v) return tostring(v) end, CW), C2, -98)
    panel.countSlider = count

    panel.orderNote = W.Note(panel, "", C2, -150, CW)

    ------------------------------------------------------------------
    -- Column 3: which buttons
    W.Header(panel, "Buttons found", C3, -8, CW)
    panel.page = 0
    panel.rows = {}
    for i = 1, ROWS do
        local row = panel:Add(W.Check(panel, "",
            function()
                local k = panel.rows[i].key
                return k ~= nil and not db().skip[k]
            end,
            function(v)
                local k = panel.rows[i].key
                if not k then return end
                db().skip[k] = (not v) or nil
                Changed()
            end, CW), C3, -32 - (i - 1) * 21)
        panel.rows[i] = row
    end
    panel.prev = panel:Add(W.Button(panel, "<", 30, function()
        panel.page = math.max(0, panel.page - 1); panel:SyncAll()
    end, 20), C3, -352)
    panel.next = panel:Add(W.Button(panel, ">", 30, function()
        panel.page = panel.page + 1; panel:SyncAll()
    end, 20), C3 + 34, -352)
    panel.pageText = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    panel.pageText:SetPoint("LEFT", panel.next, "RIGHT", 8, 0)
    panel:Add(W.Button(panel, "Rescan", 70, function()
        B.Rescan(); panel:SyncAll()
    end, 20), C3 + 150, -352)
    panel.listNote = W.Note(panel, "", C3, -380, CW)

    function panel:OnSync()
        -- wording that follows the choices
        local tall = db().fill == "tall"
        self.countSlider.title:SetText(tall and "Icons tall" or "Icons wide")
        self.orderNote:SetText(db().sort == "manual"
            and "Drag the buttons inside the box to put them in order."
            or "Switch Order to Manual to drag the buttons into your own order.")

        -- the button list, a page at a time
        local found = B.Found()
        local pages = math.max(1, math.ceil(#found / ROWS))
        if self.page >= pages then self.page = pages - 1 end
        for i = 1, ROWS do
            local row = self.rows[i]
            local e = found[self.page * ROWS + i]
            row.key = e and e.key or nil
            row:SetShown(e ~= nil)
            if e then
                row.text:SetText(e.key)
                row.box:SetHitRectInsets(0, -((row.text:GetStringWidth() or 60) + 4), 0, 0)
            end
        end
        self.prev:SetShown(pages > 1)
        self.next:SetShown(pages > 1)
        self.pageText:SetText(pages > 1 and ("page " .. (self.page + 1) .. " of " .. pages) or "")
        self.listNote:SetText(#found == 0
            and "No minimap buttons found yet. Other addons add theirs a little after login: press Rescan."
            or "Ticked buttons are in the box. Untick one to leave it on the minimap.")
        -- the list rows keep their ticks right
        for i = 1, ROWS do if self.rows[i]:IsShown() then self.rows[i]:Sync() end end
    end
end

ns.RegisterTab({
    key = "buttons", title = "Button Box", order = 1, Build = Build,
    OnShow = function(panel)
        B.Rescan()
        if panel.SyncAll then panel:SyncAll() end
    end,
})
