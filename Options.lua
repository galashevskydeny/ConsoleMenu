-- Options.lua
-- Настройки аддона через Settings API без вспомогательной библиотеки

local ConsoleMenu = _G.ConsoleMenu

if not ConsoleMenuDB then
    ConsoleMenuDB = {}
end

local hudDropdownOptions = { "Не влиять", "Скрыть" }
local hudUpdateDropdownOptions = { "Стандартный вид", "Обновленный вид" }
local windowStyleOptions = { "Обновленное", "Стандартное" }
local cvarDropdownOptions = { "По умолчанию", "Включить", "Выключить", "Не влиять" }
local cvarHideDropdownOptions = { "По умолчанию", "Скрыть", "Не влиять" }
local toggleOptions = { "Включено", "Отклюнено" }

local mainCategorySettings = {
    { name = "Вырез экрана MacBook Pro", variable = "enableMacBook", default = 1, tooltip = "Смещает элементы интерфейса вниз для MacBook Pro с вырезом экрана.", options = toggleOptions }
}

-- Основные элементы
local hudSettingsMainElements = {
    { name = "Задания", variable = "hideObjectiveTracker", default = 1, tooltip = "Управляет отображением трекера заданий (ObjectiveTracker).", options = hudDropdownOptions },
    { name = "Миникарта", variable = "hideMinimap", default = 1, tooltip = "Выберите вид миникарты: стандартную карту или обновлённый компас вместо неё.", options = hudUpdateDropdownOptions },
    { name = "Главное меню", variable = "hideMicroMenu", default = 1, tooltip = "Управляет отображением главного меню (MicroMenu).", options = hudDropdownOptions },
    { name = "Поиск группы", variable = "groupFinderFrameStyle", default = 1, tooltip = "Управляет отображением фрейма поиска группы (GroupFinderFrame).", options = hudUpdateDropdownOptions },
    { name = "Панель сумок", variable = "hideBagsBarsBar", default = 1, tooltip = "Управляет отображением панели сумок (BagsBarsBar).", options = hudDropdownOptions },
    { name = "Чат", variable = "chatWindowStyle", default = 2, tooltip = "Выберите стиль окна чата: обновленную версию (скрытую по умолчанию в центре экрана) или стандартную.", options = hudUpdateDropdownOptions },
    { name = "Индикаторы опыта и статуса", variable = "statusTrackingBarManagerStyle", default = 1, tooltip = "Управляет отображением индикатора здоровья противников (StatusTrackingBarManager).", options = hudUpdateDropdownOptions },
}

-- Настройки миникарты
local minimapSettings = {
    { name = "Сводка", variable = "hideExpansionLandingPageMinimapButton", default = 1, tooltip = "Управляет отображением кнопки сводки (ExpansionLandingPageMinimapButton).", options = hudDropdownOptions },
    { name = "Шапка", variable = "hideMinimapCluster", default = 1, tooltip = "Управляет отображением шапки (MinimapCluster).", options = hudDropdownOptions },
}

-- Рамки противников и союзников
local hudSettingsFrames = {
    { name = "Игрок", variable = "hidePlayerFrame", default = 1, tooltip = "Управляет отображением фрейма игрока (PlayerFrame).", options = hudDropdownOptions },
    { name = "Цель и выделенная цель", variable = "hideTargetFrame", default = 1, tooltip = "Управляет отображением фрейма цели (TargetFrame).", options = hudDropdownOptions },
    { name = "Интерфейс группы", variable = "hideCompactPartyFrame", default = 1, tooltip = "Управляет отображением фрейма группы (CompactPartyFrame).", options = hudDropdownOptions },
    { name = "Интерфейс рейда", variable = "hideCompactRaidFrame", default = 1, tooltip = "Управляет отображением фрейма рейда (CompactRaidFrame).", options = hudDropdownOptions },
    { name = "Рамки боссов", variable = "hideBossTargetFrameContainer", default = 1, tooltip = "Управляет отображением контейнера фреймов боссов (BossTargetFrameContainer).", options = hudDropdownOptions },
}

-- Панель команд
local hudSettingsCombat = {
    { name = "Вид панели команд", variable = "actionBarStyle", default = 1, tooltip = "Управляет отображением основной панели действий (ActionBar).", options = hudUpdateDropdownOptions },
    { name = "Панель питомца", variable = "hidePetActionBar", default = 1, tooltip = "Управляет отображением панели действий питомца (PetActionBar).", options = hudDropdownOptions },
    { name = "Индикатор заклинаний", variable = "hidePlayerCastingBarFrame", default = 1, tooltip = "Управляет отображением полосы заклинаний игрока (PlayerCastingBarFrame).", options = hudDropdownOptions },
    { name = "Индикатор стойки", variable = "hideStanceBar", default = 1, tooltip = "Управляет отображением панели стоек (StanceBar).", options = hudDropdownOptions },
    { name = "Способность в области", variable = "hideZoneAbilityFrame", default = 1, tooltip = "Управляет отображением фрейма способностей зоны (ZoneAbilityFrame).", options = hudDropdownOptions },
}

