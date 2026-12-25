-- 첫 등장 (GDD 11.4의 0~5초, Config Arrival): 구름 화면이 걷히면 허브 하늘에서 떨어지고, 섬 이름이 뜬다.
-- 처음 온 플레이어에게는 착지 뒤 "점프 3번" 안내를 하나만 띄우고, 해내면 첫 의뢰를 줄 주민에게 길 안내한다.
-- 접속할 때 한 번뿐이다. 죽거나 구름 바다에 빠져 돌아올 때는 나오지 않는다
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Config.Arrival)
local Movement = require(ReplicatedStorage.Config.Movement)
local MovementLogic = require(ReplicatedStorage.Shared.MovementLogic)
local Strings = require(ReplicatedStorage.Shared.Strings)

local player = Players.LocalPlayer

local COLOR = {
	Cloud = Color3.fromRGB(248, 250, 255),
	CloudText = Color3.fromRGB(110, 140, 190),
	Text = Color3.fromRGB(255, 255, 255),
	Stroke = Color3.fromRGB(40, 60, 90),
	Panel = Color3.fromRGB(20, 30, 50),
	Lit = Color3.fromRGB(255, 205, 60),
	Unlit = Color3.fromRGB(90, 110, 140),
}

local Arrival = {}

local function t(key: string, ...: any): string
	return Strings.get(player.LocaleId, key, ...)
end

local function newLabel(parent: Instance, props: { [string]: any }): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextColor3 = COLOR.Text
	for key, value in props do
		(label :: any)[key] = value
	end
	label.Parent = parent
	return label
end

-- fullBleed: 위쪽 버튼 줄과 노치 옆까지 화면 전체를 덮는다
local function newScreen(name: string, order: number, fullBleed: boolean): ScreenGui
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.ResetOnSpawn = false
	if fullBleed then
		gui.ScreenInsets = Enum.ScreenInsets.None
	end
	gui.DisplayOrder = order
	gui.Parent = player:WaitForChild("PlayerGui")
	return gui
end

local function fade(inst: Instance, seconds: number, goal: { [string]: any })
	TweenService:Create(inst, TweenInfo.new(seconds, Enum.EasingStyle.Quad), goal):Play()
end

-- 설정(시점·흔들림)과 진행을 다 읽었고, 발밑에 땅이 생겨 서 있는가
local function isReady(hop): boolean
	return hop.rootPart() ~= nil
		and hop.isGrounded()
		and type(player:GetAttribute("Settings")) == "string"
		and type(player:GetAttribute("RequestProgress")) == "string"
end

local function isFirstVisit(): boolean
	local raw = player:GetAttribute("RequestProgress")
	if type(raw) ~= "string" then
		return false
	end
	local ok, progress = pcall(HttpService.JSONDecode, HttpService, raw)
	return ok and type(progress) == "table" and next(progress) == nil
end

local function showTitle()
	local camera = workspace.CurrentCamera
	local width = if camera then camera.ViewportSize.X else 1280
	local gui = newScreen("SkyhopArrivalTitle", 8, false)
	local title = newLabel(gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.62), -- 위는 고도·깊이 표시, 가운데는 캐릭터가 있다
		Size = UDim2.new(1, -24, 0, 80),
		Text = t("Island_" .. Config.Island),
		TextSize = math.min(68, width / 7),
		TextTransparency = 1,
	})
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = COLOR.Stroke
	stroke.Transparency = 1
	stroke.Parent = title
	fade(title, Config.TitleFade, { TextTransparency = 0 })
	fade(stroke, Config.TitleFade, { Transparency = 0 })
	return function()
		fade(title, Config.TitleFade, { TextTransparency = 1 })
		fade(stroke, Config.TitleFade, { Transparency = 1 })
		task.delay(Config.TitleFade, gui.Destroy, gui)
	end
end

local function hintText(): string
	local input = UserInputService.PreferredInput
	if input == Enum.PreferredInput.Touch then
		return t("HintJumpTouch")
	elseif input == Enum.PreferredInput.Gamepad then
		return t("HintJumpGamepad")
	end
	return t("HintJumpKeyboard")
end

