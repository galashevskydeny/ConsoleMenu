-- Utils.lua
-- Безопасное чтение скрытых значений карты и сбор записи точки.

local ConsoleMenu = _G.ConsoleMenu
local Compass = ConsoleMenu.Compass

-- Проверяет, скрыто ли значение клиентом.
function Compass.IsSecret(value)
    return issecretvalue and issecretvalue(value) or false
end

-- Возвращает значение, если его можно читать.
function Compass.Readable(value)
    if not Compass.IsSecret(value) then
        return value
    end
end

-- Сообщает, включён ли показ на карте. Если игра не отдаёт значение, показ остаётся включённым.
function Compass.MapSwitchEnabled(name)
    if type(name) ~= "string" then
        return true
    end
    local getter = C_CVar and C_CVar.GetCVarBool or GetCVarBool
    if type(getter) ~= "function" then
        return true
    end
    local ok, value = pcall(getter, name)
    value = Compass.Readable(value)
    if not ok or type(value) ~= "boolean" then
        return true
    end
    return value
end

-- Возвращает конечное число или ничего.
function Compass.Number(value)
    value = Compass.Readable(value)
    if type(value) == "number" and value == value and math.abs(value) < math.huge then
        return value
    end
end

-- Читает пару координат из таблицы положения.
function Compass.ReadPosition(position)
    position = Compass.Readable(position)
    if type(position) == "table" then
        return Compass.Number(position.x), Compass.Number(position.y)
    end
end

-- Проверяет, что координаты лежат на карте.
function Compass.IsMapPosition(position)
    local x, y = Compass.ReadPosition(position)
    return x ~= nil and y ~= nil and x >= 0 and x <= 1 and y >= 0 and y <= 1
end

-- Проверяет, включена ли стандартная навигация игры.
function Compass:IsGameNavigationEnabled()
    return self.Readable(C_CVar.GetCVarBool("showInGameNavigation")) == true
end

-- Проверяет, что игровой указатель сейчас доступен.
function Compass:IsGameNavigationPointerAvailable()
    local state = self.Number(C_Navigation.GetTargetState())
    return state == Enum.NavigationState.Occluded or state == Enum.NavigationState.InRange
end

-- Проверяет, нужно ли прятать выбранную цель с полосы.
function Compass:IsGameNavigationHidingTarget()
    return self:IsGameNavigationEnabled() and self:IsGameNavigationPointerAvailable()
end

-- Проверяет, совпадает ли точка с выбранной целью.
function Compass:IsTrackedPoint(marker, target)
    if not marker then
        return false
    end
    if marker.navigation then
        return true
    end
    if not target then
        return false
    end
    if marker.key == target.key or (marker.sourceKey or marker.key) == (target.sourceKey or target.key) then
        return true
    end
    local destination, tracked = marker.destination, target.destination
    if not destination or not tracked then
        return false
    end
    return destination.mapID == tracked.mapID
        and math.abs(destination.x - tracked.x) < self.Constants.PEEK_DESTINATION_EPSILON
        and math.abs(destination.y - tracked.y) < self.Constants.PEEK_DESTINATION_EPSILON
end

-- Решает, достаточно ли ярок значок, чтобы показать название и подпись.
function Compass:ShouldShowMarkerLabel(shown, alpha)
    local C = self.Constants
    alpha = alpha or 0
    if shown then
        return alpha >= C.LABEL_HIDE_ALPHA
    end
    return alpha >= C.LABEL_SHOW_ALPHA
end

-- Возвращает устойчивый логический признак: новое значение принимается после паузы.
local function SettleFlag(state, incoming, now, hold, force)
    if not state then
        return { value = incoming, wanted = incoming, since = now }
    end
    if force or state.value == nil then
        state.value, state.wanted, state.since = incoming, incoming, now
        return state
    end
    if state.value == incoming then
        state.wanted = incoming
        state.since = now
        return state
    end
    if state.wanted ~= incoming then
        state.wanted = incoming
        state.since = now
        return state
    end
    if now - state.since >= hold then
        state.value = incoming
        state.since = now
    end
    return state
end

-- Проверяет, стоит ли персонаж внутри области выполнения задания.
function Compass:IsInsideQuestArea(marker)
    local questID = marker and self.Number(marker.questID)
    if not questID then
        return false
    end
    local isInside = C_Minimap and C_Minimap.IsInsideQuestBlob
    local raw = isInside and self.Readable(isInside(questID)) == true
    local cache = self.questAreaState
    if not cache then
        cache = {}
        self.questAreaState = cache
    end
    local state = SettleFlag(cache[questID], raw, GetTime(), self.Constants.QUEST_AREA_HOLD)
    cache[questID] = state
    return state.value
end

