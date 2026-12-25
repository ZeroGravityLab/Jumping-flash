-- 이동 장치: 종, 바운스 꽃, 퍼플링, 구름 계단, 상승 기류, 구름 대포 (GDD 8.2~8.3). 허브의 지도 탁자도 여기서 만든다.
-- 태그로 동작을 정하고(HopController가 읽는다) 모양은 파트로 만든다
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local World = require(ReplicatedStorage.Config.World)
local Tags = require(ReplicatedStorage.Shared.Tags)
local Decor = require(script.Parent.Decor)

local Features = {}

local COLOR = {
	Stone = Color3.fromRGB(226, 220, 208),
	StoneDark = Color3.fromRGB(176, 164, 150),
	Bell = Color3.fromRGB(255, 200, 70),
	Stem = Color3.fromRGB(96, 168, 92),
	Petal = Color3.fromRGB(255, 160, 200),
	Cap = Color3.fromRGB(255, 214, 80),
	Cloud = Color3.fromRGB(250, 252, 255),
	Puffling = Color3.fromRGB(255, 246, 252),
	Cheek = Color3.fromRGB(255, 170, 200),
	Eye = Color3.fromRGB(40, 40, 60),
	MapSky = Color3.fromRGB(150, 200, 245),
	Wood = Color3.fromRGB(150, 104, 66),
	ShopStripe = Color3.fromRGB(90, 160, 240),
	ShopStripeLight = Color3.fromRGB(245, 248, 255),
	ShopGold = Color3.fromRGB(214, 160, 50),
	ShopBoot = Color3.fromRGB(230, 70, 80),
	Cannon = Color3.fromRGB(96, 142, 214),
	CannonDark = Color3.fromRGB(38, 48, 78),
}

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

local function decorative(p: BasePart)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

-- 세로축 원기둥의 회전 (Roblox 원기둥은 X축이 길이 방향)
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90))

local function groundOrTop(top: Vector3, x: number, z: number): Vector3
	local hit = Decor.groundAt(top.X + x, top.Y, top.Z + z)
	return if hit then hit.Position else Vector3.new(top.X + x, top.Y, top.Z + z)
end

-- 종탑: 돌기둥 위에 황금 종
function Features.Bell(top: Vector3, spec, parent: Instance)
	local base = groundOrTop(top, spec.x, spec.z)
	local model = Instance.new("Model")
	model.Name = "BellTower"
	part({
		Name = "Plinth",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3, 16, 16),
		CFrame = CFrame.new(base + Vector3.new(0, 1, 0)) * UPRIGHT,
		Color = COLOR.StoneDark,
		Material = Enum.Material.Slate,
		Parent = model,
	})
	part({
		Name = "Pillar",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(24, 6, 6),
		CFrame = CFrame.new(base + Vector3.new(0, 14, 0)) * UPRIGHT,
		Color = COLOR.Stone,
		Material = Enum.Material.Limestone,
		Parent = model,
	})
	part({
		Name = "Crown",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 12, 12),
		CFrame = CFrame.new(base + Vector3.new(0, 27, 0)) * UPRIGHT,
		Color = COLOR.StoneDark,
		Material = Enum.Material.Slate,
		Parent = model,
	})
	local bell = part({
		Name = "Bell",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(7, 7, 7),
		CFrame = CFrame.new(base + Vector3.new(0, 32, 0)),
		Color = COLOR.Bell,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = model,
	})
	local light = Instance.new("PointLight")
	light.Color = COLOR.Bell
	light.Range = 18
	light.Brightness = 1.5
	light.Parent = bell
	CollectionService:AddTag(bell, Tags.Bell)
	model.Parent = parent
end

-- 지도 탁자: 돌 받침 위 하늘빛 원판에 작은 섬들. 말을 걸면 하늘 지도가 열린다 (클라이언트 SkyMap)
function Features.MapTable(top: Vector3, spec, parent: Instance)
	local base = groundOrTop(top, spec.x, spec.z)
	local model = Instance.new("Model")
	model.Name = "MapTable"
	part({
		Name = "Stand",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3.2, 4, 4),
		CFrame = CFrame.new(base + Vector3.new(0, 1.6, 0)) * UPRIGHT,
		Color = COLOR.StoneDark,
		Material = Enum.Material.Slate,
		Parent = model,
	})
	local face = part({
		Name = "Face",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.6, 10, 10),
		CFrame = CFrame.new(base + Vector3.new(0, 3.5, 0)) * UPRIGHT,
		Color = COLOR.MapSky,
		Parent = model,
	})
	-- 허브, 1장 섬, 아직 흐린 섬들
	for _, isle in
		{
			{ 0, 0, 2.2, COLOR.Stem },
			{ 2.8, -0.6, 1.8, COLOR.Stem },
			{ -2.6, -2.2, 1.2, COLOR.StoneDark },
			{ -3.1, 1.6, 1.2, COLOR.StoneDark },
			{ 0.2, 3.4, 1.2, COLOR.StoneDark },
			{ 3.1, 2.4, 1.2, COLOR.StoneDark },
		}
	do
		decorative(part({
			Name = "Isle",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(isle[3] * 0.5, isle[3], isle[3]),
			CFrame = CFrame.new(base + Vector3.new(isle[1], 3.8 + isle[3] * 0.25, isle[2])) * UPRIGHT,
			Color = isle[4],
			Material = Enum.Material.Grass,
			Parent = model,
		}))
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "View map" -- 클라이언트가 언어에 맞게 바꾼다
	prompt.ObjectText = "Sky Map"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("SkyMap", true)
	prompt.Parent = face
	model.Parent = parent
