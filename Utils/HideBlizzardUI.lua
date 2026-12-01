local ConsoleMenu = _G.ConsoleMenu

-- Скрытая рамка: стандартная панель заклинаний переезжает сюда и больше не показывается.
local actionBarHider
-- Ждёт конца боя, потому что пересадку защищённой панели нельзя делать в бою.
local actionBarHideWaiter

-- Прячет панель через её собственное базовое скрытие и уносит с экрана.
local function HideActionBarFrame(frame)
    if not frame then
        return
    end
    if not actionBarHider then
        actionBarHider = CreateFrame("Frame")
        actionBarHider:Hide()
    end
    if frame.HideBase then
        frame:HideBase()
    else
        frame:Hide()
    end
    frame:SetParent(actionBarHider)
end

-- Прячет стандартную панель заклинаний целиком, не трогая её кнопки.
local function DisableActionBar()
    if InCombatLockdown and InCombatLockdown() then
        if not actionBarHideWaiter then
            actionBarHideWaiter = CreateFrame("Frame")
            actionBarHideWaiter:SetScript("OnEvent", function(self)
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                DisableActionBar()
            end)
        end
        actionBarHideWaiter:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end

    HideActionBarFrame(MainActionBar)
    HideActionBarFrame(MainMenuBar)

    -- Скрытая стандартная панель больше не сообщает о дальности. Для своей панели проверку включаем снова.
    if ConsoleMenu.ActionBar and ConsoleMenu.ActionBar.EnableAllRangeChecks then
        RunNextFrame(ConsoleMenu.ActionBar.EnableAllRangeChecks)
    end
end

local function DisableStatusTrackingBarManager()
    StatusTrackingBarManager:Hide()
    RegisterStateDriver(StatusTrackingBarManager, "visibility", "hide")
    StatusTrackingBarManager:UnregisterAllEvents()
end

-- Скрывает панель действий питомца (PetActionBar)
local function DisablePetActionBar()
    PetActionBar:SetAlpha(0)
    RegisterStateDriver(PetActionBar, "visibility", "hide")

    for i = 1, 10 do
        if not _G['PetActionBarButtonContainer' .. i] then return end
        _G['PetActionBarButtonContainer' .. i]:Hide()
        _G['PetActionBarButtonContainer' .. i]:UnregisterAllEvents()
        _G['PetActionBarButtonContainer' .. i]:SetAttribute('statehidden', true)
    end

    RegisterStateDriver(MainStatusTrackingBarContainer, "visibility", "hide")

end

-- Скрывает трекер заданий (ObjectiveTrackerFrame)
local function HideObjectiveTrackerFrame()
    ObjectiveTrackerFrame:Hide()
    ObjectiveTrackerFrame:SetAlpha(0)
end

-- Скрывает фрейм цели (TargetFrame)
local function DisableTargetFrame()
    TargetFrame:Hide()
    TargetFrame:SetAlpha(0.0)
    RegisterStateDriver(TargetFrame, "visibility", "hide")
end

-- Отключает фрейм игрока (PlayerFrame)
local function DisablePlayerFrame()
    if not PlayerFrame then
        return
    end
    PlayerFrame:Hide()
    PlayerFrame:SetAlpha(0.0)
    PlayerFrame:UnregisterAllEvents()
    RegisterStateDriver(PlayerFrame, "visibility", "hide")
end

-- Скрывает фрейм игрока (PlayerFrame)
function ConsoleMenu:HidePlayerFrame()
    if PlayerFrame then
        PlayerFrame:SetAlpha(0.0)
    end
end

-- Показывает фрейм игрока (PlayerFrame)
function ConsoleMenu:ShowPlayerFrame()
    if PlayerFrame then
        PlayerFrame:SetAlpha(1.0)
    end
end

-- Отключает полосу заклинаний игрока (PlayerCastingBarFrame)
local function DisablePlayerCastingBarFrame()
    PlayerCastingBarFrame:Hide()
    RegisterStateDriver(PlayerCastingBarFrame, "visibility", "hide")
    PlayerCastingBarFrame:UnregisterAllEvents()
end

