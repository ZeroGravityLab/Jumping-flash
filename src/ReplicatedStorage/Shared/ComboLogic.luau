-- 하늘 콤보 점수 (순수 함수). Config Combo를 인자로 받는다
local ComboLogic = {}

export type Combo = { points: number, tricks: number, counts: { [string]: number }, kinds: number }

function ComboLogic.new(): Combo
	return { points = 0, tricks = 0, counts = {}, kinds = 0 }
end

-- 묘기 하나를 더하고 얻은 점수를 돌려준다. amount는 기본 점수의 배수 (긴 낙하의 칸 수)
function ComboLogic.add(cfg, combo: Combo, kind: string, amount: number?): number
	local base = cfg.Points[kind]
	if not base then
		return 0
	end
	local before = combo.counts[kind] or 0
	if before == 0 then
		combo.kinds += 1
	end
	combo.counts[kind] = before + 1
	combo.tricks += 1
	local gained = base * (amount or 1) + math.min(before * cfg.Growth, cfg.GrowthMax)
	combo.points += gained
	return gained
end

-- 떨어진 거리(studs)가 긴 낙하 몇 칸인가. 0이면 묘기가 아니다
function ComboLogic.diveSteps(cfg, drop: number): number
	return math.clamp(math.floor(drop / cfg.DiveStep), 0, cfg.DiveMaxSteps)
end

function ComboLogic.total(combo: Combo): number
	return combo.points * combo.kinds
end

function ComboLogic.rank(cfg, total: number): number
	local rank = 1
	for index, step in cfg.Ranks do
		if total >= step.from then
			rank = index
		end
	end
	return rank
end

-- 서버가 저장할 최고 기록. 틀린 값이거나 지금 기록보다 낮으면 nil
function ComboLogic.newBest(cfg, current: number, reported: any): number?
	if type(reported) ~= "number" or reported ~= reported then
		return nil
	end
	local value = math.floor(reported)
	if value <= current or value > cfg.MaxBest then
		return nil
	end
	return value
end

return ComboLogic
