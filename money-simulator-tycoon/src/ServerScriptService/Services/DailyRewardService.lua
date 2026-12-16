-- Daily recharge claim.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.EconomyConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local DailyRewardService = {}

function DailyRewardService.canClaim(player: Player): (boolean, number)
	local data = PlayerDataService.get(player)
	if not data then
		return false, 0
	end
	local cooldown = EconomyConfig.DailyRechargeCooldownHours * 3600
	local elapsed = os.time() - (data.LastDailyClaimAt or 0)
	if elapsed >= cooldown then
		return true, 0
	end
	return false, cooldown - elapsed
end

function DailyRewardService.claim(player: Player): (boolean, string?, number?)
	local ok, remaining = DailyRewardService.canClaim(player)
	if not ok then
		return false, "Recharge disponible dans " .. tostring(math.ceil(remaining / 60)) .. " min", remaining
	end
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes", nil
	end
	data.LastDailyClaimAt = os.time()
	local amount = EconomyConfig.DailyRechargeCash
	EconomyService.addCash(player, amount, false)
	Remotes.DailyRewardResult:FireClient(player, true, amount)
	Remotes.PlaySfx:FireClient(player, "reward")
	Remotes.Notify:FireClient(player, "Recharge quotidienne +" .. tostring(amount) .. " $")
	return true, nil, amount
end

return DailyRewardService