-- Скрывает кнопку сводки (ExpansionLandingPageMinimapButton) на миникарте
local function DisableExpansionLandingPageMinimapButton()
    ExpansionLandingPageMinimapButton:Hide()
    RegisterStateDriver(ExpansionLandingPageMinimapButton, "visibility", "hide")
end

-- Скрывает кнопку часов (TimeManagerClockButton)
function ConsoleMenu:DisableTimeManagerClockButton()
    if TimeManagerClockButton then
        TimeManagerClockButton:Hide()
        RegisterStateDriver(TimeManagerClockButton, "visibility", "hide")
        TimeManagerClockButton:UnregisterAllEvents()
        TimeManagerClockButton:SetAlpha(0.0)
    end
end

-- Убирает координаты игрока под миникартой
local function HideMinimapPlayerCoords()
    SetCVar("minimapShowPlayerCoords", "0")
end

-- Скрывает рамку, если она есть в этом клиенте, и не даёт показать её снова.
local function HideFrame(frame)
    if not frame then
        return
    end
    frame:Hide()
    RegisterStateDriver(frame, "visibility", "hide")
end

-- Скрывает кластер миникарты (MinimapCluster)
local function DisableMinimapCluster()
    HideFrame(UIWidgetBelowMinimapContainerFrame)

    local indicator = MinimapCluster and MinimapCluster.IndicatorFrame
    HideFrame(indicator and indicator.MailFrame)
    HideFrame(MinimapCluster and MinimapCluster.Tracking)
    HideFrame(MinimapCluster and MinimapCluster.InstanceDifficulty)
    HideFrame(GameTimeFrame)
    HideFrame(MinimapCluster and MinimapCluster.ZoneTextButton)
    HideFrame(MinimapCluster and MinimapCluster.BorderTop)

    if AddonCompartmentFrame then
        HideFrame(AddonCompartmentFrame)
        AddonCompartmentFrame:UnregisterAllEvents()
    end
end

-- Скрывает миникарту и связанные элементы (Minimap, GameTimeFrame, BuffFrame, DebuffFrame и т.д.)
local function DisableMinimap()
    Minimap:SetAlpha(0.0)
    Minimap:SetScale(0.00001)

    DisableMinimapCluster()
end

-- Скрывает фрейм баффов (BuffFrame)
local function HideBuffFrame()
    BuffFrame:Hide()
    RegisterStateDriver(BuffFrame, "visibility", "hide")
end

-- Скрывает фрейм дебаффов (DebuffFrame)
local function HideDebuffFrame()
    DebuffFrame:Hide()
    RegisterStateDriver(DebuffFrame, "visibility", "hide")
end

-- Скрывает меню (MicroMenu)
local function DisableMicroMenu()
    MicroMenu:Hide()
    RegisterStateDriver(MicroMenu, "visibility", "hide")
    
    -- Скрываем QueueStatusButton если groupFinderFrameStyle == 2
    if ConsoleMenuDB and ConsoleMenuDB.groupFinderFrameStyle == 2 then
        if QueueStatusButton then
            QueueStatusButton:Hide()
            QueueStatusButton:SetAlpha(0.0)
            RegisterStateDriver(QueueStatusButton, "visibility", "hide")
            QueueStatusButton:UnregisterAllEvents()
        end
    end
end

-- Скрывает панель сумок (BagsBar)
local function HideBagsBagsBar()
    BagsBar:Hide()
    RegisterStateDriver(BagsBar, "visibility", "hide")
end

-- Скрывает фрейм текста зоны (ZoneTextFrame и SubZoneTextFrame)
local function DisableZoneTextFrame()
    ZoneTextFrame:Hide()
    ZoneTextFrame:SetAlpha(0.0)
    ZoneTextFrame:UnregisterAllEvents()
    RegisterStateDriver(ZoneTextFrame, "visibility", "hide")
    SubZoneTextFrame:Hide()
    SubZoneTextFrame:SetAlpha(0.0)
    RegisterStateDriver(SubZoneTextFrame, "visibility", "hide")
    SubZoneTextFrame:UnregisterAllEvents()
end

