-- Contexts.lua
-- Определение режима персонажа и перестроение подсказок под текущую ситуацию.

local ConsoleMenu = _G.ConsoleMenu

-- Заклинания полёта на драконе, которые доступны только в воздухе.
local spellsNeedGliding = {
    [372608] = true,
    [361584] = true,
    [403092] = true,
}

-- Слоты, скрытые на панели действий и показываемые в подсказках в бою.
local combatSlots = { 8, 20 }

-- Окна, которые учитываются как открытый интерфейс, но не переключают общий режим.
local windowsIgnoredByContext = {
    chat = true,
}

-- Типы взаимодействия, для которых есть собственные подсказки.
local handledInteractionTypes = nil

-- Планирование на драконе по данным игры.
local isGliding = false

-- Последнее известное состояние обычного полёта.
local lastKnownFlying = nil

-- Повторяющийся таймер проверки обычного полёта.
local flyingTicker = nil

-- Возвращает таблицу признаков персонажа или пустое значение.
local function GetPlayerContextData()
    return ConsoleMenuFrame and ConsoleMenuFrame.PlayerContext
end

-- Заполняет перечень обрабатываемых типов взаимодействия.
local function EnsureHandledInteractionTypes()
    if handledInteractionTypes or not Enum or not Enum.PlayerInteractionType then
        return
    end

    handledInteractionTypes = {
        [Enum.PlayerInteractionType.Gossip] = true,
        [Enum.PlayerInteractionType.QuestGiver] = true,
        [Enum.PlayerInteractionType.Merchant] = true,
        [Enum.PlayerInteractionType.PlayerChoice] = true,
    }
end

-- Возвращает истину, если шкала событий схватки сейчас показана.
local function IsEncounterTimelineShown()
    return EncounterTimeline and EncounterTimeline:IsShown()
end

-- Возвращает истину, пока персонаж находится в жилищном районе.
local function IsInHousingNeighborhood()
    return C_Housing
        and C_Housing.IsOnNeighborhoodMap
        and C_Housing.IsOnNeighborhoodMap()
        and true
        or false
end

-- Возвращает истину, пока персонаж на участке или внутри дома.
local function IsInsideHouseOrPlot(contextData)
    local housing = contextData and contextData.housing
    return housing and (housing.IsInsidePlot or housing.IsInsideHouse) and true or false
end

-- Снимает подготовку к бою, включённую нажатием.
local function ClearManualPrecombat(contextData)
    if contextData then
        contextData.manualPrecombat = false
    end
end

-- Снимает ручную подготовку, чтобы сразу применился выбранный в настройках режим.
function ConsoleMenu:ClearManualPrecombat()
    ClearManualPrecombat(GetPlayerContextData())
end

-- Истина, если подготовка сама не включается ни на каком существе.
local function IsPreparationNever()
    return ConsoleMenuDB and ConsoleMenuDB.combatPreparation == 3
end

-- Истина, если подготовка сама включается только на враждебных существах.
local function IsHostilePreparationOnly()
    return ConsoleMenuDB and ConsoleMenuDB.combatPreparation == 2
end

-- Истина, если на это существо надо включить подготовку к бою.
local function UnitStartsPreparation(unitInfo)
    if not unitInfo or IsPreparationNever() then
        return false
    end

    if IsHostilePreparationOnly() then
        return unitInfo.isHostile == true
    end

    return unitInfo.canAttack == true
end

-- Подготовку по нажатию сейчас включать нельзя: бой, смерть, езда, транспорт, жилище или окно.
local function ManualPrecombatBlocked(contextData)
    if not contextData or contextData.inCombat == true or contextData.alive == false then
        return true
    end

    if contextData.vehicle == true or contextData.mount == 1 or contextData.mount == 2 then
        return true
    end

    if IsInHousingNeighborhood() or IsInsideHouseOrPlot(contextData) then
        return true
    end

    return ConsoleMenu:HasWindows()
end

-- Истина, если в фокусе есть существо, которое можно атаковать.
local function FocusCanBeAttacked(contextData)
    contextData = contextData or GetPlayerContextData()
    if not contextData then
        return false
    end

    local target = contextData.target or {}
    local softenemy = contextData.softenemy or {}
    return target.canAttack == true or softenemy.canAttack == true
end

-- Возвращает истину, если вне боя есть цель для атаки и персонаж не в доме и не в жилищном районе.
local function IsPreparingForCombat(contextData)
    if not contextData or IsInHousingNeighborhood() or IsInsideHouseOrPlot(contextData) then
        ClearManualPrecombat(contextData)
        return false
    end

    if contextData.alive == false or contextData.vehicle == true or contextData.mount == 1 or contextData.mount == 2 then
        ClearManualPrecombat(contextData)
        return false
    end

    if contextData.inCombat ~= false or contextData.mount ~= 0 or contextData.vehicle ~= false then
        return false
    end

    -- Без существа в фокусе ручной вход заканчивается и панель возвращается к исследованию.
    if contextData.manualPrecombat then
        if FocusCanBeAttacked(contextData) then
            return true
        end
        ClearManualPrecombat(contextData)
    end

    local target = contextData.target or {}
    local softenemy = contextData.softenemy or {}
    return UnitStartsPreparation(softenemy) or UnitStartsPreparation(target)
end

-- Останавливает таймер проверки обычного полёта.
local function StopFlyingTicker()
    if flyingTicker then
        flyingTicker:Cancel()
        flyingTicker = nil
    end
end

