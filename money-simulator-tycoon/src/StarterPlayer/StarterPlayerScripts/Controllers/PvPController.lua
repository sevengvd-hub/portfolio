-- Client PvP: fire weapon remotes, protection indicator, crate collect proximity.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")

local Remotes = require(ReplicatedStorage.Remotes.Remotes)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local PvPController = {}
local protected = true

local function currentWeaponId(): string?
	local char = player.Character
	if not char then
		return nil
	end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then
		return tool:GetAttribute("WeaponId")
	end
	return nil
end

local function nearestEnemy(): Player?
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local best, bestDist = nil, 120
	for _, other in Players:GetPlayers() do
		if other ~= player and other.Character then
			local oroot = other.Character:FindFirstChild("HumanoidRootPart")
			if oroot then
				local d = (oroot.Position - root.Position).Magnitude
				if d < bestDist then
					bestDist = d
					best = other
				end
			end
		end
	end
	return best
end

function PvPController.start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "PvPGui"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local shield = Instance.new("TextLabel")
	shield.AnchorPoint = Vector2.new(0.5, 0)
	shield.Position = UDim2.new(0.5, 0, 0, 68)
	shield.Size = UDim2.fromOffset(260, 28)
	shield.BackgroundColor3 = Color3.fromRGB(60, 180, 255)
	shield.BackgroundTransparency = 0.2
	shield.Font = Enum.Font.GothamBold
	shield.TextScaled = true
	shield.TextColor3 = Color3.new(1, 1, 1)
	shield.Text = "🛡 Protection débutant"
	shield.Parent = gui
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 8)
	sc.Parent = shield

	local hp = Instance.new("TextLabel")
	hp.Position = UDim2.fromOffset(16, 100)
	hp.Size = UDim2.fromOffset(160, 24)
	hp.BackgroundTransparency = 1
	hp.Font = Enum.Font.GothamBold
	hp.TextXAlignment = Enum.TextXAlignment.Left
	hp.TextColor3 = Color3.fromRGB(255, 100, 100)
	hp.TextScaled = true
	hp.Text = "PV PvP: 100"
	hp.Parent = gui

	Remotes.PvpProtection.OnClientEvent:Connect(function(isProtected)
		protected = isProtected and true or false
		shield.Visible = protected
	end)

	Remotes.PvpHit.OnClientEvent:Connect(function(_otherId, _dmg, health)
		hp.Text = "PV PvP: " .. tostring(math.max(0, math.floor(health)))
	end)

	Remotes.WeaponUnlocked.OnClientEvent:Connect(function(id)
		-- tools granted server-side
		print("[PvP] Weapon unlocked", id)
	end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if gp then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
			local weaponId = currentWeaponId()
			if not weaponId then
				return
			end
			local target = nearestEnemy()
			if target then
				Remotes.PvpAttack:InvokeServer(target.UserId, weaponId)
			end
		end
	end)

	-- Auto-collect nearby crates
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local folder = Workspace:FindFirstChild("BonusCrates")
		if not folder then
			return
		end
		for _, part in folder:GetChildren() do
			if part:IsA("BasePart") then
				if (part.Position - root.Position).Magnitude < 8 then
					Remotes.CollectCrate:InvokeServer(part.Name)
				end
			end
		end
	end)
end

return PvPController