-- Баффы и дебаффы
local hudSettingsBuffsAndDebuffs = {
    { name = "Положительные эффекты и ауры", variable = "hideBuffFrame", default = 1, tooltip = "Управляет отображением фрейма баффов (BuffFrame).", options = hudDropdownOptions },
    { name = "Негативные эффекты и ауры", variable = "hideDebuffFrame", default = 1, tooltip = "Управляет отображением фрейма дебаффов (DebuffFrame).", options = hudDropdownOptions },
    { name = "Усиление заклинаний", variable = "hideSpellActivationOverlay", default = 1, tooltip = "Управляет отображением эффектов усиления заклинаний (SpellActivationOverlay) персонажа.", options = hudDropdownOptions },
}

-- Оповещения
local hudSettingsNotifications = {
    { name = "Название области", variable = "zoneTextFrameStyle", default = 1, tooltip = "Управляет отображением фрейма текста зоны (ZoneTextFrame).", options = hudUpdateDropdownOptions },
    { name = "Получение валюты", variable = "currencyDisplayUpdateStyle", default = 1, tooltip = "Управляет отображением полученной валюты в списке добычи.", options = hudUpdateDropdownOptions },
    { name = "Получение почты", variable = "mailDisplayUpdateStyle", default = 1, tooltip = "Управляет отображением уведомлений о получении почты.", options = hudUpdateDropdownOptions },
    { name = "Предупреждения", variable = "alertFrameStyle", default = 1, tooltip = "Управляет отображением фрейма предупреждений (AlertFrame).", options = hudUpdateDropdownOptions },
    { name = "Ошибки", variable = "errorsFrameStyle", default = 1, tooltip = "Управляет отображением фрейма ошибок интерфейса (UIErrorsFrame).", options = hudUpdateDropdownOptions },
    { name = "Локальные задания", variable = "hideObjectiveTrackerTopBannerFrame", default = 1, tooltip = "Управляет отображением баннера трекера заданий (ObjectiveTrackerTopBannerFrame).", options = hudDropdownOptions },
}

-- Разное
local hudSettingsMisc = {
    { name = "Говорящая голова", variable = "hideTalkingHeadFrame", default = 1, tooltip = "Управляет отображением фрейма говорящей головы (TalkingHeadFrame).", options = hudDropdownOptions },
    { name = "Окно добычи", variable = "lootFrameStyle", default = 1, tooltip = "Управляет отображением фрейма лута (LootFrame).", options = hudUpdateDropdownOptions },
}

-- Геймплей
local hudSettingsGameplay = {
    { name = "Вид индикаторов здоровья", variable = "enemyNameplateStyle", default = 2, tooltip = "Управляет видом полосы здоровья противников (Nameplate).", options = hudUpdateDropdownOptions },
    { name = "Плавающие цифры", variable = "floatingText", default = 3, tooltip = "Плавающие цифры урона, лечения и других эффектов (threatShowNumeric, enableFloatingCombatText, floatingCombatTextCombatDamage_v2).", options = cvarHideDropdownOptions },
    { name = "Имена персонажей и игроков", variable = "unitNames", default = 3, tooltip = "Отключает отображение имен персонажей, игроков, питомцев и других юнитов (UnitNameEnemyGuardianName и другие).", options = cvarHideDropdownOptions },
    { name = "Реплики персонажей над головой", variable = "chatBubble", default = 4, tooltip = "Отключает облака с субтитрами над головой персонажей и игроков (chatBubbles, chatBubblesParty).", options = cvarDropdownOptions },
    { name = "Подсветка квестодателя", variable = "qestCircle", default = 4, tooltip = "Выделение квестодателя при взаимодействии в геймплее (ShowQuestUnitCircles, ObjectSelectionCircle).", options = cvarDropdownOptions },
    { name = "Выделение персонажей и игроков", variable = "hideGraphicsOutlineMode", default = 3, tooltip = "Отключает режим контуров графики (graphicsOutlineMode).", options = cvarHideDropdownOptions },
}

-- Игровые окна
local standardUISettings = {
    { name = "Окно персонажа", variable = "characterWindowStyle", default = 2, tooltip = "Выберите стиль окна персонажа: обновленную версию или стандартную.", options = windowStyleOptions },
    { name = "Окно торговца", variable = "merchantWindowStyle", default = 2, tooltip = "Выберите стиль окна торговца: обновленную версию или стандартную.", options = windowStyleOptions },
    { name = "Окна диалогов и квестов", variable = "dialogQuestWindowStyle", default = 2, tooltip = "Выберите стиль окна диалогов и квестов: обновленную (более имерсивную) версию или стандартную.", options = windowStyleOptions },
}

