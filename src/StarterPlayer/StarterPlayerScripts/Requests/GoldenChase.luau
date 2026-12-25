-- 황금 퍼플링 추격 (Config Golden): 서버가 정한 길과 칸을 이 클라이언트에 그리고, 밟으면 바로 다음 칸으로 날려 보낸다.
-- 밟았다는 보고(GoldenStomp)를 서버가 거절하면 서버가 아는 칸으로 되돌린다.
-- 의뢰·러시 중에는 방해되지 않게 숨기고, 알림과 위치 표시는 튜토리얼을 끝낸 뒤부터 보여 준다
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Golden = require(ReplicatedStorage.Config.Golden)
local Requests = require(ReplicatedStorage.Config.Requests)
local World = require(ReplicatedStorage.Config.World)
local GoldenLogic = require(ReplicatedStorage.Shared.GoldenLogic)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local RequestLogic = require(ReplicatedStorage.Shared.RequestLogic)
local Strings = require(ReplicatedStorage.Shared.Strings)
local Tags = require(ReplicatedStorage.Shared.Tags)

local player = Players.LocalPlayer

local COLOR = {
	Body = Color3.fromRGB(255, 162, 14),
	Wing = Color3.fromRGB(255, 246, 214),
	Cheek = Color3.fromRGB(255, 150, 120),
	Eye = Color3.fromRGB(50, 36, 24),
	Text = Color3.fromRGB(255, 255, 255),
	Stroke = Color3.fromRGB(70, 46, 20),
}
local FIREWORKS = {
	Color3.fromRGB(255, 176, 20),
	Color3.fromRGB(255, 70, 150),
	Color3.fromRGB(120, 80, 255),
	Color3.fromRGB(60, 210, 70),
}
local SPARKLE_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local BODY_SIZE = 8 -- Features의 퍼플링과 같은 크기
local FLY_SECONDS = 0.55 -- 다음 칸으로 달아나는 시간. 그동안은 밟을 수 없다
local LEAVE_SECONDS, LEAVE_RISE = 1.6, 180
local PENDING_SECONDS = 2.5 -- 서버 답이 이만큼 없으면 서버가 아는 칸으로 되돌린다
local ICON_NEAR = 40 -- 이보다 가까우면 위치 표시를 숨긴다

type Entry = {
	id: number,
	trail: any,
	step: number,
	from: Vector3,
	to: Vector3,
	movedAt: number,
	seconds: number,
	leaving: boolean,
	popped: boolean, -- 마지막 칸을 밟아 서버 답을 기다리는 중
	pendingAt: number?,
	folder: Model,
	body: BasePart,
	face: { { part: BasePart, offset: CFrame, wing: number? } },
	sparkle: ParticleEmitter,
	light: PointLight,
	icon: BillboardGui,
	distance: TextLabel,
}

local GoldenChase = {}

local function t(key: string, ...: any): string
	return Strings.get(player.LocaleId, key, ...)
end

local function pointOf(trail, step: number): Vector3?
	local at = GoldenLogic.worldPoint(trail, step, World)
	return if at then Vector3.new(at[1], at[2], at[3]) else nil
end

