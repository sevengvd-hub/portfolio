-- Server-authoritative Cash + passive income loop.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SoftExponential = require(Shared.Utils.SoftExponential)
local MachinesConfig = require(Shared.Config.MachinesConfig)
local EmployeesConfig = require(Shared.Config.EmployeesConfig)
local BuildingsConfig = require(Shared.Config.BuildingsConfig)
local EconomyConfig = require(Shared.Config.EconomyConfig)

local Remotes = require(ReplicatedStorage.Remotes.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local IncomeCalculator = require(script.Parent.IncomeCalculator)

local EconomyService = {}
EconomyService._hooks = {
	onCashEarned = nil :: ((Player, number) -> ())?,
	onIncomeChanged = nil :: ((Player, number) -> ())?,
	onPurchase = nil :: ((Player, string, string, number) -> ())?,
}

local function syncCash(player: Player, data, gained: number?)
	Remotes.CashUpdated:FireClient(player, data.Cash, data.CashEarned, data.IncomePerSecond)
	if gained and gained >= 1 then
		Remotes.GainPopup:FireClient(player, gained)
		Remotes.PlaySfx:FireClient(player, "cash_gain")
	end
end

function EconomyService.refreshIncome(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return 0
	end
	local rate = IncomeCalculator.compute(data)
	data.IncomePerSecond = rate
	Remotes.IncomeUpdated:FireClient(player, rate)
	if EconomyService._hooks.onIncomeChanged then
		EconomyService._hooks.onIncomeChanged(player, rate)
	end
	return rate
end

function EconomyService.addCash(player: Player, amount: number, silent: boolean?)
	local data = PlayerDataService.get(player)
	if not data or amount == 0 then
		return
	end
	data.Cash += amount
	if amount > 0 then
		data.CashEarned += amount
		if EconomyService._hooks.onCashEarned then
			EconomyService._hooks.onCashEarned(player, amount)
		end
	end
	syncCash(player, data, if silent then nil else amount)
end

function EconomyService.trySpend(player: Player, cost: number): boolean
	local data = PlayerDataService.get(player)
	if not data or data.Cash < cost then
		return false
	end
	data.Cash -= cost
	syncCash(player, data, nil)
	return true
end

local function unlockCheck(requiredIncome: number, currentIncome: number): boolean
	return currentIncome >= requiredIncome
end

function EconomyService.buyMachine(player: Player, machineId: string, amount: number?): (boolean, string?)
	amount = math.clamp(math.floor(amount or 1), 1, 100)
	local cfg = MachinesConfig.getById(machineId)
	if not cfg then
		return false, "Machine inconnue"
	end
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes"
	end
	local income = IncomeCalculator.compute(data)
	if not unlockCheck(cfg.UnlockIncomeRequired, income) then
		return false, "Pas encore débloqué"
	end
	local owned = data.Machines[machineId] or 0
	local cost = SoftExponential.bulkPrice(cfg.BasePrice, cfg.Growth, owned, amount)
	if not EconomyService.trySpend(player, cost) then
		return false, "Pas assez de Cash"
	end
	data.Machines[machineId] = owned + amount
	EconomyService.refreshIncome(player)
	Remotes.PlaySfx:FireClient(player, "purchase")
	if EconomyService._hooks.onPurchase then
		EconomyService._hooks.onPurchase(player, "machine", machineId, amount)
	end
	return true, nil
end

function EconomyService.buyEmployee(player: Player, employeeId: string, amount: number?): (boolean, string?)
	amount = math.clamp(math.floor(amount or 1), 1, 100)
	local cfg = EmployeesConfig.getById(employeeId)
	if not cfg then
		return false, "Employé inconnu"
	end
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes"
	end
	local income = IncomeCalculator.compute(data)
	if not unlockCheck(cfg.UnlockIncomeRequired, income) then
		return false, "Pas encore débloqué"
	end
	local owned = data.Employees[employeeId] or 0
	local cost = SoftExponential.bulkPrice(cfg.BasePrice, cfg.Growth, owned, amount)
	if not EconomyService.trySpend(player, cost) then
		return false, "Pas assez de Cash"
	end
	data.Employees[employeeId] = owned + amount
	EconomyService.refreshIncome(player)
	Remotes.PlaySfx:FireClient(player, "purchase")
	if EconomyService._hooks.onPurchase then
		EconomyService._hooks.onPurchase(player, "employee", employeeId, amount)
	end
	return true, nil
end

function EconomyService.buyBuilding(player: Player, buildingId: string, amount: number?): (boolean, string?, boolean?)
	amount = math.clamp(math.floor(amount or 1), 1, 50)
	local cfg = BuildingsConfig.getById(buildingId)
	if not cfg then
		return false, "Bâtiment inconnu", false
	end
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes", false
	end
	local income = IncomeCalculator.compute(data)
	if not unlockCheck(cfg.UnlockIncomeRequired, income) then
		return false, "Pas encore débloqué", false
	end
	local owned = data.Buildings[buildingId] or 0
	local cost = SoftExponential.bulkPrice(cfg.BasePrice, cfg.Growth, owned, amount)
	if not EconomyService.trySpend(player, cost) then
		return false, "Pas assez de Cash", false
	end
	local firstBuilding = not BuildingsConfig.hasAnyBuilding(data.Buildings)
	data.Buildings[buildingId] = owned + amount
	EconomyService.refreshIncome(player)
	Remotes.PlaySfx:FireClient(player, "purchase")
	if EconomyService._hooks.onPurchase then
		EconomyService._hooks.onPurchase(player, "building", buildingId, amount)
	end
	return true, nil, firstBuilding or (cfg.UnlocksDefenses == true)
end

function EconomyService.getPublicState(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return nil
	end
	return {
		Cash = data.Cash,
		CashEarned = data.CashEarned,
		IncomePerSecond = data.IncomePerSecond,
		Machines = data.Machines,
		Employees = data.Employees,
		Buildings = data.Buildings,
		SkinsOwned = data.SkinsOwned,
		EquippedSkin = data.EquippedSkin,
		CosmeticsOwned = data.CosmeticsOwned,
		ActiveQuests = data.ActiveQuests,
		RateEventEndsAt = data.RateEventEndsAt,
		LastDailyClaimAt = data.LastDailyClaimAt,
		WeaponsUnlocked = data.WeaponsUnlocked,
		DefensesUnlocked = data.DefensesUnlocked,
		GamePasses = data.GamePasses,
		PvpKills = data.PvpKills,
		PvpDeaths = data.PvpDeaths,
	}
end

function EconomyService.startTickLoop()
	task.spawn(function()
		local interval = EconomyConfig.TickInterval
		while true do
			local dt = interval
			task.wait(dt)
			for _, player in Players:GetPlayers() do
				local data = PlayerDataService.get(player)
				if data then
					local rate = IncomeCalculator.compute(data)
					local prev = data.IncomePerSecond
					data.IncomePerSecond = rate
					if EconomyService._hooks.onIncomeChanged and rate ~= prev then
						EconomyService._hooks.onIncomeChanged(player, rate)
					end
					local gained = rate * dt
					if gained > 0 then
						data.Cash += gained
						data.CashEarned += gained
						data.TotalPlaySeconds += dt
						if EconomyService._hooks.onCashEarned then
							EconomyService._hooks.onCashEarned(player, gained)
						end
						-- Throttle popups: only flash meaningful chunks occasionally
						if gained >= 1 then
							Remotes.CashUpdated:FireClient(player, data.Cash, data.CashEarned, rate)
						end
					end
				end
			end
		end
	end)

	-- Separate popup pulse (~1s) so dopamine isn't every 0.25s
	task.spawn(function()
		while true do
			task.wait(1)
			for _, player in Players:GetPlayers() do
				local data = PlayerDataService.get(player)
				if data and data.IncomePerSecond >= 1 then
					Remotes.GainPopup:FireClient(player, data.IncomePerSecond)
				end
			end
		end
	end)
end

return EconomyService
