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
    { name = "Получение валюты", variable = "currencyDisplayUpdateStyle", default = 1, tooltip = "Управляет отображением уведомлений о получении валюты.", options = hudUpdateDropdownOptions },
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

-- Когда сама включается подготовка к бою: на любом существе, которое можно ударить, или только на враждебных.
local combatPreparationOptions = { "Всегда", "Только враждебные" }

-- Настройки контекстов
local contextsSettings = {
    { name = "Переключение страниц панели команд", variable = "actionBarPageSwitching", default = 2, tooltip = "Управляет переключением страниц панели команд автоматически в зависимости от контекста игрока (в бою, на транспорте, при рассмотрении дружественного игрока и другие).", options = toggleOptions },
    { name = "Подготовка к бою", variable = "combatPreparation", default = 1, tooltip = "«Всегда» включает подготовку к бою при наведении на любое существо, которое можно атаковать. «Только враждебные» включает её только при наведении на враждебных существ; нейтральные её не включают.", options = combatPreparationOptions },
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

-- Настройки заданий
local questSettings = {
    { name = "Переключение активного задания", variable = "questSuperTrackEnable", default = 2, tooltip = "Автоматическое переключение активного задания (Super Track).", options = toggleOptions },
    { name = "Внимание на локальные задания", variable = "questFocusLocalQuests", default = 2, tooltip = "Автоматически выбирать локальные задания при вхождении в область их выполнения с последующим возвратом предыдущего задания (если оно было выбрано).", options = toggleOptions },
    { name = "Внимание на главе сюжета", variable = "questLineFocus", default = 2, tooltip = "Автоматически выбирать задания из той же цепочки, что и текущее активное задание (если оно было выбрано).", options = toggleOptions },
}

-- Используем библиотеку SettingsHelper
local ensureNumericChoice = SettingsHelper.ensureNumericChoice
local ensureDropdownDefaults = SettingsHelper.ensureDropdownDefaults
local registerDropdown = SettingsHelper.registerDropdown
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
