local addonName, ns = ...

local Panel = ns.Panel
local Convo = ns.Convo

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(self, event, ...)
    if self[event] then
        self[event](self, ...)
    end
end)

local function Enabled()
    return QuestParleyDB and QuestParleyDB.enabled
end

-- If Quest Parley errors, Blizzard's window is already switched off and the player would get
-- nothing. Hand dialogs back to Blizzard for the rest of the session instead.
local failed = false

local function Fail(err)
    failed = true
    ns.SetBlizzardDialogsEnabled(true)
    Panel:Hide()
    print("|cffff5555Quest Parley hit an error, so Blizzard's quest windows are back until you /reload. Talk to the NPC again.|r")
    geterrorhandler()(err)
end

local function WithStack(err)
    return tostring(err) .. "\n" .. debugstack(2)
end

-- Runs Quest Parley code that drives the panel; on error, falls back to Blizzard's windows.
function ns.Run(fn)
    if failed then
        return
    end
    local ok, result = xpcall(fn, WithStack)
    if not ok then
        Fail(result)
        return
    end
    return result
end

-- Closes the conversation and the NPC interaction behind it.
local function Dismiss()
    if Panel:IsShown() then
        Panel:Close()
    end
end

local function Start(builder)
    if not Enabled() or failed then
        return
    end
    Panel.endToken = nil
    return ns.Run(builder)
end

function events:ADDON_LOADED(name)
    if name ~= addonName then
        return
    end
    QuestParleyDB = QuestParleyDB or {}
    if QuestParleyDB.enabled == nil then
        QuestParleyDB.enabled = true
    end
    if QuestParleyDB.enabled then
        ns.SetBlizzardDialogsEnabled(false)
    end
    if not Panel:EnableInput() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    end
    self:UnregisterEvent("ADDON_LOADED")
end

function events:PLAYER_REGEN_ENABLED()
    if Panel:EnableInput() then
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
    end
end

-- Lockdown starts after this event, so it's the last chance to stop blocking keys.
-- Combat ends the conversation, as if you'd said goodbye.
function events:PLAYER_REGEN_DISABLED()
    Panel:ReleaseKeyboard()
    Dismiss()
end

-- Something else takes over: another NPC window (vendor, trainer, flight map, mail, ...),
-- a cinematic, death or a loading screen. Blizzard's quest and gossip windows close in
-- these cases too (the new panel pushes them out), so Quest Parley ends the interaction the same way.
local OWN_INTERACTIONS = {
    [Enum.PlayerInteractionType.Gossip] = true,
    [Enum.PlayerInteractionType.QuestGiver] = true,
}

function events:PLAYER_INTERACTION_MANAGER_FRAME_SHOW(interactionType)
    if not OWN_INTERACTIONS[interactionType] then
        Dismiss()
    end
end

events.CINEMATIC_START = Dismiss
events.PLAY_MOVIE = Dismiss
events.PLAYER_DEAD = Dismiss
events.LOADING_SCREEN_ENABLED = Dismiss

function events:QUEST_GREETING()
    Start(Convo.Greeting)
end

function events:QUEST_DETAIL()
    -- Retail-only adventure map offers are shown by their own frame.
    if QuestIsFromAdventureMap() then
        return
    end
    Start(Convo.Detail)
end

function events:QUEST_PROGRESS()
    Start(Convo.Progress)
end

function events:QUEST_COMPLETE()
    Start(Convo.Complete)
end

function events:QUEST_FINISHED()
    Panel:InteractionEnded(false)
end

function events:QUEST_ITEM_UPDATE()
    if Panel:IsShown() and Convo.refresh and not Panel.waiting then
        ns.Run(Convo.refresh)
    end
end

function events:GOSSIP_SHOW(textureKit)
    if not Enabled() then
        return
    end
    if textureKit and ns.IsCustomGossip(textureKit) then
        ns.OpenCustomGossip(textureKit)
        return
    end
    Start(Convo.Gossip)
end

function events:GOSSIP_CLOSED(interactionIsContinuing)
    Panel:InteractionEnded(interactionIsContinuing)
end

for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_REGEN_DISABLED",
    "PLAYER_INTERACTION_MANAGER_FRAME_SHOW", "CINEMATIC_START", "PLAY_MOVIE", "PLAYER_DEAD",
    "LOADING_SCREEN_ENABLED",
    "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED", "QUEST_ITEM_UPDATE",
    "GOSSIP_SHOW", "GOSSIP_CLOSED",
}) do
    events:RegisterEvent(event)
end

SLASH_QUESTPARLEY1 = "/qp"
SLASH_QUESTPARLEY2 = "/questparley"
SlashCmdList.QUESTPARLEY = function(msg)
    msg = strtrim(msg or ""):lower()
    if msg == "on" or msg == "off" then
        QuestParleyDB.enabled = msg == "on"
        ns.SetBlizzardDialogsEnabled(not QuestParleyDB.enabled)
        if not QuestParleyDB.enabled and Panel:IsShown() then
            Panel:Close()
        end
        print("Quest Parley: " .. (QuestParleyDB.enabled and "on" or "off (Blizzard's quest and gossip windows are back)"))
    else
        print("Quest Parley is " .. (QuestParleyDB.enabled and "on" or "off") .. ". /qp on | off")
    end
end
