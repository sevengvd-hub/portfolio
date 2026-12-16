--[[
	Money Simulator Tycoon — server bootstrap.
	Owns Cash, purchases, events, PvP damage, monetization validation.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Init remotes first
local Remotes = require(ReplicatedStorage.Remotes.Remotes)
Remotes.init()

local Services = script.Parent.Services
local PlayerDataService = require(Services.PlayerDataService)
local EconomyService = require(Services.EconomyService)
local QuestService = require(Services.QuestService)
local EventService = require(Services.EventService)
local CrateService = require(Services.CrateService)
local LeaderboardService = require(Services.LeaderboardService)
local DailyRewardService = require(Services.DailyRewardService)
local SkinService = require(Services.SkinService)
local PvPService = require(Services.PvPService)
local MonetizationService = require(Services.MonetizationService)
local IncomeCalculator = require(Services.IncomeCalculator)

-- Wire cross-service hooks
EconomyService._hooks.onCashEarned = function(player, amount)
	QuestService.onCashEarned(player, amount)
	PvPService.refreshUnlocks(player)
end
EconomyService._hooks.onPurchase = function(player, category, id, amount)
	QuestService.onPurchase(player, category, id, amount)
	if category == "building" then
		PvPService.refreshUnlocks(player)
	end
end

CrateService.watchIncome()
CrateService.cleanupLoop()
MonetizationService.bind()
PlayerDataService.startAutoSave()
EconomyService.startTickLoop()
EventService.scheduler()
QuestService.expireLoop()
LeaderboardService.start()

local function onPlayerAdded(player: Player)
	local data = PlayerDataService.load(player)
	PvPService.onPlayerJoin(player)

	local offline = PlayerDataService.applyOfflineEarnings(player, data, function(d)
		return IncomeCalculator.compute(d)
	end)
	MonetizationService.refreshGamePasses(player)
	EconomyService.refreshIncome(player)

	local state = EconomyService.getPublicState(player)
	Remotes.FullStateSync:FireClient(player, state)
	if offline > 0 then
		Remotes.Notify:FireClient(player, string.format("Farm hors-ligne : +%.0f $", offline))
	end

	player.CharacterAdded:Connect(function()
		task.wait(0.3)
		SkinService.applyVisual(player, data.EquippedSkin)
		PvPService.grantOwnedTools(player)
		PvPService.refreshUnlocks(player)
	end)

	if player.Character then
		SkinService.applyVisual(player, data.EquippedSkin)
		PvPService.grantOwnedTools(player)
	end
	PvPService.refreshUnlocks(player)
end

local function onPlayerRemoving(player: Player)
	LeaderboardService.updatePlayer(player)
	PvPService.onPlayerLeave(player)
	PlayerDataService.unload(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in Players:GetPlayers() do
	task.spawn(onPlayerAdded, p)
end

-- RemoteFunctions
Remotes.GetPlayerState.OnServerInvoke = function(player)
	return EconomyService.getPublicState(player)
end

Remotes.BuyMachine.OnServerInvoke = function(player, machineId, amount)
	local ok, err = EconomyService.buyMachine(player, machineId, amount)
	Remotes.PurchaseResult:FireClient(player, ok, err, EconomyService.getPublicState(player))
	return ok, err
end

Remotes.BuyEmployee.OnServerInvoke = function(player, employeeId, amount)
	local ok, err = EconomyService.buyEmployee(player, employeeId, amount)
	Remotes.PurchaseResult:FireClient(player, ok, err, EconomyService.getPublicState(player))
	return ok, err
end

Remotes.BuyBuilding.OnServerInvoke = function(player, buildingId, amount)
	local ok, err, unlockedDef = EconomyService.buyBuilding(player, buildingId, amount)
	if ok then
		PvPService.refreshUnlocks(player)
	end
	Remotes.PurchaseResult:FireClient(player, ok, err, EconomyService.getPublicState(player))
	return ok, err, unlockedDef
end

Remotes.BuySkin.OnServerInvoke = function(player, skinId)
	return SkinService.buy(player, skinId)
end

Remotes.EquipSkin.OnServerInvoke = function(player, skinId)
	return SkinService.equip(player, skinId)
end

Remotes.StartQuest.OnServerInvoke = function(player, questId)
	return QuestService.startQuest(player, questId)
end

Remotes.ClaimQuest.OnServerInvoke = function(player, questId)
	return QuestService.claimQuest(player, questId)
end

Remotes.ClaimDaily.OnServerInvoke = function(player)
	return DailyRewardService.claim(player)
end

Remotes.CollectCrate.OnServerInvoke = function(player, crateId)
	return CrateService.collect(player, crateId)
end

Remotes.GetLeaderboard.OnServerInvoke = function(_player, limit)
	return LeaderboardService.getTop(limit or 25)
end

Remotes.PvpAttack.OnServerInvoke = function(player, targetUserId, weaponId)
	return PvPService.attack(player, targetUserId, weaponId)
end

Remotes.PurchaseGamePassInfo.OnServerInvoke = function(player, passKey)
	return MonetizationService.promptGamePass(player, passKey)
end

Remotes.PurchaseDevProductInfo.OnServerInvoke = function(player, productKey)
	return MonetizationService.promptDevProduct(player, productKey)
end

print("[Money Simulator Tycoon] Server ready")
