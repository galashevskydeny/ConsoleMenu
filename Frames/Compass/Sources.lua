-- Sources.lua
-- Сборщики точек карты, заданий и выбранной цели.

local ConsoleMenu = _G.ConsoleMenu
local Compass = ConsoleMenu.Compass
local Readable = Compass.Readable
local Number = Compass.Number
local ReadPosition = Compass.ReadPosition
local POI_RETRY_INTERVAL = 30
local PREY_TAG = Enum.QuestTagType and Enum.QuestTagType.Prey
local PointType = Compass.PointType
local Icons = Compass.Icons
local VIGNETTE_KINDS = {
    vignettekill = PointType.Rare,
    vignettekillelite = PointType.RareElite,
    vignettekillboss = PointType.WorldBoss,
}
local NAVIGATION_RANK = { corpse = 1, selected = 2, directions = 3 }
local MAP_PIN_PREFIXES = {
    [Enum.SuperTrackingMapPinType.AreaPOI] = { "poi:", "mapLink:", "petTamer:" },
    [Enum.SuperTrackingMapPinType.QuestOffer] = { "offer:" },
    [Enum.SuperTrackingMapPinType.TaxiNode] = { "taxi:" },
    [Enum.SuperTrackingMapPinType.DigSite] = { "digSite:" },
}
local POI_GROUPS = {
    { query = C_AreaPoiInfo.GetEventsForMap, kind = PointType.Event },
    { query = C_AreaPoiInfo.GetDragonridingRacesForMap, kind = PointType.Race, switch = "dragonRidingRacesFilter" },
    -- Центры заданий только помечаются, чтобы не попасть на полосу из общего списка точек.
    { query = C_AreaPoiInfo.GetQuestHubsForMap, kind = PointType.QuestHub, omit = true },
    { query = C_AreaPoiInfo.GetDelvesForMap, kind = PointType.Delve, switch = "showDelveEntrancesOnMap" },
    { query = C_AreaPoiInfo.GetAreaPOIForMap, kind = PointType.Poi },
}
local REWARD_GOLD = 0x0001
local REWARD_RESOURCES = 0x0002
local REWARD_ARTIFACT = 0x0004
local REWARD_MATERIALS = 0x0008
local REWARD_EQUIPMENT = 0x0010
local REWARD_REPUTATION = 0x0020
local REWARD_ANIMA = 0x0040
local REWARD_SWITCHES = {
    { flag = REWARD_GOLD, switch = "worldQuestFilterGold" },
    { flag = REWARD_RESOURCES, switch = "worldQuestFilterResources" },
    { flag = REWARD_ARTIFACT, switch = "worldQuestFilterArtifactPower" },
    { flag = REWARD_MATERIALS, switch = "worldQuestFilterProfessionMaterials" },
    { flag = REWARD_EQUIPMENT, switch = "worldQuestFilterEquipment" },
    { flag = REWARD_REPUTATION, switch = "worldQuestFilterReputation" },
    { flag = REWARD_ANIMA, switch = "worldQuestFilterAnima" },
}

-- Текущее задание охоты, если игра его сообщает.
local function ActivePreyQuest()
    local getter = C_QuestLog.GetActivePreyQuest
    return getter and Number(getter())
end

-- Тип мирового задания из метки журнала или точки на карте.
local function WorldQuestType(questID, position)
    local tagInfo = Readable(C_QuestLog.GetQuestTagInfo(questID))
    local fromTag = tagInfo and Number(tagInfo.worldQuestType)
    if fromTag then
        return fromTag, tagInfo
    end
    return position and Number(position.questTagType), tagInfo
end

-- Мировое задание или охота, которые на карте рисуются особым символом.
local function IsWorldQuestPin(questID, worldQuestType)
    if Readable(C_QuestLog.IsWorldQuest(questID)) == true or worldQuestType then
        return true
    end
    local preyID = ActivePreyQuest()
    if preyID and preyID == questID then
        return true
    end
    return Number(C_QuestInfoSystem.GetQuestClassification(questID)) == Enum.QuestClassification.WorldQuest
end

-- Просит у игры состав награды локального задания.
local function RequestWorldQuestReward(questID)
    if C_TaskQuest and C_TaskQuest.RequestPreloadRewardData then
        pcall(C_TaskQuest.RequestPreloadRewardData, questID)
    end
end

-- Возвращает набор наград или nil, пока состав ещё не известен.
local function WorldQuestRewardFlags(questID)
    if not HaveQuestRewardData then
        return 0
    end
    local known = Readable(HaveQuestRewardData(questID))
    if known ~= true then
        RequestWorldQuestReward(questID)
        return nil
    end
    local flags = 0
    if (Number(GetQuestLogRewardMoney and GetQuestLogRewardMoney(questID)) or 0) > 0 then
        flags = bit.bor(flags, REWARD_GOLD)
    end
    local orderResources = 1220
    local azerite = C_CurrencyInfo and C_CurrencyInfo.GetAzeriteCurrencyID and Number(C_CurrencyInfo.GetAzeriteCurrencyID())
    local warResources = C_CurrencyInfo and C_CurrencyInfo.GetWarResourcesCurrencyID and Number(C_CurrencyInfo.GetWarResourcesCurrencyID())
    local supplies = C_CurrencyInfo and C_CurrencyInfo.GetDragonIslesSuppliesCurrencyID and Number(C_CurrencyInfo.GetDragonIslesSuppliesCurrencyID())
    local currencies = C_QuestLog and C_QuestLog.GetQuestRewardCurrencies and C_QuestLog.GetQuestRewardCurrencies(questID)
    for _, currencyReward in ipairs(Readable(currencies) or {}) do
        currencyReward = Readable(currencyReward)
        local currencyID = currencyReward and Number(currencyReward.currencyID)
        if currencyID == orderResources or currencyID == warResources or currencyID == supplies then
            flags = bit.bor(flags, REWARD_RESOURCES)
        elseif currencyID and currencyID == azerite then
            flags = bit.bor(flags, REWARD_ARTIFACT)
        elseif currencyID and C_CurrencyInfo.GetFactionGrantedByCurrency and C_CurrencyInfo.GetFactionGrantedByCurrency(currencyID) ~= nil then
            flags = bit.bor(flags, REWARD_REPUTATION)
        end
    end
    local rewardCount = Number(GetNumQuestLogRewards and GetNumQuestLogRewards(questID)) or 0
    for index = 1, rewardCount do
        local _, _, _, _, _, itemID = GetQuestLogRewardInfo(index, questID)
        itemID = Number(itemID)
        if itemID and C_Item then
            local _, _, _, _, _, _, _, _, _, _, _, classID, subclassID = C_Item.GetItemInfo(itemID)
            classID, subclassID = Number(classID), Number(subclassID)
            local itemClass = Enum and Enum.ItemClass
            local gemRelic = Enum and Enum.ItemGemSubclass and Enum.ItemGemSubclass.Artifactrelic
            if itemClass and (classID == itemClass.Weapon or classID == itemClass.Armor or (classID == itemClass.Gem and subclassID == gemRelic)) then
                flags = bit.bor(flags, REWARD_EQUIPMENT)
            end
            if itemClass and classID == itemClass.Tradegoods then
                flags = bit.bor(flags, REWARD_MATERIALS)
            end
            if C_Item.IsArtifactPowerItem and C_Item.IsArtifactPowerItem(itemID) then
                flags = bit.bor(flags, REWARD_ARTIFACT)
            end
            if C_Item.IsAnimaItemByID and C_Item.IsAnimaItemByID(itemID) then
                flags = bit.bor(flags, REWARD_ANIMA)
            end
        end
    end
    return flags
