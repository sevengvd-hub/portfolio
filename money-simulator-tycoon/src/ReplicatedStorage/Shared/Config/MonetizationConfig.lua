--[[
	Roblox monetization patterns (placeholders — replace IDs in Studio).
	No fake real-money banking. Gameplay economy uses in-game Cash only.
]]

local MonetizationConfig = {
	GamePasses = {
		DoubleIncome = {
			Id = "double_income",
			-- Replace with real Game Pass asset id in Studio
			GamePassId = 0,
			Name = "Double Income",
			Description = "x2 sur tous les revenus passifs.",
			IncomeMultiplier = 2,
		},
		OfflineFarm = {
			Id = "offline_farm",
			GamePassId = 0,
			Name = "Offline Farm",
			Description = "Farm hors-ligne jusqu'à 8 heures.",
		},
	},

	-- Developer Products (Cash packs)
	CashPacks = {
		{
			Id = "cash_pack_s",
			ProductId = 0,
			Name = "Sac de Cash",
			CashAmount = 1000,
			DisplayPriceRobux = 49,
		},
		{
			Id = "cash_pack_m",
			ProductId = 0,
			Name = "Coffre de Cash",
			CashAmount = 10000,
			DisplayPriceRobux = 199,
		},
		{
			Id = "cash_pack_l",
			ProductId = 0,
			Name = "Camion de Cash",
			CashAmount = 100000,
			DisplayPriceRobux = 499,
		},
		{
			Id = "cash_pack_xl",
			ProductId = 0,
			Name = "Coffre-fort",
			CashAmount = 1e6,
			DisplayPriceRobux = 999,
		},
	},

	-- Cosmetics sold via DevProducts or Cash — no gameplay advantage.
	CosmeticProducts = {
		{
			Id = "hat_moneybag",
			ProductId = 0,
			Name = "Chapeau Sac d'argent",
			Description = "Cosmétique uniquement.",
			UnlockSkinId = nil,
			CosmeticTag = "hat_moneybag",
		},
		{
			Id = "trail_coins",
			ProductId = 0,
			Name = "Traînée de pièces",
			Description = "Effet cosmétique. Aucun bonus.",
			CosmeticTag = "trail_coins",
		},
	},
}

function MonetizationConfig.getCashPack(id: string)
	for _, p in MonetizationConfig.CashPacks do
		if p.Id == id then
			return p
		end
	end
	return nil
end

function MonetizationConfig.getCashPackByProductId(productId: number)
	for _, p in MonetizationConfig.CashPacks do
		if p.ProductId == productId then
			return p
		end
	end
	return nil
end

return MonetizationConfig
