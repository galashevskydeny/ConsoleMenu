-- LocalQuestVoice.lua
-- Выключает голос локального задания, убирает портрет и субтитры той же реплики.

local ConsoleMenu = _G.ConsoleMenu

-- Значения пункта «Озвучка локальных заданий»: голос звучит всегда, только на земле или никогда.
local VOICE_ALWAYS = 1
local VOICE_ON_GROUND = 2
local VOICE_NEVER = 3

-- Как часто проверять, не оторвался ли персонаж от земли, пока реплика видна.
local AIRBORNE_WATCH_INTERVAL = 0.2

-- Повторная проверка отрыва от земли.
local airborneWatch

-- Запуск реплики уже запомнен.
local playCurrentHooked = false

-- Текст выключенной реплики и момент, до которого её субтитры не показываются.
local mutedLineText
local mutedLineUntil = 0

-- Реплики персонажей, которые аддон показывает как субтитры.
local monsterSubtitleEvents = {
    CHAT_MSG_MONSTER_SAY = true,
    CHAT_MSG_MONSTER_YELL = true,
    CHAT_MSG_MONSTER_WHISPER = true,
    CHAT_MSG_MONSTER_EMOTE = true,
}

-- Возвращает истину, если значение скрыто клиентом и его нельзя прочитать.
local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

-- Переносит действие на следующий кадр.
local function OnNextFrame(callback)
    if RunNextFrame then
        RunNextFrame(callback)
        return
    end

    C_Timer.After(0, callback)
end

-- Останавливает повторную проверку отрыва от земли.
local function StopAirborneWatch()
    if airborneWatch then
        airborneWatch:Cancel()
        airborneWatch = nil
    end
end

-- Возвращает истину, если персонаж не стоит на земле.
local function IsPlayerOffGround()
    local flying = IsFlying and IsFlying()
    if not IsSecret(flying) and flying then
        return true
    end

    local falling = IsFalling and IsFalling()
    if not IsSecret(falling) and falling then
        return true
    end

    local onTaxi = UnitOnTaxi and UnitOnTaxi("player")
    if not IsSecret(onTaxi) and onTaxi then
        return true
    end

    if C_PlayerInfo and C_PlayerInfo.GetGlidingInfo then
        local isGliding = C_PlayerInfo.GetGlidingInfo()
        if not IsSecret(isGliding) and isGliding then
            return true
        end
    end

    return false
end

-- Убирает цветовые метки и лишние пробелы. Скрытую клиентом строку не изменяет.
local function PlainText(value)
    if type(value) ~= "string" or IsSecret(value) then
        return nil
    end

    local plain = value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    plain = plain:gsub("%s+", " ")
    plain = plain:match("^%s*(.-)%s*$")
    if not plain or plain == "" then
        return nil
    end

    return plain
end

-- Возвращает истину, если фрагмент субтитров принадлежит тексту реплики.
local function LineIsPartOf(fragment, whole)
    local part = PlainText(fragment)
    local full = PlainText(whole)
    if not part or not full then
        return false
    end

    if part == full then
        return true
    end

    if #part >= 12 and full:find(part, 1, true) then
        return true
    end

    if #full >= 12 and part:find(full, 1, true) then
        return true
    end

    return false
end

-- Возвращает имя, текст и длительность текущей реплики говорящей головы.
local function CurrentTalkingHeadLine()
    if not C_TalkingHead or not C_TalkingHead.GetCurrentLineInfo then
        return nil
    end

    local _, _, _, duration, _, _, name, text = C_TalkingHead.GetCurrentLineInfo()
    return name, text, duration
end

-- Запоминает текст выключенной реплики, чтобы не показать её субтитры.
local function RememberMutedLine()
    local _, text, duration = CurrentTalkingHeadLine()
    local seconds = 2
    if type(duration) == "number" and not IsSecret(duration) and duration > 0 then
        seconds = duration + 0.5
    end

    mutedLineUntil = GetTime() + seconds
    if text and not IsSecret(text) then
        mutedLineText = text
    end
end