end

-- Оставляет задание основной или вспомогательной профессии только при своём показе.
local function ProfessionQuestShown(tagInfo)
    if not GetProfessions or not C_SpellBook or not C_SpellBook.GetSkillLineIndexByID then
        return true
    end
    local lineID = tagInfo and Number(tagInfo.tradeskillLineID)
    if not lineID then
        return true
    end
    local ok, index = pcall(C_SpellBook.GetSkillLineIndexByID, lineID)
    index = ok and Number(index)
    if not index then
        return true
    end
    local primaryFirst, primarySecond, _, fishing, cooking, firstAid = GetProfessions()
    primaryFirst = Number(primaryFirst)
    primarySecond = Number(primarySecond)
    fishing, cooking, firstAid = Number(fishing), Number(cooking), Number(firstAid)
    if index == primaryFirst or index == primarySecond then
        return Compass.MapSwitchEnabled("primaryProfessionsFilter")
    end
    if index == fishing or index == cooking or index == firstAid then
        return Compass.MapSwitchEnabled("secondaryProfessionsFilter")
    end
    return true
end

-- Решает, показывать ли локальное задание с учётом типа и награды.
local function WorldQuestShown(questID, worldQuestType, tagInfo)
    if not Compass.MapSwitchEnabled("questPOIWQ") then
        return false
    end
    local tagType = Enum and Enum.QuestTagType
    local kind = worldQuestType or (tagInfo and Number(tagInfo.worldQuestType))
    if tagType and kind == tagType.Profession then
        return ProfessionQuestShown(tagInfo)
    end
    if tagType and kind == tagType.PetBattle then
        return Compass.MapSwitchEnabled("showTamersWQ")
    end
    if tagType and kind == tagType.DragonRiderRacing then
        return Compass.MapSwitchEnabled("dragonRidingRacesFilterWQ")
    end
    local flags = WorldQuestRewardFlags(questID)
    if flags == nil then
        return false
    end
    if flags == 0 then
        return true
    end
    for _, reward in ipairs(REWARD_SWITCHES) do
        if bit.band(flags, reward.flag) ~= 0 and Compass.MapSwitchEnabled(reward.switch) then
            return true
        end
    end
    return false
end

-- Показатель карты пропускаем, кроме охоты и прочих мировых заданий.
local function SkipMapIndicator(info)
    if Readable(info.isMapIndicatorQuest) ~= true then
        return false
    end
    local id = Number(info.questID)
    if not id then
        return true
    end
    local worldQuestType = WorldQuestType(id, info)
    return not IsWorldQuestPin(id, worldQuestType)
end

-- Символ мирового задания, в том числе кристалл охоты.
local function WorldQuestPinArt(self, questID, tagInfo, worldQuestType)
    local atlas, innerWidth, innerHeight, underlayAtlas = Icons[PointType.WorldQuest].symbol
    if not worldQuestType and PREY_TAG and ActivePreyQuest() == questID then
        worldQuestType = PREY_TAG
    end
    local info = tagInfo
    if worldQuestType and (not info or Number(info.worldQuestType) ~= worldQuestType) then
        info = {
            worldQuestType = worldQuestType,
            isElite = info and info.isElite,
            tradeskillLineID = info and info.tradeskillLineID,
            quality = info and info.quality,
        }
    end
    if info and QuestUtil and QuestUtil.GetWorldQuestAtlasInfo then
        local worldAtlas, worldWidth, worldHeight = QuestUtil.GetWorldQuestAtlasInfo(questID, info, false)
        worldAtlas = Readable(worldAtlas)
        if type(worldAtlas) == "string" and worldAtlas ~= "" then
            atlas = worldAtlas
        end
        worldWidth, worldHeight = Number(worldWidth), Number(worldHeight)
        if worldWidth and worldHeight and worldWidth > 0 and worldHeight > 0 then
            innerWidth, innerHeight = worldWidth, worldHeight
        end
        if Readable(info.isElite) == true then
            underlayAtlas = Icons[PointType.WorldQuest].underlay
        end
    elseif PREY_TAG and worldQuestType == PREY_TAG then
        atlas = Icons[PointType.WorldQuest].prey
        innerWidth, innerHeight = self.AtlasSize(atlas)
    end
    return atlas, innerWidth, innerHeight, underlayAtlas
end

-- Интервал повторного опроса точки интереса.
local function POIRefreshInterval(id)
    local timed = Readable(C_AreaPoiInfo.IsAreaPOITimed(id))
    if timed == false then
        return math.huge
    end
    local seconds = timed == true and Number(C_AreaPoiInfo.GetAreaPOISecondsLeft(id))
    return seconds and seconds > 0 and seconds or POI_RETRY_INTERVAL
