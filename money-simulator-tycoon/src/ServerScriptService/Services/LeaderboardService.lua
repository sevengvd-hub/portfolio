-- Global leaderboard via OrderedDataStore + congrats on 100th / 1000th.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ProgressionConfig = require(Shared.Config.ProgressionConfig)
local EventsConfig = require(Shared.Config.EventsConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)

local LeaderboardService = {}
LeaderboardService._ordered = nil :: OrderedDataStore?

local function getOrdered()
	if LeaderboardService._ordered then
		return LeaderboardService._ordered
	end
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(ProgressionConfig.OrderedStoreName)
	end)
	if ok then
		LeaderboardService._ordered = store
	end
	return LeaderboardService._ordered
end

function LeaderboardService.updatePlayer(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local store = getOrdered()
	if not store then
		return
	end
	local value = math.floor(data.CashEarned)
	pcall(function()
		store:SetAsync(tostring(player.UserId), value)
	end)
end

function LeaderboardService.getTop(limit: number?): { { userId: number, name: string, value: number, rank: number } }
	limit = limit or 50
	local store = getOrdered()
	local results = {}
	if not store then
		-- Studio / no DataStore: local fallback from online players
		local tmp = {}
		for _, p in Players:GetPlayers() do
			local d = PlayerDataService.get(p)
			if d then
				table.insert(tmp, { userId = p.UserId, name = p.DisplayName, value = math.floor(d.CashEarned) })
			end
		end
		table.sort(tmp, function(a, b)
			return a.value > b.value
		end)
		for i, row in tmp do
			if i > limit then
				break
			end
			row.rank = i
			table.insert(results, row)
		end
		return results
	end
	local ok, pages = pcall(function()
		return store:GetSortedAsync(false, limit)
	end)
	if not ok or not pages then
		return results
	end
	local page = pages:GetCurrentPage()
	for rank, entry in page do
		local userId = tonumber(entry.key) or 0
		local name = "Joueur"
		local okName, result = pcall(function()
			return Players:GetNameFromUserIdAsync(userId)
		end)
		if okName then
			name = result
		end
		table.insert(results, {
			userId = userId,
			name = name,
			value = entry.value,
			rank = rank,
		})
	end
	return results
end

function LeaderboardService.checkCongrats(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local top = LeaderboardService.getTop(1000)
	local myRank = nil
	for _, row in top do
		if row.userId == player.UserId then
			myRank = row.rank
			break
		end
	end
	if not myRank then
		return
	end
	for _, place in EventsConfig.LeaderboardCongrats.EveryNth do
		local key = tostring(place)
		if myRank <= place and not data.LeaderboardCongratsShown[key] then
			-- Fire when they first reach that bracket (rank <= place)
			-- Only fire exact milestone feel: rank == place OR first time entering top N
			data.LeaderboardCongratsShown[key] = true
			local msg = EventsConfig.LeaderboardCongrats.Messages[place]
				or ("Félicitations ! Place #" .. tostring(myRank))
			Remotes.LeaderboardCongrats:FireClient(player, myRank, msg)
			Remotes.PlaySfx:FireClient(player, "congrats")
		end
	end
end

function LeaderboardService.start()
	task.spawn(function()
		while true do
			task.wait(ProgressionConfig.Leaderboard.UpdateIntervalSeconds)
			for _, player in Players:GetPlayers() do
				LeaderboardService.updatePlayer(player)
				LeaderboardService.checkCongrats(player)
			end
			local top = LeaderboardService.getTop(25)
			for _, player in Players:GetPlayers() do
				Remotes.LeaderboardUpdated:FireClient(player, top)
			end
		end
	end)
end

return LeaderboardService
