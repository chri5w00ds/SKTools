--[[-------------------------------------------------------------------------
  SKTools - arrow count on the quiver

  How many arrows (or bullets) you have, written over your quiver or ammo
  pouch in the bags bar (centred on the icon, clear of the button's frame): the game's own count for the ammo you have equipped
  (all of it, in every bag - the number the ammo slot shows). Running low
  (under a set number, 200 as standard): red, with a warning triangle top
  left, so it reads by shape too. No ammo equipped: what the quiver holds.
  Mouseover tab; on in Berry Mode too.
---------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local DEFAULTS = { enabled = true, berryEnabled = true, low = 200 }    -- low: red and the triangle under it (0: never)
local AMMO_SLOT = _G.INVSLOT_AMMO or 0
local QUIVER_CLASS = (Enum and Enum.ItemClass and Enum.ItemClass.Quiver) or 11

local function Plain(v)
    if v == nil then return nil end
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f = pcall(fn, ...)
    if ok then return Plain(a), Plain(b), Plain(c), Plain(d), Plain(e), Plain(f) end
end

local db
local labels = {}             -- [bag button] = our count on it
local state = {}

-- the bag slot buttons on the bags bar (bags 1 to 4) and the inventory slot each one is
local function BagButtons()
    local out = {}
    for bag = 1, (_G.NUM_BAG_SLOTS or 4) do
        local b = _G["CharacterBag" .. (bag - 1) .. "Slot"]
        if type(b) == "table" then
            local inv = (C_Container and Ask(C_Container.ContainerIDToInventoryID, bag))
                or Ask(_G.ContainerIDToInventoryID, bag)
            out[#out + 1] = { bag = bag, button = b, inv = inv }
        end
    end
    return out
end

local function IsQuiver(inv)
    local id = inv and Ask(GetInventoryItemID, "player", inv)
    if not id then return false end
    local info = (C_Item and C_Item.GetItemInfoInstant) or _G.GetItemInfoInstant
    local _, _, _, _, _, classID = Ask(info, id)
    return classID == QUIVER_CLASS
end

-- the ammo you have: the equipped kind, counted in every bag; else what the quiver holds
local function AmmoCount(bag)
    local id = Ask(GetInventoryItemID, "player", AMMO_SLOT)
    if id then
        local n = Ask(_G.GetInventoryItemCount, "player", AMMO_SLOT)
        if type(n) ~= "number" then n = Ask(C_Item and C_Item.GetItemCount or _G.GetItemCount, id) end
        if type(n) == "number" then return n, "equipped ammo" end
    end
    local n, api = 0, C_Container
    for slot = 1, (api and Ask(api.GetContainerNumSlots, bag)) or 0 do
        local info = api and Ask(api.GetContainerItemInfo, bag, slot)
        if type(info) == "table" and type(info.stackCount) == "number" then n = n + info.stackCount end
    end
    return n, "in the quiver"
end

local function Label(button)
    local l = labels[button]
    if l then return l end
    l = CreateFrame("Frame", nil, button)
    l:SetAllPoints()
    l:SetFrameLevel((button:GetFrameLevel() or 0) + 5)
    -- centred on the icon, low enough to read but clear of the button's frame (placed in Draw, by its size)
    l.text = l:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    l.text:SetJustifyH("CENTER")
    l.warn = l:CreateTexture(nil, "OVERLAY")
    l.warn:SetTexture(ns.MEDIA .. "AmmoLow")
    l.warn:Hide()
    labels[button] = l
    return l
end

local function Draw()
    local on = db and ns.FeatureOn(db)
    local shown = 0
    for _, e in ipairs(BagButtons()) do
        local quiver = on and IsQuiver(e.inv)
        if quiver then
            local l = Label(e.button)
            local n, from = AmmoCount(e.bag)
            l.text:SetText(n >= 1000 and ("%d,%03d"):format(math.floor(n / 1000), n % 1000) or tostring(n))
            -- running low (none left always counts): red, and the triangle so it reads by shape too
            local low = n == 0 or n < (tonumber(db.low) or 200)
            if low then l.text:SetTextColor(1, 0.29, 0.24) else l.text:SetTextColor(1, 1, 1) end
            local h = e.button:GetHeight()
            if type(h) ~= "number" or h <= 0 then h = 37 end        -- (the game's bag slot size, before it is laid out)
            -- the text's middle on the icon's middle line, its bottom about a fifth up (above the frame)
            local inset = math.floor(h * 0.2 + 0.5)
            l.text:ClearAllPoints()
            l.text:SetPoint("BOTTOM", e.button, "BOTTOM", 0, inset)
            local ws = math.max(8, math.floor(h * 0.3 + 0.5))
            l.warn:SetSize(ws, ws)
            l.warn:ClearAllPoints()
            l.warn:SetPoint("TOPLEFT", e.button, "TOPLEFT", inset - 2, -(inset - 2))
            l.warn:SetShown(low)
            l:Show()
            shown = shown + 1
            state.last = ("%d (%s) on bag %d%s"):format(n, from, e.bag, low and ", low" or "")
        elseif labels[e.button] then
            labels[e.button]:Hide()
        end
    end
    state.shown = shown
end

local f = CreateFrame("Frame")
for _, ev in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "BAG_CONTAINER_UPDATE",
    "PLAYER_EQUIPMENT_CHANGED", "UNIT_INVENTORY_CHANGED" }) do
    pcall(f.RegisterEvent, f, ev)
end
f:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        local root = ns.InitDB().range
        root.quiver = root.quiver or {}
        for k, v in pairs(DEFAULTS) do if root.quiver[k] == nil then root.quiver[k] = v end end
        db = root.quiver
    end
    if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
    Draw()
end)

ns.Quiver = {
    Settings = function() return db end,
    Refresh = function() Draw() end,
    Debug = function(out)
        local print = out or print
        print(("quiver count: %s; on %d bag button(s); last: %s"):format(db and (ns.FeatureOn(db) and "on" or "off") or "-",
            state.shown or 0, tostring(state.last or "-")))
    end,
}

-- timed by /skt cpu
if ns.Profile then ns.Profile("Quiver count", f) end