end

-- Специалист по декору узнаётся по рисунку точки интереса.
local function IsDecorVendor(atlas)
    return type(atlas) == "string" and atlas:lower():find("housing-decor-vendor", 1, true) ~= nil
end

-- Постамент трансформации узнаётся по рисунку точки интереса.
local function IsRostrum(atlas)
    return type(atlas) == "string" and atlas:lower():find("dragon-rostrum", 1, true) ~= nil
end

-- Определяет тип особой метки по атласу.
local function VignetteKind(info)
    local atlas = Readable(info.atlasName)
    if IsRostrum(atlas) then
        return PointType.Rostrum
    end
    if IsDecorVendor(atlas) then
        return PointType.Decor
    end
    atlas = type(atlas) == "string" and atlas:lower() or ""
    if Number(info.type) == Enum.VignetteType.Treasure or atlas:find("^vignetteloot") then
        return PointType.Treasure
    end
    return VIGNETTE_KINDS[atlas] or PointType.Poi
end

-- Возвращает символ события, как на карте.
local function EventPinAtlas(info)
    if Readable(info.isCurrentEvent) ~= true then
        return Icons[PointType.Event].symbol
    end
    local atlas = Readable(info.atlasName)
    if atlas == "minimap-genericevent-hornicon" then
        return Icons[PointType.Event].symbol
    end
    if type(atlas) == "string" and atlas ~= "" then
        return atlas
    end
end

-- Ставит событию пышный круг. Размер символа берётся из записи типа.
local function ApplyEventPinArt(self, marker)
    self:ApplyQuestPinArt(
        marker,
        marker.atlas,
        Icons[PointType.Event].background,
        nil,
        nil,
        nil,
        Icons[PointType.Event].backgroundFocused
    )
end

-- Рейд или подземелье по рисунку входа.
local function EntranceKind(info)
    local atlas = Readable(info.atlasName)
    if type(atlas) == "string" and atlas:lower():find("raid", 1, true) then
        return PointType.Raid
    end
    return PointType.Dungeon
end

-- Собирает точки интереса, события, гонки, вылазки и входы. Центры заданий отбрасываются.
function Compass:CollectMapPoints(markers)
    local C = self.Constants
    local seen, refreshAt = {}, math.huge
    local showEntrances = Compass.MapSwitchEnabled("showDungeonEntrancesOnMap")
    local entranceKind, entranceJournal, entranceIDs = {}, {}, {}
    local entrances = Readable(C_EncounterJournal.GetDungeonEntrancesForMap(self.mapID))
    if type(entrances) ~= "table" then
        entrances = nil
        refreshAt = math.min(refreshAt, self.discoveryClock + POI_RETRY_INTERVAL)
    end
    self:DiscoveryCheckpoint()
    for _, info in ipairs(entrances or {}) do
        info = Readable(info)
        local id = type(info) == "table" and Number(info.areaPoiID)
        if id then
            entranceIDs[id] = true
            if showEntrances then
                entranceKind[id] = EntranceKind(info)
                local journalID = Number(info.journalInstanceID)
                if journalID and journalID > 0 then
                    entranceJournal[id] = journalID
                end
            end
        end
    end
    for _, group in ipairs(POI_GROUPS) do
        if group.switch and not Compass.MapSwitchEnabled(group.switch) then
            self:DiscoveryCheckpoint()
        else
            local ids = Readable(group.query(self.mapID))
            if type(ids) ~= "table" then
                ids = nil
                refreshAt = math.min(refreshAt, self.discoveryClock + POI_RETRY_INTERVAL)
            end
            self:DiscoveryCheckpoint()
            for _, id in ipairs(ids or {}) do
                id = Number(id)
                if not id then
                    refreshAt = math.min(refreshAt, self.discoveryClock + POI_RETRY_INTERVAL)
                elseif not seen[id] then
                    seen[id] = true
                    if not showEntrances and entranceIDs[id] then
                        -- Вход скрыт и не остаётся обычной точкой интереса.
                    elseif not group.omit then
                        local info = Readable(C_AreaPoiInfo.GetAreaPOIInfo(self.mapID, id))
                        local marker
                        if type(info) == "table" then
                            local atlas = Readable(info.atlasName)
                            local eventAtlas
                            local kind = group.kind
                            if kind == PointType.Poi and entranceKind[id] then
                                kind = entranceKind[id]
                            elseif kind == PointType.Poi and IsDecorVendor(atlas) then
                                kind = PointType.Decor
                            elseif kind == PointType.Poi and IsRostrum(atlas) then
                                kind = PointType.Rostrum
                            elseif kind == PointType.Event then
                                eventAtlas = EventPinAtlas(info)
                                atlas = eventAtlas
                            end
                            marker = self:AddMarker(
                                markers,
                                "poi:" .. id,
                                info.position,
                                info.name,
                                atlas,
                                C.POI_PRIORITY,
                                kind
                            )
                            if marker and entranceJournal[id] then
                                marker.journalInstanceID = entranceJournal[id]
                            end
                            if marker and eventAtlas then
                                ApplyEventPinArt(self, marker)
                            end
                        end
                        local interval = marker and POIRefreshInterval(id) or POI_RETRY_INTERVAL
                        refreshAt = math.min(refreshAt, self.discoveryClock + interval)
                    end
                end
                self:DiscoveryCheckpoint()
            end
        end
    end
    if showEntrances then
        for _, info in ipairs(entrances or {}) do
            info = Readable(info)
            local id = type(info) == "table" and Number(info.areaPoiID)
            if not id then
                refreshAt = math.min(refreshAt, self.discoveryClock + POI_RETRY_INTERVAL)
            elseif not seen[id] then
                seen[id] = true
                local marker = self:AddMarker(
                    markers,
                    "poi:" .. id,
                    info.position,
                    info.name,
                    info.atlasName,
                    C.POI_PRIORITY,
                    entranceKind[id] or EntranceKind(info)
                )
                if marker and entranceJournal[id] then
                    marker.journalInstanceID = entranceJournal[id]
                end
                if not marker then
                    refreshAt = math.min(refreshAt, self.discoveryClock + POI_RETRY_INTERVAL)
                end
            end
            self:DiscoveryCheckpoint()
        end
    end
    if refreshAt < math.huge then
        return math.max(self.Constants.DISCOVERY_MIN_INTERVAL, refreshAt - self.discoveryClock)
    end
