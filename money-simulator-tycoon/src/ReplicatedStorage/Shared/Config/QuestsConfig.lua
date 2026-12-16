-- Timed quests: 5 min / 10 min / 3 hours.

local QuestsConfig = {
	List = {
		{
			Id = "earn_5min",
			Name = "Sprint Cash",
			Description = "Gagne 200 $ en 5 minutes.",
			DurationSeconds = 5 * 60,
			Type = "EarnCash",
			Target = 200,
			RewardCash = 150,
			RewardMultiplierMinutes = 0,
		},
		{
			Id = "buy_machines_5min",
			Name = "Acheteur express",
			Description = "Achète 3 machines en 5 minutes.",
			DurationSeconds = 5 * 60,
			Type = "BuyMachines",
			Target = 3,
			RewardCash = 200,
			RewardMultiplierMinutes = 0,
		},
		{
			Id = "earn_10min",
			Name = "Session productive",
			Description = "Gagne 2 500 $ en 10 minutes.",
			DurationSeconds = 10 * 60,
			Type = "EarnCash",
			Target = 2500,
			RewardCash = 1200,
			RewardMultiplierMinutes = 2,
		},
		{
			Id = "employees_10min",
			Name = "Recruteur",
			Description = "Embauche 5 employés en 10 minutes.",
			DurationSeconds = 10 * 60,
			Type = "BuyEmployees",
			Target = 5,
			RewardCash = 1500,
			RewardMultiplierMinutes = 0,
		},
		{
			Id = "empire_3h",
			Name = "Empire du soir",
			Description = "Gagne 500 000 $ en 3 heures.",
			DurationSeconds = 3 * 60 * 60,
			Type = "EarnCash",
			Target = 500000,
			RewardCash = 200000,
			RewardMultiplierMinutes = 10,
		},
		{
			Id = "buildings_3h",
			Name = "Promoteurs",
			Description = "Construis 8 bâtiments en 3 heures.",
			DurationSeconds = 3 * 60 * 60,
			Type = "BuyBuildings",
			Target = 8,
			RewardCash = 250000,
			RewardMultiplierMinutes = 5,
		},
	},
	-- How many active quest slots a player can hold.
	MaxActive = 2,
	-- Cooldown before the same quest Id can be retaken.
	RetakeCooldownSeconds = 60,
}

function QuestsConfig.getById(id: string)
	for _, q in QuestsConfig.List do
		if q.Id == id then
			return q
		end
	end
	return nil
end

return QuestsConfig
