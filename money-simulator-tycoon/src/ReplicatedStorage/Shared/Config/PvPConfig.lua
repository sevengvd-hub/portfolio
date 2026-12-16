-- Optional PvP: weapons, defenses, beginner guardrails.
-- First weapon ~5 minutes; defenses after first building.

local PvPConfig = {
	Enabled = true,
	-- New players protected for this many seconds after join / first session.
	BeginnerProtectionSeconds = 5 * 60,
	-- Also protect until income/s reaches this (whichever lasts longer).
	BeginnerProtectionUntilIncome = 20,

	Weapons = {
		{
			Id = "cash_blaster",
			Name = "Cash Blaster",
			Description = "Première arme (~5 min de jeu).",
			UnlockCashEarned = 400, -- roughly ~5 min at early rates
			Damage = 15,
			Cooldown = 0.8,
			Range = 60,
			ToolName = "CashBlaster",
		},
		{
			Id = "coin_cannon",
			Name = "Canon à pièces",
			Description = "Plus de punch.",
			UnlockCashEarned = 8000,
			Damage = 35,
			Cooldown = 1.2,
			Range = 80,
			ToolName = "CoinCannon",
		},
		{
			Id = "bill_bazooka",
			Name = "Bazooka billet",
			Description = "Arme late PvP.",
			UnlockCashEarned = 120000,
			Damage = 70,
			Cooldown = 2.0,
			Range = 100,
			ToolName = "BillBazooka",
		},
	},

	Defenses = {
		{
			Id = "protection_laser",
			Name = "Laser de protection",
			Description = "Débloqué après le premier bâtiment.",
			RequiresBuilding = true,
			DamageReflect = 10,
			SlowFactor = 0.7,
			DurationOnHit = 2,
		},
		{
			Id = "shield_dome",
			Name = "Dôme bouclier",
			Description = "Réduit les dégâts reçus.",
			RequiresBuilding = true,
			DamageReduction = 0.25,
			UnlockBuildingsOwned = 3,
		},
	},

	-- Stealing fraction of victim's Cash on KO (capped).
	StealFraction = 0.05,
	StealCap = 50000,
	RespawnSeconds = 5,
	MaxHealth = 100,
}

function PvPConfig.getWeapon(id: string)
	for _, w in PvPConfig.Weapons do
		if w.Id == id then
			return w
		end
	end
	return nil
end

return PvPConfig
