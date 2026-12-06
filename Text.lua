local addonName, ns = ...

-- What your character says. Written in first person, like Guild Wars 2's replies.
ns.L = {
    -- Lists: one line is picked at random each time, never the same one twice in a row.
    GO_ON = {
        "Go on.",
        "I'm listening.",
        "And then?",
        "Tell me more.",
        "Continue.",
        "Please, go on.",
        "I see.",
        "Keep going.",
    },
    WHAT_NEED = {
        "What do you need me to do?",
        "How can I help?",
        "What would you have me do?",
        "So what needs doing?",
    },
    SKIP = "Just tell me what you need.",
    ACCEPT = "I'll do it.",
    ACCEPT_PVP = "I'll do it. |cffff5555(flags you for PvP)|r",
    UNDERSTOOD = "Understood.",
    DECLINE = "Not now.",
    -- Turning in, by what the quest asked for (see TurnInKind in Conversations.lua).
    HAND_IN = {
        items = {
            "I have what you asked for.",
            "Here, I've brought them.",
            "I've got them right here.",
            "Everything you asked for.",
        },
        kill = {
            "It's done. They're dead.",
            "They won't trouble anyone again.",
            "The deed is done.",
            "I dealt with them.",
        },
        killAndItems = {
            "It's done, and I've brought what you wanted.",
            "They're dead. And here's what you asked for.",
            "Done. I brought proof, too.",
        },
        money = {
            "Here's the coin.",
            "I have the money.",
            "Here. Count it if you like.",
        },
        task = {
            "It's done.",
            "Done, just as you asked.",
            "I've seen to it.",
            "That's taken care of.",
        },
    },
    -- Leaving before it's finished, by the same kinds.
    COME_BACK = {
        items = { "I'll gather the rest.", "I don't have them all yet.", "I'll be back with the rest." },
        kill = { "I'm not finished with them yet.", "There are more to deal with.", "I'll finish the job." },
        killAndItems = { "I'm not done out there yet.", "I'll finish the job." },
        money = { "I don't have enough yet.", "I'll come back with the coin." },
        task = { "I'll come back when it's done.", "Not done yet.", "I'm still working on it." },
    },
    THANKS = "Thank you.",
    TAKE = "I'll take %s.",
    COSTS = "%s |cffaaaaaa(costs %s)|r",
    NOT_YET = "Not yet.",
    FAREWELL = "Farewell.",
    ELLIPSIS = "...",
}

-- Returns pick(key): a random line from the list for each key, remembered so a refresh of
-- the same page keeps its wording, and never the same line as the previous pick.
function ns.Varied(lines)
    local chosen, last = {}, nil
    return function(key)
        if not chosen[key] then
            local line
            repeat
                line = lines[math.random(#lines)]
            until line ~= last or #lines == 1
            chosen[key] = line
            last = line
        end
        return chosen[key]
    end
end

-- About two or three sentences: long enough to read as one spoken line.
local MAX_PAGE_CHARS = 230

local function SplitSentences(paragraph)
    local sentences = {}
    local start = 1
    while start <= #paragraph do
        -- End punctuation (and any closing quote) followed by whitespace.
        local _, finish = paragraph:find("[%.%?!]+[\"')]*%s+", start)
        if not finish then
            table.insert(sentences, paragraph:sub(start))
            break
        end
        table.insert(sentences, paragraph:sub(start, finish))
        start = finish + 1
    end
    return sentences
end

-- Splits NPC text into lines: one page per paragraph, long paragraphs split between sentences.
function ns.Paginate(text)
    local pages = {}
    if not text or text == "" then
        return pages
    end
    text = text:gsub("\r", "")
    for paragraph in (text .. "\n"):gmatch("(.-)\n") do
        paragraph = strtrim(paragraph)
        if paragraph ~= "" then
            local page = ""
            for _, sentence in ipairs(SplitSentences(paragraph)) do
                if page ~= "" and #page + #sentence > MAX_PAGE_CHARS then
                    table.insert(pages, strtrim(page))
                    page = ""
                end
                page = page .. sentence
            end
            if page ~= "" then
                table.insert(pages, strtrim(page))
            end
        end
    end
    return pages
end
