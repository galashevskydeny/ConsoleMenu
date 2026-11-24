-- Difficulty.lua
-- Сложность подземелья и рейда у близкого входа.
-- Значение хранится у персонажа на сервере, настройки клиента не меняются.

local ConsoleMenu = _G.ConsoleMenu
local Compass = ConsoleMenu.Compass
local PointType = Compass.PointType

local DIFFICULTY_HINT = "Сложность"
local HINT_BINDING = "PADDLEFTRIGHT"
local MYTHIC_RAID_ID = 16

-- Зазор под строкой сложности, в пикселях экрана.
local ICON_GAP = 14
-- Значок с рамки миникарты под строкой сложности.
local ICON_SIZE = 20
-- Значки сложности с рамки миникарты: обычная, героическая и эпохальная.
local DIFFICULTY_ICON = {
    normal = "ui-hud-minimap-guildbanner-normal-large",
    heroic = "ui-hud-minimap-guildbanner-heroic-large",
    mythic = "ui-hud-minimap-guildbanner-mythic-large",
}

-- Пункты подземелья: обычный, героический, эпохальный.
local DUNGEON_CHOICES = {
    { id = 1, token = "PLAYER_DIFFICULTY1" },
    { id = 2, token = "PLAYER_DIFFICULTY2" },
    { id = 23, token = "PLAYER_DIFFICULTY6" },
}

-- Пункты современного рейда.
local RAID_CHOICES = {
    { id = 14, token = "PLAYER_DIFFICULTY1" },
    { id = 15, token = "PLAYER_DIFFICULTY2" },
    { id = 16, token = "PLAYER_DIFFICULTY6" },
}

-- Размер старого рейда.
local LEGACY_CHOICES = {
    { id = 3, token = "RAID_DIFFICULTY1" },
    { id = 4, token = "RAID_DIFFICULTY2" },
}

-- Возвращает запасное название пункта.
local function FallbackName(choice)
    local name = _G[choice.token]
    if type(name) == "string" and name ~= "" then
        return name
    end
    return ""
end

-- Возвращает название сложности на языке клиента.
local function DifficultyName(id, fallback)
    if type(GetDifficultyInfo) == "function" then
        local name = GetDifficultyInfo(id)
        if type(name) == "string" and name ~= "" then
            return name
        end
    end
    return fallback or ""
end

-- Приводит размер старого рейда к обычному виду: героический отличается только на два номера.
local function NormalizeLegacyID(id)
    id = tonumber(id)
    if not id then
        return nil
    end
    if id > 4 and id <= 6 then
        return id - 2
    end
    return id
end

-- Истина, пока сложность этого вида менять нельзя.
local function ChangeLocked(family)
    if DifficultyUtil and DifficultyUtil.InStoryRaid and DifficultyUtil.InStoryRaid() then
        return true
    end
    if IsInInstance() then
        return true
    end
    if IsInGroup() and not UnitIsGroupLeader("player") then
        return true
    end
    if family ~= "legacy" then
        return false
    end
    if IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then
        return true
    end
    local mythicID = DifficultyUtil and DifficultyUtil.ID and DifficultyUtil.ID.PrimaryRaidMythic or MYTHIC_RAID_ID
    if Compass.Number(GetRaidDifficultyID()) == mythicID then
        return true
    end
    if type(CanChangePlayerDifficulty) == "function" and CanChangePlayerDifficulty() then
        local revealed, _, _, instanceDifficultyID, _, _, _, isDynamic = pcall(GetInstanceInfo)
        instanceDifficultyID = Compass.Number(instanceDifficultyID)
        if revealed and not Compass.IsSecret(isDynamic) and isDynamic == true and instanceDifficultyID then
            local toggleID = select(7, GetDifficultyInfo(instanceDifficultyID))
            if Compass.Number(toggleID) then
                return true
            end
        end
    end
    return false
end

-- Истина, если пункт доступен этому персонажу.
local function ChoiceAvailable(family, id)
    if type(GetDifficultyInfo) ~= "function" then
        return true
    end
    local name, _, _, _, _, displayMythic = GetDifficultyInfo(id)
    if Compass.IsSecret(name) or type(name) ~= "string" or name == "" then
        return false
    end
    if family == "dungeon" and DifficultyUtil and DifficultyUtil.IsDungeonDifficultyEnabled then
        return DifficultyUtil.IsDungeonDifficultyEnabled(id) and true or false
    end
    if family == "dungeon" and id == 23 then
        if Compass.IsSecret(displayMythic) then
            return false
        end
        return displayMythic and true or false
    end
    if family == "raid" and DifficultyUtil and DifficultyUtil.IsRaidDifficultyEnabled then
        return DifficultyUtil.IsRaidDifficultyEnabled(id) and true or false
    end
    return true
