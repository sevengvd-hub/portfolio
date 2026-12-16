-- Timed quests: 5 min / 10 min / 3 hours.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestsConfig = require(Shared.Config.QuestsConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local QuestService = {}

local function sync(player: Player)
	local data = PlayerDataService.get(player)
	if data then
		Remotes.QuestUpdated:FireClient(player, data.ActiveQuests)
	end
end

function QuestService.startQuest(player: Player, questId: string): (boolean, string?)
	local cfg = QuestsConfig.getById(questId)
	if not cfg then
		return false, "Quête inconnue"
	end
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes"
	end
	if #data.ActiveQuests >= QuestsConfig.MaxActive then
		return false, "Trop de quêtes actives"
	end
	for _, q in data.ActiveQuests do
		if q.Id == questId and not q.Claimed then
			return false, "Déjà active"
		end
	end
	local cd = data.QuestCooldowns[questId]
	if cd and os.time() < cd then
		return false, "Cooldown"
	end
	local now = os.time()
	table.insert(data.ActiveQuests, {
		Id = questId,
		StartedAt = now,
		ExpiresAt = now + cfg.DurationSeconds,
		Progress = 0,
		Target = cfg.Target,
		Completed = false,
		Claimed = false,
		Type = cfg.Type,
	})
	sync(player)
	Remotes.Notify:FireClient(player, "Quête démarrée : " .. cfg.Name)
	return true, nil
end

function QuestService._progress(player: Player, questType: string, amount: number)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local now = os.time()
	local changed = false
	for _, q in data.ActiveQuests do
		if not q.Completed and not q.Claimed and q.ExpiresAt >= now then
			local cfg = QuestsConfig.getById(q.Id)
			if cfg and cfg.Type == questType then
				q.Progress = math.min(q.Target, q.Progress + amount)
				changed = true
				if q.Progress >= q.Target then
					q.Completed = true
					Remotes.QuestCompleted:FireClient(player, q.Id)
					Remotes.PlaySfx:FireClient(player, "quest_complete")
					Remotes.Notify:FireClient(player, "Quête terminée ! Réclame ta récompense.")
				end
			end
		end
	end
	if changed then
		sync(player)
	end
end

function QuestService.onCashEarned(player: Player, amount: number)
	QuestService._progress(player, "EarnCash", amount)
end

function QuestService.onPurchase(player: Player, category: string, _id: string, amount: number)
	if category == "machine" then
		QuestService._progress(player, "BuyMachines", amount)
	elseif category == "employee" then
		QuestService._progress(player, "BuyEmployees", amount)
	elseif category == "building" then
		QuestService._progress(player, "BuyBuildings", amount)
	end
end

function QuestService.claimQuest(player: Player, questId: string): (boolean, string?)
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes"
	end
	local idx = nil
	local quest = nil
	for i, q in data.ActiveQuests do
		if q.Id == questId then
			idx = i
			quest = q
			break
		end
	end
	if not quest then
		return false, "Quête introuvable"
	end
	if not quest.Completed then
		return false, "Pas encore terminée"
	end
	if quest.Claimed then
		return false, "Déjà réclamée"
	end
	local cfg = QuestsConfig.getById(questId)
	if not cfg then
		return false, "Config manquante"
	end
	quest.Claimed = true
	data.QuestCooldowns[questId] = os.time() + QuestsConfig.RetakeCooldownSeconds
	EconomyService.addCash(player, cfg.RewardCash, false)
	if cfg.RewardMultiplierMinutes and cfg.RewardMultiplierMinutes > 0 then
		local extra = cfg.RewardMultiplierMinutes * 60
		data.RateEventEndsAt = math.max(data.RateEventEndsAt or 0, os.time()) + extra
		Remotes.RateEventStarted:FireClient(player, data.RateEventEndsAt)
		Remotes.MusicIntensity:FireClient(player, 1)
		EconomyService.refreshIncome(player)
	end
	table.remove(data.ActiveQuests, idx)
	sync(player)
	Remotes.PlaySfx:FireClient(player, "reward")
	return true, nil
end

function QuestService.expireLoop()
	task.spawn(function()
		while true do
			task.wait(5)
			local now = os.time()
			for _, player in game:GetService("Players"):GetPlayers() do
				local data = PlayerDataService.get(player)
				if data then
					local kept = {}
					local removed = false
					for _, q in data.ActiveQuests do
						if q.ExpiresAt < now and not q.Completed then
							removed = true
							Remotes.Notify:FireClient(player, "Quête expirée")
						else
							table.insert(kept, q)
						end
					end
					if removed then
						data.ActiveQuests = kept
						sync(player)
					end
				end
			end
		end
	end)
end

return QuestService
