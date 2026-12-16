-- Pure income calculation from owned assets + multipliers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")

local MachinesConfig = require(Config.MachinesConfig)
local EmployeesConfig = require(Config.EmployeesConfig)
local BuildingsConfig = require(Config.BuildingsConfig)
local EconomyConfig = require(Config.EconomyConfig)
local MonetizationConfig = require(Config.MonetizationConfig)

local IncomeCalculator = {}

function IncomeCalculator.compute(data): (number, number, number, number)
	local machineIncome = 0
	for _, m in MachinesConfig.List do
		local owned = data.Machines[m.Id] or 0
		machineIncome += owned * m.IncomePerOwned
	end

	local employeeIncome = 0
	for _, e in EmployeesConfig.List do
		local owned = data.Employees[e.Id] or 0
		employeeIncome += owned * e.IncomePerSecond
	end

	local multiplier = 1
	for _, b in BuildingsConfig.List do
		local owned = data.Buildings[b.Id] or 0
		multiplier += owned * b.MultiplierBonus
	end

	local base = EconomyConfig.BaseIncomePerSecond + machineIncome + employeeIncome
	local rate = base * multiplier

	if data.GamePasses and data.GamePasses[MonetizationConfig.GamePasses.DoubleIncome.Id] then
		rate *= MonetizationConfig.GamePasses.DoubleIncome.IncomeMultiplier
	end

	local now = os.time()
	if data.RateEventEndsAt and data.RateEventEndsAt > now then
		rate *= EconomyConfig.RateEventMultiplier
	end

	return rate, machineIncome, employeeIncome, multiplier
end

return IncomeCalculator