end

-- 상점 가판대: 줄무늬 차양, 금화 간판, 진열한 부츠와 궤적 리본. 말을 걸면 코인 상점이 열린다 (클라이언트 ShopUi)
-- 글자 간판은 언어마다 달라서 두지 않는다
function Features.ShopStall(top: Vector3, spec, parent: Instance)
	local base = groundOrTop(top, spec.x, spec.z)
	local face = top + Vector3.new(spec.face[1], 0, spec.face[2])
	local facing = CFrame.lookAt(base, Vector3.new(face.X, base.Y, face.Z))
	local function at(x: number, y: number, z: number): CFrame
		return facing * CFrame.new(x, y, z)
	end
	local model = Instance.new("Model")
	model.Name = "ShopStall"
	local counter = part({
		Name = "Counter",
		Size = Vector3.new(9, 3.2, 3),
		CFrame = at(0, 1.6, 0),
		Color = COLOR.Wood,
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	for _, x in { -4.3, 4.3 } do
		part({
			Name = "Post",
			Size = Vector3.new(0.5, 8, 0.5),
			CFrame = at(x, 4, 1.4),
			Color = COLOR.Wood,
			Parent = model,
		})
	end
	for i = 1, 6 do
		decorative(part({
			Name = "Awning",
			Size = Vector3.new(1.6, 0.2, 4.4),
			CFrame = at(-4 + (i - 0.5) * 1.6, 7.6, -0.2) * CFrame.Angles(math.rad(-16), 0, 0),
			Color = if i % 2 == 0 then COLOR.ShopStripeLight else COLOR.ShopStripe,
			Parent = model,
		}))
	end
	-- 금화 간판
	decorative(part({
		Name = "Coin",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 3.4, 3.4),
		CFrame = at(0, 9.6, 1.4) * CFrame.Angles(0, math.rad(90), 0),
		Color = COLOR.Bell,
		Material = Enum.Material.Neon,
		Parent = model,
	}))
	decorative(part({
		Name = "CoinRim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 4, 4),
		CFrame = at(0, 9.6, 1.5) * CFrame.Angles(0, math.rad(90), 0),
		Color = COLOR.ShopGold,
		Parent = model,
	}))
	-- 진열: 카운터 위 부츠 한 켤레, 차양 끝의 궤적 리본
	for _, x in { -2.6, -1.4 } do
		decorative(part({
			Name = "DisplayBoot",
			Size = Vector3.new(0.9, 1, 1.4),
			CFrame = at(x, 3.7, -0.2),
			Color = COLOR.ShopBoot,
			Parent = model,
		}))
		decorative(part({
			Name = "DisplaySole",
			Size = Vector3.new(1, 0.25, 1.5),
			CFrame = at(x, 3.3, -0.2),
			Color = COLOR.Cloud,
			Parent = model,
		}))
	end
	for i, color in { COLOR.Petal, COLOR.Cap, COLOR.MapSky } do
		decorative(part({
			Name = "Ribbon",
			Size = Vector3.new(0.5, 2.6, 0.08),
			CFrame = at(-3 + i * 1.5, 5.9, -2.3),
			Color = color,
			Material = Enum.Material.Neon,
			Parent = model,
		}))
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Shop" -- 클라이언트가 언어에 맞게 바꾼다
	prompt.ObjectText = "Sky Shop"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Shop", true)
	prompt.Parent = counter
	model.Parent = parent
end

-- 바운스 꽃: 노란 꽃잎 판을 밟으면 크게 튄다
function Features.BounceFlower(top: Vector3, spec, parent: Instance)
	local base = groundOrTop(top, spec.x, spec.z)
	local model = Instance.new("Model")
	model.Name = "BounceFlower"
	decorative(part({
		Name = "Stem",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(6, 2.4, 2.4),
		CFrame = CFrame.new(base + Vector3.new(0, 3, 0)) * UPRIGHT,
		Color = COLOR.Stem,
		Parent = model,
	}))
	local cap = part({
		Name = "Pad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 12, 12),
		CFrame = CFrame.new(base + Vector3.new(0, 6.5, 0)) * UPRIGHT,
		Color = COLOR.Cap,
		Parent = model,
	})
	CollectionService:AddTag(cap, Tags.BouncePad)
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		decorative(part({
			Name = "Petal",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(4, 4, 4),
			CFrame = CFrame.new(base + Vector3.new(math.cos(angle) * 6.5, 6.2, math.sin(angle) * 6.5)),
			Color = COLOR.Petal,
			Parent = model,
		}))
	end
	model.Parent = parent
end

-- 바운스 패드 (러시 탑): 공중에 뜬 노란 원판. 윗면이 top
function Features.padAt(top: Vector3, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "BouncePad"
	local pad = part({
		Name = "Pad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.4, 12, 12),
		CFrame = CFrame.new(top - Vector3.new(0, 0.7, 0)) * UPRIGHT,
		Color = COLOR.Cap,
		Parent = model,
	})
	CollectionService:AddTag(pad, Tags.BouncePad)
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		decorative(part({
			Name = "Petal",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(3.4, 2.4, 3.4),
			CFrame = CFrame.new(top + Vector3.new(math.cos(angle) * 6.4, -1.2, math.sin(angle) * 6.4)),
			Color = COLOR.Petal,
			Parent = model,
		}))
	end
	model.Parent = parent
end

-- 퍼플링: 밟으면 튀어 오르는 구름 덩어리 생물 (충돌 없음, 밟기는 레이캐스트로 판정)
local function puffling(position: Vector3, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "Puffling"
	local body = part({
		Name = "Body",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(8, 8, 8),
		CFrame = CFrame.new(position),
		Color = COLOR.Puffling,
		CanCollide = false,
		CanTouch = false,
		Parent = model,
	})
	CollectionService:AddTag(body, Tags.Stompable)
	for _, side in { -1, 1 } do
		decorative(part({
			Name = "Eye",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.1, 1.1, 1.1),
			CFrame = CFrame.new(position + Vector3.new(side * 1.5, 0.8, -3.6)),
			Color = COLOR.Eye,
			Parent = model,
		}))
		decorative(part({
			Name = "Cheek",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.4, 0.8, 0.8),
			CFrame = CFrame.new(position + Vector3.new(side * 2.4, -0.6, -3.3)),
			Color = COLOR.Cheek,
			Parent = model,
		}))
	end
	model.Parent = parent
	return body
end

Features.puffling = puffling

-- 퍼플링 줄: heights는 지면 기준 높이, step은 한 마리 사이 수평 간격
function Features.Pufflings(top: Vector3, spec, parent: Instance)
	local base = groundOrTop(top, spec.x, spec.z)
	for i, height in spec.heights do
		puffling(base + Vector3.new((i - 1) * spec.step, height, 0), parent)
	end
end

-- 일방향 구름 발판: 평평한 원판 하나(Cloud 태그) + 테두리 솜뭉치
local function cloudPlatform(center: Vector3, diameter: number, parent: Instance)
	local model = Instance.new("Model")
	model.Name = "CloudPlatform"
	local top = part({
		Name = "Top",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(3, diameter, diameter),
		CFrame = CFrame.new(center) * UPRIGHT,
		Color = COLOR.Cloud,
		Parent = model,
	})
	CollectionService:AddTag(top, Tags.Cloud)
	for i = 1, 7 do
		local angle = i / 7 * math.pi * 2
		local r = diameter * 0.42
		local size = diameter * (0.28 + (i % 3) * 0.05)
		decorative(part({
			Name = "Puff",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size, size * 0.7, size),
			CFrame = CFrame.new(center + Vector3.new(math.cos(angle) * r, -1, math.sin(angle) * r)),
			Color = COLOR.Cloud,
			Parent = model,
		}))
	end
	model.Parent = parent
