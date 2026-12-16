-- Rate x2 events lasting 10 minutes + music intensity hooks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.EconomyConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local EventService = {}

function EventService.startRateEvent(player: Player, duration: number?)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local dur = duration or EconomyConfig.RateEventDurationSeconds
	local now = os.time()
	data.RateEventEndsAt = now + dur
	EconomyService.refreshIncome(player)
	Remotes.RateEventStarted:FireClient(player, data.RateEventEndsAt)
	Remotes.MusicIntensity:FireClient(player, 1)
	Remotes.PlaySfx:FireClient(player, "rate_event")
	Remotes.Notify:FireClient(player, "Événement x2 — 10 minutes !")
end

function EventService.scheduler()
	task.spawn(function()
		while true do
			local waitTime = math.random(EconomyConfig.RateEventMinInterval, EconomyConfig.RateEventMaxInterval)
			task.wait(waitTime)
			for _, player in Players:GetPlayers() do
				local data = PlayerDataService.get(player)
				if data then
					local now = os.time()
					if (data.RateEventEndsAt or 0) < now then
						EventService.startRateEvent(player)
					end
				end
			end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(2)
			local now = os.time()
			for _, player in Players:GetPlayers() do
				local data = PlayerDataService.get(player)
				if data and data.RateEventEndsAt and data.RateEventEndsAt > 0 and data.RateEventEndsAt <= now then
					data.RateEventEndsAt = 0
					EconomyService.refreshIncome(player)
					Remotes.RateEventEnded:FireClient(player)
					Remotes.MusicIntensity:FireClient(player, 0)
					Remotes.Notify:FireClient(player, "Fin de l'événement x2")
				end
			end
		end
	end)
end

return EventService
