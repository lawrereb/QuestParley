local addonName, ns = ...

local L = ns.L
local Panel = ns.Panel
local Convo = {}
ns.Convo = Convo

local function Reply(kind, text, onSelect, waits)
    return { kind = kind, text = text, onSelect = onSelect, waits = waits }
end

local function EndQuestReply(text)
    return Reply("end", text, function() Panel:Close() end)
end

local function CloseQuestInteraction()
    CloseQuest()
end

-- Walks the player through pages of NPC text, then hands over to finalBeat().
-- Each non-final page offers "Go on." plus whatever extra replies the caller wants.
local function Paged(text, finalBeat, pageReplies)
    local pages = ns.Paginate(text)
    local page = 1
    local goOn = ns.Varied(L.GO_ON)
    local show
    show = function()
        if page >= #pages then
            local beat = finalBeat()
            beat.text = pages[#pages] or beat.text or ""
            Panel:Present(beat)
            return
        end
        local replies = { Reply("more", goOn(page), function()
            page = page + 1
            show()
        end) }
        for _, reply in ipairs(pageReplies or {}) do
            table.insert(replies, reply)
        end
        Panel:Present({ text = pages[page], replies = replies })
    end
    Convo.refresh = show
    show()
end

-- Rewards ------------------------------------------------------------------------------

local function AddQuestItems(items, kind, count)
    for i = 1, count do
        local name, texture, numItems, quality = GetQuestItemInfo(kind, i)
        table.insert(items, {
            kind = kind, index = i, name = name, texture = texture, count = numItems, quality = quality,
            gapBefore = (i == 1 and #items > 0) or nil,
        })
    end
end

local function OfferedRewards()
    local items = {}
    AddQuestItems(items, "choice", GetNumQuestChoices())
    AddQuestItems(items, "reward", GetNumQuestRewards())
    local parts = {}
    local money = GetRewardMoney()
    if money and money > 0 then
        table.insert(parts, C_CurrencyInfo.GetCoinTextureString(money))
    end
    local xp = GetRewardXP()
    if xp and xp > 0 then
        table.insert(parts, BreakUpLargeNumbers(xp) .. " XP")
    end
    return { items = items, text = #parts > 0 and table.concat(parts, "   ") or nil }
end

local function RequiredItems()
    local items = {}
    AddQuestItems(items, "required", GetNumQuestItems())
    return { items = items }
end

local function ColoredName(name, quality)
    if not name then
        return "?"
    end
    if quality then
        local _, _, _, hex = C_Item.GetItemQualityColor(quality)
        return "|c" .. hex .. name .. "|r"
    end
    return name
end

-- Quest offer --------------------------------------------------------------------------

function Convo.Detail()
    local auto = QuestGetAutoAccept()
    Panel:SetSpeaker("questnpc", GetTitleText())
    Panel.onClose = CloseQuestInteraction

    local showingObjectives = false
    local function Objectives()
        local replies = {}
        if auto then
            table.insert(replies, Reply("accept", L.UNDERSTOOD, AcknowledgeAutoAcceptQuest, true))
        else
            table.insert(replies, Reply("accept", QuestFlagsPVP() and L.ACCEPT_PVP or L.ACCEPT, AcceptQuest, true))
            table.insert(replies, EndQuestReply(L.DECLINE))
        end
        return { text = GetObjectiveText(), rewards = OfferedRewards(), replies = replies }
    end
    local function ShowObjectives()
        showingObjectives = true
        Convo.refresh = ShowObjectives
        Panel:Present(Objectives())
    end

    local pages = ns.Paginate(GetQuestText())
    local page = 1
    local goOn, whatNeed = ns.Varied(L.GO_ON), ns.Varied(L.WHAT_NEED)
    local function ShowPage()
        if page > #pages then
            ShowObjectives()
            return
        end
        local last = page == #pages
        local replies = {
            Reply("more", last and whatNeed(1) or goOn(page), function()
                page = page + 1
                ShowPage()
            end),
        }
        if not last then
            table.insert(replies, Reply("story", L.SKIP, ShowObjectives))
        end
        if not auto then
            table.insert(replies, EndQuestReply(L.DECLINE))
        end
        Panel:Present({ text = pages[page], replies = replies })
    end
    Convo.refresh = function()
        if showingObjectives then
            ShowObjectives()
        else
            ShowPage()
        end
    end
    ShowPage()
end

-- Quest turn-in: "do you have it?" ----------------------------------------------------

-- Objective types that mean killing something. "progressbar" is the only type string in
-- Blizzard's source; "monster" and "player" are the long-standing values, unverified on Forever.
local KILL_OBJECTIVES = { monster = true, player = true }

local function QuestObjectives()
    local questID = GetQuestID()
    if not questID or questID == 0 then
        return {}
    end
    -- Cosmetic only, so a failure here shouldn't hand dialogs back to Blizzard.
    local ok, objectives = pcall(C_QuestLog.GetQuestObjectives, questID)
    return ok and objectives or {}
end

-- What the quest asked for, to pick the wording of the turn-in replies.
local function TurnInKind()
    local items = GetNumQuestItems() > 0 or GetNumQuestCurrencies() > 0
    local kills = false
    for _, objective in ipairs(QuestObjectives()) do
        if KILL_OBJECTIVES[objective.type] then
            kills = true
        elseif objective.type == "item" then
            items = true
        end
    end
    if kills and items then
        return "killAndItems"
    elseif items then
        return "items"
    elseif kills then
        return "kill"
    elseif (GetQuestMoneyToGet() or 0) > 0 then
        return "money"
    end
    return "task"
end

function Convo.Progress()
    Panel:SetSpeaker("questnpc", GetTitleText())
    Panel.onClose = CloseQuestInteraction
    local kind = TurnInKind()
    -- Picked once, so a refresh (item data arriving) keeps the same wording.
    local handIn, comeBack = ns.Varied(L.HAND_IN[kind])(1), ns.Varied(L.COME_BACK[kind])(1)
    Paged(GetProgressText(), function()
        local replies = {}
        if IsQuestCompletable() then
            table.insert(replies, Reply("accept", handIn, CompleteQuest, true))
        end
        table.insert(replies, EndQuestReply(comeBack))
        return { rewards = RequiredItems(), replies = replies }
    end, { EndQuestReply(comeBack) })
end

-- Quest turn-in: rewards --------------------------------------------------------------

function Convo.Complete()
    Panel:SetSpeaker("questnpc", GetTitleText())
    Panel.onClose = CloseQuestInteraction
    Paged(GetRewardText(), function()
        local replies = {}
        local cost = GetQuestMoneyToGet()
        local function WithCost(text)
            if cost and cost > 0 then
                return L.COSTS:format(text, C_CurrencyInfo.GetCoinTextureString(cost))
            end
            return text
        end
        local numChoices = GetNumQuestChoices()
        if numChoices > 1 then
            for i = 1, numChoices do
                local name, texture, _, quality = GetQuestItemInfo("choice", i)
                local reply = Reply("item", WithCost(L.TAKE:format(ColoredName(name, quality))), function()
                    GetQuestReward(i)
                end, true)
                reply.icon = texture
                reply.tooltip = { kind = "choice", index = i }
                table.insert(replies, reply)
            end
        else
            table.insert(replies, Reply("accept", WithCost(L.THANKS), function()
                GetQuestReward(numChoices)
            end, true))
        end
        table.insert(replies, EndQuestReply(L.NOT_YET))
        return { rewards = OfferedRewards(), replies = replies }
    end, { EndQuestReply(L.NOT_YET) })
end

-- Quest greeting (an NPC with several quests and no gossip) ----------------------------

function Convo.Greeting()
    Panel:SetSpeaker("questnpc")
    Panel.onClose = CloseQuestInteraction
    Paged(GetGreetingText(), function()
        local replies = {}
        for i = 1, GetNumActiveQuests() do
            local title, isComplete = GetActiveTitle(i)
            local reply = Reply("activeQuest", title, function() SelectActiveQuest(i) end, true)
            reply.desaturate = not isComplete
            table.insert(replies, reply)
        end
        for i = 1, GetNumAvailableQuests() do
            table.insert(replies, Reply("availableQuest", GetAvailableTitle(i), function() SelectAvailableQuest(i) end, true))
        end
        table.insert(replies, EndQuestReply(L.FAREWELL))
        return { replies = replies }
    end, { EndQuestReply(L.FAREWELL) })
end

-- Gossip -------------------------------------------------------------------------------

local function ByOrderIndex(a, b)
    return a.orderIndex < b.orderIndex
end

-- Returns false when the NPC's only option was selected automatically (as Blizzard does).
function Convo.Gossip()
    local options = C_GossipInfo.GetOptions()
    table.sort(options, ByOrderIndex)
    local available = C_GossipInfo.GetAvailableQuests()
    local active = C_GossipInfo.GetActiveQuests()
    if #available == 0 and #active == 0 and #options == 1 and not C_GossipInfo.ForceGossip()
        and options[1].selectOptionWhenOnlyOption then
        C_GossipInfo.SelectOptionByIndex(options[1].orderIndex)
        return false
    end

    Panel:SetSpeaker("npc")
    Panel.onClose = C_GossipInfo.CloseGossip
    local function Farewell()
        return Reply("end", L.FAREWELL, function() Panel:Close() end)
    end
    Paged(C_GossipInfo.GetText(), function()
        local replies = {}
        for _, quest in ipairs(active) do
            local reply = Reply("activeQuest", quest.title, function()
                C_GossipInfo.SelectActiveQuest(quest.questID)
            end, true)
            reply.desaturate = not quest.isComplete
            table.insert(replies, reply)
        end
        for _, quest in ipairs(available) do
            table.insert(replies, Reply("availableQuest", quest.title, function()
                C_GossipInfo.SelectAvailableQuest(quest.questID)
            end, true))
        end
        for _, option in ipairs(options) do
            local reply = Reply("option", option.name, function()
                C_GossipInfo.SelectOptionByIndex(option.orderIndex)
            end, true)
            reply.icon = option.overrideIconID or option.icon
            table.insert(replies, reply)
        end
        table.insert(replies, Farewell())
        return { replies = replies }
    end, { Farewell() })
    return true
end
