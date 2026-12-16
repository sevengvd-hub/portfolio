-- Gain pop-ups, rate event banners, congrats, notifications.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FormatNumber = require(Shared.Utils.FormatNumber)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local FeedbackController = {}
local layer: ScreenGui
local popupHost: Frame
local banner: TextLabel
local toastHost: Frame

local function makeGui()
	layer = Instance.new("ScreenGui")
	layer.Name = "FeedbackGui"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	layer.Parent = playerGui

	popupHost = Instance.new("Frame")
	popupHost.Name = "Popups"
	popupHost.Size = UDim2.fromScale(1, 1)
	popupHost.BackgroundTransparency = 1
	popupHost.Parent = layer

	banner = Instance.new("TextLabel")
	banner.Name = "EventBanner"
	banner.AnchorPoint = Vector2.new(0.5, 0)
	banner.Position = UDim2.new(0.5, 0, 0, 12)
	banner.Size = UDim2.fromOffset(420, 44)
	banner.BackgroundColor3 = Color3.fromRGB(255, 170, 40)
	banner.BackgroundTransparency = 0.1
	banner.TextColor3 = Color3.fromRGB(30, 20, 10)
	banner.Font = Enum.Font.GothamBlack
	banner.TextScaled = true
	banner.Visible = false
	banner.Text = ""
	banner.Parent = layer
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = banner

	toastHost = Instance.new("Frame")
	toastHost.Name = "Toasts"
	toastHost.AnchorPoint = Vector2.new(0.5, 1)
	toastHost.Position = UDim2.new(0.5, 0, 1, -24)
	toastHost.Size = UDim2.fromOffset(360, 160)
	toastHost.BackgroundTransparency = 1
	toastHost.Parent = layer
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Vertical
	layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	layout.Padding = UDim.new(0, 6)
	layout.Parent = toastHost
end

function FeedbackController.popupGain(amount: number)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromOffset(160, 36)
	label.Position = UDim2.new(0.5, math.random(-80, 80), 0.62, math.random(-20, 20))
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.BackgroundTransparency = 1
	label.Text = "+" .. FormatNumber.cash(amount)
	label.TextColor3 = Color3.fromRGB(80, 255, 120)
	label.TextStrokeTransparency = 0.5
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Parent = popupHost
	local tween = TweenService:Create(label, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = label.Position - UDim2.fromOffset(0, 70),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	})
	tween:Play()
	tween.Completed:Connect(function()
		label:Destroy()
	end)
end

function FeedbackController.toast(message: string)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, 0, 0, 36)
	frame.BackgroundColor3 = Color3.fromRGB(25, 28, 40)
	frame.BackgroundTransparency = 0.15
	frame.Parent = toastHost
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = frame
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = message
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Font = Enum.Font.GothamMedium
	text.TextScaled = true
	text.Parent = frame
	task.delay(3, function()
		frame:Destroy()
	end)
end

function FeedbackController.showCongrats(rank: number, message: string)
	local modal = Instance.new("Frame")
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.Position = UDim2.fromScale(0.5, 0.45)
	modal.Size = UDim2.fromOffset(380, 160)
	modal.BackgroundColor3 = Color3.fromRGB(255, 220, 80)
	modal.Parent = layer
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 16)
	c.Parent = modal
	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -20, 0, 40)
	title.Position = UDim2.fromOffset(10, 16)
	title.BackgroundTransparency = 1
	title.Text = "🎉 #" .. tostring(rank)
	title.Font = Enum.Font.GothamBlack
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(40, 30, 10)
	title.Parent = modal
	local body = Instance.new("TextLabel")
	body.Size = UDim2.new(1, -24, 0, 70)
	body.Position = UDim2.fromOffset(12, 64)
	body.BackgroundTransparency = 1
	body.Text = message
	body.TextWrapped = true
	body.Font = Enum.Font.GothamBold
	body.TextScaled = true
	body.TextColor3 = Color3.fromRGB(50, 40, 20)
	body.Parent = modal
	task.delay(4.5, function()
		modal:Destroy()
	end)
end

function FeedbackController.start()
	makeGui()
	Remotes.GainPopup.OnClientEvent:Connect(function(amount)
		FeedbackController.popupGain(amount)
	end)
	Remotes.Notify.OnClientEvent:Connect(function(msg)
		FeedbackController.toast(tostring(msg))
	end)
	Remotes.RateEventStarted.OnClientEvent:Connect(function(_endsAt)
		banner.Visible = true
		banner.Text = "⚡ ÉVÉNEMENT x2 — 10 MIN !"
	end)
	Remotes.RateEventEnded.OnClientEvent:Connect(function()
		banner.Visible = false
	end)
	Remotes.LeaderboardCongrats.OnClientEvent:Connect(function(rank, msg)
		FeedbackController.showCongrats(rank, msg)
	end)
	Remotes.CrateSpawned.OnClientEvent:Connect(function(_id, bonus)
		FeedbackController.toast("Caisse bonus : +" .. FormatNumber.cash(bonus))
	end)
end

return FeedbackController
