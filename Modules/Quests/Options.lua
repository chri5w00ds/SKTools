-- SKTools settings tab: Quests (quest levels in NPC dialogs).

local ADDON, ns = ...

local W = ns.W

local function Build(panel)
    local L, CW = 24, 330
    local QL = function() return ns.QuestLevels.Settings() or {} end
    W.Header(panel, "Talking to NPCs", L, -8, 680)
    local levels = panel:Add(W.Check(panel, "Quest levels in NPC dialogs",
        function() return ns.FeatureOn(QL()) end,
        function(v) ns.SetFeatureOn(QL(), v) end, CW), L, -34)
    levels.tooltip = "\"[12] \" before each quest's name where an NPC offers or takes quests, and on the quest's own "
        .. "page when you open it from that list - so you see its level before you pick it up. "
        .. "Berry Mode keeps its own on / off for this (off until you turn it on)."
end

ns.RegisterTab({ key = "quests", title = "Quests", order = 2.9, Build = Build })
