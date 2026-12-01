-- Общие сведения и состояние окна диалогов и заданий.

local ConsoleMenu = _G.ConsoleMenu

ConsoleMenu.Gossip = ConsoleMenu.Gossip or {}

local Gossip = ConsoleMenu.Gossip

Gossip.frameWidth = 600
Gossip.viewedItemCount = 3
Gossip.sectionHeight = 52
Gossip.sectionPadding = 8
Gossip.iconSize = Gossip.sectionHeight - Gossip.sectionPadding * 2
Gossip.itemFontSize = 20
-- Размер второстепенной подписи под пунктом разговора, как у «Поблизости» на компасе.
Gossip.captionFontSize = 15
-- Зазор между основной надписью и подписью.
Gossip.captionGap = 6
-- Кремовый цвет и прозрачность подписи, как у линии компаса.
Gossip.captionColor = { r = 0xF3 / 255, g = 0xE8 / 255, b = 0xA1 / 255 }
Gossip.captionAlpha = 0.6
Gossip.animationDuration = 0.1
Gossip.questFinishedHideDelay = Gossip.animationDuration + 0.25
Gossip.fontName = "Fonts\\FRIZQT___CYR.TTF"
Gossip.needMoreTime = "Мне нужно больше времени"
-- Значок пункта полёта у распорядителя.
Gossip.taxiGossipIcon = 132057

Gossip.focusedIndex = 1
Gossip.previousGossip = false
Gossip.savedSoftTargetEnemy = nil
Gossip.savedSoftTargetFriend = nil
Gossip.softTargetStored = false
Gossip.gamePadActive = false
Gossip.parentFrame = nil

-- Возвращает значение, если клиент его не скрывает.
function Gossip.Readable(value)
    if value == nil then
        return nil
    end
    if issecretvalue and issecretvalue(value) then
        return nil
    end
    return value
end

-- Высота уже нарисованной надписи. Пока перенос не готов, берётся запасная высота строки.
local function MeasureLabelHeight(fontString, fallback)
    local lineHeight = fontString.GetLineHeight and fontString:GetLineHeight() or 0
    local lineCount = fontString.GetNumLines and fontString:GetNumLines() or 0
    local wrapped = 0
    if lineHeight > 0 and lineCount > 0 then
        wrapped = lineHeight * lineCount
    end

    local measured = fontString:GetStringHeight() or 0
    local height = math.max(measured, wrapped)
    if height > 1 then
        return height, lineHeight
    end
    return fallback or Gossip.itemFontSize, lineHeight
end

-- Служебные метки клиента: цвет, картинки, ссылки и переносы. В надписи их не видно.
local function StripClientMarkup(text)
    text = text:gsub("|H.-|h(.-)|h", "%1")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|C%x%x%x%x%x%x%x%x", "")
    text = text:gsub("|cn[^:]*:", "")
    text = text:gsub("|CN[^:]*:", "")
    text = text:gsub("|r", "")
    text = text:gsub("|R", "")
    text = text:gsub("|T.-|t", "")
    text = text:gsub("|A.-|a", "")
    text = text:gsub("|n", " ")
    text = text:gsub("|N", " ")
    return text
end

-- Скобки сразу после метки склонения принадлежат падежу, а не подписи.
local function IsDeclensionParen(text, openPos)
    local prefix = text:sub(1, openPos - 1)
    return prefix:find("|3%-%d+%s*$") ~= nil
end

-- Последняя пара круглых или квадратных скобок, кроме скобок склонения.
local function FindCaptionSpan(text)
    local function LastSpan(pattern, skipDeclension)
        local startPos, endPos
        local searchFrom = 1
        while true do
            local foundStart, foundEnd = text:find(pattern, searchFrom)
            if not foundStart then
                break
            end
            if not skipDeclension or not IsDeclensionParen(text, foundStart) then
                startPos, endPos = foundStart, foundEnd
            end
            searchFrom = foundEnd + 1
        end
        return startPos, endPos
    end

    local roundStart, roundEnd = LastSpan("%b()", true)
    local squareStart, squareEnd = LastSpan("%b[]", false)
    if not roundStart then
        return squareStart, squareEnd
    end
    if not squareStart or roundStart > squareStart then
        return roundStart, roundEnd
    end
    return squareStart, squareEnd
end

-- Пробелы, которые обычная обрезка не снимает. Из-за них строка начинается правее.
local UNICODE_SPACES = {
    "\194\160",
    "\226\128\128",
    "\226\128\129",
    "\226\128\130",
    "\226\128\131",
    "\226\128\132",
    "\226\128\133",
    "\226\128\134",
    "\226\128\135",
    "\226\128\136",
    "\226\128\137",
    "\226\128\138",
    "\226\128\139",
    "\226\128\175",
    "\226\129\159",
    "\227\128\128",
    "\239\187\191",
}

-- Сводит любые пробелы к одному обычному и обрезает края.
local function NormalizeSpaces(text)
    for index = 1, #UNICODE_SPACES do
        text = text:gsub(UNICODE_SPACES[index], " ")
    end
    text = (text:gsub("%s+", " "))
    return strtrim(text)
end

-- Неразрывный пробел: на нём строка не переносится.
local NO_BREAK_SPACE = "\194\160"