-- Запускает таймер проверки обычного полёта, если он ещё не запущен.
local function StartFlyingTicker()
    if flyingTicker then
        return
    end

    lastKnownFlying = IsFlying()
    flyingTicker = C_Timer.NewTicker(1, function()
        local contextData = GetPlayerContextData()
        if not contextData or contextData.mount ~= 1 then
            StopFlyingTicker()
            return
        end

        local flying = IsFlying()
        if flying == lastKnownFlying then
            return
        end

        lastKnownFlying = flying
        ConsoleMenu:ApplyContextUIChanges()
    end)
end

-- Обновляет признак жизни с учётом призрака.
local function UpdatePlayerAlive()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    contextData.alive = not UnitIsDeadOrGhost("player")
    if contextData.alive == false then
        ClearManualPrecombat(contextData)
    end
end

-- Обновляет признак боя.
local function UpdatePlayerInCombat()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    local inCombat = UnitAffectingCombat("player") and true or false
    if contextData.inCombat == true and not inCombat then
        ClearManualPrecombat(contextData)
    end
    contextData.inCombat = inCombat
end

-- Обновляет тип средства передвижения и состояние планирования.
local function UpdatePlayerMount()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    local currentlyGliding, canGlide = C_PlayerInfo.GetGlidingInfo()
    isGliding = currentlyGliding and true or false

    if IsMounted() and canGlide then
        contextData.mount = 2
    elseif IsMounted() then
        contextData.mount = 1
    else
        contextData.mount = 0
    end

    if contextData.mount ~= 0 then
        ClearManualPrecombat(contextData)
    end
end

-- Обновляет признак транспорта и полёта на такси.
local function UpdatePlayerVehicle()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    contextData.vehicle = (UnitInVehicle("player") or UnitOnTaxi("player")) and true or false
    if contextData.vehicle then
        ClearManualPrecombat(contextData)
    end
end

-- Красные существа враждебны. Жёлтые и зелёные — нет, даже если их можно ударить.
local function UnitIsHostileToPlayer(unit)
    local reaction = UnitReaction(unit, "player")
    if type(reaction) == "number" then
        return reaction < 4
    end

    if issecretvalue and issecretvalue(reaction) then
        return false
    end

    local enemy = UnitIsEnemy("player", unit)
    if issecretvalue and issecretvalue(enemy) then
        return false
    end

    return enemy and true or false
end

-- Собирает признаки выбранной цели заново.
local function UpdatePlayerTarget()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    if not UnitExists("target") or UnitIsDead("target") then
        contextData.target = {}
        return
    end

    contextData.target = {
        isPlayer = UnitIsPlayer("target"),
        canAttack = UnitCanAttack("player", "target") and true or false,
        isEnemy = UnitIsEnemy("player", "target") and true or false,
        isHostile = UnitIsHostileToPlayer("target"),
        isFriend = UnitIsFriend("player", "target") and true or false,
        canAssist = UnitCanAssist("player", "target") and true or false,
    }
end

-- Собирает признаки мягкого врага заново.
local function UpdatePlayerSoftEnemy()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    if not UnitExists("softenemy") then
        contextData.softenemy = {}
        return
    end

    contextData.softenemy = {
        isPlayer = UnitIsPlayer("softenemy"),
        canAttack = UnitCanAttack("player", "softenemy") and true or false,
        isEnemy = UnitIsEnemy("player", "softenemy") and true or false,
        isHostile = UnitIsHostileToPlayer("softenemy"),
    }
end

-- Собирает признаки мягкого союзника заново.
local function UpdatePlayerSoftFriend()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    if not UnitExists("softfriend") then
        contextData.softfriend = {}
        return
    end

    contextData.softfriend = {
        isPlayer = UnitIsPlayer("softfriend"),
        canAssist = UnitCanAssist("player", "softfriend") and true or false,
    }
end

-- Обновляет признаки нахождения в доме и на участке.
local function UpdatePlayerIsInsideHouseOrPlot()
    local contextData = GetPlayerContextData()
    if not contextData or not contextData.housing then
        return
    end

    if not C_Housing or not C_HouseEditor then
        contextData.housing.IsInsidePlot = false
        contextData.housing.IsInsideHouse = false
        contextData.housing.currentEditMode = nil
        return
    end

    contextData.housing.IsInsidePlot = C_Housing.IsInsidePlot()
    contextData.housing.IsInsideHouse = C_Housing.IsInsideHouse()
    contextData.housing.currentEditMode = C_HouseEditor.GetActiveHouseEditorMode()

    if IsInsideHouseOrPlot(contextData) or IsInHousingNeighborhood() then
        ClearManualPrecombat(contextData)
    end
end

-- Возвращает истину, если персонаж сейчас в воздухе для текущего средства.
local function IsPlayerAirborne()
    local contextData = GetPlayerContextData()
    if contextData and contextData.mount == 2 then
        return isGliding
    end

    return IsFlying() and true or false
end

-- Возвращает истину, если слот панели заполнен действием.
local function SlotHasAction(slot)
    return C_ActionBar.HasAction(slot)
end

-- Возвращает истину, если слот на собственной перезарядке, а не на общем кулдауне.
local function IsSlotOnCooldown(slot)
    local info = C_ActionBar.GetActionCooldown(slot)
    if not info or issecretvalue(info) then
        return false
    end

    local duration = info.duration
    local isEnabled = info.isEnabled
    if issecretvalue(duration) or issecretvalue(isEnabled) then
        return false
    end

    if not isEnabled or duration <= 0 then
        return false
    end

    if info.isOnGCD and not issecretvalue(info.isOnGCD) then
        return false
    end

    return true
