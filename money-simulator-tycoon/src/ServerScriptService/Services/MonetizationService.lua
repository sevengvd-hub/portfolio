--[[
	Game Passes + Developer Products (Cash packs / cosmetics).
	Replace ProductId / GamePassId placeholders in MonetizationConfig before publishing.
	ProcessReceipt is the single authoritative grant path for DevProducts.
]]

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local SkinService = require(script.Parent.SkinService)

local MonetizationService = {}

function MonetizationService.refreshGamePasses(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	for _, pass in pairs(MonetizationConfig.GamePasses) do
		local passId = pass.GamePassId
		if passId and passId > 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, passId)
			end)
			if ok and owns then
				data.GamePasses[pass.Id] = true
			end
		end
	end
	EconomyService.refreshIncome(player)
end

function MonetizationService.grantGamePass(player: Player, passKey: string)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	data.GamePasses[passKey] = true
	EconomyService.refreshIncome(player)
	Remotes.Notify:FireClient(player, "Game Pass activé !")
	Remotes.FullStateSync:FireClient(player, EconomyService.getPublicState(player))
end

function MonetizationService.getGamePassInfo(passKey: string)
	local pass = MonetizationConfig.GamePasses[passKey]
		or MonetizationConfig.GamePasses.DoubleIncome.Id == passKey and MonetizationConfig.GamePasses.DoubleIncome
		or MonetizationConfig.GamePasses.OfflineFarm.Id == passKey and MonetizationConfig.GamePasses.OfflineFarm
	-- Normalize lookup
	for _, p in pairs(MonetizationConfig.GamePasses) do
		if p.Id == passKey or (passKey == "DoubleIncome" and p.Id == "double_income") then
			return p
		end
		if passKey == "OfflineFarm" and p.Id == "offline_farm" then
			return p
		end
	end
	return pass
end

function MonetizationService.promptGamePass(player: Player, passKey: string)
	local pass
	for _, p in pairs(MonetizationConfig.GamePasses) do
		if p.Id == passKey then
			pass = p
			break
		end
	end
	if not pass then
		return false, "Pass inconnu"
	end
	if pass.GamePassId == 0 then
		-- Studio / placeholder: grant locally for testing
		MonetizationService.grantGamePass(player, pass.Id)
		Remotes.Notify:FireClient(player, "[Studio] Pass simulé : " .. pass.Name)
		return true, nil
	end
	MarketplaceService:PromptGamePassPurchase(player, pass.GamePassId)
	return true, nil
end

function MonetizationService.promptDevProduct(player: Player, productKey: string)
	local pack = MonetizationConfig.getCashPack(productKey)
	local cosmetic = nil
	if not pack then
		for _, c in MonetizationConfig.CosmeticProducts do
			if c.Id == productKey then
				cosmetic = c
				break
			end
		end
	end
	local productId = (pack and pack.ProductId) or (cosmetic and cosmetic.ProductId) or 0
	if productId == 0 then
		-- Studio placeholder grant
		if pack then
			EconomyService.addCash(player, pack.CashAmount, false)
			Remotes.Notify:FireClient(player, "[Studio] Pack simulé : +" .. tostring(pack.CashAmount))
		elseif cosmetic then
			SkinService.unlockCosmetic(player, cosmetic.CosmeticTag)
		end
		return true, nil
	end
	MarketplaceService:PromptProductPurchase(player, productId)
	return true, nil
end

function MonetizationService.processReceipt(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local pack = MonetizationConfig.getCashPackByProductId(receiptInfo.ProductId)
	if pack then
		EconomyService.addCash(player, pack.CashAmount, false)
		Remotes.Notify:FireClient(player, "Pack acheté : +" .. tostring(pack.CashAmount) .. " $")
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	for _, c in MonetizationConfig.CosmeticProducts do
		if c.ProductId == receiptInfo.ProductId then
			SkinService.unlockCosmetic(player, c.CosmeticTag)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
	end
	warn("[Monetization] Unknown product", receiptInfo.ProductId)
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function MonetizationService.bind()
	MarketplaceService.ProcessReceipt = MonetizationService.processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, wasPurchased)
		if not wasPurchased then
			return
		end
		for _, p in pairs(MonetizationConfig.GamePasses) do
			if p.GamePassId == passId then
				MonetizationService.grantGamePass(player, p.Id)
				break
			end
		end
	end)
end

return MonetizationService
