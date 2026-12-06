local addonName, ns = ...

-- The only file that touches Blizzard's frames. It never calls Blizzard's quest or gossip
-- code: it only stops QuestFrame and the gossip manager from hearing the events that open
-- them, so their panels (and the gamepad focus code that runs on ShowUIPanel) never start.
-- Event registration is a C method and carries no taint.

local QUEST_EVENTS = { "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }

function ns.SetBlizzardDialogsEnabled(enabled)
    for _, event in ipairs(QUEST_EVENTS) do
        if enabled then
            QuestFrame:RegisterEvent(event)
        else
            QuestFrame:UnregisterEvent(event)
        end
    end
    -- GOSSIP_CLOSED stays registered: it only hides frames that are shown.
    if enabled then
        CustomGossipFrameManager:RegisterEvent("GOSSIP_SHOW")
    else
        CustomGossipFrameManager:UnregisterEvent("GOSSIP_SHOW")
    end
end

-- Some NPCs open a special Blizzard window (textureKit handlers, e.g. the new-player guide).
function ns.IsCustomGossip(textureKit)
    return CustomGossipFrameManager:GetHandler(textureKit) ~= nil
end

-- Rare path: runs Blizzard's handler from addon code, so that special window carries Quest Parley's taint.
function ns.OpenCustomGossip(textureKit)
    CustomGossipFrameManager:HandleOpenEvent(textureKit)
end