end

-- Собирает редких существ и сокровища.
function Compass:CollectVignettes(markers)
    local C = self.Constants
    local ids = Readable(C_VignetteInfo.GetVignettes())
    self:DiscoveryCheckpoint()
    for _, id in ipairs(ids or {}) do
        id = Readable(id)
        local info = id and Readable(C_VignetteInfo.GetVignetteInfo(id))
        if
            info
            and Readable(info.isDead) == false
            and Readable(info.inFogOfWar) == false
            and (Readable(info.onWorldMap) == true or Readable(info.onMinimap) == true)
        then
            local position = C_VignetteInfo.GetVignettePosition(id, self.mapID)
            self:AddMarker(
                markers,
                "vignette:" .. id,
                position,
                info.name,
                info.atlasName,
                C.VIGNETTE_PRIORITY,
                VignetteKind(info)
            )
        end
        self:DiscoveryCheckpoint()
    end
end

-- Добавляет одно задание на полосу.
local function AddQuest(self, markers, questID, position, watched, seen, taskOnly)
    local C = self.Constants
    if not questID or questID <= 0 or seen[questID] or self:IsQuestRetired(questID) then
        return
    end
    local x, y = ReadPosition(position)
    if not x or not y then
        return
    end
    local worldQuestType, tagInfo = WorldQuestType(questID, position)
    local isWorldPin = IsWorldQuestPin(questID, worldQuestType)
    if isWorldPin then
        if not WorldQuestShown(questID, worldQuestType, tagInfo) then
            return
        end
    elseif not Compass.MapSwitchEnabled("questPOI") then
        return
    end
    local isActiveTask = Readable(C_TaskQuest.IsActive(questID)) == true
    local onQuest = Readable(C_QuestLog.IsOnQuest(questID)) == true
    local title, atlas, priority, kind
    local backgroundAtlas, focusedBackground, underlayAtlas, innerWidth, innerHeight
    local markerProgress, markerComplete, markerClassification
    if isWorldPin and (isActiveTask or (not taskOnly and onQuest)) then
        title = C_TaskQuest.GetQuestInfoByQuestID(questID) or C_QuestLog.GetTitleForQuestID(questID)
        atlas, innerWidth, innerHeight, underlayAtlas = WorldQuestPinArt(self, questID, tagInfo, worldQuestType)
        priority, kind = C.WORLD_QUEST_PRIORITY, PointType.WorldQuest
        backgroundAtlas = Icons[PointType.Quest].background
        focusedBackground = Icons[PointType.Quest].backgroundFocused
    elseif not isWorldPin then
        local classification = Number(C_QuestInfoSystem.GetQuestClassification(questID))
        if
            classification == Enum.QuestClassification.BonusObjective
            or classification == Enum.QuestClassification.Threat
        then
            if Readable(C_TaskQuest.IsActive(questID)) ~= true then
                return
            end
            if
                taskOnly
                and (
                    Number(position.mapID) ~= self.mapID
                    or (Readable(position.isQuestStart) == true and Readable(position.inProgress) == true)
                )
            then
                return
            end
            title = C_TaskQuest.GetQuestInfoByQuestID(questID)
            if classification == Enum.QuestClassification.BonusObjective then
                atlas = Icons[PointType.Quest].bonus
                backgroundAtlas = Icons[PointType.Quest].bonusBackground
                focusedBackground = Icons[PointType.Quest].bonusBackgroundFocused
            else
                local theme = Readable(C_QuestLog.GetQuestDetailsTheme(questID))
                atlas = theme and Readable(theme.poiIcon) or Icons[PointType.Quest].threat
                backgroundAtlas = Icons[PointType.Quest].background
                focusedBackground = Icons[PointType.Quest].backgroundFocused
            end
        elseif not taskOnly and Readable(C_QuestLog.IsOnQuest(questID)) == true then
            title = C_QuestLog.GetTitleForQuestID(questID)
            backgroundAtlas = Compass.QuestPinBackground(classification)
            focusedBackground = Compass.QuestPinBackgroundFocused(classification)
            markerClassification = classification
            if Readable(C_QuestLog.IsComplete(questID)) == true then
                atlas = Icons[PointType.Quest].complete[classification] or Icons[PointType.Quest].completeDefault
                markerComplete = true
            else
                atlas = Icons[PointType.Quest].progress
                markerProgress = true
            end
        else
            return
        end
        priority = C.QUEST_PRIORITY
        kind = PointType.Quest
    else
        return
    end
    if watched[questID] then
        priority = C.TRACKED_QUEST_PRIORITY
    end
    local marker = self:AddMarker(markers, "quest:" .. questID, position, title, atlas, priority, kind)
    if marker then
        marker.questID = questID
        marker.questProgress = markerProgress
        marker.questComplete = markerComplete
        marker.questClassification = markerClassification
        self:ApplyQuestPinArt(marker, atlas, backgroundAtlas, underlayAtlas, innerWidth, innerHeight, focusedBackground)
        if markerProgress then
            marker.iconWidthFocused, marker.iconHeightFocused =
                self.FitIconSize(marker.kind, self.AtlasSize(Icons[PointType.Quest].progressFocused))
        end
        seen[questID] = true
    end
end

-- Добавляет следующую путевую точку задания.
local function AddQuestWaypoint(self, markers, questID, watched, seen)
    local x, y = C_QuestLog.GetNextWaypointForMap(questID, self.mapID)
    AddQuest(self, markers, questID, { x = x, y = y }, watched, seen)
end

