local Golden = require("../src/ReplicatedStorage/Config/Golden")
local Movement = require("../src/ReplicatedStorage/Config/Movement")
local World = require("../src/ReplicatedStorage/Config/World")
local GoldenLogic = require("../src/ReplicatedStorage/Shared/GoldenLogic")
local MovementLogic = require("../src/ReplicatedStorage/Shared/MovementLogic")
local check = require("./check")

local PUFFLING_RADIUS = 4 -- GoldenChase의 BODY_SIZE / 2

local function chaseAt(step)
	return { id = 7, step = step, movedAt = 100, stomped = {} }
end

return {
	["길의 칸마다 퍼플링 반동 + 공중 점프 1번으로 닿는다"] = function()
		local g = Movement.Gravity
		local bounce = MovementLogic.jumpHeight(Movement.StompBounce, g)
		local jump = MovementLogic.jumpHeight(Movement.JumpVelocity[2], g)
		for index, trail in Golden.Trails do
			check.truthy(#trail.points >= 3, "trail too short")
			for i = 2, #trail.points do
				local a, b = trail.points[i - 1], trail.points[i]
				local name = string.format("trail %d step %d", index, i)
				local rise = b[2] - a[2]
				local spare = bounce + jump - rise -- 밟은 자리와 밟을 자리가 같은 몸 위라 높이차만 본다
				check.truthy(spare >= 15, name .. " too high")
				local seconds = Movement.StompBounce / g + Movement.JumpVelocity[2] / g + math.sqrt(2 * spare / g)
				local gap = math.sqrt((a[1] - b[1]) ^ 2 + (a[3] - b[3]) ^ 2)
				check.truthy(gap <= Movement.AirSpeed * seconds * 0.85, name .. " too far")
				check.truthy(gap >= PUFFLING_RADIUS * 2, name .. " right overhead")
			end
		end
	end,

	["첫 칸은 땅에서 2단 점프로 밟을 수 있고, 모두 있는 섬 위에 있다"] = function()
		local reach = MovementLogic.jumpHeight(Movement.JumpVelocity[1], Movement.Gravity)
			+ MovementLogic.jumpHeight(Movement.JumpVelocity[2], Movement.Gravity)
		for _, trail in Golden.Trails do
			check.truthy(trail.points[1][2] + PUFFLING_RADIUS <= reach - 8, "first step too high")
			for step, point in trail.points do
				check.truthy(GoldenLogic.worldPoint(trail, step, World) ~= nil, trail.island .. " unknown")
				for _, island in World.Islands do
					if island.id == trail.island then
						local r = math.sqrt(point[1] ^ 2 + point[3] ^ 2)
						check.truthy(r <= island.radius - 20, "over the edge")
					end
				end
			end
		end
	end,

	["판정: 지금 칸은 advance, 방금 떠난 칸은 잠깐 assist, 나머지는 거절"] = function()
		local trail = Golden.Trails[1]
		local chase = chaseAt(2)
		local here = GoldenLogic.worldPoint(trail, 2, World)
		local before = GoldenLogic.worldPoint(trail, 1, World)
		local function judge(id, step, root, now)
			return GoldenLogic.judge(Golden, World, trail, chase, id, step, root, now)
		end
		check.equal(judge(7, 2, here, 101), "advance")
		check.equal(judge(6, 2, here, 101), nil) -- 지난 추격
		check.equal(judge(7, "2", here, 101), nil)
		check.equal(judge(7, 3, GoldenLogic.worldPoint(trail, 3, World), 101), nil) -- 아직 안 간 칸
		check.equal(judge(7, 2, { here[1], here[2] - Golden.ServerReach - 1, here[3] }, 101), nil)
		check.equal(judge(7, 1, before, 100 + Golden.AssistSeconds), "assist")
		check.equal(judge(7, 1, before, 101 + Golden.AssistSeconds), nil)
		-- 위치나 앞 칸 보고가 늦은 것일 수 있으면 "wait", 다시 물어볼 필요가 없으면 "stale"
		local far = { here[1], here[2] - Golden.ServerReach - 1, here[3] }
		check.equal(select(2, judge(7, 2, far, 101)), "wait")
		check.equal(select(2, judge(7, 3, here, 101)), "wait")
		check.equal(select(2, judge(7, 4, here, 101)), "stale")
		check.equal(select(2, judge(6, 2, here, 101)), "stale")
	end,

	["코인은 칸마다 한 번, 쫓은 사람은 모두 센다"] = function()
		local chase = chaseAt(1)
		check.equal(GoldenLogic.record(chase, 1, 11), true)
		check.equal(GoldenLogic.record(chase, 1, 11), false)
		check.equal(GoldenLogic.record(chase, 1, 22), true)
		check.equal(GoldenLogic.record(chase, 2, 11), true)
		local chasers = GoldenLogic.chasers(chase)
		check.truthy(chasers[11] and chasers[22] and not chasers[33])
	end,

	["못 밟고 있으면 첫 칸으로 내려오고, 첫 칸에서 오래되면 달아난다"] = function()
		local late = 100 + Golden.Patience + 1
		check.equal(GoldenLogic.idle(Golden, chaseAt(4), 100, 100 + Golden.Patience), nil)
		check.equal(GoldenLogic.idle(Golden, chaseAt(4), 100, late), "restart")
		check.equal(GoldenLogic.idle(Golden, chaseAt(1), 100, late), nil)
		check.equal(GoldenLogic.idle(Golden, chaseAt(1), late - Golden.Lifetime - 1, late), "leave")
	end,

	["다음 길은 바로 전과 다르다"] = function()
		for previous in Golden.Trails do
			for roll = 0, 0.99, 0.09 do
				local index = GoldenLogic.nextTrail(Golden, previous, roll)
				check.truthy(index ~= previous and Golden.Trails[index] ~= nil)
			end
		end
	end,

	["상태 문자열은 되돌릴 수 있고, 틀린 값은 nil"] = function()
		local id, trail, step = GoldenLogic.decode(GoldenLogic.encode(12, 3, 5))
		check.equal(id, 12)
		check.equal(trail, 3)
		check.equal(step, 5)
		check.equal((GoldenLogic.decode(nil)), nil)
		check.equal((GoldenLogic.decode("a|b")), nil)
	end,
}
