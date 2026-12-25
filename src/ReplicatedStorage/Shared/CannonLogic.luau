-- 구름 대포의 비행 (순수 함수): from에서 to로 가는 포물선. 중력과 상관없이 arcHeight와 seconds로 모양을 정한다.
-- from·to는 X/Y/Z 필드를 가진 값 (Vector3 또는 테이블)
local CannonLogic = {}

-- u는 0(발사)~1(도착)
function CannonLogic.point(from, to, arcHeight: number, u: number): (number, number, number)
	local lift = 4 * arcHeight * u * (1 - u)
	return from.X + (to.X - from.X) * u, from.Y + (to.Y - from.Y) * u + lift, from.Z + (to.Z - from.Z) * u
end

function CannonLogic.velocity(from, to, arcHeight: number, seconds: number, u: number): (number, number, number)
	local lift = 4 * arcHeight * (1 - 2 * u)
	return (to.X - from.X) / seconds, (to.Y - from.Y + lift) / seconds, (to.Z - from.Z) / seconds
end

return CannonLogic