end

Features.cloudPlatform = cloudPlatform

function Features.CloudSteps(top: Vector3, spec, parent: Instance)
	local base = groundOrTop(top, spec.x, spec.z)
	for i = 1, spec.count do
		cloudPlatform(
			base + Vector3.new((i % 2) * 10, spec.rise * i, (i % 3) * 6),
			if i == spec.count then 34 else 26,
			parent
		)
	end
end

-- 상승 기류: 보이지 않는 기둥(Updraft 태그) + 위로 흐르는 바람 입자. 밑면이 base
function Features.updraftAt(base: Vector3, height: number, parent: Instance)
	local column = part({
		Name = "Updraft",
		Size = Vector3.new(18, height, 18),
		CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)),
		Transparency = 1,
		Parent = parent,
	})
	decorative(column)
	CollectionService:AddTag(column, Tags.Updraft)

	local wind = Instance.new("ParticleEmitter")
	wind.Rate = 40
	wind.Lifetime = NumberRange.new(2.5, 4)
	wind.Speed = NumberRange.new(45, 70)
	wind.EmissionDirection = Enum.NormalId.Top
	wind.SpreadAngle = Vector2.new(4, 4)
	wind.Size = NumberSequence.new(0.5)
	wind.Squash = NumberSequence.new(-2.5)
	wind.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	wind.LightEmission = 0.4
	wind.Color = ColorSequence.new(Color3.fromRGB(235, 248, 255))
	wind.Parent = column
