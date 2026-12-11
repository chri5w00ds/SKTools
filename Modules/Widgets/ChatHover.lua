--[[-------------------------------------------------------------------------
  SKTools - chat hover: the chat window's boxes darker while the mouse is on it

  While the mouse is over a chat window (or its tabs), the window's background
  box and its tab boxes fade up to the "hover" opacity; when the mouse leaves
  they fade back down to the "idle" opacity. Only the boxes change: the text,
  the box you type in and the game's own showing and hiding of the tabs stay
  the game's. On to start; off in Berry Mode until turned on there.

  Off, the game's own window opacity (from the chat window's settings) is put
  back.
---------------------------------------------------------------------------]]

local ADDON_NAME, ns = ...

local DEFAULTS = { enabled = true, berryEnabled = false, idle = 25, hover = 75 }
local FADE_IN, FADE_OUT = 0.2, 0.6          -- seconds for a full fade up / down
local LINGER = 0.3                          -- seconds the mouse may be off before it fades down

local db
local level = {}                            -- [chat frame] = the opacity now (0..1)
local away = {}                             -- [chat frame] = seconds since the mouse left
local touched = false                       -- we have set the game's boxes (so turning off puts them back)

local BOX_PARTS = { "Background", "TopLeftTexture", "BottomLeftTexture", "TopRightTexture", "BottomRightTexture",
    "LeftTexture", "RightTexture", "BottomTexture", "TopTexture" }

