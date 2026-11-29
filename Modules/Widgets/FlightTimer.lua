--[[-------------------------------------------------------------------------
  SKTools - flight timer, on the game's flight exit button

  The game does not tell addons how long a flight takes, so each route is
  timed the first time it is flown (counting up, with a small up arrow) and
  counted down every time after: a dark sweep draining round the exit button,
  the time left and the destination under it. Learned times are shared by
  every character (a route takes the same for everyone) and refreshed on each
  full flight; a flight cut short (exit button) teaches nothing.

  Drawn over the game's own exit button, so it goes wherever Edit Mode puts
  that; should the button not show on a flight, the timer stands alone at the
  bottom middle of the screen. Widgets tab; on to start, off in Berry Mode.
---------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local DEFAULTS = { enabled = true, berryEnabled = false }
local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"

local function Plain(v)
    if v == nil then return nil end
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a = pcall(fn, ...)
    if ok then return Plain(a) end
end

local db
local function Times()                         -- learned route times, for every character
    if type(SKToolsDB) ~= "table" then return {} end
    SKToolsDB.flights = SKToolsDB.flights or {}
    return SKToolsDB.flights
end
local function Short(name) return (type(name) == "string" and name:match("^([^,]+)")) or name end

----------------------------------------------------------------------
-- The flight: picked at the flight master, started when the taxi takes you
----------------------------------------------------------------------

local picked                  -- { from, to } chosen at the flight master
local flight                  -- { from, to, start, known, cut } while flying

local function TaxiFrom()
    for i = 1, (Ask(_G.NumTaxiNodes) or 0) do
        if Ask(_G.TaxiNodeGetType, i) == "CURRENT" then return Ask(_G.TaxiNodeName, i) end
    end
end

local function Key(from, to) return tostring(from) .. " > " .. tostring(to) end

local holder, Draw
local function Start()
    local route = picked
    picked = nil
    flight = { start = GetTime() }
    if route and route.from and route.to then
        flight.from, flight.to = route.from, route.to
        flight.known = Times()[Key(route.from, route.to)]
    end
    if ns.Touch then ns.Touch("flight timer: flight started") end
    Draw()
end

local function Land()
    local f = flight
    flight = nil
    if f and f.from and f.to and not f.cut then
        local took = GetTime() - f.start
        if took > 5 then
            Times()[Key(f.from, f.to)] = math.floor(took + 0.5)
            if not f.known and ns.LogAdd then
                ns.LogAdd("flight timer", { ("learned %s to %s: %d:%02d"):format(Short(f.from), Short(f.to),
                    math.floor(took / 60), math.floor(took % 60)) })
            end
        end
    end
    Draw()
end

----------------------------------------------------------------------
-- The look: over the exit button (or on its own)
----------------------------------------------------------------------

local function Button()
    local b = _G.MainMenuBarVehicleLeaveButton
    if type(b) == "table" and b.IsShown and b:IsShown() and b:GetWidth() and b:GetWidth() > 0 then return b end
end

local function Build()
    if holder then return holder end
    holder = CreateFrame("Frame", "SKToolsFlightTimer", UIParent)
    holder:SetSize(36, 36)
    holder:Hide()
    -- the sweep: dark over the part of the flight still to come, draining round the button
    local ok, cd = pcall(CreateFrame, "Cooldown", nil, holder, "CooldownFrameTemplate")
    if not ok then cd = CreateFrame("Cooldown", nil, holder) end
    cd:SetAllPoints()
    if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
    if cd.SetDrawEdge then cd:SetDrawEdge(false) end
    if cd.SetDrawBling then cd:SetDrawBling(false) end
    if cd.SetSwipeTexture then cd:SetSwipeTexture(MEDIA .. "Circle") end
    if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.6) end
    holder.cd = cd
    -- a ring of its own, for when it stands without the button
    holder.ring = holder:CreateTexture(nil, "BACKGROUND")
    holder.ring:SetAllPoints()
    holder.ring:SetTexture(MEDIA .. "Circle")
    holder.ring:SetVertexColor(0.1, 0.1, 0.12, 0.8)
    holder.time = holder:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    holder.time:SetPoint("TOP", holder, "BOTTOM", 4, -3)
    holder.up = holder:CreateTexture(nil, "OVERLAY")             -- counting up: a new route being timed
    holder.up:SetSize(12, 12)
    holder.up:SetTexture("Interface\\Buttons\\Arrow-Up-Up")
    holder.up:SetPoint("RIGHT", holder.time, "LEFT", -1, 2)
    holder.dest = holder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    holder.dest:SetPoint("TOP", holder.time, "BOTTOM", 0, -1)
    local acc = 0
    holder:SetScript("OnUpdate", function(self, elapsed)
        acc = acc + elapsed
        if acc < 0.2 then return end
        acc = 0
        if not flight then return end
        local gone = GetTime() - flight.start
        if flight.known then
            local left = math.max(0, flight.known - gone)
            self.time:SetFormattedText("%d:%02d", math.floor(left / 60), math.floor(left % 60))
        else
            self.time:SetFormattedText("%d:%02d", math.floor(gone / 60), math.floor(gone % 60))
        end
    end)
    return holder
end

Draw = function()
    if not (db and ns.FeatureOn(db) and flight) then
        if holder then holder:Hide() end
        return
    end
    local h = Build()
    local b = Button()
    h:ClearAllPoints()
    if b then
        h:SetParent(b)
        h:SetAllPoints(b)
        h:SetFrameLevel(b:GetFrameLevel() + 5)
        h.ring:Hide()
    else
        h:SetParent(UIParent)
        h:SetSize(36, 36)
        h:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 190)
        h.ring:Show()
    end
    h.time:ClearAllPoints()
    h.time:SetPoint("TOP", h, "BOTTOM", flight.known and 0 or 7, -3)   -- room for the arrow when counting up
    if flight.known then
        h.cd:SetCooldown(flight.start, flight.known)
        h.cd:Show()
        h.up:Hide()
        h.dest:SetText(flight.to and ("to " .. Short(flight.to)) or "")
    else
        h.cd:Hide()
        h.up:Show()
        h.dest:SetText(flight.to and ("to " .. Short(flight.to) .. " - timing it") or "timing it")
    end
    h.time:SetText("")
    h:Show()
