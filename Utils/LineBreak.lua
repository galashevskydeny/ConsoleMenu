-- Неразрывный пробел после предлогов, частиц и местоимений, чтобы они не оставались в конце строки.

local ConsoleMenu = _G.ConsoleMenu

local LineBreak = {}
ConsoleMenu.LineBreak = LineBreak

-- Неразрывный пробел: на нём строка не переносится.
local NO_BREAK_SPACE = "\194\160"

-- Предлоги. Длинные стоят раньше коротких, чтобы «во» не сошлось с «в».
local PREPOSITIONS = {
    "напротив", "вопреки", "посреди", "сквозь", "вместо", "внутри",
    "вокруг", "против", "спустя", "между", "перед", "кроме", "вдоль",
    "после", "сверх", "около", "возле", "через", "среди", "подо",
    "мимо", "ради", "близ", "изо", "обо", "ото", "без", "для", "над",
    "под", "при", "про", "вне", "во", "ко", "со", "об", "до", "за",
    "из", "на", "от", "по", "у", "о", "к", "с", "в",
}

-- Частицы. Тоже не должны оставаться одни в конце строки.
local PARTICLES = {
    "неужели", "давайте", "именно", "просто", "будто", "словно",
    "якобы", "пусть", "пускай", "разве", "даже", "лишь", "только",
    "уже", "ещё", "ведь", "таки", "вот", "вон", "мол", "уж", "ну",
    "не", "ни", "бы", "ли", "же", "то", "ка", "ль", "б", "ж",
}

-- Местоимения. Тоже не должны оставаться одни в конце строки.
local PRONOUNS = {
    "некоторый", "некоторая", "некоторое", "некоторые", "некоторого",
    "некоторому", "некоторым", "некотором", "некоторой", "некоторую",
    "некоторых", "некоторыми", "несколько", "сколько", "скольких", "скольким",
    "сколькими", "который", "которая", "которое", "которые",
    "которого", "которому", "которым", "котором", "которой",
    "которою", "которую", "которых", "которыми", "никакой",
    "никакая", "никакое", "никакие", "никакого", "никакому",
    "никаким", "никаком", "никакою", "никакую", "никаких",
    "никакими", "каждый", "каждая", "каждое", "каждые", "каждого",
    "каждому", "каждым", "каждом", "каждой", "каждою", "каждую",
    "каждых", "каждыми", "всякий", "всякая", "всякое", "всякие",
    "всякого", "всякому", "всяким", "всяком", "всякой", "всякою",
    "всякую", "всяких", "всякими", "другой", "другая", "другое",
    "другие", "другого", "другому", "другим", "другом", "другою",
    "другую", "других", "другими", "любой", "любая", "любое",
    "любые", "любого", "любому", "любым", "любом", "любою",
    "любую", "любых", "любыми", "самый", "самая", "самое", "самые",
    "самого", "самому", "самым", "самом", "самой", "самою",
    "самую", "самых", "самыми", "самими", "самих", "самим", "саму",
    "какой", "какая", "какое", "какие", "какого", "какому",
    "каким", "каком", "какою", "какую", "каких", "какими",
    "каков", "какова", "каково", "каковы", "такой", "такая",
    "такое", "такие", "такого", "такому", "таким", "таком",
    "такою", "такую", "таких", "такими", "таков", "такова",
    "таково", "таковы", "столько", "ничей", "ничья", "ничьё",
    "ничье", "ничьи", "ничьего", "ничьему", "ничьим", "ничьём",
    "ничьем", "ничьей", "ничьею", "ничью", "ничьих", "ничьими",
    "чьего", "чьему", "чьим", "чьём", "чьем", "чьей", "чьею",
    "чью", "чьих", "чьими", "чей", "чья", "чьё", "чье", "чьи",
    "этот", "этого", "этому", "этим", "этом", "этой", "этою",
    "эту", "этих", "этими", "это", "эти", "эта", "того", "тому",
    "тем", "том", "той", "тою", "тех", "теми", "тот", "мой",
    "моя", "моё", "мое", "мои", "моего", "моему", "моим", "моём",
    "моем", "моей", "моею", "мою", "моих", "моими", "твой",
    "твоя", "твоё", "твое", "твои", "твоего", "твоему", "твоим",
    "твоём", "твоем", "твоей", "твоею", "твою", "твоих", "твоими",
    "свой", "своя", "своё", "свое", "свои", "своего", "своему",
    "своим", "своём", "своем", "своей", "своею", "свою", "своих",
    "своими", "наш", "наша", "наше", "наши", "нашего", "нашему",
    "нашим", "нашем", "нашей", "нашею", "нашу", "наших", "нашими",
    "ваш", "ваша", "ваше", "ваши", "вашего", "вашему", "вашим",
    "вашем", "вашей", "вашею", "вашу", "ваших", "вашими", "меня",
    "тебя", "него", "неё", "нее", "мне", "тебе", "нему", "нём",
    "нем", "мной", "мною", "тобой", "тобою", "нами", "вами",
    "ними", "собой", "собою", "себя", "себе", "никто", "никого",
    "никому", "никем", "ничто", "ничего", "ничему", "ничем",
    "некого", "нечего", "некому", "нечему", "некем", "нечем",
    "некто", "нечто", "кого", "кому", "кем", "чего", "чему",
    "весь", "всего", "всему", "всем", "всём", "всей", "всею",
    "всех", "всеми", "сама", "само", "сами", "сам", "иной",
    "иная", "иное", "иные", "иного", "иному", "иным", "ином",
    "иною", "иную", "иных", "иными", "она", "оно", "они", "его",
    "её", "ее", "ему", "нас", "вас", "ним", "ней", "ей", "ею",
    "им", "ими", "их", "них", "кто", "я", "ты", "мы", "вы", "он",
    "та", "те", "ту", "вся", "всё", "все", "всю",
}

