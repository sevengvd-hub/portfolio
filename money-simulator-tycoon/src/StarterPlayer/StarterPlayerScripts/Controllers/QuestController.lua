-- Quest panel: start / claim timed quests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local QuestsConfig = require(Shared.Config.QuestsConfig)
local FormatNumber = require(Shared.Utils.FormatNumber)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local QuestController = {}
local activeQuests = {}

function QuestController.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "QuestGui"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local open = Instance.new("TextButton")
	open.Name = "OpenQuests"
	open.AnchorPoint = Vector2.new(1, 0)
	open.Position = UDim2.new(1, -16, 0, 72)
	open.Size = UDim2.fromOffset(120, 36)
	open.BackgroundColor3 = Color3.fromRGB(120, 90, 255)
	open.Text = "Quêtes"
	open.TextColor3 = Color3.new(1, 1, 1)
	open.Font = Enum.Font.GothamBold
	open.TextScaled = true
	open.Parent = gui
	local oc = Instance.new("UICorner")
	oc.CornerRadius = UDim.new(0, 8)
	oc.Parent = open

	local panel = Instance.new("Frame")
	panel.Visible = false
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -16, 0, 116)
	panel.Size = UDim2.fromOffset(320, 380)
	panel.BackgroundColor3 = Color3.fromRGB(20, 24, 40)
	panel.Parent = gui
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0, 12)
	pc.Parent = panel

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -16, 0, 32)
	title.Position = UDim2.fromOffset(8, 8)
	title.BackgroundTransparency = 1
	title.Text = "Quêtes timed"
	title.Font = Enum.Font.GothamBlack
	title.TextColor3 = Color3.fromRGB(255, 200, 80)
	title.TextScaled = true
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = panel

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(8, 44)
	list.Size = UDim2.new(1, -16, 1, -52)
	list.BackgroundTransparency = 1
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 4
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = list

	local function isActive(id)
		for _, q in activeQuests do
			if q.Id == id and not q.Claimed then
				return q
			end
		end
		return nil
	end

	local function rebuild()
		for _, c in list:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		for _, cfg in QuestsConfig.List do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -4, 0, 88)
			row.BackgroundColor3 = Color3.fromRGB(36, 42, 68)
			row.Parent = list
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 8)
			rc.Parent = row

			local q = isActive(cfg.Id)
			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Position = UDim2.fromOffset(8, 4)
			name.Size = UDim2.new(1, -16, 0, 22)
			name.Font = Enum.Font.GothamBold
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.TextColor3 = Color3.new(1, 1, 1)
			name.TextScaled = true
			name.Text = cfg.Name .. " (" .. FormatNumber.timer(cfg.DurationSeconds) .. ")"
			name.Parent = row

			local desc = Instance.new("TextLabel")
			desc.BackgroundTransparency = 1
			desc.Position = UDim2.fromOffset(8, 26)
			desc.Size = UDim2.new(1, -16, 0, 28)
			desc.Font = Enum.Font.Gotham
			desc.TextXAlignment = Enum.TextXAlignment.Left
			desc.TextColor3 = Color3.fromRGB(180, 190, 220)
			desc.TextSize = 12
			desc.TextWrapped = true
			local progress = ""
			if q then
				progress = string.format(" [%d/%d]", math.floor(q.Progress), q.Target)
			end
			desc.Text = cfg.Description .. progress
			desc.Parent = row

			local btn = Instance.new("TextButton")
			btn.Size = UDim2.fromOffset(100, 28)
			btn.Position = UDim2.new(1, -110, 1, -34)
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			btn.TextColor3 = Color3.new(1, 1, 1)
			btn.Parent = row
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 6)
			bc.Parent = btn

			if q and q.Completed and not q.Claimed then
				btn.Text = "Réclamer"
				btn.BackgroundColor3 = Color3.fromRGB(60, 200, 100)
				btn.MouseButton1Click:Connect(function()
					Remotes.ClaimQuest:InvokeServer(cfg.Id)
				end)
			elseif q then
				btn.Text = "En cours"
				btn.BackgroundColor3 = Color3.fromRGB(90, 90, 110)
				btn.Active = false
			else
				btn.Text = "Démarrer"
				btn.BackgroundColor3 = Color3.fromRGB(70, 140, 255)
				btn.MouseButton1Click:Connect(function()
					Remotes.StartQuest:InvokeServer(cfg.Id)
				end)
			end
		end
	end

	open.MouseButton1Click:Connect(function()
		panel.Visible = not panel.Visible
		if panel.Visible then
			rebuild()
		end
	end)

	Remotes.QuestUpdated.OnClientEvent:Connect(function(quests)
		activeQuests = quests or {}
		if panel.Visible then
			rebuild()
		end
	end)
	Remotes.QuestCompleted.OnClientEvent:Connect(function()
		if panel.Visible then
			rebuild()
		end
	end)
	Remotes.FullStateSync.OnClientEvent:Connect(function(state)
		if state and state.ActiveQuests then
			activeQuests = state.ActiveQuests
		end
	end)
end

return QuestController
