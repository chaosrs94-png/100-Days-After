--!strict
--[[
	Creates / fetches remotes once. Server builds them; client waits.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(script.Parent.Config)

local Remotes = {}

export type RemoteBundle = {
	DayUpdated: RemoteEvent,
	ProfileUpdated: RemoteEvent,
	PlotAssigned: RemoteEvent,
	RequestRespawnAtBase: RemoteEvent,
	Notify: RemoteEvent,
}

local function ensureFolder(): Folder
	local existing = ReplicatedStorage:FindFirstChild(Config.RemotesFolderName)
	if existing and existing:IsA("Folder") then
		return existing
	end
	if RunService:IsServer() then
		local folder = Instance.new("Folder")
		folder.Name = Config.RemotesFolderName
		folder.Parent = ReplicatedStorage
		return folder
	end
	return ReplicatedStorage:WaitForChild(Config.RemotesFolderName) :: Folder
end

local function ensureRemoteEvent(folder: Folder, name: string): RemoteEvent
	local existing = folder:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	if RunService:IsServer() then
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		return remote
	end
	return folder:WaitForChild(name) :: RemoteEvent
end

function Remotes.get(): RemoteBundle
	local folder = ensureFolder()
	return {
		DayUpdated = ensureRemoteEvent(folder, "DayUpdated"),
		ProfileUpdated = ensureRemoteEvent(folder, "ProfileUpdated"),
		PlotAssigned = ensureRemoteEvent(folder, "PlotAssigned"),
		RequestRespawnAtBase = ensureRemoteEvent(folder, "RequestRespawnAtBase"),
		Notify = ensureRemoteEvent(folder, "Notify"),
	}
end

return Remotes