-- Точка в радиусе прибытия или внутри области выполнения задания.
function Compass:IsNearbyCandidate(marker, limit)
    if not marker then
        return false
    end
    local distanceSquared = marker.distanceSquared
    if type(distanceSquared) == "number" and distanceSquared <= (limit or self.Constants.NEARBY_YARDS_SQUARED) then
        return true
    end
    return self:IsInsideQuestArea(marker)
end

-- Вид плавающей пиктограммы над головой, если у метки она есть.
function Compass:OverheadMarkerCode(marker)
    if not marker then
        return nil
    end
    local codes = self.OverheadMarkers
    if not codes then
        return nil
    end
    local kind = marker.kind
    local pointType = self.PointType
    if kind == pointType.QuestOffer and codes.questOffer then
        return "questOffer"
    end
    if kind == pointType.FlightMaster and codes.flightMaster then
        return "flightMaster"
    end
    if kind == pointType.Quest and marker.questComplete and codes.questTurnIn then
        return "questTurnIn"
    end
    return nil
end

-- Метка близко и в поле зрения, поэтому плавающая пиктограмма уже видна.
-- Уже скрытая метка держится чуть дальше радиуса и чуть шире сектора, чтобы не мигать на границе.
function Compass:ShouldHideOverheadMarker(marker, facing)
    if not marker or not facing or not marker.bearing or not self:OverheadMarkerCode(marker) then
        return false
    end
    local distanceSquared = marker.distanceSquared
    if type(distanceSquared) ~= "number" then
        return false
    end
    local C = self.Constants
    local held = self.overheadHidden and self.overheadHidden[marker.key]
    local limit = held and C.OVERHEAD_HIDE_LEAVE_YARDS_SQUARED or C.OVERHEAD_HIDE_YARDS_SQUARED
    if distanceSquared > limit then
        return false
    end
    local delta = math.abs(self:WrapDegrees(facing - marker.bearing))
    local halfView = (self.viewAngle or C.VIEW_ANGLE) / 2
    local enterAngle = halfView * (1 - C.EDGE_CLIP_FRACTION)
    local angleLimit = held and halfView or enterAngle
    return delta <= angleLimit
end

-- Обновляет набор скрытых ближних пиктограмм и просит перестроить полосу, если набор изменился.
function Compass:RefreshOverheadHidden(facing)
    if not facing then
        return false
    end
    local hidden = self.overheadHidden
    if not hidden then
        hidden = {}
        self.overheadHidden = hidden
    end
    local nextHidden = self.overheadHiddenNext
    if not nextHidden then
        nextHidden = {}
        self.overheadHiddenNext = nextHidden
    else
        wipe(nextHidden)
    end
    local changed = false
    local bearings = self.bearings
    if facing and bearings then
        for index = 1, #bearings do
            local marker = bearings[index]
            if self:ShouldHideOverheadMarker(marker, facing) then
                nextHidden[marker.key] = true
                if not hidden[marker.key] then
                    changed = true
                end
            elseif hidden[marker.key] then
                changed = true
            end
        end
    end
    if not changed then
        for key in pairs(hidden) do
            if not nextHidden[key] then
                changed = true
                break
            end
        end
    end
    if not changed then
        return false
    end
    wipe(hidden)
    for key in pairs(nextHidden) do
        hidden[key] = true
    end
    self.selectionDirty = true
    self.renderDirty = true
    return true
end

-- Плавающая пиктограмма уже заменяет эту метку на полосе.
function Compass:IsOverheadSuppressed(marker)
    local hidden = self.overheadHidden
    return hidden and marker and hidden[marker.key] or false
end

-- Среди близких точек есть хотя бы одна, которую полоса ещё показывает.
function Compass:HasVisibleArrival()
    local markers = self.arrivalMarkers
    if not markers then
        return false
    end
    for index = 1, #markers do
        if not self:IsOverheadSuppressed(markers[index]) then
            return true
        end
    end
    return false
end

-- Центральная подпись остаётся только у единственной близкой точки, которая всё ещё видна.
function Compass:KeepsNearbyDetail(focus)
    return self.detailShown
        and self.detailMarker
        and focus
        and focus.key == self.detailMarker.key
        and not self:IsOverheadSuppressed(focus)
        and true
        or false
end

-- Точку выбранной цели больше не прячем: игровой указатель её не заменяет.
function Compass:ShouldHideNavigationMarker()
    return false
end

-- Обновляет признак скрытия выбранной цели и помечает полосу к перерисовке.
function Compass:RefreshNavigationHide(force)
    local hide = self:IsGameNavigationHidingTarget()
    local state = SettleFlag(
        self.hideNavigationState,
        hide,
        GetTime(),
        self.Constants.NAVIGATION_HIDE_HOLD,
        force
    )
    self.hideNavigationState = state
    hide = state.value and true or false
    if self.hideNavigationOnBar == hide then
        return false
    end
    self.hideNavigationOnBar = hide
    self.selectionDirty = true
    self.renderDirty = true
    self.bearingsDirty = true
    return true