end

-- Добавляет подсказку, если число зарядов скрыто или не равно нулю.
local function AddKeysItemIfCountAllows(binding, title, count)
    if not title or not binding then
        return
    end

    if issecretvalue(count) then
        ConsoleMenu:AddKeysFrameItem(binding, title, count)
        return
    end

    if count ~= "0" then
        ConsoleMenu:AddKeysFrameItem(binding, title, count)
    end
end

-- Меняет страницу панели действий, если текущая страница другая.
local function SetActionBarPageIfNeeded(page)
    if C_ActionBar.GetActionBarPage() ~= page then
        C_ActionBar.SetActionBarPage(page)
    end
end

-- Запоминает открытое окно, не затирая остальные.
function ConsoleMenu:AddWindow(windowType)
    local contextData = GetPlayerContextData()
    if not contextData or not contextData.window then
        return
    end

    contextData.window[windowType] = true
end

-- Снимает отметку окна. Нуль очищает весь перечень.
function ConsoleMenu:RemoveWindow(windowType)
    local contextData = GetPlayerContextData()
    if not contextData or not contextData.window then
        return
    end

    if windowType == 0 then
        for key in pairs(contextData.window) do
            contextData.window[key] = nil
        end
        return
    end

    contextData.window[windowType] = nil
end

-- Возвращает истину, если открыто окно, влияющее на общий режим.
function ConsoleMenu:HasWindows()
    local contextData = GetPlayerContextData()
    if not contextData or not contextData.window then
        return false
    end

    for windowType in pairs(contextData.window) do
        if not windowsIgnoredByContext[windowType] then
            return true
        end
    end

    return false
end

-- Возвращает режим персонажа без учёта открытых окон.
local function ResolvePlayerContext(contextData)
    if not contextData then
        return "exploring"
    end

    if contextData.alive == false then
        return "soul"
    end

    if contextData.inCombat == true
        and contextData.mount == 0
        and contextData.vehicle == false
    then
        return "combat"
    end

    if IsPreparingForCombat(contextData) then
        return "precombat"
    end

    if contextData.mount == 1 or contextData.mount == 2 then
        return "mount"
    end

    if IsInsideHouseOrPlot(contextData) then
        return "housing"
    end

    return "exploring"
end

-- Возвращает имя текущего режима персонажа.
function ConsoleMenu:GetPlayerContext()
    local contextData = GetPlayerContextData()
    if not contextData then
        return "exploring"
    end

    -- В бою флаг доживёт до его конца. В остальных запретах он снимается сразу.
    if contextData.inCombat ~= true and ManualPrecombatBlocked(contextData) then
        ClearManualPrecombat(contextData)
    end

    if self:HasWindows() then
        return "window"
    end

    return ResolvePlayerContext(contextData)
end

-- Переключает страницу панели действий под текущий режим.
local function SwitchActionBarPage()
    if ConsoleMenuDB and ConsoleMenuDB.actionBarPageSwitching == 2 then
        return
    end

    if InCombatLockdown and InCombatLockdown() then
        return
    end

    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    local target = contextData.target or {}
    local softfriend = contextData.softfriend or {}

    if contextData.inCombat == true and contextData.vehicle == false then
        local currentPage = C_ActionBar.GetActionBarPage()
        if currentPage ~= 1 and currentPage ~= 2 then
            SetActionBarPageIfNeeded(1)
        end
    elseif IsPreparingForCombat(contextData) then
        local currentPage = C_ActionBar.GetActionBarPage()
        if currentPage ~= 1 and currentPage ~= 2 then
            SetActionBarPageIfNeeded(1)
        end
    elseif contextData.mount == 1 and contextData.inCombat == false then
        SetActionBarPageIfNeeded(4)
    elseif contextData.mount == 2 then
        SetActionBarPageIfNeeded(1)
    elseif contextData.inCombat == false
        and contextData.vehicle == false
        and (softfriend.isPlayer == true or target.isFriend == true)
    then
        SetActionBarPageIfNeeded(3)
    else
        if PlayerIsInCombat() then
            SetActionBarPageIfNeeded(1)
        else
            SetActionBarPageIfNeeded(3)
        end
    end
end

-- Заново собирает подсказки и страницу панели команд.
-- Страница меняется раньше показа: иначе кнопки ещё смотрят в страницу исследования и панель пустая.
function ConsoleMenu:RefreshPlayerContext()
    SwitchActionBarPage()
    self:ApplyContextUIChanges()
end

-- Включает или выключает подготовку к бою по нажатию, пока бой не начался.
function ConsoleMenu:ToggleManualPrecombat()
    local contextData = GetPlayerContextData()
    if ManualPrecombatBlocked(contextData) then
        return
    end

    contextData.manualPrecombat = not contextData.manualPrecombat
    self:RefreshPlayerContext()
end

-- Добавляет подсказку по скрытому боевому слоту.
local function AddCombatSlotKeysFrameItem(slot)
    if not SlotHasAction(slot) then
        return
    end

    local command = ConsoleMenu:GetBindingCommandBySlotID(slot)
    local binding = ConsoleMenu:GetCommandBinding(command, ConsoleMenu:IsGamePadActive())
    local ignoredSlot = ConsoleMenu:IsSlotIgnored(slot)

    if not command or not binding or not ignoredSlot then
        return
    end

    if IsSlotOnCooldown(slot) then
        return
    end

    local actionType, id, subType = GetActionInfo(slot)
    if not actionType or not id then
        return
    end

    local isUsable = C_ActionBar.IsUsableAction(slot)
    local count = C_ActionBar.GetActionDisplayCount(slot)
    local title = ConsoleMenu:GetSlotTitle(actionType, id, subType, slot)

    if title and isUsable then
        AddKeysItemIfCountAllows(binding, title, count)
    end
