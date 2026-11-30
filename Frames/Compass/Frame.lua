-- Frame.lua
-- Создание полосы, события, показ и цикл обновления.

local ConsoleMenu = _G.ConsoleMenu
local Compass = ConsoleMenu.Compass

-- События, по которым пересобираются точки карты.
local EVENTS = {
    "PLAYER_ENTERING_WORLD",
    "ZONE_CHANGED",
    "ZONE_CHANGED_INDOORS",
    "ZONE_CHANGED_NEW_AREA",
    "AREA_POIS_UPDATED",
    "USER_WAYPOINT_UPDATED",
    "VIGNETTES_UPDATED",
    "VIGNETTE_MINIMAP_UPDATED",
    "QUEST_LOG_UPDATE",
    "QUEST_WATCH_LIST_CHANGED",
    "QUEST_POI_UPDATE",
    "QUEST_DATA_LOAD_RESULT",
    "SUPER_TRACKING_CHANGED",
    "WORLD_QUEST_COMPLETED_BY_SPELL",
    "TAXI_NODE_STATUS_CHANGED",
    "UI_SCALE_CHANGED",
    "DISPLAY_SIZE_CHANGED",
    "DYNAMIC_GOSSIP_POI_UPDATED",
    "SPELLS_CHANGED",
    "RESEARCH_ARTIFACT_DIG_SITE_UPDATED",
    "ARTIFACT_DIGSITE_COMPLETE",
    "CONTENT_TRACKING_UPDATE",
    "CONTENT_TRACKING_LIST_UPDATE",
    "CONTENT_TRACKING_IS_ENABLED_UPDATE",
    "TRACKABLE_INFO_UPDATE",
    "TRACKING_TARGET_INFO_UPDATE",
    "QUESTLINE_UPDATE",
    "MINIMAP_UPDATE_TRACKING",
    "QUEST_ACCEPTED",
    "QUEST_TURNED_IN",
    "QUEST_REMOVED",
    "PLAYER_DEAD",
    "PLAYER_ALIVE",
    "PLAYER_UNGHOST",
    "CORPSE_IN_RANGE",
    "CORPSE_OUT_OF_RANGE",
    "CEMETERY_PREFERENCE_UPDATED",
    "REQUEST_CEMETERY_LIST_RESPONSE",
    "GROUP_ROSTER_UPDATE",
    "PVP_VEHICLE_INFO_UPDATED",
    "ARENA_OPPONENT_UPDATE",
    "SUPER_TRACKING_PATH_UPDATED",
    "PLAYER_DIFFICULTY_CHANGED",
    "PARTY_LEADER_CHANGED",
    "MODIFIER_STATE_CHANGED",
    "CVAR_UPDATE",
    "NAVIGATION_FRAME_CREATED",
    "NAVIGATION_FRAME_DESTROYED",
}

-- Смещает полосу вниз при включённом вырезе экрана.
local function DefaultOffsetY()
    local C = Compass.Constants
    local offset = C.DEFAULT_Y
    if ConsoleMenuDB and ConsoleMenuDB.enableMacBook == 1 then
        offset = offset - C.MACBOOK_OFFSET
    end
    return offset
end

-- Вешает проявление и скрытие на контейнер верхних виджетов.
local function PrepareTopWidget(frame, duration)
    if frame.compassHideHooked then
        return
    end
    frame.compassHideHooked = true
    frame.compassSuppressed = false
    frame.compassWasShown = false
    ConsoleMenu:InitFadeAnimations(frame, duration)
    frame:HookScript("OnShow", function()
        if not frame.compassSuppressed then
            return
        end
        frame.compassWasShown = true
        if frame.fadeOut and frame.fadeOut:IsPlaying() then
            return
        end
        frame:SetAlpha(0)
        frame:Hide()
    end)
end

-- Возвращает истину, пока рамка полосы проявляется.
function Compass:IsFadeInPlaying()
    local fadeIn = self.frame and self.frame.fadeIn
    return fadeIn and fadeIn:IsPlaying() and true or false
end

