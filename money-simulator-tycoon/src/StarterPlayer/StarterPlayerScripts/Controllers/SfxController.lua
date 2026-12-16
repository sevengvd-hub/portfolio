-- Punchy UI SFX + rising music intensity during events.

local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local SfxController = {}

-- Placeholder Roblox library asset ids (replace with custom audio in Studio).
local SFX = {
	cash_gain = "rbxassetid://6042053626",
	purchase = "rbxassetid://6042053626",
	quest_complete = "rbxassetid://9113826746",
	reward = "rbxassetid://9113826746",
	rate_event = "rbxassetid://9113826746",
	crate_spawn = "rbxassetid://9113826746",
	crate_collect = "rbxassetid://6042053626",
	congrats = "rbxassetid://9113826746",
	unlock = "rbxassetid://9113826746",
	pvp_hit = "rbxassetid://9114227580",
	pvp_hurt = "rbxassetid://9114227580",
	click = "rbxassetid://6042053626",
}

local music: Sound? = nil

local function ensureMusic()
	if music and music.Parent then
		return music
	end
	local s = Instance.new("Sound")
	s.Name = "TycoonMusic"
	s.SoundId = "rbxassetid://1842419100" -- upbeat placeholder loop
	s.Looped = true
	s.Volume = 0.25
	s.Parent = SoundService
	s:Play()
	music = s
	return s
end

function SfxController.play(name: string)
	local id = SFX[name]
	if not id then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = 0.55
	s.Parent = SoundService
	s:Play()
	game:GetService("Debris"):AddItem(s, 3)
end

function SfxController.setMusicIntensity(level: number)
	local s = ensureMusic()
	-- Rising music during events
	if level >= 1 then
		s.PlaybackSpeed = 1.15
		s.Volume = 0.45
	else
		s.PlaybackSpeed = 1
		s.Volume = 0.25
	end
end

function SfxController.start()
	ensureMusic()
	Remotes.PlaySfx.OnClientEvent:Connect(function(name)
		SfxController.play(name)
	end)
	Remotes.MusicIntensity.OnClientEvent:Connect(function(level)
		SfxController.setMusicIntensity(level)
	end)
end

return SfxController
