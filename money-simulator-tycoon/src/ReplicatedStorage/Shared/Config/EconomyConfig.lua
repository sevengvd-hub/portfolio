-- Core economy: Cash tick, starting values, rate events, crates.

local EconomyConfig = {
	CurrencyName = "Cash",
	StartingCash = 25,
	-- Passive income tick interval (seconds). Server authoritative.
	TickInterval = 0.25,
	-- Base income before any purchases (lets Tier 1 feel reachable ~2 min).
	BaseIncomePerSecond = 2,

	-- Soft-cap for crate rolls: when income/s crosses these thresholds, spawn a crate chance.
	CrateIncomeCaps = { 50, 250, 1000, 5000, 25000, 100000, 500000, 2500000 },
	CrateChance = 0.35,
	CrateBonusMinFraction = 0.08,
	CrateBonusMaxFraction = 0.25,
	CrateCooldownSeconds = 90,

	-- Rate x2 events
	RateEventMultiplier = 2,
	RateEventDurationSeconds = 10 * 60,
	RateEventMinInterval = 8 * 60,
	RateEventMaxInterval = 18 * 60,
	RateEventAnnounceSound = "rbxassetid://9113826746",

	-- Offline farm (Game Pass gated; minutes of offline accrual capped).
	OfflineFarmMaxMinutes = 8 * 60,
	OfflineFarmWithoutPassMinutes = 15,

	-- Daily recharge
	DailyRechargeCash = 500,
	DailyRechargeCooldownHours = 24,
}

return EconomyConfig
