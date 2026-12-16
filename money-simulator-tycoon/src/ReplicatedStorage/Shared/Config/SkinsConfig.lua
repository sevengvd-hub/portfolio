-- Cosmetic skins — no gameplay advantage.

local SkinsConfig = {
	List = {
		{
			Id = "default",
			Name = "Classique",
			Description = "Look de départ.",
			PriceCash = 0,
			Rarity = "Common",
			Color = Color3.fromRGB(80, 200, 120),
		},
		{
			Id = "gold_rush",
			Name = "Ruée vers l'or",
			Description = "Tout brille. Zéro avantage gameplay.",
			PriceCash = 5000,
			Rarity = "Rare",
			Color = Color3.fromRGB(255, 200, 40),
		},
		{
			Id = "neon_night",
			Name = "Nuit néon",
			Description = "Ambiance cartoon punchy.",
			PriceCash = 25000,
			Rarity = "Epic",
			Color = Color3.fromRGB(60, 220, 255),
		},
		{
			Id = "royal_tycoon",
			Name = "Tycoon royal",
			Description = "Couronne purement cosmétique.",
			PriceCash = 150000,
			Rarity = "Legendary",
			Color = Color3.fromRGB(255, 90, 160),
		},
		{
			Id = "galaxy_drip",
			Name = "Galaxy Drip",
			Description = "Skin late-game. Toujours cosmétique.",
			PriceCash = 2e6,
			Rarity = "Mythic",
			Color = Color3.fromRGB(140, 90, 255),
		},
	},
}

function SkinsConfig.getById(id: string)
	for _, s in SkinsConfig.List do
		if s.Id == id then
			return s
		end
	end
	return nil
end

return SkinsConfig
