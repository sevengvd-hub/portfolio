-- Loads / saves player data. Server authoritative.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Types = require(Shared.Types)
local ProgressionConfig = require(Shared.Config.ProgressionConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)

local PlayerDataService = {}
PlayerDataService._cache = {} :: { [number]: Types.PlayerData }
PlayerDataService._store = nil :: DataStore?

local function getStore()
	if PlayerDataService._store then
		return PlayerDataService._store
	end
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(ProgressionConfig.DataStoreName)
	end)
	if ok then
		PlayerDataService._store = store
	end
	return PlayerDataService._store
end

local function deepCopy(t)
	if typeof(t) ~= "table" then
		return t
	end
	local n = {}
	for k, v in t do
		n[k] = deepCopy(v)
	end
	return n
end

local function mergeDefaults(saved)
	local data = Types.defaultPlayerData()
	if typeof(saved) ~= "table" then
		data.Cash = EconomyConfig.StartingCash
		return data
	end
	for k, v in saved do
		if data[k] ~= nil or k == "Cash" then
			data[k] = deepCopy(v)
		end
	end
	if not data.SkinsOwned or #data.SkinsOwned == 0 then
		data.SkinsOwned = { "default" }
	end
	data.GamePasses = data.GamePasses or {}
	data.Machines = data.Machines or {}
	data.Employees = data.Employees or {}
	data.Buildings = data.Buildings or {}
	return data
end

function PlayerDataService.get(player: Player): Types.PlayerData?
	return PlayerDataService._cache[player.UserId]
end

function PlayerDataService.set(player: Player, data: Types.PlayerData)
	PlayerDataService._cache[player.UserId] = data
end

function PlayerDataService.load(player: Player): Types.PlayerData
	local store = getStore()
	local saved = nil
	if store then
		local ok, result = pcall(function()
			return store:GetAsync("p_" .. player.UserId)
		end)
		if ok then
			saved = result
		else
			warn("[PlayerDataService] load failed:", result)
		end
	end
	local data = mergeDefaults(saved)
	if not saved then
		data.Cash = EconomyConfig.StartingCash
	end
	PlayerDataService._cache[player.UserId] = data
	return data
end

function PlayerDataService.save(player: Player)
	local data = PlayerDataService._cache[player.UserId]
	if not data then
		return
	end
	data.LastLogoutAt = os.time()
	local store = getStore()
	if not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync("p_" .. player.UserId, data)
	end)
	if not ok then
		warn("[PlayerDataService] save failed:", err)
	end
end

function PlayerDataService.applyOfflineEarnings(player: Player, data: Types.PlayerData, incomeFn)
	if not data.LastLogoutAt or data.LastLogoutAt <= 0 then
		return 0
	end
	local elapsed = os.time() - data.LastLogoutAt
	if elapsed < 30 then
		return 0
	end
	local hasPass = data.GamePasses[MonetizationConfig.GamePasses.OfflineFarm.Id] == true
	local maxMin = if hasPass
		then EconomyConfig.OfflineFarmMaxMinutes
		else EconomyConfig.OfflineFarmWithoutPassMinutes
	local capped = math.min(elapsed, maxMin * 60)
	local rate = incomeFn(data)
	-- Offline earns at 50% rate for balance
	local earned = rate * capped * 0.5
	if earned > 0 then
		data.Cash += earned
		data.CashEarned += earned
	end
	return earned
end

function PlayerDataService.startAutoSave()
	task.spawn(function()
		while true do
			task.wait(ProgressionConfig.AutoSaveInterval)
			for _, player in Players:GetPlayers() do
				task.spawn(function()
					PlayerDataService.save(player)
				end)
			end
		end
	end)
end

function PlayerDataService.unload(player: Player)
	PlayerDataService.save(player)
	PlayerDataService._cache[player.UserId] = nil
end

return PlayerDataService
