-- Ensures all remotes exist under ReplicatedStorage.Remotes and returns a typed map.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local RemoteList = require(script.Parent.RemoteList)

local Remotes = {}
local folder: Folder = script.Parent

local function ensureEvent(name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	if RunService:IsServer() then
		local ev = Instance.new("RemoteEvent")
		ev.Name = name
		ev.Parent = folder
		return ev
	end
	return folder:WaitForChild(name, 30) :: RemoteEvent
end

local function ensureFunction(name: string): RemoteFunction
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteFunction") then
		return existing
	end
	if RunService:IsServer() then
		local fn = Instance.new("RemoteFunction")
		fn.Name = name
		fn.Parent = folder
		return fn
	end
	return folder:WaitForChild(name, 30) :: RemoteFunction
end

function Remotes.init()
	for _, name in RemoteList.Events do
		Remotes[name] = ensureEvent(name)
	end
	for _, name in RemoteList.Functions do
		Remotes[name] = ensureFunction(name)
	end
	return Remotes
end

-- Lazy accessors for modules that require before init
setmetatable(Remotes, {
	__index = function(t, key)
		local list = RemoteList.Events
		for _, name in list do
			if name == key then
				local ev = ensureEvent(name)
				rawset(t, key, ev)
				return ev
			end
		end
		for _, name in RemoteList.Functions do
			if name == key then
				local fn = ensureFunction(name)
				rawset(t, key, fn)
				return fn
			end
		end
		return nil
	end,
})

return Remotes
