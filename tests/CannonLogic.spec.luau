local Movement = require("../src/ReplicatedStorage/Config/Movement")
local World = require("../src/ReplicatedStorage/Config/World")
local CannonLogic = require("../src/ReplicatedStorage/Shared/CannonLogic")
local check = require("./check")

local function island(id)
	for _, item in World.Islands do
		if item.id == id then
			return item
		end
	end
	return nil
end

-- 모든 대포의 {포구, 도착 자리, 도착 섬} (땅은 섬 윗면 높이로 본다)
local function flights()
	local list = {}
	for _, from in World.Islands do
		for _, f in from.features do
			if f.type == "CloudCannon" then
				local to = island(f.to.island)
				check.truthy(to ~= nil, "unknown island " .. f.to.island)
				table.insert(list, {
					feature = f,
					home = from,
					target = to,
					a = {
						X = from.center[1] + f.x,
						Y = from.center[2] + World.Cannon.muzzle,
						Z = from.center[3] + f.z,
					},
					b = {
						X = to.center[1] + f.to.x,
						Y = to.center[2] + World.Cannon.landing,
						Z = to.center[3] + f.to.z,
					},
				})
			end
		end
	end
	return list
end

return {
	["포물선은 포구에서 시작해 도착 자리에서 끝나고 가운데가 arcHeight만큼 높다"] = function()
		local a, b = { X = 0, Y = 10, Z = 0 }, { X = 100, Y = 30, Z = -40 }
		local x, y, z = CannonLogic.point(a, b, 50, 0)
		check.near(x, 0, 1e-9)
		check.near(y, 10, 1e-9)
		check.near(z, 0, 1e-9)
		x, y, z = CannonLogic.point(a, b, 50, 1)
		check.near(x, 100, 1e-9)
		check.near(y, 30, 1e-9)
		check.near(z, -40, 1e-9)
		check.near(select(2, CannonLogic.point(a, b, 50, 0.5)), 70, 1e-9)
	end,

	["속도는 위치의 변화율이다"] = function()
		local a, b = { X = 0, Y = 10, Z = 0 }, { X = 100, Y = 30, Z = -40 }
		local seconds, u, d = 4, 0.3, 1e-5
		local vx, vy, vz = CannonLogic.velocity(a, b, 50, seconds, u)
		local x1, y1, z1 = CannonLogic.point(a, b, 50, u - d)
		local x2, y2, z2 = CannonLogic.point(a, b, 50, u + d)
		check.near(vx, (x2 - x1) / (2 * d * seconds), 1e-3)
		check.near(vy, (y2 - y1) / (2 * d * seconds), 1e-3)
		check.near(vz, (z2 - z1) / (2 * d * seconds), 1e-3)
	end,

	["대포와 도착 자리는 섬 위에 있고, 내려오는 속도가 종단 속도를 넘지 않는다"] = function()
		local list = flights()
		check.truthy(#list >= 2, "expected cannons both ways")
		for _, f in list do
			check.truthy(math.sqrt(f.feature.x ^ 2 + f.feature.z ^ 2) <= f.home.radius - 20, "cannon off the island")
			check.truthy(
				math.sqrt(f.feature.to.x ^ 2 + f.feature.to.z ^ 2) <= f.target.radius - 20,
				"landing off the island"
			)
			local _, vy = CannonLogic.velocity(f.a, f.b, World.Cannon.arcHeight, World.Cannon.seconds, 1)
			check.truthy(vy >= -Movement.TerminalFall, "lands too fast")
		end
	end,

	["점프로 빠져나와도 도착 섬에 닿는다"] = function()
		local cannon = World.Cannon
		for _, f in flights() do
			local x, y, z = CannonLogic.point(f.a, f.b, cannon.arcHeight, cannon.freeFrom)
			local gap = math.sqrt((x - f.target.center[1]) ^ 2 + (z - f.target.center[3]) ^ 2) - f.target.radius
			-- 바로 2단으로 뛴 뒤 떨어지는 시간. 남은 3단은 여유로 둔다
			local v = Movement.JumpVelocity[2]
			local drop = y - f.target.center[2] + v * v / (2 * Movement.Gravity)
			local seconds = v / Movement.Gravity + math.sqrt(2 * drop / Movement.Gravity)
			check.truthy(gap <= Movement.AirSpeed * seconds, "bail-out falls short")
		end
	end,
}
