-- 황금 퍼플링 규칙 (순수 함수). 서버 GoldenService가 밟았다는 보고를 확인할 때 쓴다
local GoldenLogic = {}

export type Chase = {
	id: number,
	step: number, -- 지금 퍼플링이 있는 칸
	movedAt: number, -- 지금 칸으로 옮긴 시각
	stomped: { [number]: { [number]: boolean } }, -- 칸 -> 밟은 플레이어 UserId
}

function GoldenLogic.worldPoint(trail, step: number, worldConfig): { number }?
	local point = trail.points[step]
	for _, island in worldConfig.Islands do
		if point and island.id == trail.island then
			return { island.center[1] + point[1], island.center[2] + point[2], island.center[3] + point[3] }
		end
	end
	return nil
end

-- 다음에 나타날 길. 바로 전과 같은 길은 피한다. roll은 [0, 1) 난수
function GoldenLogic.nextTrail(config, previous: number?, roll: number): number
	local choices = {}
	for index in config.Trails do
		if index ~= previous then
			table.insert(choices, index)
		end
	end
	if #choices == 0 then
		return 1
	end
	return choices[1 + math.floor(roll * #choices) % #choices]
end

local function near(config, trail, step: number, worldConfig, root: { number }): boolean
	local at = GoldenLogic.worldPoint(trail, step, worldConfig)
	if not at then
		return false
	end
	local d = math.sqrt((root[1] - at[1]) ^ 2 + (root[2] - at[2]) ^ 2 + (root[3] - at[3]) ^ 2)
	return d <= config.ServerReach
end

-- 보고를 어떻게 다룰까: "advance"(지금 칸, 다음으로 달아난다), "assist"(방금 떠난 칸을 거의 같이 밟았다), nil(거절).
-- 거절 이유가 "wait"면 캐릭터 위치나 앞 칸 보고가 아직 안 온 것일 수 있으니 잠시 뒤 다시 물어본다
function GoldenLogic.judge(
	config,
	worldConfig,
	trail,
	chase: Chase,
	id: any,
	step: any,
	root: { number },
	now: number
): (string?, string?)
	if id ~= chase.id or type(step) ~= "number" then
		return nil, "stale"
	end
	if step == chase.step then
		if near(config, trail, step, worldConfig, root) then
			return "advance"
		end
		return nil, "wait"
	end
	if step == chase.step - 1 and now - chase.movedAt <= config.AssistSeconds then
		if near(config, trail, step, worldConfig, root) then
			return "assist"
		end
		return nil, "wait"
	end
	return nil, if step == chase.step + 1 then "wait" else "stale"
end

-- 밟은 것을 기록하고, 그 칸을 이번 추격에서 처음 밟았으면 true (코인은 칸마다 한 번만 준다)
function GoldenLogic.record(chase: Chase, step: number, userId: number): boolean
	local who = chase.stomped[step]
	if not who then
		who = {}
		chase.stomped[step] = who
	end
	local first = not who[userId]
	who[userId] = true
	return first
end

-- 이번 추격에서 한 번이라도 밟은 사람들의 UserId
function GoldenLogic.chasers(chase: Chase): { [number]: boolean }
	local list = {}
	for _, who in chase.stomped do
		for userId in who do
			list[userId] = true
		end
	end
	return list
end

-- 아무도 못 밟는 동안: "leave"(달아난다), "restart"(첫 칸으로 내려온다), nil(그대로)
function GoldenLogic.idle(config, chase: Chase, startedAt: number, now: number): string?
	if now - chase.movedAt <= config.Patience then
		return nil
	end
	if chase.step > 1 then
		return "restart"
	end
	return if now - startedAt > config.Lifetime then "leave" else nil
end

-- 서버가 상태 폴더의 속성 하나로 알리는 추격 상태 "id|trail|step"
function GoldenLogic.encode(id: number, trail: number, step: number): string
	return string.format("%d|%d|%d", id, trail, step)
end

function GoldenLogic.decode(text: any): (number?, number?, number?)
	if type(text) ~= "string" then
		return nil
	end
	local id, trail, step = string.match(text, "^(%d+)|(%d+)|(%d+)$")
	return tonumber(id), tonumber(trail), tonumber(step)
end

return GoldenLogic