local function Windows()
    local list = {}
    for i = 1, (_G.NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if type(cf) == "table" and cf.IsShown and cf:IsShown() then list[#list + 1] = cf end
    end
    return list
end

-- the window's box: the game's own list of its textures where there is one
local cache = {}                            -- [chat frame] = { box = {...}, tab = {...} }
local function BoxTextures(cf)
    local c = cache[cf]
    if c and c.box then return c.box end
    local name = cf.GetName and cf:GetName()
    if not name then return {} end
    local out = {}
    for _, part in ipairs(type(_G.CHAT_FRAME_TEXTURES) == "table" and _G.CHAT_FRAME_TEXTURES or BOX_PARTS) do
        local t = _G[name .. part]
        if type(t) == "table" and t.SetAlpha then out[#out + 1] = t end
    end
    local how = "named"
    if #out == 0 then
        -- no named box: the window's own background textures (and its button strip's)
        how = "own textures"
        local seen = {}
        local function Take(frame)
            if type(frame) ~= "table" or not frame.GetRegions then return end
            for _, r in ipairs({ frame:GetRegions() }) do
                if type(r) == "table" and not seen[r] and r.GetObjectType and r:GetObjectType() == "Texture" then
                    local layer = r.GetDrawLayer and r:GetDrawLayer()
                    if layer == "BACKGROUND" or layer == "BORDER" then seen[r] = true; out[#out + 1] = r end
                end
            end
        end
        Take(cf)
        Take(rawget(cf, "buttonFrame") or rawget(cf, "ButtonFrame"))
        local bg = rawget(cf, "Background")
        if type(bg) == "table" and bg.SetAlpha and not seen[bg] then out[#out + 1] = bg end
    end
    cache[cf] = cache[cf] or {}
    cache[cf].box, cache[cf].how = out, how
    return out
end

-- the tab's box: its textures, not its text and not its mouse-over highlight
local function TabTextures(cf)
    local c = cache[cf]
    if c and c.tab then return c.tab end
    local tab = cf.GetName and _G[cf:GetName() .. "Tab"]
    local out = {}
    if type(tab) ~= "table" or not tab.GetRegions then return out end
    for _, r in ipairs({ tab:GetRegions() }) do
        if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "Texture"
            and not (r.GetDrawLayer and r:GetDrawLayer() == "HIGHLIGHT") then
            out[#out + 1] = r
        end
    end
    cache[cf] = cache[cf] or {}
    cache[cf].tab = out
    return out
end

local function MouseOn(f)
    if type(f) ~= "table" then return false end
    if MouseIsOver then
        local ok, v = pcall(MouseIsOver, f)
        if ok then return v and true or false end
    end
    if f.IsMouseOver then
        local ok, v = pcall(f.IsMouseOver, f)
        if ok then return v and true or false end
    end
    return false
end
local function Over(cf)
    if MouseOn(cf) then return true end
    local tab = cf.GetName and _G[cf:GetName() .. "Tab"]
    if type(tab) == "table" and tab:IsVisible() and MouseOn(tab) then return true end
    local bf = rawget(cf, "buttonFrame") or rawget(cf, "ButtonFrame")
    return type(bf) == "table" and bf.IsVisible and bf:IsVisible() and MouseOn(bf) or false
end

local function Paint(cf, a)
    for _, t in ipairs(BoxTextures(cf)) do
        if math.abs((t:GetAlpha() or 0) - a) > 0.004 then t:SetAlpha(a) end
    end
    for _, t in ipairs(TabTextures(cf)) do
        if math.abs((t:GetAlpha() or 0) - a) > 0.004 then t:SetAlpha(a) end
    end
end

-- off: the game's own opacity back on every window, the tab boxes whole again
local function PutBack()
    if not touched then return end
    touched = false
    for i = 1, (_G.NUM_CHAT_WINDOWS or 10) do
        local cf = _G["ChatFrame" .. i]
        if type(cf) == "table" then
            local a = cf.oldAlpha or _G.DEFAULT_CHATFRAME_ALPHA or 0.25
            if _G.FCF_SetWindowAlpha then
                pcall(_G.FCF_SetWindowAlpha, cf, a, true)
            else
                for _, t in ipairs(BoxTextures(cf)) do t:SetAlpha(a) end
            end
            for _, t in ipairs(TabTextures(cf)) do t:SetAlpha(1) end
        end
    end
    wipe(level); wipe(away)
end

local function On() return db and ns.FeatureOn(db) end

local driver = CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:SetScript("OnUpdate", function(_, elapsed)
    if not On() then
        if touched then PutBack() end
        return
    end
    local idle, hover = (db.idle or 25) / 100, (db.hover or 75) / 100
    for _, cf in ipairs(Windows()) do
        local now = level[cf] or idle
        local goal
        if Over(cf) then
            away[cf] = 0
            goal = hover
        else
            away[cf] = (away[cf] or LINGER) + elapsed
            goal = away[cf] >= LINGER and idle or hover
        end
        local span = math.max(math.abs(hover - idle), 0.05)
        if now < goal then
            now = math.min(goal, now + elapsed * span / (goal == hover and FADE_IN or FADE_OUT))
        elseif now > goal then
            now = math.max(goal, now - elapsed * span / (goal == hover and FADE_IN or FADE_OUT))
        end
        level[cf] = now
        Paint(cf, now)      -- every frame: the game fades these too, and ours is the last word
        touched = true
    end
end)
driver:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        local root = ns.InitDB().range
        root.chatHover = root.chatHover or {}
        for k, v in pairs(DEFAULTS) do if root.chatHover[k] == nil then root.chatHover[k] = v end end
        db = root.chatHover
    end
end)

ns.ChatHover = {
    Settings = function() return db end,
    Refresh = function() if not On() then PutBack() end end,
    Level = function(cf) return level[cf] end,
    Debug = function(out)
        local parts = {}
        for _, cf in ipairs(Windows()) do
            local box = BoxTextures(cf)
            parts[#parts + 1] = ("%s %d%%%s, %d box textures (%s, first at %s) / %d tab textures"):format(cf:GetName() or "?",
                math.floor((level[cf] or 0) * 100 + 0.5), Over(cf) and " (mouse on it)" or " (mouse not on it)", #box,
                cache[cf] and cache[cf].how or "?", box[1] and ("%.2f"):format(box[1]:GetAlpha() or 0) or "-", #TabTextures(cf))
        end
        out(("chat hover: %s (Berry Mode %s); idle %d%%, hover %d%%; %s"):format(On() and "on" or "off", ns.BerryMode() and "on" or "off", db and db.idle or 0, db and db.hover or 0,
            #parts > 0 and table.concat(parts, "; ") or "no chat windows shown"))
    end,
}

-- timed by /skt cpu
ns.Profile("Chat hover", driver)