-- Собирает цели заданий и локальные задания.
function Compass:CollectQuests(markers)
    local watched, seen = {}, {}
    for index = 1, Number(C_QuestLog.GetNumQuestWatches()) or 0 do
        local id = Number(C_QuestLog.GetQuestIDForQuestWatchIndex(index))
        if id then
            watched[id] = true
        end
        self:DiscoveryCheckpoint()
    end
    for index = 1, Number(C_QuestLog.GetNumWorldQuestWatches()) or 0 do
        local id = Number(C_QuestLog.GetQuestIDForWorldQuestWatchIndex(index))
        if id then
            watched[id] = true
        end
        self:DiscoveryCheckpoint()
    end
    local superTracked = Number(C_SuperTrack.GetSuperTrackedQuestID())
    if superTracked and superTracked > 0 then
        watched[superTracked] = true
    end
    for id in pairs(watched) do
        AddQuestWaypoint(self, markers, id, watched, seen)
        self:DiscoveryCheckpoint()
    end
    local onMap = {}
    local quests = Readable(C_QuestLog.GetQuestsOnMap(self.mapID))
    self:DiscoveryCheckpoint()
    for _, info in ipairs(quests or {}) do
        info = Readable(info)
        local questID = info and Number(info.questID)
        if questID then
            onMap[questID] = true
        end
        if info and Readable(info.isQuestStart) == false and not SkipMapIndicator(info) then
            AddQuest(self, markers, questID, info, watched, seen)
        end
        self:DiscoveryCheckpoint()
    end
    quests = Readable(C_TaskQuest.GetQuestsOnMap(self.mapID))
    self:DiscoveryCheckpoint()
    for _, info in ipairs(quests or {}) do
        info = Readable(info)
        local questID = info and Number(info.questID)
        if questID then
            onMap[questID] = true
        end
        if info then
            AddQuest(self, markers, questID, info, watched, seen, true)
        end
        self:DiscoveryCheckpoint()
    end
    self:ReleaseRetiredQuests(onMap)
end

-- Запасной поиск пути выбранного задания на карте.
local function CollectQuestPathFallback(self, markers, questID, watched, seen)
    local quests = Readable(C_QuestLog.GetQuestsOnMap(self.mapID))
    self:DiscoveryCheckpoint()
    for _, info in ipairs(quests or {}) do
        info = Readable(info)
        if
            info
            and Number(info.questID) == questID
            and Readable(info.isQuestStart) == false
            and not SkipMapIndicator(info)
        then
            AddQuest(self, markers, questID, info, watched, seen)
            if seen[questID] then
                return
            end
        end
        self:DiscoveryCheckpoint()
    end
    quests = Readable(C_TaskQuest.GetQuestsOnMap(self.mapID))
    self:DiscoveryCheckpoint()
    for _, info in ipairs(quests or {}) do
        info = Readable(info)
        if info and Number(info.questID) == questID then
            AddQuest(self, markers, questID, info, watched, seen, true)
            if seen[questID] then
                return
            end
        end
        self:DiscoveryCheckpoint()
    end
end