-- Настройки клавиш
local keyBindingSettings = {
    { name = "Способность области", variable = "overrideZoneAbilityKey", default = 2, tooltip = "Если включено, выбранная кнопка автоматически использует способность области, если она доступна.", options = toggleOptions },
    { name = "Схема привязки контроллера", variable = "keyBindingScheme", default = 2, tooltip = "Выберите схему привязки игровых клавиш контроллера к действиям в игре.", options = { "Авторская", "Вручную" } },
    { name = "Макросы панели исследования", variable = "actionBarPageExploring", default = 2, tooltip = "Устанавливает фиксированный набор преднастроенных макросов для панели исследования открытого мира.", options = toggleOptions },  
    { name = "Макросы панели общения с игроком", variable = "actionBarPagePlayerInteraction", default = 2, tooltip = "Устанавливает фиксированный набор преднастроенных макросов для панели общения с игроком.", options = toggleOptions },
    { name = "Макросы панели верховой езды", variable = "actionBarPageMount", default = 2, tooltip = "Устанавливает фиксированный набор преднастроенных макросов для панели верховой езды.", options = toggleOptions },
    { name = "Способности и макросы панели полета на драконе", variable = "actionBarPageDragonriding", default = 2, tooltip = "Устанавливает фиксированный набор преднастроенных способностей и макросов для панели полета на драконе.", options = toggleOptions }, 
    { name = "Переопределять кнопку при произнесении заклинания", variable = "overrideStopCastingKey", default = 1, tooltip = "Если включено, выбранная кнопка автоматически используется для остановки заклинания (действует только вне боя).", options = toggleOptions },
    { name = "Дополнительная кнопка действия", variable = "overrideExtraActionKey", default = 1, tooltip = "Если включено, выбранная кнопка автоматически использует дополнительную кнопку действия, когда она появляется на экране.", options = toggleOptions },
}

-- Куда ведёт левый рычаг: в любую сторону, только по восьми направлениям, как в игре или без вмешательства.
local analogMovementOptions = { "По умолчанию", "В любую сторону", "Только по восьми направлениям", "Не влиять" }

-- Настройки геймпада
local gamepadSettings = {
    { name = "Движение левым рычагом", variable = "gamePadAnalogMovement", default = 4, tooltip = "«В любую сторону» ведёт персонажа точно туда, куда отклонён рычаг. «Только по восьми направлениям» оставляет шаг вперёд, назад, в стороны и по диагоналям.", options = analogMovementOptions },
    { name = "Вибрация", variable = "controllerVibration", default = 2, tooltip = "Короткая вибрация геймпада, когда способность вспыхивает и её можно применить.", options = { "Нет", "При вспышке способности" } },
}

-- Когда сама включается подготовка к бою: на любом существе, только на враждебных или никогда.
local combatPreparationOptions = { "Всегда", "Только враждебные", "Никогда" }

-- Настройки контекстов
local contextsSettings = {
    { name = "Переключение страниц панели команд", variable = "actionBarPageSwitching", default = 2, tooltip = "Управляет переключением страниц панели команд автоматически в зависимости от контекста игрока (в бою, на транспорте, при рассмотрении дружественного игрока и другие).", options = toggleOptions },
    { name = "Подготовка к бою", variable = "combatPreparation", default = 1, tooltip = "«Всегда» включает подготовку к бою при наведении на любое существо, которое можно атаковать. «Только враждебные» включает её только при наведении на враждебных существ. «Никогда» не включает её сама ни при наведении, ни при выборе цели.", options = combatPreparationOptions },
}

-- Где в кадре стоит персонаж: в центре, со смещением, как в игре или без вмешательства.
local characterCenteredOptions = { "По умолчанию", "В центре экрана", "Со смещением от центра", "Не влиять" }

-- Настройки камеры
local cameraSettings = {
    { name = "Положение персонажа", variable = "cameraKeepCharacterCentered", default = 4, tooltip = "«В центре экрана» держит голову персонажа посередине. «Со смещением от центра» позволяет камере сдвинуть персонажа в сторону (CameraKeepCharacterCentered).", options = characterCenteredOptions },
    { name = "Автоматическая дистанция камеры", variable = "cameraControlEnable", default = 2, tooltip = "Камера сама подстраивается при входе в игру, посадке и спешивании.", options = toggleOptions },
}

-- Объём памяти для текстур внешности: первый пункт, 32 МБ, выбран по умолчанию.
local textureCacheSizeOptions = { "32 МБ", "64 МБ", "128 МБ", "256 МБ", "512 МБ", "1024 МБ" }
-- Первый пункт не меняет уже записанное значение клиента.
local leaveClientOptions = { "Не влиять", "Выключено", "Включено" }
local shadowModeOptions = { "Не влиять", "Только пятно", "Рядом с персонажем", "Статичное окружение", "Полный пересчёт" }
local shadowTextureSizeOptions = { "Не влиять", "1024", "2048" }
local shadowCascadeOptions = { "Не влиять", "1", "2", "3", "4" }