-- Убирает из очереди субтитры уже выключенной реплики.
local function HideMutedSubtitles()
    local subtitle = ConsoleMenu.Subtitle
    local queue = subtitle and subtitle.queue
    if not queue then
        return
    end

    local now = GetTime()
    local removed = false
    for index = #queue, 1, -1 do
        local item = queue[index]
        local sameLine = item and LineIsPartOf(item.text, mutedLineText)
        local secretMonsterLine = item
            and monsterSubtitleEvents[item.event]
            and IsSecret(item.text)
            and now <= mutedLineUntil
            and item.startTime
            and not IsSecret(item.startTime)
            and item.startTime >= now - 2
        if sameLine or secretMonsterLine then
            table.remove(queue, index)
            removed = true
        end
    end

    if removed and ConsoleMenu.SubtitleFrameUpdate then
        ConsoleMenu:SubtitleFrameUpdate()
    end
end

-- Возвращает истину, если голос локального задания сейчас нужно выключить.
local function ShouldMuteVoice()
    local mode = ConsoleMenuDB and ConsoleMenuDB.localQuestVoice or VOICE_ALWAYS
    if mode == VOICE_NEVER then
        return true
    end

    if mode == VOICE_ON_GROUND then
        return IsPlayerOffGround()
    end

    return false
end

-- Возвращает истину, если субтитры этой реплики сейчас показывать не нужно.
function ConsoleMenu:ShouldSkipLocalQuestSubtitle(message)
    if not ShouldMuteVoice() then
        return false
    end

    local _, text = CurrentTalkingHeadLine()
    if LineIsPartOf(message, text) or LineIsPartOf(message, mutedLineText) then
        return true
    end

    if IsSecret(message) and GetTime() <= mutedLineUntil then
        return true
    end

    if text and IsSecret(text) and IsSecret(message) then
        return true
    end

    return false
end

-- Прячет портрет и на следующем кадре обрывает голос текущей реплики.
local function MuteCurrentLine(frame)
    if not frame then
        return
    end

    RememberMutedLine()

    local handle = frame.voHandle
    frame:Hide()
    HideMutedSubtitles()

    if not handle or IsSecret(handle) or type(StopSound) ~= "function" then
        return
    end

    OnNextFrame(function()
        StopSound(handle)
        if frame.voHandle == handle then
            frame.voHandle = nil
        end
    end)
end

-- Пока реплика видна, обрывает её, если персонаж оторвался от земли.
local function WatchAirborne(frame)
    if airborneWatch or not frame then
        return
    end

    airborneWatch = C_Timer.NewTicker(AIRBORNE_WATCH_INTERVAL, function()
        if not frame.IsShown or not frame:IsShown() then
            StopAirborneWatch()
            return
        end

        if ShouldMuteVoice() then
            MuteCurrentLine(frame)
            StopAirborneWatch()
        end
    end)
end

-- После запуска реплики решает, оставить голос или оборвать его.
local function OnPlayCurrent(frame)
    if not frame then
        frame = TalkingHeadFrame
    end

    if ShouldMuteVoice() then
        MuteCurrentLine(frame)
        return
    end

    local mode = ConsoleMenuDB and ConsoleMenuDB.localQuestVoice or VOICE_ALWAYS
    if mode == VOICE_ON_GROUND then
        WatchAirborne(frame)
    end
end

-- Запоминает запуск реплики, когда окно клиента уже создано.
local function InstallPlayCurrentHook()
    if playCurrentHooked then
        return
    end

    local frame = TalkingHeadFrame
    if frame and type(frame.PlayCurrent) == "function" then
        hooksecurefunc(frame, "PlayCurrent", OnPlayCurrent)
        playCurrentHooked = true
        return
    end

    if type(TalkingHeadFrame_PlayCurrent) == "function" then
        hooksecurefunc("TalkingHeadFrame_PlayCurrent", function()
            OnPlayCurrent(TalkingHeadFrame)
        end)
        playCurrentHooked = true
    end
end

-- Готовит выключение озвучки локальных заданий.
function ConsoleMenu:InitializeLocalQuestVoice()
    InstallPlayCurrentHook()

    if type(TalkingHead_LoadUI) == "function" then
        hooksecurefunc("TalkingHead_LoadUI", InstallPlayCurrentHook)
    end

    local loader = CreateFrame("Frame")
    loader:RegisterEvent("ADDON_LOADED")
    loader:SetScript("OnEvent", function(self, _, addonName)
        if addonName ~= "Blizzard_TalkingHeadUI" then
            return
        end

        InstallPlayCurrentHook()
        self:UnregisterAllEvents()
    end)
end
