-- Progression pacing notes + leaderboard hooks.

local ProgressionConfig = {
	--[[
		Design targets (validated):
		- Tier 1 reachable in ~2 minutes
		- Last tier (galaxy / orbital) takes tens of hours of active play
	]]
	TierTargets = {
		{ Tier = 1, ApproxMinutes = 2, UnlockHint = "Presse à citron" },
		{ Tier = 2, ApproxMinutes = 8, UnlockHint = "Imprimante / caissier" },
		{ Tier = 3, ApproxMinutes = 30, UnlockHint = "Usine / manager" },
		{ Tier = 4, ApproxMinutes = 120, UnlockHint = "Fonderie / entrepôt" },
		{ Tier = 5, ApproxMinutes = 480, UnlockHint = "Crypto / gratte-ciel" },
		{ Tier = 6, ApproxMinutes = 1200, UnlockHint = "Espace / resort" },
		{ Tier = 7, ApproxHours = 30, UnlockHint = "Banque galactique" },
	},

	Leaderboard = {
		StatName = "CashEarned",
		DisplayName = "Cash gagné",
		UpdateIntervalSeconds = 30,
		CongratsPlaces = { 100, 1000 },
	},

	DataStoreName = "MoneySimTycoon_v1",
	OrderedStoreName = "MoneySimTycoon_LB_v1",
	AutoSaveInterval = 60,
}

return ProgressionConfig
