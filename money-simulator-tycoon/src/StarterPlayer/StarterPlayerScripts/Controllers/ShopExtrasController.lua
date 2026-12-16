-- Daily recharge, skins, monetization prompts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SkinsConfig = require(Shared.Config.SkinsConfig)
local MonetizationConfig = require(Shared.Config.MonetizationConfig)
local FormatNumber = require(Shared.Utils.FormatNumber)
local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ShopExtrasController = {}

function ShopExtrasController.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ExtrasGui"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0, 0)
	bar.Position = UDim2.fromOffset(400, 72)
	bar.Size = UDim2.fromOffset(360, 36)
	bar.BackgroundTransparency = 1
	bar.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.Padding = UDim.new(0, 8)
	layout.Parent = bar

	local function pill(text, color, fn)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(110, 34)
		b.BackgroundColor3 = color
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextScaled = true
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Parent = bar
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = b
		b.MouseButton1Click:Connect(fn)
		return b
	end

	-- Panels
	local function makePanel(name, width)
		local p = Instance.new("Frame")
		p.Name = name
		p.Visible = false
		p.Position = UDim2.fromOffset(400, 116)
		p.Size = UDim2.fromOffset(width, 340)
		p.BackgroundColor3 = Color3.fromRGB(20, 24, 40)
		p.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 12)
		c.Parent = p
		local list = Instance.new("ScrollingFrame")
		list.Name = "List"
		list.Position = UDim2.fromOffset(8, 40)
		list.Size = UDim2.new(1, -16, 1, -48)
		list.BackgroundTransparency = 1
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.Parent = p
		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 6)
		l.Parent = list
		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.Size = UDim2.new(1, -16, 0, 28)
		title.Position = UDim2.fromOffset(8, 6)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBlack
		title.TextScaled = true
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = Color3.fromRGB(255, 200, 80)
		title.Parent = p
		return p
	end

	local dailyPanel = makePanel("Daily", 280)
	dailyPanel.Title.Text = "Recharge quotidienne"
	local skinsPanel = makePanel("Skins", 300)
	skinsPanel.Title.Text = "Skins (cosmétique)"
	local monPanel = makePanel("Monetization", 320)
	monPanel.Title.Text = "Boutique Robux"

	local function hideAll()
		dailyPanel.Visible = false
		skinsPanel.Visible = false
		monPanel.Visible = false
	end

	pill("Daily", Color3.fromRGB(80, 200, 160), function()
		hideAll()
		dailyPanel.Visible = true
		local list = dailyPanel.List
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -4, 0, 48)
		btn.BackgroundColor3 = Color3.fromRGB(60, 200, 100)
		btn.Text = "Réclamer recharge"
		btn.Font = Enum.Font.GothamBold
		btn.TextScaled = true
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Parent = list
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 8)
		bc.Parent = btn
		btn.MouseButton1Click:Connect(function()
			Remotes.ClaimDaily:InvokeServer()
		end)
	end)

	pill("Skins", Color3.fromRGB(255, 100, 160), function()
		hideAll()
		skinsPanel.Visible = true
		local list = skinsPanel.List
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for _, skin in SkinsConfig.List do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, -4, 0, 56)
			row.BackgroundColor3 = Color3.fromRGB(36, 42, 68)
			row.Parent = list
			local rc = Instance.new("UICorner")
			rc.CornerRadius = UDim.new(0, 8)
			rc.Parent = row
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.new(1, -100, 1, 0)
			t.Position = UDim2.fromOffset(8, 0)
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.Font = Enum.Font.GothamMedium
			t.TextColor3 = Color3.new(1, 1, 1)
			t.TextScaled = true
			t.Text = skin.Name .. "\n" .. (skin.PriceCash == 0 and "Gratuit" or FormatNumber.cash(skin.PriceCash))
			t.Parent = row
			local buy = Instance.new("TextButton")
			buy.Size = UDim2.fromOffset(80, 32)
			buy.Position = UDim2.new(1, -88, 0.5, -16)
			buy.BackgroundColor3 = skin.Color
			buy.Text = "Buy/Equip"
			buy.Font = Enum.Font.GothamBold
			buy.TextScaled = true
			buy.TextColor3 = Color3.new(0, 0, 0)
			buy.Parent = row
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 6)
			bc.Parent = buy
			buy.MouseButton1Click:Connect(function()
				local ok = Remotes.BuySkin:InvokeServer(skin.Id)
				Remotes.EquipSkin:InvokeServer(skin.Id)
				if ok == false then
					-- may already own
					Remotes.EquipSkin:InvokeServer(skin.Id)
				end
			end)
		end
	end)

	pill("Robux", Color3.fromRGB(70, 140, 255), function()
		hideAll()
		monPanel.Visible = true
		local list = monPanel.List
		for _, c in list:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		for _, pass in pairs(MonetizationConfig.GamePasses) do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -4, 0, 44)
			btn.BackgroundColor3 = Color3.fromRGB(70, 140, 255)
			btn.Text = pass.Name .. " (Game Pass)"
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			btn.TextColor3 = Color3.new(1, 1, 1)
			btn.Parent = list
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 8)
			bc.Parent = btn
			local passId = pass.Id
			btn.MouseButton1Click:Connect(function()
				Remotes.PurchaseGamePassInfo:InvokeServer(passId)
			end)
		end
		for _, pack in MonetizationConfig.CashPacks do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -4, 0, 44)
			btn.BackgroundColor3 = Color3.fromRGB(60, 200, 100)
			btn.Text = pack.Name .. " +" .. FormatNumber.cash(pack.CashAmount)
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			btn.TextColor3 = Color3.new(1, 1, 1)
			btn.Parent = list
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 8)
			bc.Parent = btn
			local packId = pack.Id
			btn.MouseButton1Click:Connect(function()
				Remotes.PurchaseDevProductInfo:InvokeServer(packId)
			end)
		end
		for _, cos in MonetizationConfig.CosmeticProducts do
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, -4, 0, 44)
			btn.BackgroundColor3 = Color3.fromRGB(255, 100, 160)
			btn.Text = cos.Name .. " (cosmo)"
			btn.Font = Enum.Font.GothamBold
			btn.TextScaled = true
			btn.TextColor3 = Color3.new(1, 1, 1)
			btn.Parent = list
			local bc = Instance.new("UICorner")
			bc.CornerRadius = UDim.new(0, 8)
			bc.Parent = btn
			local cosId = cos.Id
			btn.MouseButton1Click:Connect(function()
				Remotes.PurchaseDevProductInfo:InvokeServer(cosId)
			end)
		end
	end)
end

return ShopExtrasController
