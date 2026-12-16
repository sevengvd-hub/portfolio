--[[
	Money Simulator Tycoon — client bootstrap.
	Builds cartoon HUD and wires remotes.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Remotes.Remotes)
Remotes.init()

local Controllers = script.Parent:WaitForChild("Controllers")
local SfxController = require(Controllers.SfxController)
local FeedbackController = require(Controllers.FeedbackController)
local UIController = require(Controllers.UIController)
local QuestController = require(Controllers.QuestController)
local LeaderboardController = require(Controllers.LeaderboardController)
local ShopExtrasController = require(Controllers.ShopExtrasController)
local PvPController = require(Controllers.PvPController)

SfxController.start()
FeedbackController.start()
UIController.start()
QuestController.start()
LeaderboardController.start()
ShopExtrasController.start()
PvPController.start()

-- Request initial state (in case FullStateSync raced before HUD ready)
task.defer(function()
	local ok, state = pcall(function()
		return Remotes.GetPlayerState:InvokeServer()
	end)
	if ok and state then
		UIController.applyState(state)
	end
end)

print("[Money Simulator Tycoon] Client ready")
