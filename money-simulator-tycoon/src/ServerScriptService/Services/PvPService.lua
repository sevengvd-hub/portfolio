-- Optional PvP: weapons vs players, protection lasers, beginner guardrails.
-- Server validates all damage.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local PvPConfig = require(Shared.Config.PvPConfig)
local BuildingsConfig = require(Shared.Config.BuildingsConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local PvPService = {}
PvPService._cooldowns = {} :: { [number]: { [string]: number } }
PvPService._health = {} :: { [number]: number }
PvPService._joinTime = {} :: { [number]: number }

local function ensureHealth(player: Player)
	if not PvPService._health[player.UserId] then
		PvPService._health[player.UserId] = PvPConfig.MaxHealth
	end
	return PvPService._health[player.UserId]
end

function PvPService.isProtected(player: Player): boolean
	local data = PlayerDataService.get(player)
	if not data then
		return true
	end
	local joined = PvPService._joinTime[player.UserId] or os.time()
	local age = os.time() - joined
	if age < PvPConfig.BeginnerProtectionSeconds then
		return true
	end
	if (data.IncomePerSecond or 0) < PvPConfig.BeginnerProtectionUntilIncome then
		return true
	end
	return false
end

function PvPService.refreshUnlocks(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	-- Weapons by total Cash earned
	for _, w in PvPConfig.Weapons do
		local known = false
		for _, id in data.WeaponsUnlocked do
			if id == w.Id then
				known = true
				break
			end
		end
		if not known and data.CashEarned >= w.UnlockCashEarned then
			table.insert(data.WeaponsUnlocked, w.Id)
			Remotes.WeaponUnlocked:FireClient(player, w.Id)
			Remotes.Notify:FireClient(player, "Arme débloquée : " .. w.Name)
			Remotes.PlaySfx:FireClient(player, "unlock")
			PvPService.grantTool(player, w)
		end
	end
	-- Defenses after first building
	if BuildingsConfig.hasAnyBuilding(data.Buildings) then
		for _, d in PvPConfig.Defenses do
			if d.RequiresBuilding then
				local need = d.UnlockBuildingsOwned or 1
				local totalBuildings = 0
				for _, n in data.Buildings do
					totalBuildings += n
				end
				if totalBuildings >= need then
					local known = false
					for _, id in data.DefensesUnlocked do
						if id == d.Id then
							known = true
							break
						end
					end
					if not known then
						table.insert(data.DefensesUnlocked, d.Id)
						Remotes.DefenseUnlocked:FireClient(player, d.Id)
						Remotes.Notify:FireClient(player, "Défense débloquée : " .. d.Name)
					end
				end
			end
		end
	end
	Remotes.PvpProtection:FireClient(player, PvPService.isProtected(player))
end

function PvPService.grantTool(player: Player, weaponCfg)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	if backpack:FindFirstChild(weaponCfg.ToolName) or (player.Character and player.Character:FindFirstChild(weaponCfg.ToolName)) then
		return
	end
	-- Clone from StarterPack template if present, else create simple Tool
	local starter = game:GetService("StarterPack"):FindFirstChild(weaponCfg.ToolName)
	local tool
	if starter and starter:IsA("Tool") then
		tool = starter:Clone()
	else
		tool = Instance.new("Tool")
		tool.Name = weaponCfg.ToolName
		tool.RequiresHandle = true
		local handle = Instance.new("Part")
		handle.Name = "Handle"
		handle.Size = Vector3.new(0.4, 0.4, 2)
		handle.Color = Color3.fromRGB(255, 200, 60)
		handle.Parent = tool
	end
	tool:SetAttribute("WeaponId", weaponCfg.Id)
	tool.Parent = backpack
end

function PvPService.grantOwnedTools(player: Player)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	for _, id in data.WeaponsUnlocked do
		local w = PvPConfig.getWeapon(id)
		if w then
			PvPService.grantTool(player, w)
		end
	end
end

local function defenseReduction(data): number
	local reduction = 0
	for _, d in PvPConfig.Defenses do
		for _, id in data.DefensesUnlocked do
			if id == d.Id and d.DamageReduction then
				reduction += d.DamageReduction
			end
		end
	end
	return math.clamp(reduction, 0, 0.75)
end

local function reflectDamage(data): number
	for _, d in PvPConfig.Defenses do
		for _, id in data.DefensesUnlocked do
			if id == d.Id and d.DamageReflect then
				return d.DamageReflect
			end
		end
	end
	return 0
end

function PvPService.attack(attacker: Player, targetUserId: number, weaponId: string): (boolean, string?)
	if not PvPConfig.Enabled then
		return false, "PvP désactivé"
	end
	local weapon = PvPConfig.getWeapon(weaponId)
	if not weapon then
		return false, "Arme invalide"
	end
	local aData = PlayerDataService.get(attacker)
	if not aData then
		return false, "Données manquantes"
	end
	local unlocked = false
	for _, id in aData.WeaponsUnlocked do
		if id == weaponId then
			unlocked = true
			break
		end
	end
	if not unlocked then
		return false, "Arme non débloquée"
	end

	local cds = PvPService._cooldowns[attacker.UserId] or {}
	local now = os.clock()
	if cds[weaponId] and now < cds[weaponId] then
		return false, "Cooldown"
	end
	cds[weaponId] = now + weapon.Cooldown
	PvPService._cooldowns[attacker.UserId] = cds

	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == attacker then
		return false, "Cible invalide"
	end
	if PvPService.isProtected(target) then
		Remotes.Notify:FireClient(attacker, "Ce joueur est protégé (débutant)")
		return false, "Cible protégée"
	end
	if PvPService.isProtected(attacker) then
		-- Attackers who are still beginners can attack but lose protection? Keep simple: allow.
	end

	local aChar = attacker.Character
	local tChar = target.Character
	local aRoot = aChar and aChar:FindFirstChild("HumanoidRootPart")
	local tRoot = tChar and tChar:FindFirstChild("HumanoidRootPart")
	if not aRoot or not tRoot then
		return false, "Personnage manquant"
	end
	local dist = (aRoot.Position - tRoot.Position).Magnitude
	if dist > weapon.Range then
		return false, "Hors de portée"
	end

	local tData = PlayerDataService.get(target)
	if not tData then
		return false, "Cible sans données"
	end

	local dmg = weapon.Damage * (1 - defenseReduction(tData))
	local hp = ensureHealth(target)
	hp -= dmg
	PvPService._health[target.UserId] = hp
	Remotes.PvpHit:FireClient(target, attacker.UserId, dmg, hp)
	Remotes.PvpHit:FireClient(attacker, target.UserId, dmg, hp)
	Remotes.PlaySfx:FireClient(attacker, "pvp_hit")
	Remotes.PlaySfx:FireClient(target, "pvp_hurt")

	-- Laser reflect
	local reflect = reflectDamage(tData)
	if reflect > 0 then
		local aHp = ensureHealth(attacker)
		aHp -= reflect
		PvPService._health[attacker.UserId] = aHp
		Remotes.PvpHit:FireClient(attacker, target.UserId, reflect, aHp)
		if aHp <= 0 then
			PvPService._onDeath(attacker, target)
		end
	end

	if hp <= 0 then
		PvPService._onDeath(target, attacker)
	end
	return true, nil
end

function PvPService._onDeath(victim: Player, killer: Player)
	local vData = PlayerDataService.get(victim)
	local kData = PlayerDataService.get(killer)
	if vData then
		vData.PvpDeaths += 1
		local steal = math.min(PvPConfig.StealCap, math.floor(vData.Cash * PvPConfig.StealFraction))
		if steal > 0 and EconomyService.trySpend(victim, steal) then
			EconomyService.addCash(killer, steal, false)
		end
	end
	if kData then
		kData.PvpKills += 1
	end
	PvPService._health[victim.UserId] = PvPConfig.MaxHealth
	Remotes.PvpDeath:FireClient(victim, killer.UserId, PvPConfig.RespawnSeconds)
	Remotes.Notify:FireClient(killer, "KO ! Tu as volé du Cash.")
	local humanoid = victim.Character and victim.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = 0
	end
	task.delay(PvPConfig.RespawnSeconds, function()
		if victim.Parent then
			victim:LoadCharacter()
			PvPService._health[victim.UserId] = PvPConfig.MaxHealth
			task.wait(0.5)
			PvPService.grantOwnedTools(victim)
		end
	end)
end

function PvPService.onPlayerJoin(player: Player)
	PvPService._joinTime[player.UserId] = os.time()
	PvPService._health[player.UserId] = PvPConfig.MaxHealth
	PvPService._cooldowns[player.UserId] = {}
	Remotes.PvpProtection:FireClient(player, true)
end

function PvPService.onPlayerLeave(player: Player)
	PvPService._health[player.UserId] = nil
	PvPService._cooldowns[player.UserId] = nil
	PvPService._joinTime[player.UserId] = nil
end

return PvPService
