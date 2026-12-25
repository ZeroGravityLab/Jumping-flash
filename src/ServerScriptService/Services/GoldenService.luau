-- 황금 퍼플링 (Config Golden): 언제 어느 길에 나타나고 지금 몇 번째 칸인지는 서버가 정한다.
-- 모습은 클라이언트 GoldenChase가 GoldenState 폴더의 Chase 속성을 보고 그린다.
-- 클라이언트는 "밟았다"만 보내고, 서버가 캐릭터 위치로 확인해 코인을 준다 (EconomyService)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Golden = require(ReplicatedStorage.Config.Golden)
local World = require(ReplicatedStorage.Config.World)
local GoldenLogic = require(ReplicatedStorage.Shared.GoldenLogic)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EconomyService = require(script.Parent.EconomyService)
local Net = require(script.Parent.Net)

local GoldenService = {}

local CALL_INTERVAL = 0.2
local TICK = 0.5
-- 보고가 캐릭터 위치보다 먼저 올 수 있다. 여기서 한 번 놓치면 클라이언트가 앞서가서 뒤 칸도 모두 어긋난다
local RECHECK_INTERVAL = 0.2
local RECHECKS = 3
-- Studio 테스트 전용: 서버 쪽 MCP Luau가 GoldenState에 이 속성(길 번호)을 쓰면 기다리지 않고 나타난다
local STUDIO_NOW_ATTRIBUTE = "StudioTrail"

local state: Folder
local endRemote: RemoteEvent
local chase: GoldenLogic.Chase? = nil
local trailIndex: number? = nil
local startedAt = 0
local nextId = 0

local function publish()
	state:SetAttribute(
		"Chase",
		if chase and trailIndex then GoldenLogic.encode(chase.id, trailIndex, chase.step) else nil
	)
end

local function begin(index: number)
	nextId += 1
	trailIndex = index
	startedAt = os.clock()
	chase = { id = nextId, step = 1, movedAt = startedAt, stomped = {} }
	publish()
end

local function finish(caught: boolean)
	local ended = chase
	local trail = trailIndex and Golden.Trails[trailIndex]
	if not (ended and trail) then
		return
	end
	local at = GoldenLogic.worldPoint(trail, ended.step, World)
	local chasers = GoldenLogic.chasers(ended)
	chase = nil
	publish()
	for _, player in Players:GetPlayers() do
		local coins = if caught and chasers[player.UserId] then Golden.FinishCoins else nil
		if coins then
			EconomyService.addCoins(player, coins)
		end
		endRemote:FireClient(player, {
			caught = caught,
			chased = chasers[player.UserId] == true,
			position = if at then Vector3.new(at[1], at[2], at[3]) else nil,
			coins = coins,
		})
	end
end

local function judge(player: Player, id: any, step: any): (string?, string?)
	local trail = trailIndex and Golden.Trails[trailIndex]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (chase and trail and root and root:IsA("BasePart")) then
		return nil, "stale"
	end
	local p = root.Position
	return GoldenLogic.judge(Golden, World, trail, chase, id, step, { p.X, p.Y, p.Z }, os.clock())
end

local function onStomp(player: Player, id: any, step: any)
	local result, reason = judge(player, id, step)
	for _ = 1, RECHECKS do
		if result or reason ~= "wait" then
			break
		end
		task.wait(RECHECK_INTERVAL)
		result, reason = judge(player, id, step)
	end
	local trail = trailIndex and Golden.Trails[trailIndex]
	if not (result and chase and trail) then
		return
	end
	if GoldenLogic.record(chase, step, player.UserId) then
		EconomyService.addCoins(player, Golden.StompCoins)
	end
	if result == "advance" then
		if step >= #trail.points then
			finish(true)
		else
			chase.step += 1
			chase.movedAt = os.clock()
			publish()
		end
	end
end

-- seconds 동안 기다린다. Studio에서 길 번호가 적히면 바로 그 번호를 돌려준다
local function waitForNext(seconds: number): number?
	local untilAt = os.clock() + seconds
	while os.clock() < untilAt or #Players:GetPlayers() == 0 do
		if RunService:IsStudio() then
			local index = state:GetAttribute(STUDIO_NOW_ATTRIBUTE)
			if type(index) == "number" and Golden.Trails[index] then
				state:SetAttribute(STUDIO_NOW_ATTRIBUTE, nil)
				return index
			end
		end
		task.wait(TICK)
	end
	return nil
end

local function run()
	local rng = Random.new()
	local forced = waitForNext(Golden.FirstDelay)
	while true do
		begin(forced or GoldenLogic.nextTrail(Golden, trailIndex, rng:NextNumber()))
		while chase do
			task.wait(TICK)
			local current = chase
			if not current then
				break
			end
			local now = os.clock()
			local verdict = GoldenLogic.idle(Golden, current, startedAt, now)
			if verdict == "leave" then
				finish(false)
			elseif verdict == "restart" then
				current.step = 1
				current.movedAt = now
				publish()
			end
		end
		forced = waitForNext(Golden.Interval)
	end
end

function GoldenService.start()
	state = Instance.new("Folder")
	state.Name = "GoldenState"
	state.Parent = ReplicatedStorage
	endRemote = Net.event(Remotes.GoldenEnd)
	Net.handleEvent(Remotes.GoldenStomp, CALL_INTERVAL, onStomp)
	task.spawn(run)
end

return GoldenService
