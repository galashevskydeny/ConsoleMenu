-- Проверяет скрытие ближних пиктограмм и центральную подпись вне клиента.
-- В список загрузки игры этот файл не входит.

local root = arg[1] or "."
local failed = 0

local function expect(condition, message)
    if condition then
        return
    end
    failed = failed + 1
    io.stderr:write(message .. "\n")
end

ConsoleMenu = {}
_G.ConsoleMenu = ConsoleMenu
Enum = {
    QuestClassification = {
        Legendary = 1,
        Campaign = 2,
        Calling = 3,
        Recurring = 4,
        Important = 5,
        Meta = 6,
        Normal = 7,
        Questline = 8,
    },
}
_G.Enum = Enum

dofile(root .. "/Frames/Compass/Constants.lua")
dofile(root .. "/Frames/Compass/Icons.lua")
dofile(root .. "/Frames/Compass/Math.lua")
dofile(root .. "/Frames/Compass/Utils.lua")

local Compass = ConsoleMenu.Compass
local PointType = Compass.PointType
Compass.viewAngle = Compass.Constants.VIEW_ANGLE

local function yardsSquared(meters)
    local yards = meters / Compass.Constants.METERS_PER_YARD
    return yards * yards
end

local function marker(kind, key, meters, bearing, complete)
    return {
        kind = kind,
        key = key,
        bearing = bearing,
        distanceSquared = yardsSquared(meters),
        questComplete = complete,
    }
end

local offer = marker(PointType.QuestOffer, "offer:1", 20, 0)
expect(Compass:ShouldHideOverheadMarker(offer, 0), "взятие задания вблизи и в центре взгляда скрывается")

local aside = marker(PointType.QuestOffer, "offer:2", 20, 80)
expect(not Compass:ShouldHideOverheadMarker(aside, 0), "взятие задания вне полосы остаётся")

local progress = marker(PointType.Quest, "quest:3", 10, 0, false)
expect(not Compass:ShouldHideOverheadMarker(progress, 0), "выполняемое задание остаётся")

local turnIn = marker(PointType.Quest, "quest:4", 30, 0, true)
expect(Compass:ShouldHideOverheadMarker(turnIn, 0), "сдача задания вблизи скрывается")

local flight = marker(PointType.FlightMaster, "taxi:5", 39, 10)
expect(Compass:ShouldHideOverheadMarker(flight, 0), "распорядитель полётов вблизи скрывается")

local far = marker(PointType.FlightMaster, "taxi:6", 50, 0)
expect(not Compass:ShouldHideOverheadMarker(far, 0), "дальше радиуса значок остаётся")

Compass.overheadHidden = { ["taxi:7"] = true }
local leaving = marker(PointType.FlightMaster, "taxi:7", 41, 40)
expect(Compass:ShouldHideOverheadMarker(leaving, 0), "уже скрытый значок держится чуть дальше радиуса и края полосы")
local released = marker(PointType.FlightMaster, "taxi:7", 43, 0)
expect(not Compass:ShouldHideOverheadMarker(released, 0), "за запасом выхода значок возвращается")

Compass.detailShown = true
Compass.detailMarker = offer
Compass.overheadHidden = { ["offer:1"] = true }
expect(not Compass:KeepsNearbyDetail(offer), "единственная скрытая близкая точка не держит центральную подпись")
expect(not Compass:HasVisibleArrival(), "пустой список близких точек подпись не держит")

Compass.arrivalMarkers = { offer }
expect(not Compass:HasVisibleArrival(), "скрытая единственная близкая точка подложку не держит")

Compass.overheadHidden = {}
expect(Compass:KeepsNearbyDetail(offer), "видимая единственная близкая точка оставляет подпись")
expect(Compass:HasVisibleArrival(), "видимая близкая точка держит подложку")

local other = marker(PointType.Quest, "quest:8", 5, 90, false)
Compass.arrivalMarkers = { offer, other }
Compass.overheadHidden = { ["offer:1"] = true }
expect(Compass:HasVisibleArrival(), "остальные близкие точки подложку сохраняют")
expect(not Compass:KeepsNearbyDetail(offer), "скрытая точка из пары подпись по центру не держит")

if failed > 0 then
    os.exit(1)
end
print("ok")