end

-- Показывает подсказки страницы исследования.
local function ApplyExploringKeys()
    local page = C_ActionBar.GetActionBarPage()
    local startSlot = 12 * (page - 1) + 1
    local lastSlot = startSlot + 11

    for slot = startSlot, lastSlot do
        if SlotHasAction(slot) and not IsSlotOnCooldown(slot) then
            local actionType, id, subType = GetActionInfo(slot)
            local command = ConsoleMenu:GetBindingCommandBySlotID(slot)
            local isUsable = C_ActionBar.IsUsableAction(slot)
            local count = C_ActionBar.GetActionDisplayCount(slot)

            if actionType and id and command and isUsable then
                local title = ConsoleMenu:GetSlotTitle(actionType, id, subType, slot)
                local showTitle = title ~= "К бою" or FocusCanBeAttacked()
                if showTitle then
                    local binding = ConsoleMenu:GetCommandBinding(command, ConsoleMenu:IsGamePadActive())
                    AddKeysItemIfCountAllows(binding, title, count)
                end
            end
        end
    end

    if UnitExists("softinteract") then
        ConsoleMenu:SetInteractBinding("softinteract")
    end
end

-- Показывает подсказки открытого окна интерфейса.
local function ApplyWindowKeys(contextData)
    local window = contextData.window
    local interactionType = Enum and Enum.PlayerInteractionType

    if interactionType and (window[interactionType.Gossip] or window[interactionType.QuestGiver]) then
        ConsoleMenu:AddKeysFrameItem("PAD2", "Выйти")
        ConsoleMenu:AddKeysFrameItem("PAD1", "Выбрать")

        if ConsoleMenu:CanRepeatCurrentSubtitles() then
            ConsoleMenu:AddKeysFrameItem("PAD3", "Повторить")
        end
        if ConsoleMenu:CanSkipCurrentSubtitle() then
            ConsoleMenu:AddKeysFrameItem("PAD4", "Пропустить")
        end

        ConsoleMenu:HideChatFrame()
    elseif interactionType and window[interactionType.Merchant] then
        C_Timer.After(0.1, function()
            local current = GetPlayerContextData()
            if current and current.window and interactionType and current.window[interactionType.Merchant] then
                ConsoleMenu.Merchant.Show()
            end
        end)

        ConsoleMenu:AddKeysFrameItem("PAD2", "Выйти")
        ConsoleMenu:AddKeysFrameItem("PADDLEFTRIGHT", "Переключение вкладок")
        ConsoleMenu.Merchant.UpdateKeysFrame()

        ConsoleMenu:PlayFadeOut(ObjectiveTrackerFrame)
        ConsoleMenu:AnimatedHide(Minimap)
    elseif window["fasttravel"] then
        ConsoleMenu:AddKeysFrameItem("PAD2", "Выйти")
        ConsoleMenu:AddKeysFrameItem("PAD1", "Выбрать")
        ConsoleMenu:AddKeysFrameItem("PADDLEFTRIGHT", "Переключение вкладок")

        ConsoleMenu:HideChatFrame()
    elseif (interactionType and window[interactionType.PlayerChoice]) or window["playerchoice"] then
        ConsoleMenu:AddKeysFrameItem("PAD2", "Выйти")
        ConsoleMenu:AddKeysFrameItem("PAD1", "Выбрать")

        ConsoleMenu:HideChatFrame()
    elseif window["panel"] then
        ConsoleMenu:AddKeysFrameItem("PAD2", "Выйти")
        ConsoleMenu:AddKeysFrameItem("PAD1", "Выбрать")
        ConsoleMenu:AddKeysFrameItem("PADDLEFTRIGHT", "Переключение вкладок")

        ConsoleMenu:HideChatFrame()
    elseif window["staticpopup"] then
        ConsoleMenu:AddKeysFrameItem("PAD2", "Выйти")
        ConsoleMenu:AddKeysFrameItem("PAD1", "Выбрать")
    end
end

-- Показывает подсказки средств передвижения.
local function ApplyMountKeys(contextData)
    local page = 4
    if C_ActionBar.GetActionBarPage() ~= 4 then
        page = 11
    end

    local airborne = IsPlayerAirborne()
    local startSlot = 12 * (page - 1) + 1
    local lastSlot = startSlot + 11

    for slot = startSlot, lastSlot do
        if SlotHasAction(slot) then
            local actionType, id, subType = GetActionInfo(slot)
            local command = ConsoleMenu:GetBindingCommandBySlotID(slot)
            local isUsable = C_ActionBar.IsUsableAction(slot)
            local count = C_ActionBar.GetActionDisplayCount(slot)
            local spellId = C_ActionBar.GetSpell(slot)

            if spellId == 372610 then
                command = "JUMP"
            end

            local shouldShow = false
            if IsSlotOnCooldown(slot) then
                shouldShow = false
            elseif spellId == 0 then
                shouldShow = not airborne
            elseif spellsNeedGliding[spellId] then
                shouldShow = airborne == true
            else
                shouldShow = true
            end

            if shouldShow and actionType and id and command and isUsable then
                local title = ConsoleMenu:GetSlotTitle(actionType, id, subType, slot)
                local binding = ConsoleMenu:GetCommandBinding(command, ConsoleMenu:IsGamePadActive())
                AddKeysItemIfCountAllows(binding, title, count)
            end
        end
    end

    if UnitIsInteractable("softinteract") then
        ConsoleMenu:DeleteKeysFrameItem("PADRTRIGGER")
        ConsoleMenu:AddKeysFrameItem("PADRTRIGGER", "Взаимодействие")
    end

    if contextData.mount == 1 then
        StartFlyingTicker()
    else
        StopFlyingTicker()
    end
