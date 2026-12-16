-- Global / personal dopamine events.

local EventsConfig = {
	RateX2 = {
		Id = "rate_x2",
		DisplayName = "Événement x2 !",
		Multiplier = 2,
		DurationSeconds = 10 * 60,
	},
	LeaderboardCongrats = {
		EveryNth = { 100, 1000 },
		Messages = {
			[100] = "Bravo ! Tu es dans le top 100 mondial !",
			[1000] = "Incroyable ! Top 1000 du classement !",
		},
	},
	GainPopupMinVisible = 1,
	MusicRiseDuringEvents = true,
}

return EventsConfig