-- Настройки внешности на странице графики.
local graphicsSettings = {
    {
        name = "Кэш текстур внешности",
        variable = "componentTexCacheSize",
        default = 1,
        tooltip = "Объём памяти для собранных текстур внешности персонажей. Новый объём начинает действовать после полного перезапуска игры.",
        options = textureCacheSizeOptions,
    },
    {
        name = "Сборка внешности в отдельном потоке",
        variable = "componentThread",
        default = 1,
        tooltip = "Собирает текстуры внешности персонажей отдельно от кадра. Выключенное значение делает это в самом кадре и может дёргать картинку в толпе.",
        options = leaveClientOptions,
    },
}

-- Настройки теней на той же странице, под отдельным заголовком.
local shadowSettings = {
    {
        name = "Мягкие тени",
        variable = "shadowSoft",
        default = 1,
        tooltip = "Размывает края теней.",
        options = leaveClientOptions,
    },
    {
        name = "Режим теней",
        variable = "shadowMode",
        default = 1,
        tooltip = "Пятно под персонажем, тени только рядом с ним, статичные тени окружения или полный пересчёт теней у новых объектов.",
        options = shadowModeOptions,
    },
    {
        name = "Размер карты теней",
        variable = "shadowTextureSize",
        default = 1,
        tooltip = "Размер карты, в которую рисуются тени. Больший размер даёт более чёткие края и сильнее нагружает кадр.",
        options = shadowTextureSizeOptions,
    },
    {
        name = "Слои теней",
        variable = "shadowNumCascades",
        default = 1,
        tooltip = "Сколько слоёв тени покрывают дальнюю дистанцию. Меньше слоёв легче для быстрого полёта.",
        options = shadowCascadeOptions,
    },
    {
        name = "Сглаживание стыков теней",
        variable = "shadowBlendCascades",
        default = 1,
        tooltip = "Сглаживает видимый стык между слоями теней.",
        options = leaveClientOptions,
    },
}

-- Когда звучит голос локального задания: всегда, только на земле или никогда.
local localQuestVoiceOptions = { "Всегда", "Только на земле", "Никогда" }

-- Настройки заданий
local questSettings = {
    { name = "Переключение активного задания", variable = "questSuperTrackEnable", default = 2, tooltip = "Автоматическое переключение активного задания (Super Track).", options = toggleOptions },
    { name = "Внимание на локальные задания", variable = "questFocusLocalQuests", default = 2, tooltip = "Автоматически выбирать локальные задания при вхождении в область их выполнения с последующим возвратом предыдущего задания (если оно было выбрано).", options = toggleOptions },
    { name = "Внимание на главе сюжета", variable = "questLineFocus", default = 2, tooltip = "Автоматически выбирать задания из той же цепочки, что и текущее активное задание (если оно было выбрано).", options = toggleOptions },
    { name = "Озвучка локальных заданий", variable = "localQuestVoice", default = 1, tooltip = "«Всегда» оставляет голос локальных заданий. «Только на земле» оставляет его на земле и выключает в воздухе. «Никогда» выключает голос. Субтитры этой реплики пропадают вместе с голосом.", options = localQuestVoiceOptions },
}

-- Используем библиотеку SettingsHelper
local ensureNumericChoice = SettingsHelper.ensureNumericChoice
local ensureDropdownDefaults = SettingsHelper.ensureDropdownDefaults
local registerDropdown = SettingsHelper.registerDropdown
local registerProxyCheckbox = SettingsHelper.registerProxyCheckbox
local registerCVarCheckbox = SettingsHelper.registerCVarCheckbox
local addReloadButton = SettingsHelper.addReloadButton
local registerKeyBindingPicker = SettingsHelper.registerKeyBindingPicker

local function registerMainOptions(category, layout)
    registerDropdown(category, mainCategorySettings[1], function(value)
        ConsoleMenuDB.enableMacBook = value
        if _G.ApplyCVarSettings then
            _G.ApplyCVarSettings()
        end
    end)

    addReloadButton(layout, "Применить изменения")
end

local function registerHUDOptions(category, layout)
    -- Основные элементы
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Основные"))
    for _, setting in ipairs(hudSettingsMainElements) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end

    -- Настройки миникарты
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Миникарта"))
    for _, setting in ipairs(minimapSettings) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end

    -- Рамки противников и союзников
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Рамки противников и союзников"))
    for _, setting in ipairs(hudSettingsFrames) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end

    -- Панель команд
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Панель команд"))
    for _, setting in ipairs(hudSettingsCombat) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end

    -- Баффы и дебаффы
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Эффекты и ауры"))
    for _, setting in ipairs(hudSettingsBuffsAndDebuffs) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end

    -- Оповещения
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Оповещения"))
    for _, setting in ipairs(hudSettingsNotifications) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end

    -- Разное
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Разное"))
    for _, setting in ipairs(hudSettingsMisc) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end

    -- Геймплей
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Геймплей"))
    for _, setting in ipairs(hudSettingsGameplay) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
            if _G.ApplyCVarSettings then
                _G.ApplyCVarSettings()
            end
        end)
    end
end

