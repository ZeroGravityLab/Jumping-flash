-- 하늘 콤보 (GDD 5.3의 스타일 점수): 땅에 닿지 않고 이은 묘기의 점수. 점수 = 점수 합 × 서로 다른 묘기 종류 수.
-- 보여 주는 기록일 뿐이다. 점프력·코인을 주지 않고, 서버가 확인한 값이 아니라 리더보드에도 쓰지 않는다
return {
	Points = {
		perfect = 50,
		stomp = 40,
		pad = 30,
		buddy = 80,
		bell = 60,
		golden = 100, -- 황금 퍼플링 밟기
		cannon = 20,
		dive = 50, -- DiveStep 떨어질 때마다
	},
	-- 같은 묘기를 한 콤보 안에서 되풀이할 때마다 점수가 이만큼 오르고, GrowthMax에서 멈춘다
	Growth = 10,
	GrowthMax = 100,

	DiveStep = 100, -- 긴 낙하: 이만큼(studs)마다 dive 점수
	DiveMaxSteps = 5,

	MinTricks = 2, -- 이보다 적으면 화면에 띄우지 않는다
	-- 착지했을 때의 등급. 이름은 Strings ComboRank1..
	Ranks = {
		{ from = 0, color = { 220, 235, 255 } },
		{ from = 600, color = { 130, 230, 255 } },
		{ from = 1500, color = { 255, 205, 60 } },
		{ from = 3000, color = { 255, 130, 190 } },
		{ from = 6000, color = { 190, 130, 255 } },
	},
	MaxBest = 1000000, -- 저장하는 최고 기록의 상한 (잘못된 보고 거르기)
}