-- Общий список для поиска: сначала длинные слова.
local WORDS = {}

do
    local function Append(list)
        for index = 1, #list do
            WORDS[#WORDS + 1] = list[index]
        end
    end

    Append(PREPOSITIONS)
    Append(PARTICLES)
    Append(PRONOUNS)
    table.sort(WORDS, function(left, right)
        return #left > #right
    end)
end

-- Строчная буква для сравнения слова без оглядки на заглавную.
local function LowerCyrillic(text)
    local parts = {}
    local index = 1
    while index <= #text do
        local lead = text:byte(index)
        local nextByte = text:byte(index + 1)
        if lead == 0xD0 and nextByte then
            if nextByte == 0x81 then
                parts[#parts + 1] = "\209\145"
            elseif nextByte >= 0x90 and nextByte <= 0x9F then
                parts[#parts + 1] = string.char(0xD0, nextByte + 0x20)
            elseif nextByte >= 0xA0 and nextByte <= 0xAF then
                parts[#parts + 1] = string.char(0xD1, nextByte - 0x20)
            else
                parts[#parts + 1] = text:sub(index, index + 1)
            end
            index = index + 2
        elseif lead == 0xD1 and nextByte then
            parts[#parts + 1] = text:sub(index, index + 1)
            index = index + 2
        else
            local char = text:sub(index, index)
            parts[#parts + 1] = char:lower()
            index = index + 1
        end
    end
    return table.concat(parts)
end

-- Буква перед позицией: слово не вырезается из середины другого слова.
local function PreviousIsLetter(text, index)
    if index <= 1 then
        return false
    end
    local previous = text:byte(index - 1)
    if (previous >= 65 and previous <= 90) or (previous >= 97 and previous <= 122) then
        return true
    end
    if index >= 3 then
        local lead = text:byte(index - 2)
        if (lead == 0xD0 or lead == 0xD1) and previous >= 0x80 then
            return true
        end
    end
    return false
end

-- После пробела есть слово, число или метка склонения.
local function StartsWord(text, index)
    local lead = text:byte(index)
    if not lead or lead == 32 then
        return false
    end
    if lead == 124 or (lead >= 48 and lead <= 57) then
        return true
    end
    if (lead >= 65 and lead <= 90) or (lead >= 97 and lead <= 122) then
        return true
    end
    local nextByte = text:byte(index + 1)
    if lead == 0xD0 and nextByte and (nextByte == 0x81 or (nextByte >= 0x90 and nextByte <= 0xBF)) then
        return true
    end
    if lead == 0xD1 and nextByte and (nextByte == 0x91 or (nextByte >= 0x80 and nextByte <= 0x8F)) then
        return true
    end
    return false
end

-- Сколько байт занимает знак в этой позиции.
local function CharBytes(text, index)
    local lead = text:byte(index)
    if lead and lead >= 0xD0 and lead <= 0xD1 and text:byte(index + 1) then
        return 2
    end
    return 1
end

-- Ставит неразрывный пробел после предлога, частицы или местоимения.
-- Скрытую клиентом строку не читает и не изменяет.
function LineBreak.Glue(text)
    if issecretvalue and issecretvalue(text) then
        return text
    end
    if not text or text == "" then
        return text
    end

    local parts = {}
    local index = 1
    local length = #text
    while index <= length do
        local glued = false
        if not PreviousIsLetter(text, index) then
            for wordIndex = 1, #WORDS do
                local word = WORDS[wordIndex]
                local wordLength = #word
                if LowerCyrillic(text:sub(index, index + wordLength - 1)) == word
                    and text:byte(index + wordLength) == 32
                    and StartsWord(text, index + wordLength + 1)
                then
                    parts[#parts + 1] = text:sub(index, index + wordLength - 1)
                    parts[#parts + 1] = NO_BREAK_SPACE
                    index = index + wordLength + 1
                    glued = true
                    break
                end
            end
        end
        if not glued then
            local size = CharBytes(text, index)
            parts[#parts + 1] = text:sub(index, index + size - 1)
            index = index + size
        end
    end
    return table.concat(parts)
end