end

-- Показывает подсказки боя и подготовки к бою.
local function ApplyCombatKeys(context)
    for _, slot in ipairs(combatSlots) do
        AddCombatSlotKeysFrameItem(slot)
    end

    if UnitIsInteractable("softinteract") and context == "combat" then
        ConsoleMenu:AddKeysFrameItem("PADRTRIGGER", "Взаимодействие")
    elseif UnitIsInteractable("softinteract") and context == "precombat" then
        ConsoleMenu:AddKeysFrameItem("PADRTRIGGER", "Взаимодействие")
    end

    local contextData = GetPlayerContextData()
    if context == "precombat" and contextData and contextData.manualPrecombat and FocusCanBeAttacked() and ConsoleMenu.GetBindingCommandBySlotID then
        local command = ConsoleMenu:GetBindingCommandBySlotID(26)
        local binding = command and ConsoleMenu:GetCommandBinding(command, ConsoleMenu:IsGamePadActive())
        if binding then
            ConsoleMenu:AddKeysFrameItem(binding, "К бою")
        end
    end
end

-- Показывает подсказки жилья.
local function ApplyHousingKeys(contextData)
    local noneMode = Enum and Enum.HouseEditorMode and Enum.HouseEditorMode.None
    if contextData.housing.currentEditMode == noneMode or contextData.housing.currentEditMode == 0 then
        if contextData.housing.IsInsideHouse then
            ConsoleMenu:AddKeysFrameItem("PAD2", "Выйти из дома")
        end

        ConsoleMenu:AddKeysFrameItem("PAD3", "Редактирование")
    end
end

-- Скрывает индикаторы, пока открыто окно диалога или задания.
local function SyncNameplatesWithGossip(contextData)
    local nameplates = ConsoleMenu.Nameplates
    if not nameplates or not nameplates.SetContextHidden then
        return
    end

    local window = contextData.window
    local interactionType = Enum and Enum.PlayerInteractionType
    local gossipOpen = interactionType
        and window
        and (window[interactionType.Gossip] or window[interactionType.QuestGiver])
    nameplates.SetContextHidden(gossipOpen and true or false)
end

-- Добавляет подсказку сочетания R3 и L3, если сейчас есть дополнительная кнопка или способность области
local function ApplyStickOverrideKeys()
    if ConsoleMenu.HasActiveExtraActionOverride and ConsoleMenu:HasActiveExtraActionOverride() then
        local title = ConsoleMenu:GetExtraActionHintTitle()
        if title then
            ConsoleMenu:AddKeysFrameItem("SHIFT-PADLSTICK", title)
        end
        return
    end

    local title = ConsoleMenu.GetZoneAbilityKeyHintTitle and ConsoleMenu:GetZoneAbilityKeyHintTitle()
    if title then
        ConsoleMenu:AddKeysFrameItem("SHIFT-PADLSTICK", title)
    end
end

-- Возвращает истину, если открыт диалог или торговец и полосу навигации надо скрыть.
local function WindowHidesCompass(contextData)
    local window = contextData and contextData.window
    local interactionType = Enum and Enum.PlayerInteractionType
    if not window or not interactionType then
        return false
    end

    local dialogOpen = window[interactionType.Gossip]
        or window[interactionType.QuestGiver]
        or window[interactionType.Merchant]
    return dialogOpen and true or false
end

-- Битва питомцев и интерфейс транспорта скрывают полосу и требуют забыть собранные точки.
local function GameResetsCompass()
    local petBattle = C_PetBattles and C_PetBattles.IsInBattle and C_PetBattles.IsInBattle()
    local vehicleUi = UnitHasVehicleUI and UnitHasVehicleUI("player")
    return petBattle or vehicleUi or false
end

-- Применяет видимость полосы по текущему режиму. Вызывается при каждом перестроении, а не только при смене режима.
local function SyncCompassVisibility(context, contextData)
    local compass = ConsoleMenu.Compass
    if not compass or not compass.ApplyVisibility then
        return
    end

    -- Окно, которое само полосу не прячет, оставляет видимость режима под ним.
    local compassContext = context
    if context == "window" and not WindowHidesCompass(contextData) then
        compassContext = ResolvePlayerContext(contextData)
    end

    local resetMarkers = GameResetsCompass()
    local hidden = resetMarkers
        or compassContext == "housing"
        or compassContext == "combat"
        or compassContext == "soul"
        or IsEncounterTimelineShown()
        or contextData.statusLineOccupies
        or WindowHidesCompass(contextData)

    compass:ApplyVisibility(hidden, resetMarkers)
end

-- Обновляет только полосу навигации и не запоминает смену режима.
function ConsoleMenu:RefreshCompassVisibility()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    SyncCompassVisibility(self:GetPlayerContext(), contextData)
end

-- Запоминает, что строка опыта или статуса ещё занимает место полосы, и перестраивает интерфейс.
function ConsoleMenu:SetStatusLineOccupying(occupying)
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    occupying = occupying and true or false
    if contextData.statusLineOccupies == occupying then
        return
    end

    contextData.statusLineOccupies = occupying
    self:ApplyContextUIChanges()
