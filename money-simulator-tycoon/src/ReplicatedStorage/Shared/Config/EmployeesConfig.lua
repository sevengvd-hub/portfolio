-- Employees grant fixed income per second. Soft exponential prices.

local EmployeesConfig = {
	List = {
		{
			Id = "intern",
			Name = "Stagiaire",
			Description = "Apporte le café… et un peu de Cash.",
			BasePrice = 50,
			Growth = 1.14,
			IncomePerSecond = 2,
			Tier = 1,
			UnlockIncomeRequired = 5,
		},
		{
			Id = "cashier",
			Name = "Caissier",
			Description = "Encaissements rapides.",
			BasePrice = 400,
			Growth = 1.15,
			IncomePerSecond = 12,
			Tier = 2,
			UnlockIncomeRequired = 25,
		},
		{
			Id = "manager",
			Name = "Manager",
			Description = "Optimise l'équipe.",
			BasePrice = 4500,
			Growth = 1.16,
			IncomePerSecond = 70,
			Tier = 3,
			UnlockIncomeRequired = 120,
		},
		{
			Id = "accountant",
			Name = "Comptable",
			Description = "Trouve de l'argent partout.",
			BasePrice = 55000,
			Growth = 1.17,
			IncomePerSecond = 450,
			Tier = 4,
			UnlockIncomeRequired = 800,
		},
		{
			Id = "executive",
			Name = "Directeur",
			Description = "Décisions à six chiffres.",
			BasePrice = 750000,
			Growth = 1.18,
			IncomePerSecond = 3500,
			Tier = 5,
			UnlockIncomeRequired = 6000,
		},
		{
			Id = "tycoon_ceo",
			Name = "PDG Tycoon",
			Description = "Dirige l'empire entier.",
			BasePrice = 1.5e7,
			Growth = 1.20,
			IncomePerSecond = 30000,
			Tier = 6,
			UnlockIncomeRequired = 50000,
		},
	},
}

function EmployeesConfig.getById(id: string)
	for _, e in EmployeesConfig.List do
		if e.Id == id then
			return e
		end
	end
	return nil
end

return EmployeesConfig
