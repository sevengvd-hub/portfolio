-- Random bonus crates at income caps.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConfig = require(Shared.Config.EconomyConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local CrateService = {}
CrateService._active = {} :: { [string]: { player: Player, bonus: number, expires: number } }

local function crateFolder(): Folder
	local f = Workspace:FindFirstChild("BonusCrates")
	if not f then
		f = Instance.new("Folder")
		f.Name = "BonusCrates"
		f.Parent = Workspace
	end
	return f
end

function CrateService.trySpawnForIncome(player: Player, income: number)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local now = os.time()
	if data.LastCrateAt and (now - data.LastCrateAt) < EconomyConfig.CrateCooldownSeconds then
		return
	end
	for _, cap in EconomyConfig.CrateIncomeCaps do
		local key = tostring(cap)
		if income >= cap and not data.CrateCapsHit[key] then
			data.CrateCapsHit[key] = true
			if math.random() <= EconomyConfig.CrateChance then
				CrateService.spawnCrate(player, income)
			end
			return
		end
	end
end

function CrateService.spawnCrate(player: Player, income: number)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	local frac = EconomyConfig.CrateBonusMinFraction
		+ math.random() * (EconomyConfig.CrateBonusMaxFraction - EconomyConfig.CrateBonusMinFraction)
	local bonus = math.max(50, math.floor(income * 60 * frac)) -- ~fraction of a minute of income
	local crateId = player.UserId .. "_" .. tostring(os.clock())
	data.LastCrateAt = os.time()
	CrateService._active[crateId] = {
		player = player,
		bonus = bonus,
		expires = os.time() + 60,
	}

	-- Visual marker in world near player
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local pos = if root then root.Position + Vector3.new(math.random(-8, 8), 2, math.random(-8, 8)) else Vector3.new(0, 5, 0)
	local part = Instance.new("Part")
	part.Name = crateId
	part.Size = Vector3.new(3, 3, 3)
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 200, 50)
	part.Position = pos
	part.Shape = Enum.PartType.Ball
	part.Parent = crateFolder()
	local bill = Instance.new("BillboardGui")
	bill.Size = UDim2.fromOffset(120, 40)
	bill.AlwaysOnTop = true
	bill.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = "CAISSE !"
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = bill

	Remotes.CrateSpawned:FireClient(player, crateId, bonus, pos)
	Remotes.PlaySfx:FireClient(player, "crate_spawn")
	Remotes.Notify:FireClient(player, "Une caisse bonus est apparue !")
end

function CrateService.collect(player: Player, crateId: string): (boolean, string?)
	local entry = CrateService._active[crateId]
	if not entry then
		return false, "Caisse introuvable"
	end
	if entry.player ~= player then
		return false, "Ce n'est pas ta caisse"
	end
	if os.time() > entry.expires then
		CrateService._active[crateId] = nil
		return false, "Expirée"
	end
	EconomyService.addCash(player, entry.bonus, false)
	CrateService._active[crateId] = nil
	local part = crateFolder():FindFirstChild(crateId)
	if part then
		part:Destroy()
	end
	Remotes.CrateCollected:FireClient(player, crateId, entry.bonus)
	Remotes.PlaySfx:FireClient(player, "crate_collect")
	return true, nil
end

function CrateService.cleanupLoop()
	task.spawn(function()
		while true do
			task.wait(5)
			local now = os.time()
			for id, entry in CrateService._active do
				if now > entry.expires then
					CrateService._active[id] = nil
					local part = crateFolder():FindFirstChild(id)
					if part then
						part:Destroy()
					end
				end
			end
		end
	end)
end

function CrateService.watchIncome()
	EconomyService._hooks.onIncomeChanged = function(player, income)
		CrateService.trySpawnForIncome(player, income)
	end
end

return CrateService
