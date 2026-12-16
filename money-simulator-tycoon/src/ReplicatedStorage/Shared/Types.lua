-- Shared type aliases / default player data shape (documentation for Luau).

export type OwnedMap = { [string]: number }

export type ActiveQuest = {
	Id: string,
	StartedAt: number,
	ExpiresAt: number,
	Progress: number,
	Target: number,
	Completed: boolean,
	Claimed: boolean,
}

export type PlayerData = {
	Cash: number,
	CashEarned: number,
	IncomePerSecond: number,
	Machines: OwnedMap,
	Employees: OwnedMap,
	Buildings: OwnedMap,
	SkinsOwned: { string },
	EquippedSkin: string,
	CosmeticsOwned: { string },
	ActiveQuests: { ActiveQuest },
	QuestCooldowns: { [string]: number },
	RateEventEndsAt: number,
	LastDailyClaimAt: number,
	LastLogoutAt: number,
	TotalPlaySeconds: number,
	CrateCapsHit: { [string]: boolean },
	LastCrateAt: number,
	WeaponsUnlocked: { string },
	DefensesUnlocked: { string },
	PvpKills: number,
	PvpDeaths: number,
	GamePasses: { [string]: boolean },
	LeaderboardCongratsShown: { [string]: boolean },
	Version: number,
}

local Types = {}

function Types.defaultPlayerData(): PlayerData
	return {
		Cash = 0,
		CashEarned = 0,
		IncomePerSecond = 0,
		Machines = {},
		Employees = {},
		Buildings = {},
		SkinsOwned = { "default" },
		EquippedSkin = "default",
		CosmeticsOwned = {},
		ActiveQuests = {},
		QuestCooldowns = {},
		RateEventEndsAt = 0,
		LastDailyClaimAt = 0,
		LastLogoutAt = 0,
		TotalPlaySeconds = 0,
		CrateCapsHit = {},
		LastCrateAt = 0,
		WeaponsUnlocked = {},
		DefensesUnlocked = {},
		PvpKills = 0,
		PvpDeaths = 0,
		GamePasses = {},
		LeaderboardCongratsShown = {},
		Version = 1,
	}
end

return Types
