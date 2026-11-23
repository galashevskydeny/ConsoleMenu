-- Проверяет путеводитель, эпохальный уровень и подсказку сложности вне клиента.
-- В список загрузки игры этот файл не входит.

local root = arg[1] or "."
local failed = 0

local function expect(condition, message)
    if condition then
        return
    end
    failed = failed + 1
    io.stderr:write(message .. "\n")
end

local function idsOf(offer)
    local ids = {}
    for index = 1, #(offer and offer.options or {}) do
        ids[index] = offer.options[index].id
    end
    return table.concat(ids, ",")
end

ConsoleMenu = {}
_G.ConsoleMenu = ConsoleMenu
ConsoleMenu.Compass = {}
local Compass = ConsoleMenu.Compass
Compass.PointType = { Dungeon = "dungeon", Raid = "raid" }
function Compass.IsSecret()
    return false
end
function Compass.Readable(value)
    return value
end
function Compass.Number(value)
    if type(value) == "number" and value == value then
        return value
    end
end

ConsoleMenu.Textures = setmetatable({}, {
    __index = function()
        return { texture = "texture" }
    end,
})
function ConsoleMenu:ParseBindingKey(binding)
    return binding
end
function ConsoleMenu:IsGamePadActive()
    return true
end
function CreateColor()
    return {}
end

dofile(root .. "/Frames/KeysFrame.lua")

local updates = 0
function ConsoleMenu:UpdateKeysFrame()
    updates = updates + 1
end

local now = 0
function GetTime()
    return now
end

local selected
local selectCount = 0
function EJ_GetInstanceInfo()
    if not selected then
        return nil
    end
    return "Подземелье", "", 0, 0, 0, 0, 0, "journal:0:" .. selected
end
function EJ_SelectInstance(id)
    selectCount = selectCount + 1
    selected = id
end
function EJ_IsValidInstanceDifficulty(id)
    if selected == 55 or selected == 77 then
        return id == 3 or id == 4
    end
    if selected == 9 then
        return id == 1 or id == 2
    end
    return false
end

function GetDifficultyInfo()
    return "Обычный", "party", false, false, false, true
end
function GetDungeonDifficultyID()
    return 1
end
function GetRaidDifficultyID()
    return 14
end
function GetLegacyRaidDifficultyID()
    return 3
end
function IsInInstance()
    return false
end
function IsInGroup()
    return false
end
function UnitIsGroupLeader()
    return true
end

DifficultyUtil = {
    IsDungeonDifficultyEnabled = function(id)
        return id ~= 23
    end,
    IsRaidDifficultyEnabled = function()
        return true
    end,
}

function CreateFrame()
    return {
        Hide = function() end,
        SetScript = function() end,
        GetName = function()
            return "CompassDifficultyButton"
        end,
        IsShown = function()
            return true
        end,
    }
end
function ClearOverrideBindings() end
function SetOverrideBindingClick() end

dofile(root .. "/Frames/Compass/Difficulty.lua")

local function resetJournal()
    Compass.difficultyLists = nil
    Compass.difficultyListHolds = nil
    selectCount = 0
    selected = nil
    EncounterJournal = nil
    _G.EncounterJournal = nil
    now = 0
end

resetJournal()
selected = 100
local legacy = Compass:DifficultyOffer({ kind = "raid", journalInstanceID = 55 })
expect(idsOf(legacy) == "3,4", "старый рейд должен предлагать размер на 10 и 25, получено " .. idsOf(legacy))
expect(selected == 100, "после вопроса путеводитель должен вернуться к прежнему подземелью")
local selectsBeforeRepeat = selectCount
Compass:DifficultyOffer({ kind = "raid", journalInstanceID = 55 })
expect(selectCount == selectsBeforeRepeat, "подтверждённый набор не нужно спрашивать снова")

resetJournal()
local premature = Compass:DifficultyOffer({ kind = "raid", journalInstanceID = 77 })
expect(selectCount == 0, "без известного прежнего подземелья путеводитель трогать нельзя")
expect(idsOf(premature) == "14,15,16", "до ответа путеводителя остаётся временный современный набор")
expect(Compass.difficultyLists["77:raid"] == nil, "временный набор нельзя запоминать")
now = 3
selected = 100
local corrected = Compass:DifficultyOffer({ kind = "raid", journalInstanceID = 77 })
expect(idsOf(corrected) == "3,4", "повторный вопрос должен получить размер старого рейда, получено " .. idsOf(corrected))
expect(selected == 100, "повторный вопрос тоже возвращает прежнее подземелье")

resetJournal()
selected = 100
EncounterJournal = {
    instanceID = 100,
    IsShown = function()
        return true
    end,
}
_G.EncounterJournal = EncounterJournal
Compass:DifficultyOffer({ kind = "raid", journalInstanceID = 55 })
expect(selectCount == 0, "открытый путеводитель нельзя перелистывать")
expect(EncounterJournal.instanceID == 100, "открытая страница должна остаться прежней")
expect(Compass.difficultyLists["55:raid"] == nil, "отказ открытого путеводителя нельзя запоминать как ответ")

resetJournal()
selected = 100
local dungeon = Compass:DifficultyOffer({ kind = "dungeon", journalInstanceID = 9 })
expect(idsOf(dungeon) == "1,2", "эпохальный уровень скрыт, когда игра его запрещает, получено " .. idsOf(dungeon))

