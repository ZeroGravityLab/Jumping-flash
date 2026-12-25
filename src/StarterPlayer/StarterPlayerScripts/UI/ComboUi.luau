-- 하늘 콤보 (Config Combo): 땅에 닿지 않고 이은 묘기를 오른쪽에 쌓아 보여 주고, 착지하면 등급과 최고 기록을 알린다
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Config.Combo)
local ComboLogic = require(ReplicatedStorage.Shared.ComboLogic)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Strings = require(ReplicatedStorage.Shared.Strings)

local player = Players.LocalPlayer

local COLOR = {
	Text = Color3.fromRGB(255, 255, 255),
	Stroke = Color3.fromRGB(40, 60, 90),
	Best = Color3.fromRGB(255, 205, 60),
	Soft = Color3.fromRGB(210, 228, 250),
}
local RESULT_SECONDS = 1.8
local CHIME_STEPS = { 0, 4, 7, 12 } -- 등급이 오를수록 음이 늘어난다

local ComboUi = {}

local function t(key: string, ...: any): string
	return Strings.get(player.LocaleId, key, ...)
end

local function rankColor(rank: number): Color3
	local rgb = Config.Ranks[rank].color
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

local function label(parent: Instance, y: number, height: number, size: number): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = Enum.Font.FredokaOne
	item.TextColor3 = COLOR.Text
	item.TextSize = size
	item.TextXAlignment = Enum.TextXAlignment.Right
	item.Position = UDim2.fromOffset(0, y)
	item.Size = UDim2.new(1, 0, 0, height)
	item.Text = ""
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = COLOR.Stroke
	stroke.Parent = item
	item.Parent = parent
	return item
end