-- После проявления рамки возвращает прозрачность дочерних элементов.
local function RestoreAfterFadeIn(self)
    local fadeIn = self.frame and self.frame.fadeIn
    if fadeIn then
        fadeIn:SetScript("OnFinished", nil)
    end
    self.snapArrivalOnShow = false
    self:RestoreViewAlpha()
end

-- Исполняет уже принятое решение о показе полосы. При сбросе стирает точки, чтобы собрать их заново.
function Compass:ApplyVisibility(hidden, resetMarkers)
    if not self.frame then
        return
    end

    hidden = hidden and true or false
    resetMarkers = hidden and resetMarkers and true or false
    if self.appliedHidden == hidden and self.appliedReset == resetMarkers then
        local fadeOutPlaying = self.frame.fadeOut and self.frame.fadeOut:IsPlaying()
        if hidden then
            -- Пока рамка ещё видна и исчезновение не идёт, решение нужно выполнить снова.
            if not self.frame:IsShown() or fadeOutPlaying then
                return
            end
        elseif self.frame:IsShown() and self.updating and not fadeOutPlaying then
            return
        end
    end

    self.appliedHidden = hidden
    self.appliedReset = resetMarkers
    if hidden then
        if self.updating then
            self.events:SetScript("OnUpdate", nil)
            self.updating = false
        end
        if self.frame.fadeIn then
            self.frame.fadeIn:SetScript("OnFinished", nil)
        end
        self.snapArrivalOnShow = false
        -- Полный сброс не оставляет прежний вид: иначе после возвращения полоса вспыхнет старыми точками.
        if resetMarkers then
            self:ClearMarkers()
            self.navigationTarget = nil
            self:InitializeDiscovery()
            wipe(self.markers)
            wipe(self.bearings)
        else
            -- Обводка названий не гаснет вместе с полосой, поэтому подписи снимаем сразу.
            self:HideAllNearbyLabels()
            -- Значки, которые уже уходили, прячем сразу: иначе после боя они доиграют исчезновение.
            self:SettleMarkersForHide()
        end
        self:RefreshDifficultyControls()
        ConsoleMenu:AnimatedHide(self.frame)
        if resetMarkers then
            if self.frame.fadeOut then
                self.frame.fadeOut:Stop()
                self.frame.fadeOut:SetScript("OnFinished", nil)
            end
            self.frame:Hide()
        end
        return
    end

    local fadeOutPlaying = self.frame.fadeOut and self.frame.fadeOut:IsPlaying()
    local alreadyVisible = self.frame:IsShown() and self.updating and not fadeOutPlaying
    if alreadyVisible then
        return
    end
    -- Пока рамка проявляется, режим «поблизости» ставим сразу, без перехода с обычной полосы.
    self.snapArrivalOnShow = true
    if #self.markers == 0 then
        self.discoveryDirty = true
    else
        self:RefreshRange()
        self:RefreshBearings()
        self:SnapArrivalMode()
    end
    ConsoleMenu:AnimatedShow(self.frame)
    self.sortElapsed = 0
    self.renderDirty = true
    self.selectionDirty = true
    self.markerSlotsDirty = true
    self.headingsDirty = true
    -- Значки проявятся вместе с полосой или отдельно, если сбор точек задержится.
    self.markerFadeIn = true
    local fadeIn = self.frame.fadeIn
    if fadeIn and fadeIn:IsPlaying() then
        fadeIn:SetScript("OnFinished", function()
            RestoreAfterFadeIn(self)
        end)
    else
        RestoreAfterFadeIn(self)
    end
    if not self.updating then
        self.events:SetScript("OnUpdate", function(_, elapsed)
            self:OnUpdate(elapsed)
        end)
        self.updating = true
    end
end