end

----------------------------------------------------------------------

-- the flight master's pick, and the exit button's early landing (hooked once each, when they exist)
local hookedTake, hookedLand = false, false
local function HookTaxi()
    if not hooksecurefunc then return end
    if not hookedTake and type(_G.TakeTaxiNode) == "function" then
        hookedTake = true
        hooksecurefunc("TakeTaxiNode", function(index)
            picked = { from = TaxiFrom(), to = Ask(_G.TaxiNodeName, index), at = GetTime() }
        end)
    end
    if not hookedLand and type(_G.TaxiRequestEarlyLanding) == "function" then
        hookedLand = true
        hooksecurefunc("TaxiRequestEarlyLanding", function() if flight then flight.cut = true end end)
    end
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGIN")
for _, e in ipairs({ "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD", "UPDATE_BONUS_ACTIONBAR" }) do
    pcall(f.RegisterEvent, f, e)
end
local poll = 0
f:SetScript("OnUpdate", function(_, elapsed)
    -- the taxi taking off / landing: checked twice a second while a flight is picked or under way
    if not (picked or flight) then return end
    poll = poll + elapsed
    if poll < 0.5 then return end
    poll = 0
    local on = Ask(_G.UnitOnTaxi, "player") == true
    if on and not flight then Start()
    elseif not on and flight then Land()
    elseif picked and not on and GetTime() - picked.at > 15 then picked = nil end   -- never took off
end)
f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        local root = ns.InitDB().range
        root.flight = root.flight or {}
        for k, v in pairs(DEFAULTS) do if root.flight[k] == nil then root.flight[k] = v end end
        db = root.flight
    end
    HookTaxi()
    -- already on a taxi (a reload mid-flight): timed from now, route unknown
    local on = Ask(_G.UnitOnTaxi, "player") == true
    if on and not flight then Start()
    elseif not on and flight then Land()
    else Draw() end
end)

ns.FlightTimer = {
    Settings = function() return db end,
    Refresh = function() Draw() end,
    Holder = function() return holder end,
    Flight = function() return flight end,
    Times = Times,
}

-- timed by /skt cpu
ns.Profile("Flight timer", f)
