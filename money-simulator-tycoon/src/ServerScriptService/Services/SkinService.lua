-- Skins / cosmetics — Cash purchases, no gameplay advantage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local SkinsConfig = require(Shared.Config.SkinsConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local SkinService = {}

local function ownsSkin(data, skinId: string): boolean
	for _, id in data.SkinsOwned do
		if id == skinId then
			return true
		end
	end
	return false
end

function SkinService.buy(player: Player, skinId: string): (boolean, string?)
	local cfg = SkinsConfig.getById(skinId)
	if not cfg then
		return false, "Skin inconnu"
	end
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes"
	end
	if ownsSkin(data, skinId) then
		return false, "Déjà possédé"
	end
	if cfg.PriceCash > 0 and not EconomyService.trySpend(player, cfg.PriceCash) then
		return false, "Pas assez de Cash"
	end
	table.insert(data.SkinsOwned, skinId)
	Remotes.SkinUpdated:FireClient(player, data.SkinsOwned, data.EquippedSkin)
	Remotes.PlaySfx:FireClient(player, "purchase")
	return true, nil
end

function SkinService.equip(player: Player, skinId: string): (boolean, string?)
	local cfg = SkinsConfig.getById(skinId)
	if not cfg then
		return false, "Skin inconnu"
	end
	local data = PlayerDataService.get(player)
	if not data then
		return false, "Données manquantes"
	end
	if not ownsSkin(data, skinId) then
		return false, "Non possédé"
	end
	data.EquippedSkin = skinId
	SkinService.applyVisual(player, skinId)
	Remotes.SkinUpdated:FireClient(player, data.SkinsOwned, data.EquippedSkin)
	return true, nil
end

function SkinService.applyVisual(player: Player, skinId: string)
	local cfg = SkinsConfig.getById(skinId)
	if not cfg then
		return
	end
	local char = player.Character
	if not char then
		return
	end
	-- Tint body parts for cartoon skin preview (cosmetic only).
	for _, part in char:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.Color = cfg.Color
		end
	end
end

function SkinService.unlockCosmetic(player: Player, tag: string)
	local data = PlayerDataService.get(player)
	if not data then
		return
	end
	for _, t in data.CosmeticsOwned do
		if t == tag then
			return
		end
	end
	table.insert(data.CosmeticsOwned, tag)
	Remotes.Notify:FireClient(player, "Cosmétique débloqué : " .. tag)
end

return SkinService