end

-- Достаёт номер подземелья из ссылки путеводителя.
local function JournalIDFromLink(link)
    link = Compass.Readable(link)
    if type(link) ~= "string" then
        return nil
    end
    return Compass.Number(tonumber(link:match("journal:0:(%d+)")))
end

-- Возвращает подземелье, которое путеводитель считает выбранным сейчас.
local function CurrentJournalID()
    local journal = _G.EncounterJournal
    local fromFrame = journal and Compass.Number(journal.instanceID)
    if type(EJ_GetInstanceInfo) ~= "function" then
        return fromFrame
    end
    local revealed, _, _, _, _, _, _, _, link = pcall(EJ_GetInstanceInfo)
    if not revealed then
        return fromFrame
    end
    return JournalIDFromLink(link) or fromFrame
end

-- Истина, пока окно путеводителя открыто и смену страницы будет видно.
local function JournalIsOpen()
    local journal = _G.EncounterJournal
    return journal and journal.IsShown and journal:IsShown() and true or false
end

-- Возвращает путеводитель на прежнее подземелье.
local function RestoreJournal(previous)
    if previous and type(EJ_SelectInstance) == "function" then
        pcall(EJ_SelectInstance, previous)
    end
    local journal = _G.EncounterJournal
    if journal then
        journal.instanceID = previous
    end
end

-- Спрашивает путеводитель и возвращает прежнее подземелье на место.
-- Второй результат истинен только когда выбор действительно сменился на нужное подземелье.
local function WithJournalInstance(journalInstanceID, visitor)
    journalInstanceID = Compass.Number(journalInstanceID)
    if not journalInstanceID or journalInstanceID <= 0 then
        return nil, false
    end
    if type(EJ_SelectInstance) ~= "function" or type(EJ_IsValidInstanceDifficulty) ~= "function" then
        return nil, false
    end
    local previous = CurrentJournalID()
    if not previous then
        return nil, false
    end
    if JournalIsOpen() and previous ~= journalInstanceID then
        return nil, false
    end
    local switched = false
    if previous ~= journalInstanceID then
        local selected = pcall(EJ_SelectInstance, journalInstanceID)
        switched = true
        if not selected or CurrentJournalID() ~= journalInstanceID then
            RestoreJournal(previous)
            return nil, false
        end
    end
    local ok, value = pcall(visitor)
    if switched then
        RestoreJournal(previous)
    end
    if not ok then
        return nil, false
    end
    return value, true
end