-- Скрывает панель стоек (StanceBar)
local function HideStanceBar()
    StanceBar:Hide()
    RegisterStateDriver(StanceBar, "visibility", "hide")
end

-- Скрывает фрейм группы (CompactPartyFrame)
local function HideCompactPartyFrame()
    if not CompactPartyFrame then
        return
    end
    CompactPartyFrame:Hide()
    CompactPartyFrame:SetAlpha(0.0)
    RegisterStateDriver(CompactPartyFrame, "visibility", "hide")
end

-- Скрывает фрейм рейда (CompactRaidFrameContainer)
local function HideCompactRaidFrame()
    if not CompactRaidFrameContainer then
        return
    end
    CompactRaidFrameContainer:Hide()
    CompactRaidFrameContainer:SetAlpha(0.0)
    RegisterStateDriver(CompactRaidFrameContainer, "visibility", "hide")
end

-- Скрывает фрейм предупреждений (AlertFrame)
local function DisableAlertFrame()
    AlertFrame:Hide()
    RegisterStateDriver(AlertFrame, "visibility", "hide")
    AlertFrame:UnregisterAllEvents()
end

-- Скрывает фрейм ошибок UI (UIErrorsFrame)
local function DisableUIErrorsFrame()
    UIErrorsFrame:Hide()
    RegisterStateDriver(UIErrorsFrame, "visibility", "hide")
    UIErrorsFrame:UnregisterAllEvents()
end

-- Скрывает баннер трекера заданий (ObjectiveTrackerTopBannerFrame)
function ConsoleMenu:DisableObjectiveTrackerTopBannerFrame()
    ObjectiveTrackerTopBannerFrame:Hide()
    ObjectiveTrackerTopBannerFrame:SetAlpha(0.0)
    ObjectiveTrackerTopBannerFrame:UnregisterAllEvents()
end

-- Скрывает фрейм говорящей головы (TalkingHeadFrame)
function ConsoleMenu:HideTalkingHeadFrame()
    if TalkingHeadFrame then
        TalkingHeadFrame:Hide()
    end
end

-- Скрывает фрейм лута (LootFrame)
local function DisableLootFrame()
    SetCVar("autoLootDefault", 1)
    LootFrame:Hide()
    LootFrame:UnregisterAllEvents()
end

-- Скрывает фрейм способностей зоны (ZoneAbilityFrame)
local function DisableZoneAbilityFrame()
    if ZoneAbilityFrame then
        ZoneAbilityFrame:Hide()
        RegisterStateDriver(ZoneAbilityFrame, "visibility", "hide")
        ZoneAbilityFrame:UnregisterAllEvents()
    end
end

-- Скрывает контейнер фреймов боссов (BossTargetFrameContainer)
local function DisableBossTargetFrameContainer()
    if BossTargetFrameContainer then
        BossTargetFrameContainer:Hide()
        RegisterStateDriver(BossTargetFrameContainer, "visibility", "hide")
        BossTargetFrameContainer:UnregisterAllEvents()
    end
end

local function DisableSpellActivationOverlay()
    SpellActivationOverlayFrame:Hide()
    RegisterStateDriver(SpellActivationOverlayFrame, "visibility", "hide")
    SpellActivationOverlayFrame:UnregisterAllEvents()
end

local function DisableMerchantFrame()
    if MerchantFrame then
        MerchantFrame:SetAlpha(0)
    end

    if type(OpenAllBags) ~= "function" then
        return
    end

    originalOpenAllBags = OpenAllBags
    OpenAllBags = function(frame, forceUpdate)
        if frame and frame.GetName and frame:GetName() == "MerchantFrame" then
            return
        end
        return originalOpenAllBags(frame, forceUpdate)
    end
end