local function registerStandardUIOptions(category, layout)
    for _, setting in ipairs(standardUISettings) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end
end

local function registerContextsOptions(category, layout)
    registerDropdown(category, contextsSettings[1], function(value)
        ConsoleMenuDB[contextsSettings[1].variable] = value
    end)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Исследование открытого мира"))

    registerDropdown(category, contextsSettings[2], function(value)
        ConsoleMenuDB[contextsSettings[2].variable] = value
        if ConsoleMenu and ConsoleMenu.ClearManualPrecombat then
            ConsoleMenu:ClearManualPrecombat()
        end
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
        if ConsoleMenu and ConsoleMenu.RefreshPlayerContext then
            ConsoleMenu:RefreshPlayerContext()
        end
    end)

    registerDropdown(category, keyBindingSettings[3], function(value)
        ConsoleMenuDB[keyBindingSettings[3].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

    registerDropdown(category, keyBindingSettings[4], function(value)
        ConsoleMenuDB[keyBindingSettings[4].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Верховая езда"))

    registerDropdown(category, keyBindingSettings[5], function(value)
        ConsoleMenuDB[keyBindingSettings[5].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

    registerDropdown(category, keyBindingSettings[6], function(value)
        ConsoleMenuDB[keyBindingSettings[6].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

end

local function registerKeyBindingOptions(category, layout)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Прерывание заклинания (вне боя)"))

    registerDropdown(category, keyBindingSettings[7], function(value)
        ConsoleMenuDB[keyBindingSettings[7].variable] = value
    end)

    registerKeyBindingPicker(
        category,
        layout,
        {
            name = "Клавиша для прерывания заклинания",
            variable = "stopCastingButton",
            defaultKey = "PAD2",
            tooltip = "Выберите, какая кнопка будет использоваться для прерывания заклинания.",
        },
        function(newKey)
            ConsoleMenuDB.stopCastingButton = newKey
        end
    )

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Автоматическое назначение дополнительных действий"))

    registerDropdown(category, keyBindingSettings[1], function(value)
        ConsoleMenuDB[keyBindingSettings[1].variable] = value
        if ConsoleMenu and ConsoleMenu.SetBindingsZoneAbility then
            ConsoleMenu:SetBindingsZoneAbility()
        end
    end)

    registerDropdown(category, keyBindingSettings[8], function(value)
        ConsoleMenuDB[keyBindingSettings[8].variable] = value
        if ConsoleMenu and ConsoleMenu.SetBindingsExtraAction then
            ConsoleMenu:SetBindingsExtraAction()
        end
        if ConsoleMenu and ConsoleMenu.SetBindingsZoneAbility then
            ConsoleMenu:SetBindingsZoneAbility()
        end
    end)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Игровой контроллер"))

    registerDropdown(category, keyBindingSettings[2], function(value)
        ConsoleMenuDB[keyBindingSettings[2].variable] = value
        if ConsoleMenu and ConsoleMenu.SetBaseKeyBindings then
            ConsoleMenu:SetBaseKeyBindings()
        end
    end)

    local clearBindingsInitializer = CreateSettingsButtonInitializer(
        "Очистить привязки контроллера",
        "Очистить привязки",
        function()
            if ConsoleMenu and ConsoleMenu.ClearControllerBindings then
                ConsoleMenu:ClearControllerBindings()
            end
        end,
        "Очищает все привязки клавиш контроллера.",
        true
    )

    layout:AddInitializer(clearBindingsInitializer)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Страницы и макросы"))

    registerDropdown(category, keyBindingSettings[3], function(value)
        ConsoleMenuDB[keyBindingSettings[3].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

    registerDropdown(category, keyBindingSettings[4], function(value)
        ConsoleMenuDB[keyBindingSettings[4].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

    registerDropdown(category, keyBindingSettings[5], function(value)
        ConsoleMenuDB[keyBindingSettings[5].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

    registerDropdown(category, keyBindingSettings[6], function(value)
        ConsoleMenuDB[keyBindingSettings[6].variable] = value
        if _G.ApplyMacroSettings then
            _G.ApplyMacroSettings()
        end
    end)

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Чат"))

    registerKeyBindingPicker(
        category,
        layout,
        {
            name = "Показать / скрыть чат",
            variable = "selectedChatButtonKey",
            defaultKey = "PAD5",
            tooltip = "Установить клавишу открытия чата. Нажмите кнопку и выберите клавишу.",
        },
        function(newKey)
            ConsoleMenuDB.selectedChatButtonKey = newKey
            -- Обновляем биндинг при изменении клавиши
            if ConsoleMenu and ConsoleMenu.SetupChatKeyBinding then
                ConsoleMenu:SetupChatKeyBinding()
            end
        end
    )
    
end

local function registerQuestOptions(category, layout)
    for _, setting in ipairs(questSettings) do
        registerDropdown(category, setting, function(value)
            ConsoleMenuDB[setting.variable] = value
        end)
    end
end

local function registerCameraOptions(category, layout)
    for _, setting in ipairs(cameraSettings) do
        local current = setting
        registerDropdown(category, current, function(value)
            ConsoleMenuDB[current.variable] = value
            if current.variable == "cameraControlEnable" and ConsoleMenu.OnCameraControlSettingChanged then
                ConsoleMenu:OnCameraControlSettingChanged(value == 1)
            elseif _G.ApplyCVarSettings then
                _G.ApplyCVarSettings()
            end
        end)
    end
end

-- Регистрирует раздел геймпада и сразу применяет выбранные переменные клиента.
local function registerGamepadOptions(category)
    for _, setting in ipairs(gamepadSettings) do
        local current = setting
        registerDropdown(category, current, function(value)
            ConsoleMenuDB[current.variable] = value
            if current.variable ~= "controllerVibration" and _G.ApplyCVarSettings then
                _G.ApplyCVarSettings()
            end
        end)
    end
end

-- Записывает пункт графики и сразу применяет его к клиенту.
local function registerGraphicsDropdown(category, setting)
    registerDropdown(category, setting, function(value)
        ConsoleMenuDB[setting.variable] = value
        if _G.ApplyCVarSettings then
            _G.ApplyCVarSettings()
        end
    end)
end

-- Регистрирует страницу графики: внешность сверху, тени отдельным блоком.
local function registerGraphicsOptions(category, layout)
    for _, setting in ipairs(graphicsSettings) do
        registerGraphicsDropdown(category, setting)
    end

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Тени"))
    for _, setting in ipairs(shadowSettings) do
        registerGraphicsDropdown(category, setting)
    end
end

-- Цели принятых заданий и доступные сюжеты. Компас берёт их из журнала и линий заданий.
local navigationQuestSwitches = {
    { name = "Цели заданий", variable = "questPOI", tooltip = "Показывает цели принятых заданий." },
    { name = "Местные сюжеты", variable = "questPOILocalStory", tooltip = "Показывает доступные местные сюжеты." },
}

-- Общие с миникартой фильтры заданий. Пишутся только в слежение.
local navigationSharedQuestFilters = {
    {
        name = "Малозначимые задания",
        filter = "TrivialQuests",
        variable = "CONSOLEMENU_NAV_TRIVIAL_QUESTS",
        tooltip = "Показывает малозначимые задания.",
    },
    {
        name = "Задания, выполненные отрядом",
        filter = "AccountCompletedQuests",
        variable = "CONSOLEMENU_NAV_ACCOUNT_QUESTS",
        tooltip = "Показывает задания, уже выполненные отрядом.",
    },
}

-- Локальные задания. Компас читает их отдельным запросом карты.
local navigationLocalQuestSwitches = {
    { name = "Локальные задания", variable = "questPOIWQ", tooltip = "Показывает локальные задания." },
}

-- Уточнения типа локального задания. Это не значки гонок и укротителей из общего списка карты.
local navigationLocalQuestTypeSwitches = {
    {
        name = "Битвы питомцев",
        variable = "showTamersWQ",
        tooltip = "Показывает локальные задания с битвами питомцев.",
    },
    {
        name = "Гонки с высшим пилотажем",
        variable = "dragonRidingRacesFilterWQ",
        tooltip = "Показывает локальные задания с гонками.",
    },
    {
        name = "Локальные задания основной профессии",
        variable = "primaryProfessionsFilter",
        tooltip = "Показывает локальные задания основной профессии.",
    },
    {
        name = "Локальные задания вспомогательной профессии",
        variable = "secondaryProfessionsFilter",
        tooltip = "Показывает локальные задания вспомогательной профессии.",
    },
}

-- Уточнения награды локального задания. Задание остаётся, если включена хотя бы одна его награда.
local navigationLocalQuestRewardSwitches = {
    { name = "Ресурсы", variable = "worldQuestFilterResources", tooltip = "Показывает локальные задания, наградой которых являются ресурсы." },
    { name = "Сила артефакта", variable = "worldQuestFilterArtifactPower", tooltip = "Показывает локальные задания, наградой которых является сила артефакта." },
    { name = "Материалы для профессий", variable = "worldQuestFilterProfessionMaterials", tooltip = "Показывает локальные задания, наградой которых являются материалы для профессий." },
    { name = "Золото", variable = "worldQuestFilterGold", tooltip = "Показывает локальные задания, наградой которых является золото." },
    { name = "Предметы", variable = "worldQuestFilterEquipment", tooltip = "Показывает локальные задания, наградой которых являются предметы." },
    { name = "Репутация", variable = "worldQuestFilterReputation", tooltip = "Показывает локальные задания, наградой которых является репутация." },
    { name = "Анима", variable = "worldQuestFilterAnima", tooltip = "Показывает локальные задания, наградой которых является анима." },
}

-- Значки мест, для которых у компаса есть свой рисунок и отдельный запрос.
local navigationPlaceSwitches = {
    { name = "Укротители", variable = "showTamers", tooltip = "Показывает укротителей боевых питомцев." },
    { name = "Значки гонок", variable = "dragonRidingRacesFilter", tooltip = "Показывает значки гонок." },
    { name = "Входы в подземелья", variable = "showDungeonEntrancesOnMap", tooltip = "Показывает входы в подземелья." },
    { name = "Входы в вылазки", variable = "showDelveEntrancesOnMap", tooltip = "Показывает входы в вылазки." },
    { name = "Отслеживаемые предметы", variable = "contentTrackingFilter", tooltip = "Показывает предметы, которые вы отслеживаете." },
}

local navigationPageReady = false
local trackingSettingVariables = {}
-- Пока галочка сама записывает слежение, ответные события игры не читают состояние заново.
local trackingApplyDepth = 0

-- Возвращает числовой идентификатор фильтра слежения по его имени.
local function TrackingFilterID(filterName)
    local filters = Enum and Enum.MinimapTrackingFilter
    if not filters then
        return nil
    end
    return filters[filterName]
end

-- Сообщает, включён ли фильтр слежения. Пока список слежения не загружен, возвращает ложь и не меняет игру.
local function IsTrackingFilterShown(filterID)
    if not filterID or not C_Minimap or not C_Minimap.IsFilteredOut then
        return false
    end

    local ok, filteredOut = pcall(C_Minimap.IsFilteredOut, filterID)
    if not ok or type(filteredOut) ~= "boolean" then
        return false
    end

    return not filteredOut
end

-- Включает или выключает фильтр слежения тем же путём, что меню миникарты.
-- Для двух фильтров заданий сначала обновляет галочку в игровых настройках заданий.
local function SetTrackingFilterShown(filterID, enabled)
    if not filterID or not C_Minimap or not C_Minimap.SetTracking or not MinimapUtil then
        return
    end

    trackingApplyDepth = trackingApplyDepth + 1

    pcall(function()
        local gameSettingName
        if filterID == TrackingFilterID("AccountCompletedQuests") then
            gameSettingName = "PROXY_ACCOUNT_COMPLETED_QUEST_FILTERING"
        elseif filterID == TrackingFilterID("TrivialQuests") then
            gameSettingName = "PROXY_TRIVIAL_QUEST_FILTERING"
        end

        local gameSettingReady = gameSettingName and Settings and Settings.GetSetting and Settings.GetSetting(gameSettingName)
        if gameSettingReady then
            MinimapUtil.SetTrackingFilterByFilterID(filterID, enabled)
        elseif not gameSettingName and MinimapUtil.SetTrackingFilterByFilterID then
            MinimapUtil.SetTrackingFilterByFilterID(filterID, enabled)
        else
            local index = MinimapUtil.GetFilterIndexForFilterID and MinimapUtil.GetFilterIndexForFilterID(filterID)
            if index then
                C_Minimap.SetTracking(index, enabled)
            end
        end
    end)

    trackingApplyDepth = trackingApplyDepth - 1
end

-- Значение фильтра слежения, которое игра считает исходным.
local function DefaultTrackingFilterShown(filterID)
    return function()
        if not filterID or not C_Minimap or not C_Minimap.GetDefaultTrackingValue then
            return false
        end

        local ok, value = pcall(C_Minimap.GetDefaultTrackingValue, filterID)
        if ok and type(value) == "boolean" then
            return value
        end

        return false
    end
end

-- Раскопки включены, только когда включены и значки большой карты, и слежение миникарты.
local function IsDigSiteShown()
    if not GetCVarBool or not GetCVarBool("digSites") then
        return false
    end

    return IsTrackingFilterShown(TrackingFilterID("Digsites"))
end

-- Записывает раскопки и на большую карту, и в слежение миникарты.
local function SetDigSiteShown(enabled)
    trackingApplyDepth = trackingApplyDepth + 1
    pcall(function()
        if SetCVar then
            SetCVar("digSites", enabled and "1" or "0")
        end

        SetTrackingFilterShown(TrackingFilterID("Digsites"), enabled)
    end)
    trackingApplyDepth = trackingApplyDepth - 1
end

-- Исходное состояние раскопок: оба хранилища должны быть включены по умолчанию.
local function DefaultDigSiteShown()
    local mapOn = GetCVarDefault and GetCVarDefault("digSites") == "1"
    local trackingOn = DefaultTrackingFilterShown(TrackingFilterID("Digsites"))()
    return mapOn and trackingOn
end

-- Запоминает галочку слежения, чтобы обновить её, когда то же состояние меняют в игре.
local function RememberTrackingSetting(variable)
    trackingSettingVariables[#trackingSettingVariables + 1] = variable
end

-- Заново читает галочки слежения, раскопок и общих фильтров заданий.
local function RefreshTrackingSettings()
    if trackingApplyDepth > 0 or not Settings or not Settings.NotifyUpdate then
        return
    end

    for index = 1, #trackingSettingVariables do
        pcall(Settings.NotifyUpdate, trackingSettingVariables[index])
    end
end

-- Добавляет галочку переключателя большой карты.
local function AddMapSwitch(category, setting)
    registerCVarCheckbox(category, setting)
end

-- Добавляет галочку фильтра слежения.
local function AddTrackingFilterSwitch(category, setting)
    local filterName = setting.filter
    registerProxyCheckbox(category, {
        name = setting.name,
        variable = setting.variable,
        tooltip = setting.tooltip,
        default = DefaultTrackingFilterShown(TrackingFilterID(filterName)),
        getValue = function()
            return IsTrackingFilterShown(TrackingFilterID(filterName))
        end,
        setValue = function(enabled)
            SetTrackingFilterShown(TrackingFilterID(filterName), enabled)
        end,
    })
    RememberTrackingSetting(setting.variable)
end

-- Обновляет галочки слежения, когда их меняют в меню карты.
local function StartNavigationTracking()
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("MINIMAP_UPDATE_TRACKING")
    frame:RegisterEvent("CVAR_UPDATE")
    frame:SetScript("OnEvent", function(_, event, cvarName)
        if event == "CVAR_UPDATE" and cvarName ~= "digSites" and cvarName ~= "minimapTrackedInfov4" then
            return
        end

        RefreshTrackingSettings()
    end)
end

-- Собирает страницу «Навигация» из значков, которые компас умеет показать.
local function registerNavigationOptions(category, layout)
    if navigationPageReady then
        return
    end
    navigationPageReady = true

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Задания"))
    for index = 1, #navigationQuestSwitches do
        AddMapSwitch(category, navigationQuestSwitches[index])
    end
    for index = 1, #navigationSharedQuestFilters do
        AddTrackingFilterSwitch(category, navigationSharedQuestFilters[index])
    end

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Локальные задания"))
    for index = 1, #navigationLocalQuestSwitches do
        AddMapSwitch(category, navigationLocalQuestSwitches[index])
    end
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Тип"))
    for index = 1, #navigationLocalQuestTypeSwitches do
        AddMapSwitch(category, navigationLocalQuestTypeSwitches[index])
    end
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Награды"))
    for index = 1, #navigationLocalQuestRewardSwitches do
        AddMapSwitch(category, navigationLocalQuestRewardSwitches[index])
    end

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Места"))
    for index = 1, #navigationPlaceSwitches do
        AddMapSwitch(category, navigationPlaceSwitches[index])
    end
    registerProxyCheckbox(category, {
        name = "Раскопки",
        variable = "CONSOLEMENU_NAV_DIGSITES",
        tooltip = "Показывает места раскопок.",
        default = DefaultDigSiteShown,
        getValue = IsDigSiteShown,
        setValue = SetDigSiteShown,
    })
    RememberTrackingSetting("CONSOLEMENU_NAV_DIGSITES")

    StartNavigationTracking()
end

local function RegisterOptions()
    if not Settings then
        return false
    end

    local mainCategory, mainLayout = Settings.RegisterVerticalLayoutCategory("ConsoleMenu")
    registerMainOptions(mainCategory, mainLayout)

    local hudCategory, hudLayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Элементы интерфейса")
    registerHUDOptions(hudCategory, hudLayout)

    local standardUICategory, standardUILayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Игровые окна")
    registerStandardUIOptions(standardUICategory, standardUILayout)

    local keyBindingsCategory, keyBindingsLayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Настройка клавиш")
    registerKeyBindingOptions(keyBindingsCategory, keyBindingsLayout)

    local gamepadCategory = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Геймпад")
    registerGamepadOptions(gamepadCategory)

    local contextsCategory, contextsLayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Ситуации")
    registerContextsOptions(contextsCategory, contextsLayout)

    local questCategory, questLayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Задания")
    registerQuestOptions(questCategory, questLayout)

    if not navigationPageReady then
        local navigationSettingsCategory, navigationSettingsLayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Навигация")
        registerNavigationOptions(navigationSettingsCategory, navigationSettingsLayout)
    end

    local cameraCategory, cameraLayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Камера")
    registerCameraOptions(cameraCategory, cameraLayout)

    local graphicsCategory, graphicsLayout = Settings.RegisterVerticalLayoutSubcategory(mainCategory, "Графика")
    registerGraphicsOptions(graphicsCategory, graphicsLayout)

    Settings.RegisterAddOnCategory(mainCategory)

    return true
end

local function InitializeOptions()
    if Settings then
        RegisterOptions()
    else
        local frame = CreateFrame("Frame")
        frame:RegisterEvent("ADDON_LOADED")
        frame:SetScript("OnEvent", function(self, _, addonName)
            if (addonName == "Blizzard_Options" or addonName == "Blizzard_ClientSavedVariables") and Settings then
                RegisterOptions()
                self:UnregisterEvent("ADDON_LOADED")
            end
        end)

        if C_Timer then
            C_Timer.After(1, function()
                if Settings then
                    RegisterOptions()
                end
            end)
        end
    end
end

ConsoleMenu.InitializeOptions = InitializeOptions