local function ball(parent: Instance, name: string, size: Vector3, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

-- 멀리서도 보이는 위치 표시: 금색 동그란 얼굴과 거리
local function buildIcon(body: BasePart): (BillboardGui, TextLabel)
	local icon = Instance.new("BillboardGui")
	icon.Name = "GoldenIcon"
	icon.AlwaysOnTop = true
	icon.LightInfluence = 0
	icon.MaxDistance = math.huge
	icon.Size = UDim2.fromOffset(70, 50)
	icon.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	icon.Adornee = body
	local face = Instance.new("Frame")
	face.AnchorPoint = Vector2.new(0.5, 0)
	face.Position = UDim2.new(0.5, 0, 0, 3)
	face.Size = UDim2.fromOffset(24, 24)
	face.BackgroundColor3 = COLOR.Body
	face.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = face
	local stroke = Instance.new("UIStroke")
	stroke.Color = COLOR.Stroke
	stroke.Thickness = 2
	stroke.Parent = face
	face.Parent = icon
	for _, x in { 0.3, 0.7 } do
		local eye = Instance.new("Frame")
		eye.AnchorPoint = Vector2.new(0.5, 0.5)
		eye.Position = UDim2.fromScale(x, 0.45)
		eye.Size = UDim2.fromOffset(4, 6)
		eye.BackgroundColor3 = COLOR.Eye
		eye.BorderSizePixel = 0
		eye.Parent = face
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextSize = 15
	label.TextColor3 = COLOR.Text
	label.TextStrokeColor3 = COLOR.Stroke
	label.TextStrokeTransparency = 0
	label.Position = UDim2.fromOffset(0, 30)
	label.Size = UDim2.new(1, 0, 0, 18)
	label.Parent = icon
	return icon, label
end

local function build(id: number, trail, step: number, at: Vector3, parent: Instance, now: number): Entry
	local model = Instance.new("Model")
	model.Name = "GoldenPuffling"
	local body = ball(model, "Body", Vector3.one * BODY_SIZE, COLOR.Body)
	body:SetAttribute("Golden", id) -- HopController와 ComboUi가 보통 퍼플링과 구분한다
	CollectionService:AddTag(body, Tags.Stompable)
	local face = {}
	local function add(name: string, size: Vector3, color: Color3, offset: CFrame, wing: number?)
		table.insert(face, { part = ball(model, name, size, color), offset = offset, wing = wing })
	end
	for _, side in { -1, 1 } do
		add("Eye", Vector3.one * 1.1, COLOR.Eye, CFrame.new(side * 1.5, 0.8, -3.6))
		add("Cheek", Vector3.one * 1.2, COLOR.Cheek, CFrame.new(side * 2.5, -0.5, -3.2))
		-- 날개: 작은 솜뭉치 둘을 몸 옆에서 위아래로 흔든다
		add("Wing", Vector3.one * 3.4, COLOR.Wing, CFrame.new(side * 2.4, 0, 0), side)
		add("WingTip", Vector3.one * 2.4, COLOR.Wing, CFrame.new(side * 4.6, 0.4, 0.4), side)
	end
	local light = Instance.new("PointLight")
	light.Color = COLOR.Body
	light.Range = 24
	light.Brightness = 2
	light.Parent = body
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = SPARKLE_TEXTURE
	sparkle.Color = ColorSequence.new(COLOR.Body, COLOR.Text)
	sparkle.LightEmission = 1
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.8), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Lifetime = NumberRange.new(0.8, 1.6)
	sparkle.Speed = NumberRange.new(2, 5)
	sparkle.SpreadAngle = Vector2.new(180, 180)
	sparkle.Rate = 14
	sparkle.Parent = body
	local icon, distance = buildIcon(body)
	icon.Parent = body
	body.CFrame = CFrame.new(at)
	model.Parent = parent
	return {
		id = id,
		trail = trail,
		step = step,
		from = at,
		to = at,
		movedAt = now,
		seconds = FLY_SECONDS,
		leaving = false,
		popped = false,
		pendingAt = nil,
		folder = model,
		body = body,
		face = face,
		sparkle = sparkle,
		light = light,
		icon = icon,
		distance = distance,
	}
end