end

-- Возвращает ширину и высоту рисунка или запасной размер, если рисунок их не сообщил.
function Compass.AtlasSize(atlas)
    local fallback = Compass.Constants.ICON_SIZE
    if type(atlas) ~= "string" or atlas == "" then
        return fallback, fallback
    end
    local width, height
    local info = Compass.Readable(C_Texture.GetAtlasInfo(atlas))
    if type(info) == "table" then
        width, height = Compass.Number(info.width), Compass.Number(info.height)
    end
    if not width or not height or width <= 0 or height <= 0 then
        width, height = fallback, fallback
    end
    return width, height
end

-- Подгоняет символ под размер его типа и сохраняет пропорции. Круг и рамка не меняются.
function Compass.FitIconSize(kind, width, height)
    local icons = kind and Compass.Icons[kind]
    if type(icons) ~= "table" or not width or not height or width <= 0 or height <= 0 then
        return width, height
    end
    local scale = Compass.Number(icons.scale)
    if scale and scale > 0 then
        width, height = width * scale, height * scale
    end
    local size = Compass.Number(icons.size)
    if not size or size <= 0 then
        return width, height
    end
    local fit = size / math.max(width, height)
    return width * fit, height * fit
end

-- Ставит запасной размер, когда вместо атласа используется текстура.
function Compass:UseTextureSize(marker)
    if not marker then
        return
    end
    local size = self.Constants.ICON_SIZE
    marker.iconWidth, marker.iconHeight = size, size
end

-- Возвращает круг точки на карте для класса задания.
function Compass.QuestPinBackground(classification)
    local icons = Compass.Icons[Compass.PointType.Quest]
    return icons.backgrounds[classification] or icons.background
end

-- Возвращает жёлтый круг выбранного задания в процессе.
function Compass.QuestPinBackgroundFocused(classification)
    local icons = Compass.Icons[Compass.PointType.Quest]
    return icons.backgroundsFocused[classification] or icons.backgroundFocused
end

-- Назначает символу круглую подложку, выбранный круг и, при необходимости, рамку вокруг круга.
function Compass:ApplyQuestPinArt(marker, innerAtlas, backgroundAtlas, underlayAtlas, innerWidth, innerHeight, focusedBackground)
    if not marker then
        return
    end
    if type(innerAtlas) == "string" and innerAtlas ~= "" then
        marker.atlas = innerAtlas
        if not (innerWidth and innerHeight and innerWidth > 0 and innerHeight > 0) then
            innerWidth, innerHeight = self.AtlasSize(innerAtlas)
        end
        marker.iconWidth, marker.iconHeight = self.FitIconSize(marker.kind, innerWidth, innerHeight)
    end
    if type(backgroundAtlas) == "string" and backgroundAtlas ~= "" then
        marker.backgroundAtlas = backgroundAtlas
        marker.backgroundWidth, marker.backgroundHeight = self.AtlasSize(backgroundAtlas)
    else
        marker.backgroundAtlas, marker.backgroundWidth, marker.backgroundHeight = nil, nil, nil
    end
    if type(focusedBackground) == "string" and focusedBackground ~= "" then
        marker.backgroundAtlasFocused = focusedBackground
        marker.backgroundWidthFocused, marker.backgroundHeightFocused = self.AtlasSize(focusedBackground)
    else
        marker.backgroundAtlasFocused, marker.backgroundWidthFocused, marker.backgroundHeightFocused = nil, nil, nil
    end
    if type(underlayAtlas) == "string" and underlayAtlas ~= "" then
        marker.underlayAtlas = underlayAtlas
        marker.underlayWidth, marker.underlayHeight = self.AtlasSize(underlayAtlas)
    else
        marker.underlayAtlas, marker.underlayWidth, marker.underlayHeight = nil, nil, nil
    end
end

-- Добавляет точку на полосу, если у неё есть имя и координаты.
function Compass:AddMarker(markers, key, position, name, atlas, priority, kind, destination)
    local x, y = self.ReadPosition(position)
    name, atlas = self.Readable(name), self.Readable(atlas)
    if not x or not y or type(name) ~= "string" or name == "" then
        return
    end
    if type(atlas) ~= "string" or atlas == "" then
        atlas = Compass.Icons[Compass.PointType.Waypoint].default
    end
    local iconWidth, iconHeight = self.FitIconSize(kind, self.AtlasSize(atlas))
    local marker = {
        key = key,
        x = x,
        y = y,
        name = name,
        atlas = atlas,
        iconWidth = iconWidth,
        iconHeight = iconHeight,
        priority = priority,
        kind = kind,
        destination = destination or { mapID = self.mapID, x = x, y = y },
    }
    markers[#markers + 1] = marker
    return marker
end