end

-- Перестраивает подсказки и видимость панелей под текущий режим.
function ConsoleMenu:ApplyContextUIChanges()
    local contextData = GetPlayerContextData()
    if not contextData then
        return
    end

    local context = ConsoleMenu:GetPlayerContext()
    SyncNameplatesWithGossip(contextData)
    SyncCompassVisibility(context, contextData)

    if context == "mount" and contextData.mount == 1 then
        StartFlyingTicker()
    else
        StopFlyingTicker()
    end

    ConsoleMenu:ResetKeysItems()

    if context == "exploring" then
        ApplyExploringKeys()
        ApplyStickOverrideKeys()
        ConsoleMenu:UpdateKeysFrame()

        if context == contextData.lastContext then
            return
        end

        ConsoleMenu.Merchant.Hide()
        -- Вне боя панель скрыта, пока не удерживают Ctrl или Shift.
        if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.SetBarDesired then
            ConsoleMenu.ActionBar.SetBarDesired(true)
        elseif ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.UpdateModifierState then
            ConsoleMenu.ActionBar.UpdateModifierState()
        else
            if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.SetBarDesired then
            ConsoleMenu.ActionBar.SetBarDesired(false)
        else
            ConsoleMenu:AnimatedHide(ConsoleMenuFrame.ActionBarFrame)
        end
        end
        ConsoleMenu:AnimatedHide(ConsoleMenuFrame.CombatFrame)
        ConsoleMenu:AnimatedHide(PersonalResourceDisplayFrame)
        ConsoleMenu:PlayFadeIn(ObjectiveTrackerFrame)
        ConsoleMenu:AnimatedShow(Minimap)
    elseif context == "window" then
        ApplyWindowKeys(contextData)
        ConsoleMenu:UpdateKeysFrame()

        if context == contextData.lastContext then
            return
        end

        if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.SetBarDesired then
            ConsoleMenu.ActionBar.SetBarDesired(false)
        else
            ConsoleMenu:AnimatedHide(ConsoleMenuFrame.ActionBarFrame)
        end
        ConsoleMenu:AnimatedHide(ConsoleMenuFrame.CombatFrame)
        ConsoleMenu:AnimatedHide(PersonalResourceDisplayFrame)
    elseif context == "mount" then
        ApplyMountKeys(contextData)
        ConsoleMenu:UpdateKeysFrame()

        if context == contextData.lastContext then
            return
        end

        ConsoleMenu.Merchant.Hide()
        if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.SetBarDesired then
            ConsoleMenu.ActionBar.SetBarDesired(false)
        else
            ConsoleMenu:AnimatedHide(ConsoleMenuFrame.ActionBarFrame)
        end
        ConsoleMenu:AnimatedHide(ConsoleMenuFrame.CombatFrame)
        ConsoleMenu:AnimatedHide(PersonalResourceDisplayFrame)
    elseif context == "combat" or context == "precombat" then
        ApplyCombatKeys(context)
        ApplyStickOverrideKeys()
        ConsoleMenu:UpdateKeysFrame()
        ConsoleMenu:AnimatedShow(PersonalResourceDisplayFrame)

        if context == contextData.lastContext then
            return
        end

        if IsEncounterTimelineShown() then
            ConsoleMenu:PlayFadeOut(ObjectiveTrackerFrame)
            ConsoleMenu:AnimatedHide(Minimap)
        else
            ConsoleMenu:PlayFadeIn(ObjectiveTrackerFrame)
            ConsoleMenu:AnimatedShow(Minimap)
        end

        ConsoleMenu.Merchant.Hide()
        -- Кнопки и облако могли остаться скрытыми после исследования: сначала восстанавливаем раскладку.
        if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.UpdateModifierState then
            ConsoleMenu.ActionBar.UpdateModifierState()
        end
        if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.SetBarDesired then
            ConsoleMenu.ActionBar.SetBarDesired(true)
        else
            ConsoleMenu:AnimatedShow(ConsoleMenuFrame.ActionBarFrame)
        end
        ConsoleMenu:AnimatedShow(ConsoleMenuFrame.CombatFrame)
    elseif context == "housing" then
        ApplyHousingKeys(contextData)
        ConsoleMenu:UpdateKeysFrame()

        if context == contextData.lastContext then
            return
        end

        ConsoleMenu.Merchant.Hide()
        if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.SetBarDesired then
            ConsoleMenu.ActionBar.SetBarDesired(false)
        else
            ConsoleMenu:AnimatedHide(ConsoleMenuFrame.ActionBarFrame)
        end
        ConsoleMenu:AnimatedHide(ConsoleMenuFrame.CombatFrame)
        ConsoleMenu:AnimatedHide(PersonalResourceDisplayFrame)
        ConsoleMenu:PlayFadeOut(ObjectiveTrackerFrame)
        ConsoleMenu:AnimatedHide(Minimap)
    elseif context == "soul" then
        ConsoleMenu:UpdateKeysFrame()

        if context == contextData.lastContext then
            return
        end

        ConsoleMenu.Merchant.Hide()
        if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.SetBarDesired then
            ConsoleMenu.ActionBar.SetBarDesired(false)
        else
            ConsoleMenu:AnimatedHide(ConsoleMenuFrame.ActionBarFrame)
        end
        ConsoleMenu:AnimatedHide(ConsoleMenuFrame.CombatFrame)
        ConsoleMenu:AnimatedHide(PersonalResourceDisplayFrame)
        ConsoleMenu:PlayFadeOut(ObjectiveTrackerFrame)
        ConsoleMenu:AnimatedShow(Minimap)
    end

    -- При том же режиме функция уже завершилась выше, поэтому камера обновляется только при его смене.
    contextData.lastContext = context

    if ConsoleMenu.ApplyCameraZoom then
        ConsoleMenu:ApplyCameraZoom()
    end
