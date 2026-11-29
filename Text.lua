local addonName, ns = ...

-- What your character says. Written in first person, like Guild Wars 2's replies.
ns.L = {
    GO_ON = "Go on.",
    WHAT_NEED = "What do you need me to do?",
    SKIP = "Just tell me what you need.",
    ACCEPT = "I'll do it.",
    ACCEPT_PVP = "I'll do it. |cffff5555(flags you for PvP)|r",
    UNDERSTOOD = "Understood.",
    DECLINE = "Not now.",
    HAND_IN = "I have what you asked for.",
    COME_BACK = "I'll come back when it's done.",
    THANKS = "Thank you.",
    TAKE = "I'll take %s.",
    COSTS = "%s |cffaaaaaa(costs %s)|r",
    NOT_YET = "Not yet.",
    FAREWELL = "Farewell.",
    ELLIPSIS = "...",
}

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
