local Combo = require("../src/ReplicatedStorage/Config/Combo")
local ComboLogic = require("../src/ReplicatedStorage/Shared/ComboLogic")
local Strings = require("../src/ReplicatedStorage/Shared/Strings")
local check = require("./check")

return {
	["점수는 묘기 점수 합 × 종류 수"] = function()
		local combo = ComboLogic.new()
		check.equal(ComboLogic.add(Combo, combo, "perfect"), 50)
		check.equal(ComboLogic.add(Combo, combo, "perfect"), 60) -- 되풀이하면 Growth만큼 오른다
		check.equal(ComboLogic.total(combo), 110)
		check.equal(ComboLogic.add(Combo, combo, "stomp"), 40)
		check.equal(ComboLogic.total(combo), 300)
		check.equal(combo.tricks, 3)
	end,

	["되풀이 보너스는 GrowthMax에서 멈춘다"] = function()
		local combo = ComboLogic.new()
		local last = 0
		for _ = 1, 40 do
			last = ComboLogic.add(Combo, combo, "stomp")
		end
		check.equal(last, Combo.Points.stomp + Combo.GrowthMax)
	end,

	["모르는 묘기는 세지 않는다"] = function()
		local combo = ComboLogic.new()
		check.equal(ComboLogic.add(Combo, combo, "nope"), 0)
		check.equal(combo.tricks, 0)
	end,

	["긴 낙하는 DiveStep마다 한 칸, DiveMaxSteps까지"] = function()
		check.equal(ComboLogic.diveSteps(Combo, Combo.DiveStep - 1), 0)
		check.equal(ComboLogic.diveSteps(Combo, Combo.DiveStep * 2 + 5), 2)
		check.equal(ComboLogic.diveSteps(Combo, 99999), Combo.DiveMaxSteps)
		check.equal(ComboLogic.diveSteps(Combo, -20), 0)
	end,

	["등급 경계와 등급마다 이름"] = function()
		check.equal(ComboLogic.rank(Combo, 0), 1)
		for index, step in Combo.Ranks do
			check.equal(ComboLogic.rank(Combo, step.from), index)
			check.truthy(Strings.languages.en["ComboRank" .. index] ~= nil, "ComboRank" .. index .. " missing")
			if index > 1 then
				check.truthy(step.from > Combo.Ranks[index - 1].from, "ranks must ascend")
			end
		end
	end,

	["최고 기록은 더 높은 올바른 수만 받는다"] = function()
		check.equal(ComboLogic.newBest(Combo, 100, 250), 250)
		check.equal(ComboLogic.newBest(Combo, 100, 100), nil)
		check.equal(ComboLogic.newBest(Combo, 100, 0 / 0), nil)
		check.equal(ComboLogic.newBest(Combo, 100, "9999"), nil)
		check.equal(ComboLogic.newBest(Combo, 100, math.huge), nil)
		check.equal(ComboLogic.newBest(Combo, 100, Combo.MaxBest + 1), nil)
	end,
}