-- Оставляет номера, которые принимает выбранное подземелье путеводителя.
-- Второй результат истинен, когда путеводитель ответил именно про этот вход.
local function SupportedIDs(journalInstanceID, choices)
    local supported, proven = WithJournalInstance(journalInstanceID, function()
        local ids = {}
        for index = 1, #choices do
            local id = choices[index].id
            if EJ_IsValidInstanceDifficulty(id) then
                ids[#ids + 1] = id
            end
        end
        return ids
    end)
    if not proven or type(supported) ~= "table" then
        return nil, false
    end
    if #supported == 0 then
        return nil, true
    end
    return supported, true
end

-- Собирает запасной современный набор, пока путеводитель ещё не ответил.
local function ModernFallback()
    local fallback = {}
    for index = 1, #RAID_CHOICES do
        fallback[index] = RAID_CHOICES[index].id
    end
    return fallback
end

-- Собирает номера пунктов, которые путеводитель оставил для входа.
-- Третий результат истинен только для подтверждённого ответа. Его можно запоминать.
local function ResolveChoices(kind, journalInstanceID)
    if kind == PointType.Dungeon then
        local supported, proven = SupportedIDs(journalInstanceID, DUNGEON_CHOICES)
        if supported then
            return "dungeon", supported, true
        end
        if proven then
            return "dungeon", {}, true
        end
        local fallback = {}
        for index = 1, #DUNGEON_CHOICES do
            fallback[index] = DUNGEON_CHOICES[index].id
        end
        return "dungeon", fallback, false
    end
    if kind ~= PointType.Raid then
        return nil
    end
    local modern, modernProven = SupportedIDs(journalInstanceID, RAID_CHOICES)
    if modern then
        return "raid", modern, true
    end
    if not modernProven then
        return "raid", ModernFallback(), false
    end
    local legacy, legacyProven = SupportedIDs(journalInstanceID, LEGACY_CHOICES)
    if legacy then
        return "legacy", legacy, true
    end
    if legacyProven then
        return "raid", {}, true
    end
    return "raid", ModernFallback(), false
end

-- Возвращает описание пункта по номеру.
local function ChoiceByID(family, id)
    local choices = DUNGEON_CHOICES
    if family == "raid" then
        choices = RAID_CHOICES
    elseif family == "legacy" then
        choices = LEGACY_CHOICES
    end
    for index = 1, #choices do
        if choices[index].id == id then
            return choices[index]
        end
    end
end

-- Возвращает текущий номер сложности этого вида.
local function CurrentID(family)
    if family == "dungeon" then
        return Compass.Number(GetDungeonDifficultyID())
    end
    if family == "legacy" then
        return NormalizeLegacyID(Compass.Number(GetLegacyRaidDifficultyID()))
    end
    return Compass.Number(GetRaidDifficultyID())
end

-- Записывает сложность так же, как меню рамки игрока.
local function CommitDifficulty(family, id)
    if family == "dungeon" then
        if type(SetDungeonDifficultyID) == "function" then
            SetDungeonDifficultyID(id)
        end
        return
    end
    if family == "legacy" then
        if type(SetRaidDifficulties) == "function" then
            SetRaidDifficulties(false, id)
        elseif type(SetLegacyRaidDifficultyID) == "function" then
            SetLegacyRaidDifficultyID(id)
        end
        return
    end
    if type(SetRaidDifficulties) == "function" then
        SetRaidDifficulties(true, id)
    elseif type(SetRaidDifficultyID) == "function" then
        SetRaidDifficultyID(id)
    end
end

-- Пауза перед повторным вопросом, если путеводитель не подтвердил набор.
local JOURNAL_RETRY_SECONDS = 2

-- Возвращает запомненный набор номеров для входа.
-- Неподтверждённый ответ не записывается: иначе старый рейд навсегда получит современный набор.
local function CachedIDs(self, marker)
    local lists = self.difficultyLists
    if not lists then
        lists = {}
        self.difficultyLists = lists
    end
    local key = (marker.journalInstanceID or 0) .. ":" .. (marker.kind or "")
    local cached = lists[key]
    if cached then
        return cached.family, cached.ids
    end
    local holds = self.difficultyListHolds
    if holds and holds[key] and GetTime() < holds[key] then
        local family, ids = ResolveChoices(marker.kind, nil)
        return family, ids
    end
    local family, ids, confirmed = ResolveChoices(marker.kind, marker.journalInstanceID)
    if not family then
        return nil
    end
    if confirmed then
        lists[key] = { family = family, ids = ids }
    else
        holds = holds or {}
        self.difficultyListHolds = holds
        holds[key] = GetTime() + JOURNAL_RETRY_SECONDS
    end
    return family, ids
end

-- Собирает доступные пункты и текущее название для входа.
function Compass:DifficultyOffer(marker)
    if not marker or (marker.kind ~= PointType.Dungeon and marker.kind ~= PointType.Raid) then
        return nil
    end
    local family, ids = CachedIDs(self, marker)
    if not family or not ids then
        return nil
    end
    local options = {}
    for index = 1, #ids do
        local id = ids[index]
        if ChoiceAvailable(family, id) then
            local choice = ChoiceByID(family, id)
            options[#options + 1] = {
                id = id,
                name = DifficultyName(id, choice and FallbackName(choice) or ""),
            }
        end
    end
    local current = CurrentID(family)
    local name
    for index = 1, #options do
        if options[index].id == current then
            name = options[index].name
            break
        end
    end
    if not name or name == "" then
        local choice = ChoiceByID(family, current)
        name = DifficultyName(current, choice and FallbackName(choice) or "")
    end
    if not name or name == "" then
        return nil
    end
    local locked = ChangeLocked(family)
    local found = false
    for index = 1, #options do
        if options[index].id == current then
            found = true
            break
        end
    end
    local canStep = not locked and #options >= 1 and ((not found) or #options >= 2)
    return {
        family = family,
        options = options,
        current = current,
        name = name,
        canStep = canStep,
    }
end

-- Возвращает название сложности, можно ли её менять и номер текущего пункта.
function Compass:DifficultyCaption(marker)
    local offer = self:DifficultyOffer(marker)
    if not offer then
        return nil
    end
    return offer.name, offer.canStep and true or false, offer.current
end

-- Подбирает значок по свойствам сложности: эпохальная, героическая или обычная.
local function DifficultyIconAtlas(difficultyID)
    local isHeroic, displayHeroic, displayMythic
    if type(GetDifficultyInfo) == "function" then
        local name
        name, _, isHeroic, _, displayHeroic, displayMythic = GetDifficultyInfo(difficultyID)
        if Compass.IsSecret(name) or Compass.IsSecret(isHeroic) or Compass.IsSecret(displayHeroic) or Compass.IsSecret(displayMythic) then
            isHeroic, displayHeroic, displayMythic = nil, nil, nil
        end
    end
    if displayMythic or difficultyID == 23 or difficultyID == 16 then
        return DIFFICULTY_ICON.mythic
    end
    if isHeroic or displayHeroic or difficultyID == 2 or difficultyID == 15 then
        return DIFFICULTY_ICON.heroic
    end
    return DIFFICULTY_ICON.normal
end

-- Ставит значок по центру под строкой сложности.
function Compass:LayoutDifficultyIcon(owner, caption, difficultyID)
    if not owner or not caption then
        return 0
    end
    local icon = owner.difficultyIcon
    local textWidth = caption:GetStringWidth()
    local textHeight = caption:GetStringHeight()
    if not difficultyID or not textWidth or textWidth <= 0 or not textHeight or textHeight <= 0 then
        if icon then
            icon:Hide()
        end
        return 0
    end
    if not icon then
        icon = caption:GetParent():CreateTexture(nil, "OVERLAY")
        icon:SetDrawLayer("OVERLAY", 1)
        owner.difficultyIcon = icon
    end
    local atlas = DifficultyIconAtlas(difficultyID)
    if icon.difficultyAtlas ~= atlas then
        if not icon:SetAtlas(atlas) then
            icon:Hide()
            return 0
        end
        icon.difficultyAtlas = atlas
    end
    icon:SetSize(ICON_SIZE, ICON_SIZE)
    icon:SetSnapToPixelGrid(false)
    icon:SetTexelSnappingBias(0)
    local gap = Compass.Pixel:Multiple(ICON_GAP, caption:GetEffectiveScale())
    icon:ClearAllPoints()
    icon:SetPoint("TOP", caption, "CENTER", 0, -(textHeight / 2 + gap))
    icon:Show()
    return gap + ICON_SIZE
end

-- Подгоняет область щелчка под строку и значок под ней.
-- Возвращает истину, пока по строке можно нажимать.
function Compass:PlaceDifficultyHit(hit, caption, interactive, below)
    if not hit then
        return false
    end
    if not interactive then
        hit:Hide()
        hit:EnableMouse(false)
        return false
    end
    local textWidth = caption and caption:GetStringWidth() or 0
    local textHeight = caption and caption:GetStringHeight() or 0
    if not textWidth or textWidth <= 0 then
        hit:Hide()
        hit:EnableMouse(false)
        return false
    end
    below = below or 0
    local height = (textHeight or 0) + below
    if height < 16 then
        height = 16
    end
    hit:ClearAllPoints()
    hit:SetPoint("CENTER", caption, "CENTER", 0, -below / 2)
    hit:SetSize(math.max(textWidth, 24), height)
    hit:EnableMouse(true)
    hit:Show()
    return true
end

-- Истина, если область щелчка центральной строки не совпадает с разрешением менять сложность.
function Compass:DetailHitStale(interactive, hitShown)
    local want = interactive and true or false
    local current = self.detailDifficultyInteractive and true or false
    if want ~= current then
        return true
    end
    return want and not hitShown
end

-- Выбирает соседний доступный пункт.
local function NextID(options, current, direction)
    local count = #options
    if count == 0 then
        return nil
    end
    local index
    for optionIndex = 1, count do
        if options[optionIndex].id == current then
            index = optionIndex
            break
        end
    end
    if not index then
        if direction < 0 then
            return options[count].id
        end
        return options[1].id
    end
    local nextIndex = index + direction
    if nextIndex < 1 then
        nextIndex = count
    elseif nextIndex > count then
        nextIndex = 1
    end
    if options[nextIndex].id == current then
        return nil
    end
    return options[nextIndex].id
end

-- Переключает сложность на один пункт в заданную сторону.
function Compass:StepDifficulty(family, options, direction)
    if ChangeLocked(family) then
        return
    end
    local id = NextID(options, CurrentID(family), direction)
    if not id or id == CurrentID(family) then
        return
    end
    CommitDifficulty(family, id)
    self.renderDirty = true
end

-- Переключает сложность щелчком по левой или правой половине строки.
function Compass:ClickDifficulty(hit)
    local owner = hit and hit.owner
    local marker = owner and owner.marker
    if not owner or not owner.difficultyInteractive or not marker then
        return
    end
    local offer = self:DifficultyOffer(marker)
    if not offer or not offer.canStep then
        return
    end
    local scale = hit:GetEffectiveScale()
    local cursorX = GetCursorPosition() / scale
    local left = hit:GetLeft()
    local width = hit:GetWidth()
    local direction = 1
    if left and width and width > 0 and cursorX < left + width / 2 then
        direction = -1
    end
    self:StepDifficulty(offer.family, offer.options, direction)
end

-- Оставляет только пункты, которые есть в каждом списке.
local function SharedOptions(lists)
    local first = lists[1]
    if not first then
        return nil
    end
    local shared = {}
    for index = 1, #first do
        local id = first[index].id
        local keep = true
        for listIndex = 2, #lists do
            local found
            local other = lists[listIndex]
            for otherIndex = 1, #other do
                if other[otherIndex].id == id then
                    found = true
                    break
                end
            end
            if not found then
                keep = false
                break
            end
        end
        if keep then
            shared[#shared + 1] = first[index]
        end
    end
    return shared
end

-- Готовит невидимые кнопки, на которые временно сажается крестовина.
local function EnsurePadButtons(self)
    if self.difficultyPadFrame or not self.frame then
        return self.difficultyPadFrame
    end
    local frame = CreateFrame("Frame", nil, self.frame)
    frame:Hide()
    local previous = CreateFrame("Button", "CompassDifficultyPreviousButton", frame)
    previous:SetScript("OnClick", function()
        local offer = Compass.difficultyPadOffer
        if offer then
            Compass:StepDifficulty(offer.family, offer.options, -1)
        end
    end)
    local nextButton = CreateFrame("Button", "CompassDifficultyNextButton", frame)
    nextButton:SetScript("OnClick", function()
        local offer = Compass.difficultyPadOffer
        if offer then
            Compass:StepDifficulty(offer.family, offer.options, 1)
        end
    end)
    frame.previous, frame.nextButton = previous, nextButton
    self.difficultyPadFrame = frame
    return frame
end

-- Занимает или отпускает крестовину. Назначения кнопок в настройках клиента не пишет.
local function ApplyPadBindings(self, active)
    local frame = EnsurePadButtons(self)
    if not frame then
        return
    end
    ClearOverrideBindings(frame)
    self.difficultyPadBound = false
    if not active then
        self.difficultyPadOffer = nil
        return
    end
    SetOverrideBindingClick(frame, true, "PADDLEFT", frame.previous:GetName(), "LeftButton")
    SetOverrideBindingClick(frame, true, "PADDRIGHT", frame.nextButton:GetName(), "LeftButton")
    self.difficultyPadBound = true
end

-- Кнопки, которые занимает переключатель. Их прежние подсказки в этот момент лгут.
local OVERRIDDEN_BINDINGS = {
    PADDLEFT = true,
    PADDRIGHT = true,
}

-- Запоминает убранную подсказку, чтобы вернуть её, когда переключатель погаснет.
local function RememberSuppressedHint(self, item)
    if not item or not item.binding or item.binding == HINT_BINDING then
        return
    end
    local saved = self.difficultySuppressedHints
    if not saved then
        saved = {}
        self.difficultySuppressedHints = saved
    end
    for index = 1, #saved do
        local old = saved[index]
        if old.binding == item.binding and old.title == item.title then
            return
        end
    end
    saved[#saved + 1] = {
        binding = item.binding,
        title = item.title,
        stackCount = item.stackCount,
    }
end

-- Убирает подсказки способностей с крестовины, пока она переключает сложность.
local function SuppressOverriddenHints(self)
    local frame = ConsoleMenuFrame and ConsoleMenuFrame.KeysFrame
    local items = frame and frame.Items
    if not items then
        return false
    end
    local kept = {}
    local removed = false
    for index = 1, #items do
        local item = items[index]
        if item and OVERRIDDEN_BINDINGS[item.binding] then
            RememberSuppressedHint(self, item)
            removed = true
        elseif item then
            kept[#kept + 1] = item
        end
    end
    if not removed then
        return false
    end
    for index = 1, #items do
        items[index] = kept[index]
    end
    return true
end

-- Возвращает подсказки, которые переключатель на время убрал.
local function RestoreSuppressedHints(self)
    local saved = self.difficultySuppressedHints
    if not saved then
        return false
    end
    self.difficultySuppressedHints = nil
    for index = 1, #saved do
        local item = saved[index]
        ConsoleMenu:AddKeysFrameItem(item.binding, item.title, item.stackCount)
    end
    return #saved > 0
end

-- Истина, если подсказка сложности уже есть в списке кнопок.
local function HintPresent()
    local frame = ConsoleMenuFrame and ConsoleMenuFrame.KeysFrame
    local items = frame and frame.Items
    if not items then
        return false
    end
    for index = 1, #items do
        local item = items[index]
        if item and item.binding == HINT_BINDING and item.title == DIFFICULTY_HINT then
            return true
        end
    end
    return false
end

-- Собирает общую сложность видимых строк, если на экране один вид входа.
function Compass:DifficultyPadOffer()
    if not self.frame or not self.frame:IsShown() or self.appliedHidden then
        return nil
    end
    if ConsoleMenu:GetPlayerContext() ~= "exploring" or not ConsoleMenu:IsGamePadActive() then
        return nil
    end
    local reflow = self.nearbyReflowPhase
    if reflow == "hide" or reflow == "move" then
        return nil
    end
    local slots = self.markerSlots
    if not slots then
        return nil
    end
    local family
    local lists = {}
    for index = 1, #slots do
        local button = slots[index]
        if button.difficultyInteractive and button.labelShown and button.marker then
            local offer = self:DifficultyOffer(button.marker)
            if offer and offer.canStep then
                if family and family ~= offer.family then
                    return nil
                end
                family = offer.family
                lists[#lists + 1] = offer.options
            end
        end
    end
    if self.detailDifficultyInteractive and self.detailShown and self.detailMarker then
        local offer = self:DifficultyOffer(self.detailMarker)
        if offer and offer.canStep then
            if family and family ~= offer.family then
                return nil
            end
            family = offer.family
            lists[#lists + 1] = offer.options
        end
    end
    if not family then
        return nil
    end
    local options = SharedOptions(lists)
    local current = CurrentID(family)
    if not options or (not NextID(options, current, 1) and not NextID(options, current, -1)) then
        return nil
    end
    return { family = family, options = options }
end

-- Обновляет временный перехват крестовины и подсказку «Сложность».
-- После пересборки списка подсказок строка возвращается сама: проверка идёт при каждом вызове.
function Compass:RefreshDifficultyControls(_restoreHint)
    if not self.frame then
        return
    end
    local offer = self:DifficultyPadOffer()
    local signature
    if offer then
        local ids = {}
        for index = 1, #offer.options do
            ids[index] = offer.options[index].id
        end
        signature = offer.family .. ":" .. table.concat(ids, ",")
    else
        signature = ""
    end
    if signature ~= self.difficultyPadSignature then
        self.difficultyPadSignature = signature
        self.difficultyPadOffer = offer
        ApplyPadBindings(self, offer ~= nil)
    end
    local showHint = offer ~= nil
    local changed = false
    if showHint then
        if SuppressOverriddenHints(self) then
            changed = true
        end
        if not HintPresent() then
            local displaced = ConsoleMenu:EnsureKeysFrameItem(HINT_BINDING, DIFFICULTY_HINT)
            RememberSuppressedHint(self, displaced)
            changed = true
        end
    else
        if HintPresent() then
            ConsoleMenu:DeleteKeysFrameItem(HINT_BINDING, DIFFICULTY_HINT)
            changed = true
        end
        if RestoreSuppressedHints(self) then
            changed = true
        end
    end
    if changed then
        ConsoleMenu:UpdateKeysFrame()
    end
end