-- Истина, пока под полосой видна подпись с расстоянием, «поблизости» или всплывающая подпись Alt.
function Compass:CaptionCoversTopWidget()
    if not self.frame or not self.frame:IsVisible() then
        return false
    end
    if self.detailShown then
        return true
    end
    local detail = self.detailFrame
    if detail and detail:IsShown() then
        return true
    end
    local peek = self.compassPeek
    if peek and peek.shown then
        return true
    end
    if self.nearbyReflowPhase then
        return true
    end
    if (self.arrivalBlend or 0) > 0 and self.arrivalMarkers and #self.arrivalMarkers > 0 then
        return true
    end
    local slots = self.markerSlots
    if slots then
        for index = 1, #slots do
            local button = slots[index]
            if button.labelShown then
                return true
            end
            local labelFrame = button.labelFrame
            if labelFrame and labelFrame:IsShown() then
                return true
            end
        end
    end
    return false
end

-- Скрывает или возвращает верхние виджеты вслед за подписью компаса.
function Compass:RefreshTopCenterWidget()
    local frame = UIWidgetTopCenterContainerFrame
    if not frame then
        return
    end
    PrepareTopWidget(frame, self.Constants.LABEL_FADE_DURATION)
    local hidden = self:CaptionCoversTopWidget()
    if hidden == frame.compassSuppressed then
        return
    end
    frame.compassSuppressed = hidden
    if hidden then
        frame.compassWasShown = frame:IsShown()
        if frame.compassWasShown then
            ConsoleMenu:AnimatedHide(frame)
        end
        return
    end
    local restore = frame.compassWasShown
    frame.compassWasShown = false
    if restore then
        ConsoleMenu:AnimatedShow(frame)
    end
end

-- Обрабатывает кадр: сбор точек, азимуты и отрисовка.
function Compass:OnUpdate(elapsed)
    if not self.frame:IsVisible() then
        self:HidePeek()
        self:RefreshTopCenterWidget()
        return
    end
    self.discoveryClock = self.discoveryClock + elapsed
    self.markerClock = self.markerClock + elapsed
    self.sortElapsed = self.sortElapsed + elapsed
    if
        self.discoveryDirty
        or self.waypointDirty
        or self.discoveryJob
        or self.discoveryPending
        or self.discoveryClock >= self.discoveryNext
    then
        self:DiscoverMarkers()
    end
    self:RefreshNavigationHide()
    self:RefreshRange()
    self:RefreshBearings()
    local facing = self:GetFacing()
    local geometryReady = self:LayoutArtwork()
    if
        geometryReady
        and (
            self.renderDirty
            or self.markerRevealPending
            or self.markerSmoothPending
            or self.arrivalBlendPending
            or self.nearbyMotionPending
            or self.detailAnimPending
            or self:HasLabelFadePending()
            or self.renderFacing ~= facing
        )
    then
        self:Render(facing, true, elapsed)
    end
    self:RefreshTopCenterWidget()
end

-- Обрабатывает игровые события полосы.
function Compass:OnEvent(event, payload)
    if event == "PLAYER_DIFFICULTY_CHANGED" or event == "PARTY_LEADER_CHANGED" then
        self.renderDirty = true
        self:RefreshDifficultyControls()
        return
    end
    if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
        self.renderDirty = true
        self:RefreshDifficultyControls()
    end
    if event == "MODIFIER_STATE_CHANGED" then
        if payload == "LALT" or payload == "RALT" then
            self:RefreshPeekModifier()
        end
        return
    end
    if event == "NAVIGATION_FRAME_CREATED" or event == "NAVIGATION_FRAME_DESTROYED" then
        self:RefreshNavigationHide(true)
        return
    end
    if event == "CVAR_UPDATE" then
        self:RefreshNavigationHide(payload == "showInGameNavigation")
        self:RefreshMapSwitches(payload)
        return
    end
    if event == "QUESTLINE_UPDATE" and Compass.Readable(payload) == true then
        self.compassOfferRequestRequired = true
    elseif event == "USER_WAYPOINT_UPDATED" then
        self.dismissedNavigationKey = nil
    elseif event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" then
        self.dismissedNavigationKey = nil
    end
    -- Сдача и отмена сразу снимают значок, повторное принятие снова его разрешает.
    if event == "QUEST_ACCEPTED" then
        self:ForgetRetiredQuest(payload)
    elseif event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" or event == "WORLD_QUEST_COMPLETED_BY_SPELL" then
        self:RememberRetiredQuest(payload)
    end
    if event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED" then
        self.headingsDirty = true
        self.renderDirty = true
        self:LayoutArtwork()
    else
        self:InvalidateSource(event)
    end