end

-- 구름 대포: 도착 섬 쪽으로 기운 포신과 구름 받침. 말을 걸면 클라이언트 Cannon이 from에서 to로 날린다
local BARREL_TILT = math.rad(52)
local BARREL_LENGTH = 11

function Features.CloudCannon(top: Vector3, spec, parent: Instance)
	local cannon = World.Cannon
	local target: Vector3? = nil
	for _, island in World.Islands do
		if island.id == spec.to.island then
			local center = Vector3.new(island.center[1], island.center[2], island.center[3])
			target = groundOrTop(center, spec.to.x, spec.to.z) + Vector3.new(0, cannon.landing, 0)
		end
	end
	if not target then
		warn("[Features] CloudCannon: unknown island", spec.to.island)
		return
	end
	local base = groundOrTop(top, spec.x, spec.z)
	local facing = CFrame.lookAt(base, Vector3.new(target.X, base.Y, target.Z))
	local model = Instance.new("Model")
	model.Name = "CloudCannon"
	local stand = part({
		Name = "Stand",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 11, 11),
		CFrame = CFrame.new(base + Vector3.new(0, 0.6, 0)) * UPRIGHT,
		Color = COLOR.StoneDark,
		Material = Enum.Material.Slate,
		Parent = model,
	})
	-- 포신: 포구(muzzle)가 기준 높이에 오게 놓는다. 원기둥은 X축이 길이라 앞(-Z)으로 돌려 눕힌다
	local muzzle = base + Vector3.new(0, cannon.muzzle, 0)
	local aim = CFrame.new(muzzle) * facing.Rotation * CFrame.Angles(BARREL_TILT, 0, 0)
	local function barrel(name: string, back: number, length: number, diameter: number, color: Color3)
		return part({
			Name = name,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(length, diameter, diameter),
			CFrame = aim * CFrame.new(0, 0, back) * CFrame.Angles(0, math.rad(90), 0),
			Color = color,
			CanCollide = false, -- 발사되는 캐릭터가 걸리지 않게
			CanQuery = false,
			Parent = model,
		})
	end
	barrel("Barrel", BARREL_LENGTH / 2, BARREL_LENGTH, 6.4, COLOR.Cannon)
	barrel("Rim", 0.6, 1.6, 7.6, COLOR.Bell)
	barrel("Band", BARREL_LENGTH * 0.6, 1.2, 7, COLOR.Bell)
	local hole = barrel("Hole", -0.25, 0.2, 5.2, COLOR.CannonDark)
	-- 포구에서 뭉게구름이 피어올라 언덕 너머에서도 찾을 수 있다
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(COLOR.Cloud)
	smoke.LightEmission = 0.5
	smoke.Rate = 5
	smoke.Lifetime = NumberRange.new(3, 4.5)
	smoke.Speed = NumberRange.new(0, 1)
	smoke.Acceleration = Vector3.new(0, 3.2, 0)
	smoke.Rotation = NumberRange.new(0, 360)
	smoke.RotSpeed = NumberRange.new(-20, 20)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 9) })
	smoke.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	smoke.Parent = hole
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		local size = 4.4 + (i % 3) * 0.9
		decorative(part({
			Name = "Puff",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size, size * 0.8, size),
			CFrame = CFrame.new(base + Vector3.new(math.cos(angle) * 5.6, 1.2, math.sin(angle) * 5.6)),
			Color = COLOR.Cloud,
			Parent = model,
		}))
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Launch!" -- 클라이언트가 언어에 맞게 바꾼다
	prompt.ObjectText = "Cloud Cannon"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Cannon", spec.to.island)
	prompt:SetAttribute("From", muzzle)
	prompt:SetAttribute("To", target)
	prompt.Parent = stand
	model.Parent = parent
end

function Features.Updraft(top: Vector3, spec, parent: Instance)
	Features.updraftAt(groundOrTop(top, spec.x, spec.z), spec.height, parent)
end

return Features
