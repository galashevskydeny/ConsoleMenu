-- Icons.lua
-- Рисунки пиктограмм и типы точек компаса.

local ConsoleMenu = _G.ConsoleMenu
local Compass = ConsoleMenu.Compass
local classification = Enum.QuestClassification

-- Типы точек на полосе. Значение совпадает с ключом подписи.
Compass.PointType = {
    Quest = "quest",
    WorldQuest = "worldQuest",
    Treasure = "treasure",
    Rare = "rare",
    RareElite = "rareElite",
    WorldBoss = "worldBoss",
    FlightMaster = "flightMaster",
    Event = "event",
    Race = "race",
    QuestHub = "questHub",
    Delve = "delve",
    Dungeon = "dungeon",
    Raid = "raid",
    Decor = "decor",
    Rostrum = "rostrum",
    Poi = "poi",
    Waypoint = "waypoint",
    Directions = "directions",
    MapLink = "mapLink",
    PetTamer = "petTamer",
    DigSite = "digSite",
    Content = "content",
    QuestOffer = "questOffer",
    Corpse = "corpse",
    Party = "party",
    Graveyard = "graveyard",
    Flag = "flag",
    Vehicle = "vehicle",
}

local PointType = Compass.PointType

-- Метки с плавающей пиктограммой над головой.
-- На полосе их прячем, когда цель близко и уже в поле зрения.
Compass.OverheadMarkers = {
    questOffer = true, -- Взятие задания, включая кампанию, легендарное и важное.
    questTurnIn = true, -- Сдача уже взятого задания.
    flightMaster = true, -- Распорядитель полётов. Картинка узла зависит от фракции.
}

-- Рисунки по типу точки. Одна строка — единственный рисунок, таблица — несколько.
-- У записи можно указать длину длинной стороны символа и множитель к родному размеру.
Compass.Icons = {
    -- Задание: символ хода, круги и значок сдачи.
    [PointType.Quest] = {
        progress = "Quest-In-Progress-Icon-yellow", -- Точки задания в процессе.
        progressFocused = "Quest-In-Progress-Icon-Brown", -- Точки выбранного задания в процессе.
        background = "UI-QuestPoi-QuestNumber", -- Обычный круг точки на карте.
        backgroundFocused = "UI-QuestPoi-QuestNumber-SuperTracked", -- Жёлтый круг выбранного задания.
        bonusBackground = "worldquest-questmarker-epic", -- Пышный круг дополнительной цели.
        bonusBackgroundFocused = "worldquest-questmarker-epic-supertracked", -- Пышный круг выбранной дополнительной цели.
        bonus = "Bonus-Objective-Star", -- Звезда дополнительной цели.
        threat = "worldquest-icon-nzoth", -- Запасной символ угрозы.
        completeDefault = "UI-QuestIcon-TurnIn-Normal", -- Обычный значок сдачи.
        -- Значок сдачи по классу, как на карте.
        complete = {
            [classification.Legendary] = "UI-QuestPoiLegendary-QuestBangTurnIn",
            [classification.Campaign] = "UI-QuestPoiCampaign-QuestBangTurnIn",
            [classification.Calling] = "UI-DailyQuestPoiCampaign-QuestBangTurnIn",
            [classification.Recurring] = "UI-QuestPoiRecurring-QuestBangTurnIn",
            [classification.Important] = "UI-QuestPoiImportant-QuestBangTurnIn",
            [classification.Meta] = "UI-QuestPoiWrapper-QuestBangTurnIn",
        },
        -- Круг точки на карте по классу задания.
        backgrounds = {
            [classification.Legendary] = "UI-QuestPoiLegendary-QuestNumber",
            [classification.Campaign] = "UI-QuestPoiCampaign-QuestNumber",
            [classification.Calling] = "UI-QuestPoiCampaign-QuestNumber",
            [classification.Recurring] = "UI-QuestPoiRecurring-QuestNumber",
            [classification.Important] = "UI-QuestPoiImportant-QuestNumber",
            [classification.Meta] = "UI-QuestPoiWrapper-QuestNumber",
        },
        -- Жёлтый круг выбранного задания в процессе по классу.
        backgroundsFocused = {
            [classification.Legendary] = "UI-QuestPoiLegendary-QuestNumber-SuperTracked",
            [classification.Campaign] = "UI-QuestPoiCampaign-QuestNumber-SuperTracked",
            [classification.Calling] = "UI-QuestPoiCampaign-QuestNumber-SuperTracked",
            [classification.Recurring] = "UI-QuestPoiRecurring-QuestNumber-SuperTracked",
            [classification.Important] = "UI-QuestPoiImportant-QuestNumber-SuperTracked",
            [classification.Meta] = "UI-QuestPoiWrapper-QuestNumber-SuperTracked",
        },
    },
    -- Значок доступного задания по классу.
    [PointType.QuestOffer] = {
        [classification.Normal] = "QuestNormal",
        [classification.Questline] = "QuestNormal",
        [classification.Recurring] = "UI-QuestPoiRecurring-QuestBang",
        [classification.Meta] = "quest-wrapper-available",
        [classification.Calling] = "Quest-DailyCampaign-Available",
        -- Значок взятия задания кампании чуть меньше остальных.
        [classification.Campaign] = { atlas = "Quest-Campaign-Available", scale = 0.8 },
        [classification.Legendary] = "UI-QuestPoiLegendary-QuestBang",
        [classification.Important] = "importantavailablequesticon",
    },
    -- Мировое задание: обычный символ, кристалл охоты и рамка элитного.
    [PointType.WorldQuest] = {
        symbol = "Worldquest-icon", -- Обычный символ мирового задания.
        prey = "worldquest-prey-crystal", -- Кристалл охоты.
        underlay = "worldquest-questmarker-dragon",
    },
    -- Распорядитель полётов.
    [PointType.FlightMaster] = {
        scale = 1.15,
    },
    -- Вход в подземелье.
    [PointType.Dungeon] = {
        scale = 1.1,
    },
    -- Вход в рейд.
    [PointType.Raid] = {
        scale = 1.1,
    },
    -- Специалист по декору.
    [PointType.Decor] = {
        scale = 0.9,
    },
    -- Постамент трансформации.
    [PointType.Rostrum] = {
        scale = 0.75,
    },
    -- Событие: круг и запасной символ.
    [PointType.Event] = {
        scale = 0.72, -- Символ чуть меньше круга, как на карте.
        background = "worldquest-questmarker-epic",
        backgroundFocused = "worldquest-questmarker-epic-supertracked",
        symbol = "UI-EventPoi-Horn-big",
    },
    -- Путевая точка: обычный значок и жёлтый значок выбранной точки.
    [PointType.Waypoint] = {
        default = "Waypoint-MapPin-Untracked",
        tracked = "Waypoint-MapPin-Tracked",
    },
    -- Указание стражника.
    [PointType.Directions] = "poi-traveldirections-arrow",
    -- Укротитель боевых питомцев.
    [PointType.PetTamer] = "worldquest-icon-petbattle",
    -- Место раскопок.
    [PointType.DigSite] = "worldquest-icon-archaeology",
    -- Отслеживаемый предмет коллекции.
    [PointType.Content] = "waypoint-mappin-minimap-untracked",
    -- Кладбище: общая картинка значков, если у точки нет своего рисунка.
    [PointType.Graveyard] = {
        texture = "Interface/Minimap/POIIcons",
    },
}