end

-- Создаёт полосу навигации и запускает её.
function ConsoleMenu:SetCompassFrame()
    if ConsoleMenuDB.hideMinimap ~= 2 then
        return
    end
    if not Compass.difficultyHooks then
        Compass.difficultyHooks = true
        local applyContext = ConsoleMenu.ApplyContextUIChanges
        if applyContext then
            -- После пересборки подсказок строка сложности возвращается на место.
            function ConsoleMenu:ApplyContextUIChanges(...)
                applyContext(self, ...)
                Compass:RefreshDifficultyControls(true)
            end
        end
        local setGamePad = ConsoleMenu.SetGamePadActive
        if setGamePad then
            function ConsoleMenu:SetGamePadActive(active)
                setGamePad(self, active)
                if Compass.frame then
                    Compass:RefreshDifficultyControls()
                end
            end
        end
    end
    if Compass.frame then
        return
    end
    local C = Compass.Constants
    Compass:InitLocale()
    Compass:InitPixel()
    Compass.markers, Compass.bearings = {}, {}
    Compass.selectionKeys = {}
    Compass.arrivalMarkers, Compass.arrivalKeys, Compass.arrivalLeaving, Compass.nearbyFading = {}, {}, {}, {}
    Compass.nearbyLiveKeys = {}
    Compass.hideNavigationOnBar = false
    Compass.arrivalBlend, Compass.arrivalEase, Compass.arrivalBlendPending, Compass.arrivalFanReveal = 0, 0, false, false
    Compass.arrivalBlendFrom, Compass.arrivalBlendGoal, Compass.arrivalBlendElapsed = 0, 0, 0
    Compass.viewAngle = C.VIEW_ANGLE
    Compass.range = C.RANGE_WALK
    Compass:InitializeDiscovery()
    Compass:RefreshRange()

    local parent = ConsoleMenuFrame
    local frame = CreateFrame("Frame", "CompassFrame", parent)
    frame:SetSize(C.WIDTH, C.HEIGHT)
    frame:SetFrameStrata("MEDIUM")
    frame:SetFrameLevel(parent:GetFrameLevel() + 1)
    frame:SetClampedToScreen(true)
    frame:SetClipsChildren(false)
    frame:SetPoint("TOP", parent, "TOP", 0, DefaultOffsetY())
    frame:EnableMouse(false)
    frame:Hide()
    ConsoleMenuFrame.CompassFrame = frame
    Compass.frame = frame
    ConsoleMenu:InitFadeAnimations(frame, 0.2)

    Compass:CreateView()
    Compass:StyleView()

    frame:SetScript("OnHide", function()
        Compass:HidePeek()
        Compass:HideDetail(true)
        Compass:HideAllNearbyLabels()
        Compass:SetLabelShadowShown(false, true)
        Compass:RefreshDifficultyControls()
        Compass:RefreshTopCenterWidget()
    end)
    frame:SetScript("OnShow", function()
        -- Повторный показ не отменяет уже принятое скрытие.
        if Compass.appliedHidden then
            frame:Hide()
            return
        end
        Compass:RefreshPeekModifier()
        Compass.renderDirty = true
    end)
    frame:SetScript("OnSizeChanged", function()
        Compass:LayoutArtwork()
    end)

    local events = CreateFrame("Frame")
    Compass.events = events
    for _, eventName in ipairs(EVENTS) do
        ConsoleMenu:RegisterFrameEvent(events, eventName)
    end
    if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid("UNIT_PHASE") then
        -- Событие фазы привязано к персонажу и есть не в каждом клиенте.
        events:RegisterUnitEvent("UNIT_PHASE", "player")
    end
    events:SetScript("OnEvent", function(_, event, payload)
        Compass:OnEvent(event, payload)
    end)

    -- Рамка создана скрытой. Здесь обновляется только она, без запоминания смены режима.
    if ConsoleMenu.RefreshCompassVisibility then
        ConsoleMenu:RefreshCompassVisibility()
    end
end
