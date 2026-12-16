--[[
	Central remote registry.
	Server creates instances on boot; client waits for them.
]]

local RemoteList = {
	-- Events (server -> client or bidirectional fire)
	Events = {
		"CashUpdated",
		"IncomeUpdated",
		"PurchaseResult",
		"GainPopup",
		"RateEventStarted",
		"RateEventEnded",
		"CrateSpawned",
		"CrateCollected",
		"QuestUpdated",
		"QuestCompleted",
		"DailyRewardResult",
		"SkinUpdated",
		"LeaderboardUpdated",
		"LeaderboardCongrats",
		"PvpHit",
		"PvpDeath",
		"PvpProtection",
		"WeaponUnlocked",
		"DefenseUnlocked",
		"MonetizationPrompt",
		"Notify",
		"FullStateSync",
		"PlaySfx",
		"MusicIntensity",
	},
	-- RemoteFunctions (client request -> server response)
	Functions = {
		"GetPlayerState",
		"BuyMachine",
		"BuyEmployee",
		"BuyBuilding",
		"BuySkin",
		"EquipSkin",
		"StartQuest",
		"ClaimQuest",
		"ClaimDaily",
		"CollectCrate",
		"GetLeaderboard",
		"PvpAttack",
		"PurchaseGamePassInfo",
		"PurchaseDevProductInfo",
	},
}

return RemoteList