end

-- Обновляет подсказки без смены страницы панели.
local function RefreshUI()
    ConsoleMenu:ApplyContextUIChanges()
end

-- Обновляет подсказки и страницу панели действий.
local function RefreshUIAndActionBar()
    ConsoleMenu:ApplyContextUIChanges()
    SwitchActionBarPage()
end

-- Обновляет признаки при входе в мир.
local function HandlePlayerEnteringWorld()
    UpdatePlayerAlive()
    UpdatePlayerInCombat()
    UpdatePlayerSoftEnemy()
    UpdatePlayerSoftFriend()
    UpdatePlayerTarget()
    UpdatePlayerIsInsideHouseOrPlot()
    RefreshUI()

    C_Timer.After(0.5, function()
        UpdatePlayerMount()
        UpdatePlayerVehicle()
        RefreshUIAndActionBar()
    end)
end

-- Регистрирует события и создаёт таблицу признаков персонажа.
function ConsoleMenu:InitializeContexts()
    local frame = ConsoleMenuFrame
    EnsureHandledInteractionTypes()

    frame:RegisterEvent("GAME_PAD_ACTIVE_CHANGED")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("ACTIONBAR_PAGE_CHANGED")

    frame:RegisterEvent("PLAYER_SOFT_ENEMY_CHANGED")
    frame:RegisterEvent("PLAYER_SOFT_FRIEND_CHANGED")
    frame:RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")

    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")

    frame:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
    ConsoleMenu:RegisterFrameEvent(frame, "PLAYER_IS_GLIDING_CHANGED")

    frame:RegisterEvent("PLAYER_LOSES_VEHICLE_DATA")
    frame:RegisterEvent("PLAYER_GAINS_VEHICLE_DATA")

    frame:RegisterEvent("PLAYER_DEAD")
    frame:RegisterEvent("PLAYER_ALIVE")
    frame:RegisterEvent("PLAYER_UNGHOST")

    frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
    frame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")

    frame:RegisterEvent("ACTIONBAR_UPDATE_USABLE")
    frame:RegisterEvent("SPELL_UPDATE_CHARGES")
    frame:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
    frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    frame:RegisterEvent("ACTIONBAR_UPDATE_STATE")
    frame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")

    ConsoleMenu:RegisterFrameEvent(frame, "HOUSE_EDITOR_MODE_CHANGED")
    ConsoleMenu:RegisterFrameEvent(frame, "HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED")
    ConsoleMenu:RegisterFrameEvent(frame, "HOUSING_DECOR_PRECISION_SUBMODE_CHANGED")
    ConsoleMenu:RegisterFrameEvent(frame, "HOUSING_EXPERT_MODE_SELECTED_TARGET_CHANGED")
    ConsoleMenu:RegisterFrameEvent(frame, "HOUSE_EDITOR_AVAILABILITY_CHANGED")
    ConsoleMenu:RegisterFrameEvent(frame, "HOUSE_INFO_UPDATED")
    ConsoleMenu:RegisterFrameEvent(frame, "CURRENT_HOUSE_INFO_RECIEVED")
    ConsoleMenu:RegisterFrameEvent(frame, "HOUSE_PLOT_ENTERED")
    ConsoleMenu:RegisterFrameEvent(frame, "HOUSE_PLOT_EXITED")

    frame:RegisterEvent("SPELL_CONFIRMATION_PROMPT")
    frame:RegisterEvent("SPELL_CONFIRMATION_TIMEOUT")
    ConsoleMenu:RegisterFrameEvent(frame, "ENCOUNTER_TIMELINE_STATE_UPDATED")
    ConsoleMenu:RegisterFrameEvent(frame, "PET_BATTLE_OPENING_START")
    ConsoleMenu:RegisterFrameEvent(frame, "PET_BATTLE_OPENING_DONE")
    ConsoleMenu:RegisterFrameEvent(frame, "PET_BATTLE_CLOSE")
    ConsoleMenu:RegisterFrameEvent(frame, "PET_BATTLE_OVER")
    ConsoleMenu:RegisterFrameEvent(frame, "UNIT_ENTERED_VEHICLE")
    ConsoleMenu:RegisterFrameEvent(frame, "UNIT_EXITED_VEHICLE")

    ConsoleMenuFrame.PlayerContext = {
        -- Жив ли персонаж, включая состояние призрака.
        alive = nil,

        -- Находится ли персонаж в бою.
        inCombat = nil,

        -- Подготовка к бою включена нажатием, а не наведением.
        manualPrecombat = false,

        -- Средство передвижения: 0 — нет, 1 — обычное, 2 — полёт на драконе.
        mount = nil,

        -- Находится ли персонаж в транспорте или на такси.
        vehicle = nil,

        -- Признаки выбранной цели.
        target = {},

        -- Признаки мягкого врага.
        softenemy = {},

        -- Признаки мягкого союзника.
        softfriend = {},

        -- Открытые окна интерфейса.
        window = {},

        -- Последний выбранный режим.
        lastContext = nil,

        -- Признаки дома и участка.
        housing = {},

        -- Строка опыта или статуса ещё занимает место полосы навигации.
        statusLineOccupies = false,
    }

    if hooksecurefunc then
        hooksecurefunc("StaticPopup_OnHide", function()
            local contextData = GetPlayerContextData()
            if contextData and contextData.window and contextData.window["staticpopup"] then
                ConsoleMenu:RemoveWindow("staticpopup")
                RefreshUI()
            end
        end)
    end

    frame:SetScript("OnEvent", function(_, event, ...)
        EnsureHandledInteractionTypes()

        if event == "GAME_PAD_ACTIVE_CHANGED" then
            ConsoleMenu:SetGamePadActive(...)
            RefreshUI()
        elseif event == "PLAYER_ENTERING_WORLD" then
            HandlePlayerEnteringWorld()
        elseif event == "PLAYER_SOFT_ENEMY_CHANGED" then
            UpdatePlayerSoftEnemy()
            RefreshUIAndActionBar()
        elseif event == "PLAYER_SOFT_FRIEND_CHANGED" then
            UpdatePlayerSoftFriend()
            RefreshUIAndActionBar()
        elseif event == "PLAYER_SOFT_INTERACT_CHANGED" then
            RefreshUI()
        elseif event == "PLAYER_TARGET_CHANGED" then
            UpdatePlayerTarget()
            RefreshUIAndActionBar()
        elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
            UpdatePlayerInCombat()
            RefreshUIAndActionBar()
        elseif event == "PLAYER_MOUNT_DISPLAY_CHANGED" then
            UpdatePlayerMount()
            UpdatePlayerVehicle()
            RefreshUI()
            C_Timer.After(0.5, function()
                UpdatePlayerMount()
                UpdatePlayerVehicle()
                RefreshUIAndActionBar()
            end)
        elseif event == "PLAYER_IS_GLIDING_CHANGED" then
            isGliding = ... and true or false
            RefreshUI()
        elseif event == "PLAYER_LOSES_VEHICLE_DATA" or event == "PLAYER_GAINS_VEHICLE_DATA" then
            local unitTarget = ...
            if unitTarget == "player" then
                UpdatePlayerVehicle()
                RefreshUIAndActionBar()
            end
        elseif event == "UNIT_ENTERED_VEHICLE" or event == "UNIT_EXITED_VEHICLE" then
            local unitTarget = ...
            if unitTarget == "player" then
                UpdatePlayerVehicle()
                RefreshUI()
            end
        elseif event == "PET_BATTLE_OPENING_START"
            or event == "PET_BATTLE_OPENING_DONE"
            or event == "PET_BATTLE_CLOSE"
            or event == "PET_BATTLE_OVER"
        then
            RefreshUI()
        elseif event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
            UpdatePlayerAlive()
            RefreshUIAndActionBar()
        elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
            local shownType = ...
            local types = Enum and Enum.PlayerInteractionType
            local taxiType = types and (types.TaxiNode or types.Taxi)
            if taxiType and shownType == taxiType then
                if types.Gossip then
                    ConsoleMenu:RemoveWindow(types.Gossip)
                end
                RefreshUI()
                return
            end
            if handledInteractionTypes and handledInteractionTypes[shownType] then
                ConsoleMenu:AddWindow(shownType)
                RefreshUI()
            end
        elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
            local interactionType = ...
            if handledInteractionTypes and handledInteractionTypes[interactionType] then
                ConsoleMenu:RemoveWindow(interactionType)
                RefreshUI()
            end
        elseif event == "HOUSE_EDITOR_MODE_CHANGED"
            or event == "HOUSING_BASIC_MODE_SELECTED_TARGET_CHANGED"
            or event == "HOUSING_DECOR_PRECISION_SUBMODE_CHANGED"
            or event == "HOUSING_EXPERT_MODE_SELECTED_TARGET_CHANGED"
            or event == "HOUSE_EDITOR_AVAILABILITY_CHANGED"
            or event == "HOUSE_INFO_UPDATED"
            or event == "CURRENT_HOUSE_INFO_RECIEVED"
            or event == "HOUSE_PLOT_ENTERED"
            or event == "HOUSE_PLOT_EXITED"
        then
            UpdatePlayerIsInsideHouseOrPlot()
            RefreshUIAndActionBar()
        elseif event == "SPELL_CONFIRMATION_PROMPT" then
            ConsoleMenu:AddWindow("staticpopup")
            RefreshUI()
        elseif event == "SPELL_CONFIRMATION_TIMEOUT" then
            ConsoleMenu:RemoveWindow("staticpopup")
            RefreshUI()
        elseif event == "ACTIONBAR_PAGE_CHANGED" then
            RefreshUI()
        elseif event == "ACTIONBAR_UPDATE_USABLE"
            or event == "SPELL_UPDATE_CHARGES"
            or event == "ACTIONBAR_UPDATE_COOLDOWN"
            or event == "SPELL_UPDATE_COOLDOWN"
            or event == "ACTIONBAR_UPDATE_STATE"
            or event == "ACTIONBAR_SLOT_CHANGED"
        then
            RefreshUI()
        elseif event == "ENCOUNTER_TIMELINE_STATE_UPDATED" then
            local contextData = GetPlayerContextData()
            if contextData then
                contextData.lastContext = nil
            end
            RefreshUI()
        end
    end)
end

-- Команда макроса «К бою»: включает подготовку к бою или выключает её до начала боя.
SLASH_CONSOLEMENUPRECOMBAT1 = "/cmprecombat"
SlashCmdList["CONSOLEMENUPRECOMBAT"] = function()
    ConsoleMenu:ToggleManualPrecombat()
end