-- 남은 점프 표시 바로 위에 안내 한 줄과 점 세 개. 이어 뛴 만큼 점이 켜지고, 3단에 닿으면 끝난다
local function showJumpHint(hop, requestUi, requestController, onDone: () -> ())
	local gui = newScreen("SkyhopJumpHint", 2, false)
	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.AnchorPoint = Vector2.new(0.5, 1)
	panel.AutomaticSize = Enum.AutomaticSize.X
	panel.Size = UDim2.fromOffset(0, 66)
	panel.BackgroundColor3 = COLOR.Panel
	panel.BackgroundTransparency = 0.25
	panel.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 16)
	corner.Parent = panel
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 18)
	padding.PaddingRight = UDim.new(0, 18)
	padding.Parent = panel
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.Padding = UDim.new(0, 6)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel
	local label = newLabel(panel, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		TextSize = 20,
		LayoutOrder = 1,
		Text = hintText(),
	})
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.AutomaticSize = Enum.AutomaticSize.X
	row.Size = UDim2.fromOffset(0, 16)
	row.LayoutOrder = 2
	row.Parent = panel
	local rowList = Instance.new("UIListLayout")
	rowList.FillDirection = Enum.FillDirection.Horizontal
	rowList.Padding = UDim.new(0, 8)
	rowList.Parent = row
	local dots = {}
	for i = 1, MovementLogic.maxJumps(Movement) do
		local dot = Instance.new("Frame")
		dot.Size = UDim2.fromOffset(16, 16)
		dot.BorderSizePixel = 0
		dot.BackgroundColor3 = COLOR.Unlit
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = dot
		dot.Parent = row
		dots[i] = dot
	end
	panel.Parent = gui

	local function light(count: number)
		for i, dot in dots do
			dot.BackgroundColor3 = if i <= count then COLOR.Lit else COLOR.Unlit
		end
	end

	local connections = {}
	-- 세로 휴대폰에서는 밟기 버튼(Hud placeTouch: 바닥에서 98~162)과 겹치지 않게 그 위에 둔다
	local camera = workspace.CurrentCamera
	local function place()
		local viewport = camera.ViewportSize
		local narrow = viewport.X < 500 and viewport.Y > viewport.X
		panel.Position = UDim2.new(0.5, 0, 1, if narrow then -172 else -84)
	end
	place()
	table.insert(connections, camera:GetPropertyChangedSignal("ViewportSize"):Connect(place))

	local reached, closed = false, false
	local function close(succeeded: boolean)
		if closed then
			return
		end
		closed = true
		for _, connection in connections do
			connection:Disconnect()
		end
		gui:Destroy()
		if succeeded then
			onDone()
		end
	end

	table.insert(
		connections,
		hop.onJump:Connect(function(index)
			light(index)
			reached = reached or index >= #dots
		end)
	)
	-- 마을을 내려다본 뒤 땅에 닿았을 때 다음 할 일을 알려 준다
	table.insert(
		connections,
		hop.onLand:Connect(function()
			if reached then
				close(true)
			else
				light(0)
			end
		end)
	)
	table.insert(
		connections,
		UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
			label.Text = hintText()
		end)
	)
	-- 안내를 기다리지 않고 스스로 주민에게 말을 걸었으면 치운다
	task.spawn(function()
		while not closed do
			if requestController.isActive() or requestUi.isDialogOpen() then
				close(false)
			end
			task.wait(0.2)
		end
	end)
end

function Arrival.start(hop, requestUi, requestController, skyMap)
	local startedAt = os.clock()
	local gui = newScreen("SkyhopArrival", 11, true)
	local cover = Instance.new("Frame")
	cover.Size = UDim2.fromScale(1, 1)
	cover.BackgroundColor3 = COLOR.Cloud
	cover.BorderSizePixel = 0
	cover.Parent = gui
	local loading = newLabel(cover, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -24, 0, 40),
		Text = t("ArrivalLoading"),
		TextColor3 = COLOR.CloudText,
		TextSize = 24,
	})

	while not isReady(hop) and os.clock() - startedAt < Config.ReadyTimeout do
		task.wait()
	end

	local dropped = isReady(hop) and hop.skydive(Config.Height)
	-- 옮긴 첫 프레임에 땅 위 모습이 비치지 않게 카메라가 따라온 뒤 걷는다
	task.wait()
	fade(cover, Config.CoverFade, { BackgroundTransparency = 1 })
	fade(loading, Config.CoverFade / 2, { TextTransparency = 1 })
	task.delay(Config.CoverFade, gui.Destroy, gui)
	local function teach()
		if isFirstVisit() then
			showJumpHint(hop, requestUi, requestController, function()
				skyMap.guide(Config.Guide)
			end)
		end
	end
	if not dropped then
		teach()
		return
	end

	local hideTitle = showTitle()
	local connections = {}
	local function finish()
		for _, connection in connections do
			connection:Disconnect()
		end
		hideTitle()
		teach()
	end
	-- 섬 밖으로 비켜 떨어졌으면 구름 바다에서 돌아왔을 때 끝난 것으로 본다
	connections = { hop.onArrive:Connect(finish), hop.onRespawn:Connect(finish) }
end

return Arrival