ConsoleMenuFrame = {
    KeysFrame = {
        Items = {
            { binding = "PAD1", title = "Один" },
            { binding = "PAD2", title = "Два" },
            { binding = "PAD3", title = "Три" },
            { binding = "PAD4", title = "Четыре" },
            { binding = "PADDDOWN", title = "Вниз" },
        },
    },
}
_G.ConsoleMenuFrame = ConsoleMenuFrame
local displaced = ConsoleMenu:EnsureKeysFrameItem("PADDLEFTRIGHT", "Сложность")
expect(displaced and displaced.binding == "PADDDOWN", "в полном списке уступает место самая дальняя подсказка")
local hasDifficulty = false
for index = 1, 5 do
    local item = ConsoleMenuFrame.KeysFrame.Items[index]
    if item and item.binding == "PADDLEFTRIGHT" and item.title == "Сложность" then
        hasDifficulty = true
    end
end
expect(hasDifficulty, "строка «Сложность» остаётся даже в полном списке")

function ConsoleMenu:GetPlayerContext()
    return "exploring"
end
Compass.frame = {
    IsShown = function()
        return true
    end,
}
Compass.appliedHidden = false
Compass.markerSlots = {
    {
        difficultyInteractive = true,
        labelShown = true,
        marker = { kind = "dungeon", journalInstanceID = 9 },
    },
}
ConsoleMenuFrame.KeysFrame.Items = {
    { binding = "PAD1", title = "Один" },
    { binding = "PAD2", title = "Два" },
    { binding = "PAD3", title = "Три" },
    { binding = "PAD4", title = "Четыре" },
    { binding = "PADDLEFT", title = "Удар" },
}
updates = 0
Compass:RefreshDifficultyControls(true)
local leftRemains = false
local difficultyShown = false
for index = 1, 5 do
    local item = ConsoleMenuFrame.KeysFrame.Items[index]
    if item and item.binding == "PADDLEFT" then
        leftRemains = true
    end
    if item and item.title == "Сложность" then
        difficultyShown = true
    end
end
expect(not leftRemains, "подсказка способности на занятой крестовине должна исчезнуть")
expect(difficultyShown, "вместо неё видна строка «Сложность»")
expect(updates > 0, "список подсказок нужно перерисовать")

Compass.markerSlots = {}
Compass:RefreshDifficultyControls()
local strikeRestored = false
difficultyShown = false
for index = 1, 5 do
    local item = ConsoleMenuFrame.KeysFrame.Items[index]
    if item and item.binding == "PADDLEFT" and item.title == "Удар" then
        strikeRestored = true
    end
    if item and item.title == "Сложность" then
        difficultyShown = true
    end
end
expect(strikeRestored, "после переключателя подсказка способности возвращается")
expect(not difficultyShown, "строка «Сложность» уходит вместе с переключателем")

Compass.detailDifficultyInteractive = true
expect(Compass:DetailHitStale(false, true), "когда сложность запирается, щелчок центральной строки надо снять")
expect(not Compass:DetailHitStale(true, true), "открытая и уже видимая область щелчка не требует новой раскладки")
Compass.detailDifficultyInteractive = false
expect(Compass:DetailHitStale(true, false), "когда сложность снова разрешена, щелчок надо вернуть")

Compass.Pixel = {
    Multiple = function(_, count)
        return count
    end,
}
local iconShown = false
local iconAnchorY
local hitAnchorY
local hitHeight
local hitEnabled = false
local caption = {
    GetStringWidth = function()
        return 80
    end,
    GetStringHeight = function()
        return 16
    end,
    GetEffectiveScale = function()
        return 1
    end,
    GetParent = function()
        return {
            CreateTexture = function()
                return {
                    SetDrawLayer = function() end,
                    SetAtlas = function()
                        return true
                    end,
                    SetSize = function() end,
                    SetSnapToPixelGrid = function() end,
                    SetTexelSnappingBias = function() end,
                    ClearAllPoints = function() end,
                    SetPoint = function(_, _, _, _, _, y)
                        iconAnchorY = y
                    end,
                    Show = function()
                        iconShown = true
                    end,
                    Hide = function()
                        iconShown = false
                    end,
                }
            end,
        }
    end,
}
local below = Compass:LayoutDifficultyIcon({}, caption, 2)
expect(iconShown, "значок сложности виден под строкой")
expect(type(below) == "number" and below > 0, "под строкой остаётся место, чтобы щелчок доставал до значка")
expect(iconAnchorY and iconAnchorY < 0, "значок крепится ниже середины строки")
local hit = {
    ClearAllPoints = function() end,
    SetPoint = function(_, _, _, _, _, y)
        hitAnchorY = y
    end,
    SetSize = function(_, _, height)
        hitHeight = height
    end,
    EnableMouse = function(_, enabled)
        hitEnabled = enabled
    end,
    Show = function() end,
    Hide = function() end,
}
expect(Compass:PlaceDifficultyHit(hit, caption, true, below), "по открытой строке можно нажимать")
expect(hitEnabled, "область щелчка принимает мышь")
expect(hitHeight and below and hitHeight >= 16 + below, "область щелчка накрывает текст и значок под ним")
expect(hitAnchorY and hitAnchorY < 0, "область щелчка смещена вниз, к значку")
expect(not Compass:PlaceDifficultyHit(hit, caption, false, below), "закрытая строка щелчок не принимает")

if failed > 0 then
    os.exit(1)
end
print("ok")
