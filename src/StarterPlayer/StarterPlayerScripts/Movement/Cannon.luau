-- 구름 대포 프롬프트 → 비행. 대포와 도착 자리는 서버 Features.CloudCannon이 정해 프롬프트 속성에 적는다
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Strings = require(ReplicatedStorage.Shared.Strings)

local player = Players.LocalPlayer

local Cannon = {}

local function dress(prompt: Instance)
	if prompt:IsA("ProximityPrompt") and prompt:GetAttribute("Cannon") then
		prompt.ActionText = Strings.get(player.LocaleId, "CannonFire")
		prompt.ObjectText = Strings.get(
			player.LocaleId,
			"CannonName",
			Strings.get(player.LocaleId, "Island_" .. tostring(prompt:GetAttribute("Cannon")))
		)
	end
end

function Cannon.start(hop, skyCamera, ui, requests)
	for _, item in workspace:GetDescendants() do
		dress(item)
	end
	workspace.DescendantAdded:Connect(dress)

	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local from, to = prompt:GetAttribute("From"), prompt:GetAttribute("To")
		if not prompt:GetAttribute("Cannon") or typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
			return
		end
		-- 배달·경주의 길을 건너뛰지 않게 의뢰 중에는 쏘지 않는다
		if requests.isActive() then
			ui.toast(Strings.get(player.LocaleId, "CannonBusy"))
			return
		end
		if hop.fly(from, to) then
			skyCamera.faceToward(to)
		end
	end)
end

return Cannon
