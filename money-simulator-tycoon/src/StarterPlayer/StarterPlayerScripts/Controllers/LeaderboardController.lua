local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FormatNumber = require(Shared.Utils.FormatNumber)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local LeaderboardController = {}

function LeaderboardController.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "LeaderboardGui"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local open = Instance.new("TextButton")
	open.AnchorPoint = Vector2.new(1, 0)
	open.Position = UDim2.new(1, -144, 0, 72)
	open.Size = UDim2.fromOffset(120, 36)
	open.BackgroundColor3 = Color3.fromRGB(255, 150, 60)
	open.Text = "Classement"
	open.Font = Enum.Font.GothamBold
	open.TextScaled = true
	open.TextColor3 = Color3.new(1, 1, 1)
	open.Parent = gui
	local oc = Instance.new("UICorner")
	oc.CornerRadius = UDim.new(0, 8)
	oc.Parent = open

	local panel = Instance.new("Frame")
	panel.Visible = false
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -16, 0, 116)
	panel.Size = UDim2.fromOffset(300, 360)
	panel.BackgroundColor3 = Color3.fromRGB(20, 24, 40)
	panel.Parent = gui
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0, 12)
	pc.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -12, 0, 30)
	title.Position = UDim2.fromOffset(8, 6)
	title.BackgroundTransparency = 1
	title.Text = "Top Cash mondial"
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = Color3.fromRGB(255, 200, 80)
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(8, 40)
	list.Size = UDim2.new(1, -16, 1, -48)
	list.BackgroundTransparency = 1
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.Parent = list

	local function render(rows)
		for _, c in list:GetChildren() do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		for _, row in rows or {} do
			local line = Instance.new("TextLabel")
			line.Size = UDim2.new(1, -4, 0, 26)
			line.BackgroundColor3 = Color3.fromRGB(36, 42, 68)
			line.Font = Enum.Font.GothamMedium
			line.TextColor3 = Color3.new(1, 1, 1)
			line.TextScaled = true
			line.TextXAlignment = Enum.TextXAlignment.Left
			line.Text = string.format(" #%d  %s  —  %s", row.rank, row.name, FormatNumber.cash(row.value))
			line.Parent = list
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 6)
			c.Parent = line
		end
	end

	open.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			local rows = Remotes.GetLeaderboard:InvokeServer(25)
			render(rows)
		end
	end)

	Remotes.LeaderboardUpdated.OnClientEvent:Connect(function(rows)
		if panel.Visible then
			render(rows)
		end
	end)
end

return LeaderboardController
