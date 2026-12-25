-- 하늘 콤보 최고 기록 저장. 클라이언트가 보고한 보여 주기용 값이라 코인·순위표에 쓰지 않는다
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Combo = require(ReplicatedStorage.Config.Combo)
local ComboLogic = require(ReplicatedStorage.Shared.ComboLogic)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local Net = require(script.Parent.Net)

local ComboService = {}

local CALL_INTERVAL = 0.5

function ComboService.start()
	Net.handleEvent(Remotes.ComboBest, CALL_INTERVAL, function(player: Player, total: any)
		local profile = DataService.get(player)
		local best = profile and ComboLogic.newBest(Combo, profile.bestCombo, total)
		if best then
			DataService.update(player, function(data)
				data.bestCombo = best
			end)
		end
	end)
end

return ComboService