-- Обновляет только путь выбранного задания.
function Compass:RefreshQuestPath(markers)
    local tracking = Number(C_SuperTrack.GetHighestPrioritySuperTrackingType())
    local questID = tracking == Enum.SuperTrackingType.Quest and Number(C_SuperTrack.GetSuperTrackedQuestID())
    local key, replacement
    if questID and questID > 0 then
        key = "quest:" .. questID
        local candidates, watched, seen = {}, { [questID] = true }, {}
        AddQuestWaypoint(self, candidates, questID, watched, seen)
        self:DiscoveryCheckpoint()
        if not seen[questID] then
            CollectQuestPathFallback(self, candidates, questID, watched, seen)
        end
        replacement = candidates[1]
    end
    local found = false
    for _, marker in ipairs(self.compassSources.quests.markers) do
        if marker.key == key then
            found = true
            if replacement then
                markers[#markers + 1] = replacement
            end
        else
            markers[#markers + 1] = marker
        end
        self:DiscoveryCheckpoint()
    end
    if replacement and not found then
        markers[#markers + 1] = replacement
    end
end

-- Собирает дружественных мастеров полёта.
function Compass:CollectFlightMasters(markers)
    local C = self.Constants
    local faction = Readable(UnitFactionGroup("player"))
    local nodes = Readable(C_TaxiMap.GetTaxiNodesForMap(self.mapID))
    self:DiscoveryCheckpoint()
    for _, node in ipairs(nodes or {}) do
        node = Readable(node)
        if node then
            local id, side = Number(node.nodeID), Number(node.faction)
            local friendly = side == Enum.FlightPathFaction.Neutral
                or (side == Enum.FlightPathFaction.Alliance and faction == "Alliance")
                or (side == Enum.FlightPathFaction.Horde and faction == "Horde")
            if id and friendly then
                self:AddMarker(
                    markers,
                    "taxi:" .. id,
                    node.position,
                    node.name,
                    node.atlasName,
                    C.POI_PRIORITY,
                    PointType.FlightMaster
                )
            end
        end
        self:DiscoveryCheckpoint()
    end
end

-- Собирает однотипные записи карты с идентификатором.
local function CollectMapRecords(self, markers, records, idField, kind, fallbackAtlas)
    local C = self.Constants
    records = Readable(records)
    self:DiscoveryCheckpoint()
    local seen = {}
    for _, info in ipairs(records or {}) do
        info = Readable(info)
        local id = info and Number(info[idField])
        if id and not seen[id] and Compass.IsMapPosition(info.position) then
            local atlas = Readable(info.atlasName) or fallbackAtlas
            if self:AddMarker(markers, kind .. ":" .. id, info.position, info.name, atlas, C.POI_PRIORITY, kind) then
                seen[id] = true
            end
        end
        self:DiscoveryCheckpoint()
    end
end

-- Собирает указание стражника.
function Compass:CollectDirections(markers)
    local C = self.Constants
    local id = Number(C_GossipInfo.GetPoiForUiMapID(self.mapID))
    self:DiscoveryCheckpoint()
    if id then
        local info = Readable(C_GossipInfo.GetPoiInfo(self.mapID, id))
        if info and Compass.IsMapPosition(info.position) then
            self:AddMarker(
                markers,
                "directions:" .. id,
                info.position,
                info.name,
                Icons[PointType.Directions],
                C.TRACKED_QUEST_PRIORITY,
                PointType.Directions
            )
        end
        self:DiscoveryCheckpoint()
    end
end

-- Собирает переходы между картами.
function Compass:CollectMapLinks(markers)
    CollectMapRecords(self, markers, C_Map.GetMapLinksForMap(self.mapID), "areaPoiID", PointType.MapLink)
end

-- Собирает укротителей, если включено отслеживание питомцев.
function Compass:CollectPetTamers(markers)
    if Readable(C_Minimap.CanTrackBattlePets()) == true and Compass.MapSwitchEnabled("showTamers") then
        CollectMapRecords(
            self,
            markers,
            C_PetInfo.GetPetTamersForMap(self.mapID),
            "areaPoiID",
            PointType.PetTamer,
            Icons[PointType.PetTamer]
        )
    end
end

-- Собирает места раскопок.
function Compass:CollectDigSites(markers)
    if not Compass.MapSwitchEnabled("digSites") then
        return
    end
    local filter = Enum and Enum.MinimapTrackingFilter and Enum.MinimapTrackingFilter.Digsites
    if filter and C_Minimap and C_Minimap.IsFilteredOut then
        local ok, hidden = pcall(C_Minimap.IsFilteredOut, filter)
        hidden = Readable(hidden)
        if ok and hidden == true then
            return
        end
    end
    CollectMapRecords(
        self,
        markers,
        C_ResearchInfo.GetDigSitesForMap(self.mapID),
        "researchSiteID",
        PointType.DigSite,
        Icons[PointType.DigSite]
    )
end

-- Собирает отслеживаемые предметы коллекции.
function Compass:CollectTrackedContent(markers)
    local C = self.Constants
    if Readable(C_ContentTracking.GetCollectableSourceTrackingEnabled()) ~= true then
        return
    end
    if not Compass.MapSwitchEnabled("contentTrackingFilter") then
        return
    end
    local types = Readable(C_ContentTracking.GetCollectableSourceTypes())
    self:DiscoveryCheckpoint()
    local seen, titles = {}, {}
    for _, trackableType in ipairs(types or {}) do
        trackableType = Number(trackableType)
        if trackableType then
            local _, records = C_ContentTracking.GetTrackablesOnMap(trackableType, self.mapID)
            records = Readable(records)
            self:DiscoveryCheckpoint()
            for _, info in ipairs(records or {}) do
                info = Readable(info)
                local id = info and Number(info.trackableID)
                local targetType = info and Number(info.targetType)
                local targetID = info and Number(info.targetID)
                if
                    id
                    and targetType
                    and targetID
                    and Number(info.trackableType) == trackableType
                    and Compass.IsMapPosition(info)
                then
                    local titleKey = trackableType .. ":" .. id
                    local key = "content:" .. titleKey .. ":" .. targetType .. ":" .. targetID
                    if not seen[key] then
                        local title = titles[titleKey]
                        if title == nil then
                            title = Readable(C_ContentTracking.GetTitle(trackableType, id))
                            titles[titleKey] = title or false
                        end
                        if
                            self:AddMarker(
                                markers,
                                key,
                                info,
                                title,
                                Icons[PointType.Content],
                                C.TRACKED_QUEST_PRIORITY,
                                PointType.Content
                            )
                        then
                            seen[key] = true
                        end
                    end
                end
                self:DiscoveryCheckpoint()
            end
        end
        self:DiscoveryCheckpoint()
    end
end

-- Проверяет, начинается ли задание на текущей или дочерней карте.
local function StartsOnMap(self, startMapID, cache)
    if cache[startMapID] ~= nil then
        return cache[startMapID]
    end
    local mapID, visited = startMapID, {}
    while mapID and mapID > 0 and mapID ~= self.mapID and not visited[mapID] do
        visited[mapID] = true
        local mapInfo = Readable(C_Map.GetMapInfo(mapID))
        mapID = mapInfo and Number(mapInfo.parentMapID)
        self:DiscoveryCheckpoint()
    end
    local matches = mapID == self.mapID
    cache[startMapID] = matches
    return matches
end

-- Добавляет доступное задание, если оно видно на карте.
local function AddOffer(self, markers, info, seen, mapCache, showHidden, showCompleted)
    local C = self.Constants
    info = Readable(info)
    local id = info and Number(info.questID)
    if not id or id <= 0 or seen[id] then
        return
    end
    local offer = Icons[PointType.QuestOffer][Number(C_QuestInfoSystem.GetQuestClassification(id))]
    local atlas, offerScale = offer, nil
    if type(offer) == "table" then
        atlas, offerScale = offer.atlas, offer.scale
    end
    if type(atlas) ~= "string" or atlas == "" then
        return
    end
    seen[id] = true
    local startMapID = Number(info.startMapID)
    if not startMapID or Readable(info.inProgress) ~= false or not Compass.IsMapPosition(info) then
        return
    end
    if Readable(info.isLocalStory) == true and not Compass.MapSwitchEnabled("questPOILocalStory") then
        return
    end
    local hidden = Readable(info.isHidden)
    if hidden == nil or (hidden and not showHidden) or not StartsOnMap(self, startMapID, mapCache) then
        return
    end
    local completed = Readable(info.isAccountCompleted)
    if completed == nil then
        return
    end
    if completed and not showCompleted then
        local lineID = Number(info.questLineID)
        local lineIgnores = lineID
            and Readable(C_QuestLine.QuestLineIgnoresAccountCompletedFiltering(self.mapID, lineID)) == true
        if not lineIgnores and Readable(C_QuestLog.QuestIgnoresAccountCompletedFiltering(id)) ~= true then
            return
        end
    end
    local marker = self:AddMarker(markers, "offer:" .. id, info, info.questName, atlas, C.QUEST_PRIORITY, PointType.QuestOffer)
    if marker and offerScale and offerScale > 0 then
        marker.iconWidth, marker.iconHeight = marker.iconWidth * offerScale, marker.iconHeight * offerScale
    end
end

-- Собирает доступные задания на карте.
function Compass:CollectQuestOffers(markers)
    if self.compassOfferMapID ~= self.mapID or self.compassOfferRequestRequired then
        self.compassOfferMapID, self.compassOfferRequestRequired = self.mapID, false
        C_QuestLine.RequestQuestLinesForMap(self.mapID)
        self:DiscoveryCheckpoint()
    end
    local showHidden = Readable(C_Minimap.IsTrackingHiddenQuests()) == true
    local showCompleted = Readable(C_Minimap.IsTrackingAccountCompletedQuests()) == true
    local seen, mapCache = {}, {}
    local offers = Readable(C_QuestLine.GetAvailableQuestLines(self.mapID))
    self:DiscoveryCheckpoint()
    for _, info in ipairs(offers or {}) do
        AddOffer(self, markers, info, seen, mapCache, showHidden, showCompleted)
        self:DiscoveryCheckpoint()
    end
    local forced = Readable(C_QuestLine.GetForceVisibleQuests(self.mapID))
    self:DiscoveryCheckpoint()
    for _, id in ipairs(forced or {}) do
        id = Number(id)
        if id and not seen[id] then
            AddOffer(
                self,
                markers,
                C_QuestLine.GetQuestLineInfo(id, self.mapID),
                seen,
                mapCache,
                showHidden,
                showCompleted
            )
        end
        self:DiscoveryCheckpoint()
    end
    local tasks = Readable(C_TaskQuest.GetQuestsOnMap(self.mapID))
    self:DiscoveryCheckpoint()
    for _, info in ipairs(tasks or {}) do
        info = Readable(info)
        local id = info and Number(info.questID)
        if id and id > 0 and not seen[id] and Readable(info.inProgress) == false then
            local offer = {
                questID = id,
                startMapID = self.mapID,
                x = info.x,
                y = info.y,
                inProgress = false,
                questName = C_TaskQuest.GetQuestInfoByQuestID(id),
                isHidden = C_QuestLog.IsQuestTrivial(id),
                isAccountCompleted = C_QuestLog.IsQuestFlaggedCompletedOnAccount(id),
            }
            AddOffer(self, markers, offer, seen, mapCache, showHidden, showCompleted)
        end
        self:DiscoveryCheckpoint()
    end
end

-- Назначает значку текстуру точки интереса с карты.
local function ApplyPOITexture(marker, textureIndex)
    textureIndex = Number(textureIndex)
    if not marker or not textureIndex then
        return
    end
    local left, right, top, bottom = C_Minimap.GetPOITextureCoords(textureIndex)
    left, right, top, bottom = Number(left), Number(right), Number(top), Number(bottom)
    if left and right and top and bottom then
        marker.texture = Icons[PointType.Graveyard].texture
        marker.texLeft, marker.texRight, marker.texTop, marker.texBottom = left, right, top, bottom
        Compass:UseTextureSize(marker)
    end
end

-- Собирает кладбища, пока персонаж призрак.
function Compass:CollectGraveyards(markers)
    local C = self.Constants
    local graveyards = Readable(C_DeathInfo.GetGraveyardsForMap(self.mapID))
    local preferred = Number(GetCemeteryPreference())
    self:DiscoveryCheckpoint()
    for _, info in ipairs(graveyards or {}) do
        info = Readable(info)
        local id = info and Number(info.graveyardID)
        local areaPoiID = info and Number(info.areaPoiID)
        if id and Compass.IsMapPosition(info.position) then
            local poi = areaPoiID and Readable(C_AreaPoiInfo.GetAreaPOIInfo(self.mapID, areaPoiID))
            local atlas = poi and Readable(poi.atlasName)
            local priority = id == preferred and C.TRACKED_QUEST_PRIORITY or C.POI_PRIORITY
            local marker = self:AddMarker(
                markers,
                "graveyard:" .. id,
                info.position,
                info.name,
                atlas,
                priority,
                PointType.Graveyard
            )
            if marker and not atlas then
                ApplyPOITexture(marker, info.textureIndex)
            end
        end
        self:DiscoveryCheckpoint()
    end
end

-- Собирает положение тела, если персонаж призрак.
function Compass:CollectCorpse(markers)
    local C = self.Constants
    if Readable(UnitIsGhost("player")) ~= true then
        return
    end
    local position = Readable(C_DeathInfo.GetCorpseMapPosition(self.mapID))
    if Compass.IsMapPosition(position) then
        self:AddMarker(
            markers,
            "corpse",
            position,
            self.L.CORPSE,
            Icons[PointType.Waypoint].default,
            C.TRACKED_QUEST_PRIORITY,
            PointType.Corpse
        )
    end
    self:CollectGraveyards(markers)
end

-- Переносит мировые координаты юнита на текущую карту относительно игрока.
local function UnitMapPosition(self, unit)
    local position = Readable(C_Map.GetPlayerMapPosition(self.mapID, unit))
    if Compass.IsMapPosition(position) then
        return position
    end
    local north, west, _, instance = UnitPosition(unit)
    local playerNorth, playerWest, _, playerInstance = UnitPosition("player")
    north, west, instance = Number(north), Number(west), Number(instance)
    playerNorth, playerWest, playerInstance = Number(playerNorth), Number(playerWest), Number(playerInstance)
    if not north or not west or not playerNorth or not playerWest or instance ~= playerInstance then
        return
    end
    local playerX, playerY = ReadPosition(C_Map.GetPlayerMapPosition(self.mapID, "player"))
    if not playerX or not playerY then
        return
    end
    position = {
        x = playerX - (west - playerWest) / self.mapWidth,
        y = playerY - (north - playerNorth) / self.mapHeight,
    }
    if Compass.IsMapPosition(position) then
        return position
    end
end

-- Собирает участников группы на текущей карте.
function Compass:CollectGroupMembers(markers)
    local C = self.Constants
    if Readable(IsInGroup()) ~= true then
        return
    end
    local hideIcons = Readable(C_Map.GetMapDisplayInfo(self.mapID))
    if hideIcons == true then
        return
    end
    local prefix, count
    if Readable(IsInRaid()) == true then
        prefix, count = "raid", Number(GetNumGroupMembers()) or 0
    else
        prefix, count = "party", Number(GetNumSubgroupMembers()) or 0
    end
    self:DiscoveryCheckpoint()
    for index = 1, count do
        local unit = prefix .. index
        if
            Readable(UnitExists(unit)) == true
            and Readable(UnitIsUnit(unit, "player")) ~= true
            and Readable(UnitIsConnected(unit)) == true
            and not Readable(UnitPhaseReason(unit))
        then
            local guid = Readable(UnitGUID(unit))
            local name = Readable(GetUnitName(unit, true)) or Readable(UnitName(unit))
            local _, classFile = UnitClass(unit)
            classFile = Readable(classFile)
            local atlas = classFile and Readable(GetClassAtlas(classFile))
            if type(guid) == "string" and type(name) == "string" and name ~= "" then
                local position = UnitMapPosition(self, unit)
                if position then
                    self:AddMarker(
                        markers,
                        "party:" .. guid,
                        position,
                        name,
                        atlas,
                        C.TRACKED_QUEST_PRIORITY,
                        PointType.Party
                    )
                end
            end
        end
        self:DiscoveryCheckpoint()
    end
end

-- Собирает флаги и технику поля боя.
function Compass:CollectBattlefield(markers)
    local C = self.Constants
    local flagCount = Number(GetNumBattlefieldFlagPositions()) or 0
    self:DiscoveryCheckpoint()
    for index = 1, flagCount do
        local x, y, texture = C_PvP.GetBattlefieldFlagPosition(index, self.mapID)
        x, y, texture = Number(x), Number(y), Readable(texture)
        if Compass.IsMapPosition({ x = x, y = y }) then
            local marker = self:AddMarker(
                markers,
                "flag:" .. index,
                { x = x, y = y },
                self.L.FLAG,
                Icons[PointType.Waypoint].default,
                C.TRACKED_QUEST_PRIORITY,
                PointType.Flag
            )
            if marker and texture then
                marker.texture = texture
                self:UseTextureSize(marker)
            end
        end
        self:DiscoveryCheckpoint()
    end
    local mapInfo = Readable(C_Map.GetMapInfo(self.mapID))
    local mapType = mapInfo and Number(mapInfo.mapType)
    if mapType and mapType < Enum.UIMapType.Zone then
        return
    end
    local vehicles = Readable(C_PvP.GetBattlefieldVehicles(self.mapID))
    self:DiscoveryCheckpoint()
    for index, info in ipairs(vehicles or {}) do
        info = Readable(info)
        if
            info
            and Readable(info.isAlive) == true
            and Readable(info.isPlayer) ~= true
            and Compass.IsMapPosition(info)
        then
            self:AddMarker(
                markers,
                "vehicle:" .. index,
                info,
                info.name,
                info.atlas,
                C.TRACKED_QUEST_PRIORITY,
                PointType.Vehicle
            )
        end
        self:DiscoveryCheckpoint()
    end
end

-- Возвращает ключи выбранной игрой цели.
local function NativeSelection()
    local tracking = C_SuperTrack.GetHighestPrioritySuperTrackingType()
    if Compass.IsSecret(tracking) then
        return {}
    end
    tracking = Number(tracking)
    if tracking == Enum.SuperTrackingType.Quest then
        local id = Number(C_SuperTrack.GetSuperTrackedQuestID())
        return id and { "quest:" .. id } or {}
    elseif tracking == Enum.SuperTrackingType.Content then
        local contentType, id = C_SuperTrack.GetSuperTrackedContent()
        contentType, id = Number(contentType), Number(id)
        return contentType and id and { "content:" .. contentType .. ":" .. id .. ":" } or {}, true
    elseif tracking == Enum.SuperTrackingType.MapPin then
        local pinType, id = C_SuperTrack.GetSuperTrackedMapPin()
        pinType, id = Number(pinType), Number(id)
        local prefixes = pinType and MAP_PIN_PREFIXES[pinType]
        if prefixes and id then
            local keys = {}
            for _, prefix in ipairs(prefixes) do
                keys[#keys + 1] = prefix .. id
            end
            return keys
        end
        return {}
    elseif tracking == Enum.SuperTrackingType.Vignette then
        local guid = Readable(C_SuperTrack.GetSuperTrackedVignette())
        if type(guid) == "string" then
            return { "vignette:" .. guid }
        end
        return {}
    elseif tracking == Enum.SuperTrackingType.PartyMember then
        local unit = Readable(C_Navigation.GetNearestPartyMemberToken())
        local guid = type(unit) == "string" and unit ~= "" and Readable(UnitGUID(unit))
        return type(guid) == "string" and { "party:" .. guid } or {}
    elseif tracking and tracking ~= Enum.SuperTrackingType.UserWaypoint then
        return {}
    end
end

-- Отмечает на полосе выбранную цель: тело, отслеживание, путевую точку или указание.
function Compass:SelectNavigation()
    local keys, prefix = NativeSelection()
    local selectionID = keys and (keys[1] or "unavailable")
    if self.nativeNavigationID ~= selectionID then
        self.nativeNavigationID = selectionID
        self.dismissedNavigationKey = nil
    end
    local x, y, positionRead
    local target, bestRank, bestDistance
    for _, marker in ipairs(self.markers) do
        marker.navigation = false
        local rank
        if marker.kind == PointType.Corpse then
            rank = NAVIGATION_RANK.corpse
        elseif
            marker.key == "waypoint"
            and not keys
            and Readable(C_SuperTrack.IsSuperTrackingUserWaypoint()) == true
        then
            rank = NAVIGATION_RANK.selected
        elseif keys then
            for _, key in ipairs(keys) do
                if marker.key == key or (prefix and marker.key:sub(1, #key) == key) then
                    rank = NAVIGATION_RANK.selected
                    break
                end
            end
        end
        if not rank and not keys and marker.kind == PointType.Directions then
            rank = NAVIGATION_RANK.directions
        end
        if rank and marker.key ~= self.dismissedNavigationKey then
            if not positionRead then
                x, y = ReadPosition(C_Map.GetPlayerMapPosition(self.mapID, "player"))
                positionRead = true
            end
            local distance = x and y and ((marker.x - x) * self.mapWidth) ^ 2 + ((marker.y - y) * self.mapHeight) ^ 2
                or 0
            if
                not target
                or rank < bestRank
                or (
                    rank == bestRank
                    and (distance < bestDistance or (distance == bestDistance and marker.key < target.key))
                )
            then
                target, bestRank, bestDistance = marker, rank, distance
            end
        end
    end
    self.navigationKey = target and target.key
    if target then
        target.navigation = true
    end
end
