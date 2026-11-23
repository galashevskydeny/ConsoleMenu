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
        [classification.Campaign] = "Quest-Campaign-Available",
        [classification.Legendary] = "UI-QuestPoiLegendary-QuestBang",
        [classification.Important] = "importantavailablequesticon",
    },
    -- Рамка элитного мирового задания.
    [PointType.WorldQuest] = {
        underlay = "worldquest-questmarker-dragon",
    },
    -- Распорядитель полётов.
    [PointType.FlightMaster] = {
        scale = 1.2,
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
}