-- Предлоги. Длинные стоят раньше коротких, чтобы «во» не сошлось с «в».
local PREPOSITIONS = {
    "напротив", "вопреки", "посреди", "сквозь", "вместо", "внутри",
    "вокруг", "против", "спустя", "между", "перед", "кроме", "вдоль",
    "после", "сверх", "около", "возле", "через", "среди", "подо",
    "мимо", "ради", "близ", "изо", "обо", "ото", "без", "для", "над",
    "под", "при", "про", "вне", "во", "ко", "со", "об", "до", "за",
    "из", "на", "от", "по", "у", "о", "к", "с", "в", "не",
}

-- Строчная буква для сравнения предлога без оглядки на заглавную.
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

-- Буква перед позицией: предлог не вырезается из середины слова.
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

-- Ставит неразрывный пробел после предлога, чтобы он не оставался в конце строки.
local function GluePrepositions(text)
    if not text or text == "" then
        return text
    end

    local parts = {}
    local index = 1
    local length = #text
    while index <= length do
        local glued = false
        if not PreviousIsLetter(text, index) then
            for prepIndex = 1, #PREPOSITIONS do
                local prep = PREPOSITIONS[prepIndex]
                local prepLength = #prep
                if LowerCyrillic(text:sub(index, index + prepLength - 1)) == prep
                    and text:byte(index + prepLength) == 32
                    and StartsWord(text, index + prepLength + 1)
                then
                    parts[#parts + 1] = text:sub(index, index + prepLength - 1)
                    parts[#parts + 1] = NO_BREAK_SPACE
                    index = index + prepLength + 1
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

-- Убирает точку в конце надписи. Многоточие остаётся целиком.
local function StripTrailingPeriod(text)
    local body = text:match("^(.*[^.])%.$")
    if body then
        return body
    end
    return text
end

-- Видимые слова пункта: без меток, угловых скобок и пробелов по краям.
local function PlainOptionText(text)
    local plain = StripClientMarkup(text)
    plain = (plain:gsub("[<>]", ""))
    plain = (plain:gsub("\239\188\156", ""))
    plain = (plain:gsub("\239\188\158", ""))
    return NormalizeSpaces(plain)
end

-- Последние круглые или квадратные скобки становятся подписью, остальной текст — надписью.
function Gossip.SplitOptionCaption(text)
    if type(text) ~= "string" or text == "" then
        return text, nil
    end
    if issecretvalue and issecretvalue(text) then
        return text, nil
    end

    local plain = PlainOptionText(text)
    if plain == "" then
        return text, nil
    end

    local startPos, endPos = FindCaptionSpan(plain)
    if not startPos then
        return GluePrepositions(StripTrailingPeriod(plain)), nil
    end

    local caption = NormalizeSpaces(plain:sub(startPos + 1, endPos - 1))
    local name = GluePrepositions(StripTrailingPeriod(NormalizeSpaces(plain:sub(1, startPos - 1) .. plain:sub(endPos + 1))))
    if caption == "" or name == "" then
        return GluePrepositions(StripTrailingPeriod(plain)), nil
    end

    return name, caption
end

-- Подпись ещё не перенеслась: текст ниже своих строк или всё ещё шире поля.
function Gossip.OptionTextWrapPending(fontString)
    if not fontString or not fontString:IsShown() then
        return true
    end

    local lineHeight = fontString.GetLineHeight and fontString:GetLineHeight() or 0
    local lineCount = fontString.GetNumLines and fontString:GetNumLines() or 0
    local measured = fontString:GetStringHeight() or 0
    if lineHeight > 0 and lineCount > 0 and measured + lineHeight < lineHeight * lineCount then
        return true
    end

    if lineCount <= 1 then
        local width = fontString:GetWidth() or 0
        local stringWidth = fontString:GetStringWidth() or 0
        if width <= 1 or stringWidth > width + 1 then
            return true
        end
    end

    return false
end

-- Высота подписи, если она есть. Скрытая или пустая строка высоту не добавляет.
local function CaptionHeight(caption)
    if not caption or not caption.GetText then
        return 0
    end
    local text = caption:GetText()
    if not text or text == "" then
        return 0
    end
    local height = MeasureLabelHeight(caption, Gossip.captionFontSize)
    if not height or height <= 1 then
        return Gossip.captionFontSize
    end
    return height
end

-- Высота пункта по основной надписи и подписи под ней.
-- Одна строка без подписи остаётся обычной высоты, лишний текст добавляет рост.
function Gossip.ExtentForLabel(fontString, caption)
    if not fontString then
        return Gossip.sectionHeight
    end

    local textHeight, lineHeight = MeasureLabelHeight(fontString)
    if not lineHeight or lineHeight <= 1 then
        lineHeight = Gossip.itemFontSize
    end
    local extra = textHeight - lineHeight
    local captionHeight = CaptionHeight(caption)
    if captionHeight > 0 then
        extra = extra + Gossip.captionGap + captionHeight
    end
    if extra < 1 then
        return Gossip.sectionHeight
    end
    return Gossip.sectionHeight + extra
end

-- Тип взаимодействия с точкой полёта в клиенте.
function Gossip.GetTaxiInteractionType()
    local types = Enum and Enum.PlayerInteractionType
    if not types then
        return nil
    end
    return types.TaxiNode or types.Taxi
end

-- Признак активного игрового контроллера.
function Gossip.IsControllerActive()
    if ConsoleMenu.IsGamePadActive then
        return ConsoleMenu:IsGamePadActive()
    end
    return Gossip.gamePadActive
end
