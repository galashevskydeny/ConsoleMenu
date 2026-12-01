-- Журнал ошибок интерфейса.
-- Клиент записывает его в WTF/Account/<учётная запись>/SavedVariables/ConsoleMenu.lua
-- при выходе из игры или после /reload. Читать нужно переменную ConsoleMenuErrorLog.

local MAX_ERRORS = 40
local MAX_MESSAGE = 2000
local MAX_STACK = 4000
local MAX_LOCALS = 2000

local recording = false

-- Обрезает текст и убирает цветовые коды, чтобы журнал оставался читаемым.
local function Clip(value, limit)
    if value == nil then
        return ""
    end
    if issecretvalue and issecretvalue(value) then
        return "<скрытое значение>"
    end

    local ok, text = pcall(tostring, value)
    if not ok or type(text) ~= "string" then
        return "<не удалось прочитать>"
    end

    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
    if #text > limit then
        return text:sub(1, limit) .. "…"
    end
    return text
end

-- Возвращает текущее время в виде обычной строки.
local function Now()
    if date then
        return date("%Y-%m-%d %H:%M:%S")
    end
    return ""
end

-- Готовит таблицу журнала, если сохранения ещё нет.
local function EnsureLog()
    if type(ConsoleMenuErrorLog) ~= "table" then
        ConsoleMenuErrorLog = {}
    end
    if type(ConsoleMenuErrorLog.errors) ~= "table" then
        ConsoleMenuErrorLog.errors = {}
    end
    return ConsoleMenuErrorLog
end

-- Ищет уже записанную ошибку с тем же текстом.
local function FindError(errors, message)
    for index = 1, #errors do
        local entry = errors[index]
        if entry and entry.message == message then
            return entry, index
        end
    end
end

-- Переносит запись в конец и выбрасывает самые старые сверх предела.
local function KeepRecent(errors, entry, index)
    if index then
        table.remove(errors, index)
    end
    errors[#errors + 1] = entry
    while #errors > MAX_ERRORS do
        table.remove(errors, 1)
    end
end

-- Сохраняет текст ошибки, стек и число повторов.
local function Remember(message, stack, locals, count)
    if recording then
        return
    end
    recording = true

    local ok = pcall(function()
        message = Clip(message, MAX_MESSAGE)
        if message == "" or message:find("ErrorLog.lua", 1, true) then
            return
        end

        local log = EnsureLog()
        local errors = log.errors
        local entry, index = FindError(errors, message)
        local seen = tonumber(count)

        if entry then
            if seen and seen > (entry.count or 0) then
                entry.count = seen
            elseif not seen then
                entry.count = (entry.count or 1) + 1
            end
            if stack and stack ~= "" then
                entry.stack = Clip(stack, MAX_STACK)
            end
            if locals and locals ~= "" then
                entry.locals = Clip(locals, MAX_LOCALS)
            end
            entry.time = Now()
        else
            entry = {
                message = message,
                stack = Clip(stack, MAX_STACK),
                locals = Clip(locals, MAX_LOCALS),
                count = seen or 1,
                time = Now(),
            }
        end

        log.updated = entry.time
        KeepRecent(errors, entry, index)
    end)

    recording = false
    return ok
end

-- Забирает ошибку, которую только что поймал BugGrabber.
local function RememberGrabbed(_, tableID)
    if type(BugGrabber) ~= "table" or type(BugGrabber.GetErrorByID) ~= "function" then
        return
    end
    local err = BugGrabber:GetErrorByID(tableID)
    if type(err) ~= "table" then
        return
    end
    Remember(err.message, err.stack, err.locals, err.counter)
end

-- Переносит в журнал ошибки текущей игровой сессии, пойманные до загрузки этого файла.
local function ImportCurrentSession()
    if type(BugGrabber) ~= "table" or type(BugGrabber.GetDB) ~= "function" then
        return
    end

    local session = type(BugGrabber.GetSessionId) == "function" and BugGrabber:GetSessionId() or nil
    local db = BugGrabber:GetDB()
    if type(db) ~= "table" then
        return
    end

    for index = 1, #db do
        local err = db[index]
        if type(err) == "table" and (not session or err.session == session) then
            Remember(err.message, err.stack, err.locals, err.counter)
        end
    end
end

-- Подключает собственный перехват, если BugGrabber не установлен.
local function InstallFallback()
    if type(BugGrabber) == "table" and type(BugGrabber.GetErrorByID) == "function" then
        return
    end

    if type(geterrorhandler) == "function" and type(seterrorhandler) == "function" then
        local previous = geterrorhandler()
        local handler
        handler = function(message)
            Remember(message, debugstack(2))
            if type(previous) == "function" and previous ~= handler then
                return previous(message)
            end
        end
        seterrorhandler(handler)
    end

    local frame = CreateFrame("Frame")
    frame:RegisterEvent("ADDON_ACTION_BLOCKED")
    frame:RegisterEvent("ADDON_ACTION_FORBIDDEN")
    frame:RegisterEvent("LUA_WARNING")
    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "LUA_WARNING" then
            Remember("Предупреждение Lua: " .. Clip(..., MAX_MESSAGE), debugstack(2))
            return
        end

        local addonName, addonFunc = ...
        Remember(string.format(
            "[%s] Модификация '%s' пыталась вызвать защищенную функцию '%s'.",
            tostring(event or ""),
            tostring(addonName or "?"),
            tostring(addonFunc or "?")
        ), debugstack(2))
    end)
end

if type(EventRegistry) == "table" and type(EventRegistry.RegisterCallback) == "function" then
    EventRegistry:RegisterCallback("BugGrabber.BugGrabbed", RememberGrabbed, {})
end

ImportCurrentSession()
InstallFallback()