-- Основная функция, которая управляет отображением всех элементов UI Blizzard (1 = "Показать", 2 = "Скрыть")
function ConsoleMenu:HideBlizzardUI()
    HideMinimapPlayerCoords()

    -- Регистрируем события только если соответствующие настройки установлены на скрытие (2)
    if ConsoleMenuDB.hideTalkingHeadFrame == 2 then
        ConsoleMenu:RegisterEvent("TALKINGHEAD_REQUESTED", "HideTalkingHeadFrame")
    else
        ConsoleMenu:UnregisterEvent("TALKINGHEAD_REQUESTED")
    end
    
    if ConsoleMenuDB.hideObjectiveTrackerTopBannerFrame == 2 then
        ConsoleMenu:RegisterEvent("QUEST_LOG_UPDATE", "DisableObjectiveTrackerTopBannerFrame")
    else
        ConsoleMenu:UnregisterEvent("QUEST_LOG_UPDATE")
    end

    -- Применяем функции скрытия только если значение настройки равно 2 (скрыть)
    if ConsoleMenuDB.lootFrameStyle == 2 then
        DisableLootFrame()
    end

    if ConsoleMenuDB.statusTrackingBarManagerStyle == 2 then
        DisableStatusTrackingBarManager()
    end
    
    if ConsoleMenuDB.errorsFrameStyle == 2 then
        DisableUIErrorsFrame()
    end
    
    if ConsoleMenuDB.alertFrameStyle == 2 then
        DisableAlertFrame()
    end
    
    if ConsoleMenuDB.hideCompactPartyFrame == 2 then
        HideCompactPartyFrame()
    end
    
    if ConsoleMenuDB.hideCompactRaidFrame == 2 then
        HideCompactRaidFrame()
    end
    
    if ConsoleMenuDB.hideStanceBar == 2 then
        HideStanceBar()
    end
    
    if ConsoleMenuDB.zoneTextFrameStyle == 2 then
        DisableZoneTextFrame()
    end
    
    if ConsoleMenuDB.hideBagsBarsBar == 2 then
        HideBagsBagsBar()
    end
    
    if ConsoleMenuDB.hideMicroMenu == 2 then
        DisableMicroMenu()
    end
    
    if ConsoleMenuDB.hideMinimap == 2 then
        DisableMinimap()
    end
    
    if ConsoleMenuDB.hideExpansionLandingPageMinimapButton == 2 then
        DisableExpansionLandingPageMinimapButton()
    end

    if ConsoleMenuDB.hideMinimapCluster == 2 then
        DisableMinimapCluster()
    end
    
    if ConsoleMenuDB.hidePlayerCastingBarFrame == 2 then
        DisablePlayerCastingBarFrame()
    end
    
    if ConsoleMenuDB.hidePlayerFrame == 2 then
        DisablePlayerFrame()
    end
    
    if ConsoleMenuDB.hideTargetFrame == 2 then
        DisableTargetFrame()
    end
    
    if ConsoleMenuDB.hidePetActionBar == 2 then
        DisablePetActionBar()
    end
    
    if ConsoleMenuDB.actionBarStyle == 2 then
        DisableActionBar()
    end
    
    if ConsoleMenuDB.hideObjectiveTracker == 2 then
        HideObjectiveTrackerFrame()
    end
    
    if ConsoleMenuDB.hideBuffFrame == 2 then
        HideBuffFrame()
    end
    
    if ConsoleMenuDB.hideDebuffFrame == 2 then
        HideDebuffFrame()
    end
    
    if ConsoleMenuDB.hideZoneAbilityFrame == 2 then
        DisableZoneAbilityFrame()
    end
    
    if ConsoleMenuDB.hideBossTargetFrameContainer == 2 then
        DisableBossTargetFrameContainer()
    end

    if ConsoleMenuDB.hideSpellActivationOverlay == 2 then
        DisableSpellActivationOverlay()
    end

    if PartyFrame then
        ConsoleMenu:InitFadeAnimations(PartyFrame, 0.2)
    end
    if CompactRaidFrameContainer then
        ConsoleMenu:InitFadeAnimations(CompactRaidFrameContainer, 0.2)
    end
    if Minimap then
        ConsoleMenu:InitFadeAnimations(Minimap, 0.2)
    end
    if PersonalResourceDisplayFrame then
        ConsoleMenu:InitFadeAnimations(PersonalResourceDisplayFrame, 0.1)
    end
    if ConsoleMenuDB.merchantWindowStyle ~= 2 then
        DisableMerchantFrame()
    end
    if PlayerFrame then
        DisablePlayerFrame()
    end

end