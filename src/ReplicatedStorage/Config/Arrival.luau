-- 첫 등장 (GDD 11.4의 0~5초): 접속하면 허브 하늘에서 떨어지며 시작한다. 길이 studs, 시간 초.
return {
	Island = "Skyhaven", -- 떨어지는 동안 이름을 띄울 섬 (Strings Island_<id>)
	Height = 420, -- 스폰 위 높이. 땅에 닿기까지 약 3.4초
	-- 설정·진행을 읽고 발밑 땅이 생길 때까지 구름 화면으로 가린다. 이보다 오래 걸리면 떨어지지 않고 그냥 시작한다.
	-- 메모리가 부족한 PC의 첫 실행에서 16초까지 걸렸다 (2026-12-25 Studio)
	ReadyTimeout = 40,
	CoverFade = 0.7,
	TitleFade = 0.5,
	Guide = "Pip", -- 처음 온 플레이어가 3단 점프를 해내면 길 안내할 주민
}
