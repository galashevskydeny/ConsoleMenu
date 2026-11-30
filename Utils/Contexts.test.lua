-- Проверяет режим подготовки к бою и текст макроса «К бою» вне клиента.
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

ConsoleMenu = {}
_G.ConsoleMenu = ConsoleMenu
ConsoleMenuFrame = {}
SlashCmdList = {}
ConsoleMenuDB = {}

function ConsoleMenu:IsGamePadActive()
    return true
end

dofile(root .. "/Utils/Contexts.lua")

local refreshes = 0
function ConsoleMenu:RefreshPlayerContext()
    refreshes = refreshes + 1
end

local function Context(fields)
    local context = {
        alive = true,
        inCombat = false,
        mount = 0,
        vehicle = false,
        manualPrecombat = false,
        target = {},
        softenemy = {},
        softfriend = {},
        window = {},
        housing = {},
    }
    for key, value in pairs(fields or {}) do
        context[key] = value
    end
    ConsoleMenuFrame.PlayerContext = context
    return context
end

local neutral = { canAttack = true, isEnemy = false, isHostile = false }
local hostile = { canAttack = true, isEnemy = true, isHostile = true }

ConsoleMenuDB.combatPreparation = 1
local always = Context({ softenemy = neutral })
expect(ConsoleMenu:GetPlayerContext() == "precombat", "в режиме «Всегда» нейтральное существо включает подготовку")
expect(always.manualPrecombat == false, "наведение само флаг нажатия не ставит")

ConsoleMenuDB.combatPreparation = 2
Context({ softenemy = neutral })
expect(ConsoleMenu:GetPlayerContext() == "exploring", "в режиме «Только враждебные» нейтральное существо подготовку не включает")

Context({ softenemy = hostile })
expect(ConsoleMenu:GetPlayerContext() == "precombat", "враждебное существо включает подготовку и в ограниченном режиме")

Context({ target = neutral, softenemy = {} })
expect(ConsoleMenu:GetPlayerContext() == "exploring", "нейтральная выбранная цель в ограниченном режиме подготовку не включает")

ConsoleMenuDB.combatPreparation = 3
Context({ softenemy = hostile })
expect(ConsoleMenu:GetPlayerContext() == "exploring", "в режиме «Никогда» враждебное существо само подготовку не включает")

local kept = Context({ softenemy = neutral, manualPrecombat = true })
expect(ConsoleMenu:GetPlayerContext() == "precombat", "в режиме «Никогда» нажатие при существе в фокусе включает подготовку")
kept.softenemy = {}
expect(ConsoleMenu:GetPlayerContext() == "exploring", "в режиме «Никогда» пропажа существа снимает ручную подготовку")

local armed = Context({ softenemy = neutral })
refreshes = 0
ConsoleMenu:ToggleManualPrecombat()
expect(armed.manualPrecombat == true, "нажатие при существе в фокусе включает подготовку")
expect(refreshes == 1, "удачное нажатие перестраивает интерфейс")
expect(ConsoleMenu:GetPlayerContext() == "precombat", "после нажатия режим становится подготовкой")

armed.softenemy = {}
expect(ConsoleMenu:GetPlayerContext() == "exploring", "когда существо из фокуса пропадает, подготовка заканчивается")
expect(armed.manualPrecombat == false, "вместе с существом снимается и ручной вход")

armed.softenemy = neutral
armed.manualPrecombat = true
ConsoleMenu:ToggleManualPrecombat()
expect(armed.manualPrecombat == false, "повторное нажатие выключает подготовку до боя")
expect(ConsoleMenu:GetPlayerContext() == "exploring", "после повторного нажатия возвращается исследование")

local dead = Context({ alive = false, manualPrecombat = true })
refreshes = 0
ConsoleMenu:ToggleManualPrecombat()
expect(dead.manualPrecombat == true, "нажатие при смерти само флаг не снимает")
expect(refreshes == 0, "нажатие при смерти подготовку не включает")
expect(ConsoleMenu:GetPlayerContext() == "soul", "мёртвый персонаж остаётся в режиме души")
expect(dead.manualPrecombat == false, "режим души снимает подготовку по нажатию")

