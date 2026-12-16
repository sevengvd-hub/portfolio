-- Buildings: sectors + income multipliers. Soft exponential prices.
-- First building unlocks protection lasers (PvP defenses).

local BuildingsConfig = {
	List = {
		{
			Id = "kiosk",
			Name = "Kiosque",
			Description = "Premier secteur. Débloque les lasers de protection.",
			BasePrice = 250,
			Growth = 1.18,
			MultiplierBonus = 0.10, -- +10% total income per owned
			Sector = "street",
			Tier = 1,
			UnlockIncomeRequired = 15,
			UnlocksDefenses = true,
		},
		{
			Id = "shop",
			Name = "Boutique",
			Description = "Magasin de quartier.",
			BasePrice = 3000,
			Growth = 1.19,
			MultiplierBonus = 0.18,
			Sector = "street",
			Tier = 2,
			UnlockIncomeRequired = 80,
		},
		{
			Id = "warehouse",
			Name = "Entrepôt",
			Description = "Stocke et multiplie le Cash.",
			BasePrice = 40000,
			Growth = 1.20,
			MultiplierBonus = 0.28,
			Sector = "industrial",
			Tier = 3,
			UnlockIncomeRequired = 400,
		},
		{
			Id = "skyscraper",
			Name = "Gratte-ciel",
			Description = "Siège social vertical.",
			BasePrice = 600000,
			Growth = 1.21,
			MultiplierBonus = 0.45,
			Sector = "downtown",
			Tier = 4,
			UnlockIncomeRequired = 3000,
		},
		{
			Id = "resort",
			Name = "Resort privé",
			Description = "Luxe et dividendes.",
			BasePrice = 9e6,
			Growth = 1.22,
			MultiplierBonus = 0.70,
			Sector = "luxury",
			Tier = 5,
			UnlockIncomeRequired = 25000,
		},
		{
			Id = "orbital_hq",
			Name = "QG orbital",
			Description = "Secteur spatial — late game.",
			BasePrice = 2e8,
			Growth = 1.24,
			MultiplierBonus = 1.20,
			Sector = "space",
			Tier = 6,
			UnlockIncomeRequired = 200000,
		},
	},
}

function BuildingsConfig.getById(id: string)
	for _, b in BuildingsConfig.List do
		if b.Id == id then
			return b
		end
	end
	return nil
end

function BuildingsConfig.hasAnyBuilding(ownedMap: { [string]: number }): boolean
	for _, b in BuildingsConfig.List do
		if (ownedMap[b.Id] or 0) > 0 then
			return true
		end
	end
	return false
end

return BuildingsConfig