function ComboUi.start(hop, effects)
	local gui = Instance.new("ScreenGui")
	gui.Name = "SkyhopCombo"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2
	gui.Parent = player:WaitForChild("PlayerGui")

	-- CanvasGroup은 글자를 흐리게 만들 수 있어 틀은 Frame, 사라지기는 글자마다 한다
	local frame = Instance.new("Frame")
	frame.Name = "Combo"
	frame.AnchorPoint = Vector2.new(1, 0)
	frame.Size = UDim2.fromOffset(240, 84)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local headline = label(frame, 0, 34, 28)
	local detail = label(frame, 34, 28, 22)
	local note = label(frame, 62, 20, 16)
	local labels = { headline, detail, note }

	-- 오른쪽 가운데. 터치 화면은 위쪽 버튼 줄과 아래 밟기 버튼 사이
	local function layout()
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1280, 720)
		local touch = UserInputService.TouchEnabled
		local portrait = viewport.Y > viewport.X
		-- 세로 휴대폰: 가운데 알림(RequestUi, 310~366) 아래, STOMP 버튼 위
		local portraitY = math.min(372, viewport.Y - 300)
		local y = if touch then (if portrait then portraitY else 104) else math.floor(viewport.Y * 0.36)
		frame.Position = UDim2.new(1, -16, 0, y)
	end
	layout()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	end

	local combo = ComboLogic.new()
	local sessionBest = 0
	local peakY: number? = nil -- 이번 낙하가 시작된 높이
	-- 이번 콤보에서 이미 튄 것. 같은 꽃 위에서 가만히 튀기만 해도 점수가 쌓이지 않게 한 번씩만 센다
	local used: { [Instance]: boolean } = {}
	local token = 0

	local function best(): number
		local saved = player:GetAttribute("BestCombo")
		return math.max(sessionBest, if type(saved) == "number" then saved else 0)
	end

	local function show()
		token += 1
		frame.Visible = true
		for _, item in labels do
			item.TextTransparency = 0
			local stroke = item:FindFirstChildOfClass("UIStroke")
			stroke.Transparency = 0
		end
	end

	local function bump(from: number)
		scale.Scale = from
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end

	local function hideLater(seconds: number)
		local mine = token
		task.delay(seconds, function()
			if mine ~= token then
				return
			end
			local info = TweenInfo.new(0.4)
			for _, item in labels do
				TweenService:Create(item, info, { TextTransparency = 1 }):Play()
				TweenService:Create(item:FindFirstChildOfClass("UIStroke"), info, { Transparency = 1 }):Play()
			end
			task.delay(0.4, function()
				if mine == token then
					frame.Visible = false
				end
			end)
		end)
	end

	local function add(kind: string, amount: number?)
		ComboLogic.add(Config, combo, kind, amount)
		if combo.tricks < Config.MinTricks then
			return
		end
		local total = ComboLogic.total(combo)
		show()
		headline.Text = tostring(total)
		headline.TextColor3 = rankColor(ComboLogic.rank(Config, total))
		detail.Text = t("ComboLive", combo.points, combo.kinds)
		detail.TextColor3 = COLOR.Soft
		note.Text = ""
		bump(1.2)
	end

	-- 높은 곳에서 떨어져 닿았으면 긴 낙하도 묘기로 친다
	local function addDive(feetY: number)
		local steps = if peakY then ComboLogic.diveSteps(Config, peakY - feetY) else 0
		peakY = nil
		if steps > 0 then
			add("dive", steps)
		end
	end

	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild(Remotes.ComboBest) :: RemoteEvent

	local function reset()
		combo = ComboLogic.new()
		table.clear(used)
		peakY = nil
	end

	local function settle()
		local done = combo
		reset()
		if done.tricks < Config.MinTricks then
			return
		end
		local total = ComboLogic.total(done)
		local rank = ComboLogic.rank(Config, total)
		local before = best()
		show()
		headline.Text = t("ComboRank" .. rank)
		headline.TextColor3 = rankColor(rank)
		detail.Text = tostring(total)
		detail.TextColor3 = COLOR.Text
		if total > before then
			sessionBest = total
			remote:FireServer(total)
			note.Text = t("ComboNewBest")
			note.TextColor3 = COLOR.Best
		else
			note.Text = t("ComboBest", before)
			note.TextColor3 = COLOR.Soft
		end
		bump(1.1 + rank * 0.08)
		hideLater(RESULT_SECONDS)
		if rank > 1 then
			for i = 1, math.min(rank, #CHIME_STEPS) do
				task.delay((i - 1) * 0.09, effects.chime, CHIME_STEPS[i], 0.5)
			end
			effects.burst(hop.feetPosition(), rankColor(rank), 8 + rank * 8)
		end
	end

	hop.onJump:Connect(function(index, perfect)
		if index == 1 then
			-- 점프를 누른 채 착지하면 onLand 없이 바로 지면 점프가 온다
			settle()
			return
		end
		if perfect then
			add("perfect")
		end
	end)
	hop.onBounce:Connect(function(kind, _, feet, part)
		if part and part:GetAttribute("Golden") then
			addDive(feet.Y)
			add("golden")
			return
		end
		local thing = if kind == "buddy" and part then part:FindFirstAncestorOfClass("Model") else part
		if thing then
			if used[thing] then
				peakY = nil
				return
			end
			used[thing] = true
		end
		addDive(feet.Y)
		add(kind)
	end)
	hop.onBell:Connect(function()
		if not hop.isGrounded() then
			add("bell")
		end
	end)
	hop.onCannon:Connect(function(phase)
		if phase == "fire" then
			add("cannon")
		end
	end)
	hop.onLand:Connect(function(_, feet)
		addDive(feet.Y)
		settle()
	end)
	hop.onRespawn:Connect(function()
		reset()
		token += 1
		frame.Visible = false
	end)

	RunService.Heartbeat:Connect(function()
		-- 첫 등장 낙하와 대포 비행은 묘기로 치지 않는다
		if not hop.rootPart() or hop.isGrounded() or hop.isFlying() or hop.isArriving() then
			peakY = nil
		elseif not peakY or hop.verticalSpeed() > 0 then
			peakY = hop.feetPosition().Y
		end
	end)
end

return ComboUi
