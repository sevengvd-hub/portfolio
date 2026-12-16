-- Machines increase base income. Soft exponential prices.
-- Tier 1 (Lemon Press) reachable in ~2 minutes of play.

local MachinesConfig = {
	List = {
		{
			Id = "lemon_press",
			Name = "Presse à citron",
			Description = "Presse manuelle. +income de base.",
			BasePrice = 15,
			Growth = 1.15,
			IncomePerOwned = 1.2,
			Tier = 1,
			UnlockIncomeRequired = 0,
		},
		{
			Id = "coin_printer",
			Name = "Imprimante à pièces",
			Description = "Imprime des pièces bruyantes.",
			BasePrice = 120,
			Growth = 1.16,
			IncomePerOwned = 6,
			Tier = 2,
			UnlockIncomeRequired = 8,
		},
		{
			Id = "bill_factory",
			Name = "Usine à billets",
			Description = "Chaîne de production de Cash.",
			BasePrice = 1500,
			Growth = 1.17,
			IncomePerOwned = 35,
			Tier = 3,
			UnlockIncomeRequired = 40,
		},
		{
			Id = "gold_smelter",
			Name = "Fonderie d'or",
			Description = "Fait fondre le métal en Cash.",
			BasePrice = 22000,
			Growth = 1.18,
			IncomePerOwned = 220,
			Tier = 4,
			UnlockIncomeRequired = 200,
		},
		{
			Id = "crypto_rig",
			Name = "Ferme crypto",
			Description = "Des GPU qui chauffent pour toi.",
			BasePrice = 350000,
			Growth = 1.19,
			IncomePerOwned = 1800,
			Tier = 5,
			UnlockIncomeRequired = 1500,
		},
		{
			Id = "space_mint",
			Name = "Monnaie spatiale",
			Description = "Frappe des pièces en orbite.",
			BasePrice = 6e6,
			Growth = 1.20,
			IncomePerOwned = 15000,
			Tier = 6,
			UnlockIncomeRequired = 12000,
		},
		{
			Id = "galaxy_bank",
			Name = "Banque galactique",
			Description = "Le dernier palier — dizaines d'heures.",
			BasePrice = 1.2e8,
			Growth = 1.22,
			IncomePerOwned = 140000,
			Tier = 7,
			UnlockIncomeRequired = 100000,
		},
	},
}

function MachinesConfig.getById(id: string)
	for _, m in MachinesConfig.List do
		if m.Id == id then
			return m
		end
	end
	return nil
end

return MachinesConfig