function GoldenChase.start(hop, ui, requests, effects)
	local state = ReplicatedStorage:WaitForChild("GoldenState")
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local stompRemote = remotes:WaitForChild(Remotes.GoldenStomp) :: RemoteEvent
	local endRemote = remotes:WaitForChild(Remotes.GoldenEnd) :: RemoteEvent

	-- 밟기 판정은 localFolder 안의 것을 무시하므로 따로 둔다
	local folder = Instance.new("Folder")
	folder.Name = "SkyhopGolden"
	folder.Parent = workspace

	local entry: Entry? = nil

	local unlocked = false
	local function refreshUnlock()
		local raw = player:GetAttribute("RequestProgress")
		local ok, progress = pcall(HttpService.JSONDecode, HttpService, if type(raw) == "string" then raw else "{}")
		unlocked = ok and RequestLogic.isMapUnlocked(Requests, progress)
	end
	refreshUnlock()
	player:GetAttributeChangedSignal("RequestProgress"):Connect(refreshUnlock)

	local function busy(): boolean
		return requests.isActive() or player:GetAttribute("RushRunning") == true
	end

	local function announce(text: string)
		if unlocked and not busy() then
			ui.toast(text, true)
		end
	end

	local function remove()
		if entry then
			entry.folder:Destroy()
			entry = nil
		end
	end

	local function moveTo(e: Entry, target: Vector3, seconds: number)
		e.from = e.body.Position
		e.to = target
		e.movedAt = os.clock()
		e.seconds = seconds
		e.body.CanQuery = false
	end

	local function goToStep(e: Entry, step: number)
		local at = pointOf(e.trail, step)
		if at then
			e.step = step
			e.popped = false
			moveTo(e, at, FLY_SECONDS)
		end
	end

	local function sync()
		local id, trailIndex, step = GoldenLogic.decode(state:GetAttribute("Chase"))
		local trail = trailIndex and Golden.Trails[trailIndex]
		if not (id and step and trail) then
			-- 끝났다: 하늘로 날아오르며 사라진다 (잡은 것이면 GoldenEnd가 바로 지운다)
			if entry and not entry.leaving then
				entry.leaving = true
				moveTo(entry, entry.body.Position + Vector3.new(0, LEAVE_RISE, 0), LEAVE_SECONDS)
			end
			return
		end
		if not entry or entry.id ~= id then
			remove()
			local at = pointOf(trail, step)
			if at then
				entry = build(id, trail, step, at, folder, os.clock())
				announce(t("GoldenAppears", t("Island_" .. trail.island)))
				if unlocked and not busy() then
					effects.chime(7, 0.5)
					task.delay(0.15, effects.chime, 12, 0.5)
				end
			end
			return
		end
		entry.pendingAt = nil
		if entry.step ~= step or entry.popped then
			goToStep(entry, step)
		end
	end

	hop.onBounce:Connect(function(kind, _, _, part)
		local e = entry
		if kind ~= "stomp" or not e or part ~= e.body then
			return
		end
		stompRemote:FireServer(e.id, e.step)
		effects.burst(e.body.Position, COLOR.Body, 18)
		effects.chime(e.step * 2, 0.7)
		e.pendingAt = os.clock()
		if e.step < #e.trail.points then
			goToStep(e, e.step + 1)
		else
			e.popped = true
			e.body.CanQuery = false
		end
	end)

	endRemote.OnClientEvent:Connect(function(data)
		if data.caught then
			remove()
			if typeof(data.position) == "Vector3" then
				-- 하늘에 색색의 불꽃을 차례로 터뜨린다
				for i = 1, 8 do
					local angle = i * 2.4
					local offset = Vector3.new(math.cos(angle) * 26, 4 + (i % 4) * 9, math.sin(angle) * 26)
					task.delay((i - 1) * 0.2, effects.firework, data.position + offset, FIREWORKS[i % #FIREWORKS + 1])
				end
			end
			if data.coins then
				ui.toast(t("GoldenCaught", data.coins), true)
				for i, semitones in { 0, 4, 7, 12 } do
					task.delay((i - 1) * 0.12, effects.chime, semitones, 0.7)
				end
			else
				announce(t("GoldenCaughtOther"))
			end
		elseif data.chased then
			announce(t("GoldenEscaped"))
		end
	end)

	state:GetAttributeChangedSignal("Chase"):Connect(sync)
	sync()

	RunService.RenderStepped:Connect(function()
		local e = entry
		if not e then
			return
		end
		local now = os.clock()
		if e.pendingAt and now - e.pendingAt > PENDING_SECONDS then
			e.pendingAt = nil
			local _, _, step = GoldenLogic.decode(state:GetAttribute("Chase"))
			if step and (step ~= e.step or e.popped) then
				goToStep(e, step)
			end
		end

		local u = math.clamp((now - e.movedAt) / e.seconds, 0, 1)
		if e.leaving and u >= 1 then
			remove()
			return
		end
		local eased = 1 - (1 - u) ^ 2
		local at = e.from:Lerp(e.to, eased)
		if u >= 1 then
			at += Vector3.new(0, math.sin(now * 2.2) * 0.5, 0)
		end
		-- 플레이어 쪽을 바라본다
		local root = hop.rootPart()
		local toward = if root then root.Position - at else Vector3.new(0, 0, -1)
		toward = Vector3.new(toward.X, 0, toward.Z)
		local pose = if toward.Magnitude > 1 then CFrame.lookAt(at, at + toward) else CFrame.new(at)
		e.body.CFrame = pose
		local flap = math.sin(now * (if u < 1 then 34 else 9)) * 0.55
		for _, item in e.face do
			item.part.CFrame = if item.wing
				then pose * CFrame.new(item.wing * 3, 0.6, 0.6) * CFrame.Angles(0, 0, flap * item.wing) * item.offset
				else pose * item.offset
		end

		local visible = not busy() and not e.popped
		e.body.CanQuery = visible and u >= 1 and not e.leaving
		e.body.LocalTransparencyModifier = if visible then 0 else 1
		for _, item in e.face do
			item.part.LocalTransparencyModifier = if visible then 0 else 1
		end
		e.sparkle.Enabled = visible
		e.sparkle.Rate = if u < 1 then 60 else 14
		e.light.Enabled = visible
		local distance = if root then (root.Position - at).Magnitude else 0
		e.icon.Enabled = visible and unlocked and not e.leaving and distance > ICON_NEAR
		e.distance.Text = string.format("%d m", math.round(distance))
	end)
end

return GoldenChase
