-- Main cartoon HUD: Cash, income, shop tabs (machines / employees / buildings).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FormatNumber = require(Shared.Utils.FormatNumber)
local SoftExponential = require(Shared.Utils.SoftExponential)
local MachinesConfig = require(Shared.Config.MachinesConfig)
local EmployeesConfig = require(Shared.Config.EmployeesConfig)
local BuildingsConfig = require(Shared.Config.BuildingsConfig)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local UIController = {}
UIController.state = nil :: any

local gui: ScreenGui
local cashLabel: TextLabel
local incomeLabel: TextLabel
local shopFrame: Frame
local listHost: ScrollingFrame
local currentTab = "machines"

local COLORS = {
	bg = Color3.fromRGB(18, 22, 36),
	panel = Color3.fromRGB(32, 40, 64),
	accent = Color3.fromRGB(255, 190, 50),
	cash = Color3.fromRGB(90, 255, 140),
	btn = Color3.fromRGB(70, 140, 255),
	btnBuy = Color3.fromRGB(60, 200, 100),
	text = Color3.fromRGB(245, 248, 255),
	muted = Color3.fromRGB(170, 180, 210),
}

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = parent
	return c
end

local function textButton(parent, text, color, size, pos)
	local b = Instance.new("TextButton")
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Text = text
	b.TextColor3 = COLORS.text
	b.Font = Enum.Font.GothamBold
	b.TextScaled = true
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 8)
	return b
end

local function rebuildList()
	for _, child in listHost:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local state = UIController.state
	if not state then
		return
	end
	local income = state.IncomePerSecond or 0
	local entries
	local ownedMap
	local buyRemote
	if currentTab == "machines" then
		entries = MachinesConfig.List
		ownedMap = state.Machines or {}
		buyRemote = Remotes.BuyMachine
	elseif currentTab == "employees" then
		entries = EmployeesConfig.List
		ownedMap = state.Employees or {}
		buyRemote = Remotes.BuyEmployee
	else
		entries = BuildingsConfig.List
		ownedMap = state.Buildings or {}
		buyRemote = Remotes.BuyBuilding
	end

	for _, cfg in entries do
		local owned = ownedMap[cfg.Id] or 0
		local price = SoftExponential.price(cfg.BasePrice, cfg.Growth, owned)
		local unlocked = income >= (cfg.UnlockIncomeRequired or 0)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -8, 0, 78)
		row.BackgroundColor3 = COLORS.panel
		row.Parent = listHost
		corner(row, 10)

		local title = Instance.new("TextLabel")
		title.BackgroundTransparency = 1
		title.Position = UDim2.fromOffset(12, 6)
		title.Size = UDim2.new(1, -130, 0, 24)
		title.Font = Enum.Font.GothamBlack
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = COLORS.text
		title.TextScaled = true
		title.Text = cfg.Name .. "  ×" .. tostring(owned)
		title.Parent = row

		local desc = Instance.new("TextLabel")
		desc.BackgroundTransparency = 1
		desc.Position = UDim2.fromOffset(12, 30)
		desc.Size = UDim2.new(1, -130, 0, 36)
		desc.Font = Enum.Font.Gotham
		desc.TextXAlignment = Enum.TextXAlignment.Left
		desc.TextYAlignment = Enum.TextYAlignment.Top
		desc.TextColor3 = COLORS.muted
		desc.TextWrapped = true
		desc.TextSize = 13
		local extra = ""
		if cfg.IncomePerOwned then
			extra = string.format(" | +%s/u", FormatNumber.cash(cfg.IncomePerOwned):gsub(" %$", ""))
		elseif cfg.IncomePerSecond then
			extra = string.format(" | +%s/s", FormatNumber.cash(cfg.IncomePerSecond):gsub(" %$", ""))
		elseif cfg.MultiplierBonus then
			extra = string.format(" | +%.0f%%", cfg.MultiplierBonus * 100)
		end
		desc.Text = (unlocked and cfg.Description or ("🔒 " .. cfg.Description)) .. extra
		desc.Parent = row

		local buy = textButton(
			row,
			unlocked and FormatNumber.cash(price) or "🔒",
			unlocked and COLORS.btnBuy or Color3.fromRGB(80, 80, 90),
			UDim2.fromOffset(110, 40),
			UDim2.new(1, -120, 0.5, -20)
		)
		buy.Active = unlocked
		buy.MouseButton1Click:Connect(function()
			if not unlocked then
				return
			end
			local ok, err = buyRemote:InvokeServer(cfg.Id, 1)
			if not ok and err then
				warn("[Shop]", err)
			end
		end)
	end
end

