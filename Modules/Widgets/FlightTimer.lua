--[[-------------------------------------------------------------------------
  SKTools - flight timer, on the game's flight exit button

  The game does not tell addons how long a flight takes, so each route is
  timed the first time it is flown (counting up, with a small up arrow) and
  counted down every time after: a dark sweep draining round the exit button,
  the time left and the destination under it. Learned times are shared by
  every character (a route takes the same for everyone) and refreshed on each
  full flight; a flight cut short (exit button) teaches nothing.

  A route is known by where you took off and where you are going. Where you
  took off: the flight master's current node, else the zone you stand in
  (always the same name for the same flight master). A moment off the taxi
  mid-flight (a loading screen, a hiccup) does not end the flight, and a
  reload mid-flight keeps the route (saved for the character), so neither
  starts the timing over. /skt debug flight says what it saw.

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
local last = {}               -- what the last flights saw, for /skt debug flight
local offFor = 0              -- how long the taxi has seemed to have put you down (landing counts after a moment)
local LAND_AFTER = 2          -- seconds off the taxi before it counts as landed

local function Trim(v) return type(v) == "string" and v:gsub("^%s+", ""):gsub("%s+$", "") or v end
local function TaxiFrom()
    for i = 1, (Ask(_G.NumTaxiNodes) or 0) do
        if Ask(_G.TaxiNodeGetType, i) == "CURRENT" then return Trim(Ask(_G.TaxiNodeName, i)), "the flight master's node" end
    end
    -- no current node given: the place you stand (the same for every flight from this flight master)
    local sub, zone = Ask(_G.GetSubZoneText), Ask(_G.GetZoneText)
    if type(zone) == "string" and zone ~= "" then
        return (type(sub) == "string" and sub ~= "" and (sub .. ", " .. zone) or zone), "the zone you stood in"
    end
end

-- the flight under way, kept for the character so a reload mid-flight keeps its route
local function Keep()
    local c = type(SKToolsCharDB) == "table" and SKToolsCharDB or nil
    if not c then return end
    if flight and flight.from and flight.to then
        c.flightNow = { from = flight.from, to = flight.to, started = time() - math.floor(GetTime() - flight.start), cut = flight.cut }
    else
        c.flightNow = nil
    end
end

local function Key(from, to) return tostring(from) .. " > " .. tostring(to) end

local holder, Draw
local function Start(resume)
    local route = picked
    picked = nil
    flight = { start = GetTime() }
    offFor = 0
    -- a reload mid-flight: the route saved for the character, timed from when it really started
    local c = type(SKToolsCharDB) == "table" and SKToolsCharDB.flightNow
    if resume and not route and type(c) == "table" and c.from and c.to and c.started and time() - c.started < 3600 then
        route = { from = c.from, to = c.to }
        flight.start = GetTime() - (time() - c.started)
        flight.cut = c.cut
        flight.resumed = true
    end
    if route and route.from and route.to then
        flight.from, flight.to = route.from, route.to
        flight.known = Times()[Key(route.from, route.to)]
    end
    last.start = { from = flight.from, to = flight.to, known = flight.known, how = route and route.how,
        resumed = flight.resumed, why = not route and "no pick seen at the flight master" or (not route.from and "no take-off point") or (not route.to and "no destination") or nil }
    Keep()
    if ns.Touch then ns.Touch("flight timer: flight started") end
    Draw()
end

local function Land()
    local f = flight
    flight = nil
    offFor = 0
    Keep()
    last.land = f and { from = f.from, to = f.to, cut = f.cut, took = math.floor(GetTime() - f.start + 0.5) } or nil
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
            local from, how = TaxiFrom()
            picked = { from = from, how = how, to = Trim(Ask(_G.TaxiNodeName, index)), at = GetTime() }
        end)
    end
    if not hookedLand and type(_G.TaxiRequestEarlyLanding) == "function" then
        hookedLand = true
        hooksecurefunc("TaxiRequestEarlyLanding", function() if flight then flight.cut = true; Keep() end end)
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
    local step = poll
    poll = 0
    local on = Ask(_G.UnitOnTaxi, "player") == true
    if on then offFor = 0 end
    if on and not flight then Start()
    elseif not on and flight then
        -- landed only once off the taxi for a moment: a blip mid-flight does not end it
        offFor = offFor + step
        if offFor >= LAND_AFTER then Land() end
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
    -- already on a taxi (a reload mid-flight): the route kept for the character, if there is one.
    -- Landing is left to the check above (a loading screen mid-flight is not a landing).
    local on = Ask(_G.UnitOnTaxi, "player") == true
    if on and not flight then Start(true)
    else
        if not on and not flight and type(SKToolsCharDB) == "table" then SKToolsCharDB.flightNow = nil end
        Draw()
    end
end)

ns.FlightTimer = {
    Settings = function() return db end,
    Refresh = function() Draw() end,
    Holder = function() return holder end,
    Flight = function() return flight end,
    _Reset = function() flight, picked, offFor = nil, nil, 0 end,     -- (tests: as a reload forgets it)
    Times = Times,
    Debug = function(out)
        local n = 0
        for _ in pairs(Times()) do n = n + 1 end
        out(("flight timer: %s; %d routes learned"):format(db and ns.FeatureOn(db) and "on" or "off", n))
        for k, v in pairs(Times()) do out(("  %s: %d:%02d"):format(k, math.floor(v / 60), v % 60)) end
        local st = last.start
        if st then
            out(("last take-off: from %s (%s) to %s; %s%s"):format(tostring(st.from), tostring(st.how or "?"), tostring(st.to),
                st.known and "known, counted down" or ("timed: " .. (st.why or "a route not flown before")),
                st.resumed and "; resumed after a reload" or ""))
        else
            out("no take-off seen since the last reload")
        end
        local l = last.land
        if l then
            out(("last landing: %s to %s after %d:%02d%s"):format(tostring(l.from), tostring(l.to), math.floor(l.took / 60), l.took % 60,
                l.cut and " (cut short: not learned)" or ""))
        end
    end,
}

-- timed by /skt cpu
ns.Profile("Flight timer", f)