local talking = Context({ manualPrecombat = true, window = { panel = true } })
refreshes = 0
ConsoleMenu:ToggleManualPrecombat()
expect(talking.manualPrecombat == true, "нажатие при открытом окне само флаг не снимает")
expect(refreshes == 0, "нажатие при открытом окне подготовку не включает")
expect(ConsoleMenu:GetPlayerContext() == "window", "при открытом окне режим остаётся окном")
expect(talking.manualPrecombat == false, "режим окна снимает подготовку по нажатию")

local riding = Context({ mount = 1, manualPrecombat = true })
ConsoleMenu:ToggleManualPrecombat()
expect(riding.manualPrecombat == true, "нажатие верхом само флаг не снимает")
expect(ConsoleMenu:GetPlayerContext() == "mount", "верхом режим остаётся верховой ездой")
expect(riding.manualPrecombat == false, "режим верховой езды снимает подготовку по нажатию")

local home = Context({
    manualPrecombat = true,
    housing = { IsInsideHouse = true },
})
expect(ConsoleMenu:GetPlayerContext() == "housing", "в доме подготовка не удерживается")
expect(home.manualPrecombat == false, "дом снимает подготовку по нажатию")

local fighting = Context({ inCombat = true, manualPrecombat = true })
ConsoleMenu:ToggleManualPrecombat()
expect(fighting.manualPrecombat == true, "в бою нажатие флаг не переключает")
expect(ConsoleMenu:GetPlayerContext() == "combat", "в бою режим остаётся боем, флаг доживёт до его конца")

InCombatLockdown = function()
    return false
end

local macros = {
    { "К бою", "INV_Misc_QuestionMark", "/say старое" },
}
function GetNumMacros()
    return #macros
end
function GetMacroInfo(index)
    local macro = macros[index]
    return macro[1], macro[2], macro[3]
end

local edited
function EditMacro(index, name, icon, body)
    edited = { index = index, name = name, icon = icon, body = body }
    macros[index][2] = icon
    macros[index][3] = body
end
function CreateMacro(name)
    if name == "К бою" then
        expect(false, "существующий макрос «К бою» не нужно создавать заново")
    end
end

local placed = {}
function PickupMacro(name)
    placed[#placed + 1] = name
end
function PlaceAction() end
function PickupAction() end
function ClearCursor() end

local function listed(list, name)
    for index = 1, #list do
        if list[index] == name then
            return true
        end
    end
    return false
end
C_Spell = { PickupSpell = function() end }
C_TransmogOutfitInfo = {}
function ConsoleMenu:UpdateQuestUseItemSlot() end

ConsoleMenuDB.actionBarPageExploring = 1
ConsoleMenuDB.combatPreparation = 2
ConsoleMenuDB.actionBarPageMount = 2
ConsoleMenuDB.actionBarPageDragonriding = 2
dofile(root .. "/Utils/Macro.lua")
ApplyMacroSettings()

expect(edited and edited.body == "/cmprecombat", "уже существующий «К бою» получает команду аддона")
expect(listed(placed, "К бою"), "в ограниченном режиме макрос ставится на верхнюю лицевую кнопку")

edited = nil
placed = {}
ApplyMacroSettings()
expect(edited == nil, "повторная раскладка не переписывает уже верный макрос")

ConsoleMenuDB.combatPreparation = 3
placed = {}
ApplyMacroSettings()
expect(listed(placed, "К бою"), "в режиме «Никогда» макрос тоже ставится на верхнюю лицевую кнопку")

ConsoleMenuDB.combatPreparation = 1
local emptied = {}
function PickupAction(slot)
    emptied[#emptied + 1] = slot
end
ApplyMacroSettings()
expect(listed(emptied, 26), "в режиме «Всегда» ячейка макроса остаётся пустой")

if failed > 0 then
    os.exit(1)
end
print("ok")