function UIController.applyState(state)
	UIController.state = state
	if cashLabel then
		cashLabel.Text = FormatNumber.cash(state.Cash or 0)
		incomeLabel.Text = FormatNumber.rate(state.IncomePerSecond or 0)
	end
	rebuildList()
end

function UIController.start()
	gui = Instance.new("ScreenGui")
	gui.Name = "TycoonHud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	-- Top Cash bar
	local top = Instance.new("Frame")
	top.Name = "TopBar"
	top.Size = UDim2.new(1, 0, 0, 64)
	top.BackgroundColor3 = COLORS.bg
	top.BackgroundTransparency = 0.2
	top.Parent = gui

	cashLabel = Instance.new("TextLabel")
	cashLabel.Position = UDim2.fromOffset(16, 8)
	cashLabel.Size = UDim2.fromOffset(260, 32)
	cashLabel.BackgroundTransparency = 1
	cashLabel.Font = Enum.Font.GothamBlack
	cashLabel.TextXAlignment = Enum.TextXAlignment.Left
	cashLabel.TextColor3 = COLORS.cash
	cashLabel.TextScaled = true
	cashLabel.Text = "0 $"
	cashLabel.Parent = top

	incomeLabel = Instance.new("TextLabel")
	incomeLabel.Position = UDim2.fromOffset(16, 36)
	incomeLabel.Size = UDim2.fromOffset(260, 22)
	incomeLabel.BackgroundTransparency = 1
	incomeLabel.Font = Enum.Font.GothamMedium
	incomeLabel.TextXAlignment = Enum.TextXAlignment.Left
	incomeLabel.TextColor3 = COLORS.accent
	incomeLabel.TextScaled = true
	incomeLabel.Text = "0 $/s"
	incomeLabel.Parent = top

	local brand = Instance.new("TextLabel")
	brand.AnchorPoint = Vector2.new(1, 0)
	brand.Position = UDim2.new(1, -16, 0, 12)
	brand.Size = UDim2.fromOffset(280, 40)
	brand.BackgroundTransparency = 1
	brand.Font = Enum.Font.GothamBlack
	brand.TextXAlignment = Enum.TextXAlignment.Right
	brand.TextColor3 = COLORS.accent
	brand.TextScaled = true
	brand.Text = "MONEY SIMULATOR"
	brand.Parent = top

	-- Shop panel
	shopFrame = Instance.new("Frame")
	shopFrame.Name = "Shop"
	shopFrame.AnchorPoint = Vector2.new(0, 1)
	shopFrame.Position = UDim2.new(0, 12, 1, -12)
	shopFrame.Size = UDim2.fromOffset(380, 420)
	shopFrame.BackgroundColor3 = COLORS.bg
	shopFrame.BackgroundTransparency = 0.08
	shopFrame.Parent = gui
	corner(shopFrame, 14)

	local tabs = Instance.new("Frame")
	tabs.Size = UDim2.new(1, -16, 0, 36)
	tabs.Position = UDim2.fromOffset(8, 8)
	tabs.BackgroundTransparency = 1
	tabs.Parent = shopFrame

	local function tab(name, label, x)
		local b = textButton(tabs, label, COLORS.btn, UDim2.fromOffset(112, 34), UDim2.fromOffset(x, 0))
		b.MouseButton1Click:Connect(function()
			currentTab = name
			rebuildList()
		end)
		return b
	end
	tab("machines", "Machines", 0)
	tab("employees", "Employés", 120)
	tab("buildings", "Bâtiments", 240)

	listHost = Instance.new("ScrollingFrame")
	listHost.Position = UDim2.fromOffset(8, 52)
	listHost.Size = UDim2.new(1, -16, 1, -60)
	listHost.BackgroundTransparency = 1
	listHost.ScrollBarThickness = 6
	listHost.CanvasSize = UDim2.fromOffset(0, 0)
	listHost.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listHost.Parent = shopFrame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = listHost

	Remotes.CashUpdated.OnClientEvent:Connect(function(cash, earned, income)
		if not UIController.state then
			UIController.state = {}
		end
		UIController.state.Cash = cash
		UIController.state.CashEarned = earned
		UIController.state.IncomePerSecond = income
		cashLabel.Text = FormatNumber.cash(cash)
		incomeLabel.Text = FormatNumber.rate(income)
	end)

	Remotes.IncomeUpdated.OnClientEvent:Connect(function(income)
		if UIController.state then
			UIController.state.IncomePerSecond = income
			incomeLabel.Text = FormatNumber.rate(income)
			rebuildList()
		end
	end)

	Remotes.PurchaseResult.OnClientEvent:Connect(function(ok, _err, state)
		if ok and state then
			UIController.applyState(state)
		end
	end)

	Remotes.FullStateSync.OnClientEvent:Connect(function(state)
		UIController.applyState(state)
	end)
end

return UIController
