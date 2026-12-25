-- 클라이언트 부트스트랩
local Movement = script.Parent:WaitForChild("Movement")
local Requests = script.Parent:WaitForChild("Requests")
local UI = script.Parent:WaitForChild("UI")

local HopController = require(Movement:WaitForChild("HopController"))
local SkyCamera = require(Movement:WaitForChild("SkyCamera"))
local LandingMarker = require(Movement:WaitForChild("LandingMarker"))
local Effects = require(Movement:WaitForChild("Effects"))
local Vertigo = require(Movement:WaitForChild("Vertigo"))
local Cannon = require(Movement:WaitForChild("Cannon"))
local Ambience = require(Movement:WaitForChild("Ambience"))
local Soundscape = require(Movement:WaitForChild("Soundscape"))
local RequestController = require(Requests:WaitForChild("RequestController"))
local Hud = require(UI:WaitForChild("Hud"))
local RequestUi = require(UI:WaitForChild("RequestUi"))
local SkyMap = require(UI:WaitForChild("SkyMap"))
local Stories = require(Requests:WaitForChild("Stories"))
local RushHud = require(UI:WaitForChild("RushHud"))
local Waypoints = require(UI:WaitForChild("Waypoints"))
local ShopUi = require(UI:WaitForChild("ShopUi"))
local SettingsUi = require(UI:WaitForChild("SettingsUi"))
local StarShards = require(Requests:WaitForChild("StarShards"))
local ComboUi = require(UI:WaitForChild("ComboUi"))
local Arrival = require(UI:WaitForChild("Arrival"))
local GoldenChase = require(Requests:WaitForChild("GoldenChase"))
local Boss = require(Requests:WaitForChild("Boss"))
local Greeting = require(Requests:WaitForChild("Greeting"))

HopController.start()
SkyCamera.start(HopController)
LandingMarker.start(HopController)
Effects.start(HopController)
Vertigo.start(HopController)
Ambience.start()
Greeting.start()
RequestUi.start()
SkyMap.start(HopController, RequestUi)
Hud.start(HopController, SkyCamera, LandingMarker, Vertigo, SkyMap, SettingsUi)
Waypoints.start(HopController)
RequestController.start(HopController, RequestUi, Waypoints)
Soundscape.start(HopController, RequestController)
Cannon.start(HopController, SkyCamera, RequestUi, RequestController)
task.spawn(Arrival.start, HopController, RequestUi, RequestController, SkyMap) -- 월드가 지어질 때까지 구름 화면으로 가린다
task.spawn(ShopUi.start) -- 서버의 상점 Remote를 기다린다
task.spawn(SettingsUi.start, SkyCamera, LandingMarker) -- 서버의 설정 Remote를 기다린다
task.spawn(StarShards.start, HopController, RequestUi) -- 서버의 별조각 Remote를 기다린다
task.spawn(ComboUi.start, HopController, Effects) -- 서버의 기록 Remote를 기다린다
task.spawn(GoldenChase.start, HopController, RequestUi, RequestController, Effects) -- 서버의 추격 상태를 기다린다
task.spawn(Stories.start, HopController, RequestUi, SkyMap) -- 섬이 다 지어질 때까지 기다린다
task.spawn(RushHud.start, HopController, RequestUi, RequestController, SkyCamera) -- 서버의 러시 상태를 기다린다
task.spawn(Boss.start, HopController, RequestUi, RequestController) -- 섬이 다 지어질 때까지 기다린다
