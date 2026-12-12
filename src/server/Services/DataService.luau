--!strict
--[[
	Persistent player profiles via DataStore.
	XP / level / recipes / storage survive sessions and deaths.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)
local Util = require(Shared.Util)

local ProfileTemplate = require(script.Parent.Parent.Modules.ProfileTemplate)

local DataService = {}
DataService.__index = DataService

export type Service = typeof(setmetatable(
	{} :: {
		_store: DataStore,
		_profiles: { [number]: Types.PlayerProfile },
		_saving: { [number]: boolean },
		_remotes: Remotes.RemoteBundle,
	},
	DataService
))

function DataService.new(remotes: Remotes.RemoteBundle): Service
	local self = setmetatable({
		_store = DataStoreService:GetDataStore(Config.DataStoreName),
		_profiles = {},
		_saving = {},
		_remotes = remotes,
	}, DataService)
	return self
end

function DataService:_key(userId: number): string
	return ("player_%d"):format(userId)
end

function DataService:_loadWithRetry(userId: number): Types.PlayerProfile
	local key = self:_key(userId)
	local lastError: string? = nil

	for attempt = 1, Config.DataRetryAttempts do
		local ok, result = pcall(function()
			return self._store:GetAsync(key)
		end)
		if ok then
			return ProfileTemplate.reconcile(result, userId)
		end
		lastError = tostring(result)
		task.wait(0.4 * attempt)
	end

	warn(("[DataService] Load failed for %d (%s) — using fresh profile"):format(userId, tostring(lastError)))
	return ProfileTemplate.create(userId)
end

function DataService:_saveWithRetry(userId: number, profile: Types.PlayerProfile): boolean
	if self._saving[userId] then
		return false
	end
	self._saving[userId] = true

	local key = self:_key(userId)
	local payload = Util.deepCopy(profile)
	local success = false

	for attempt = 1, Config.DataRetryAttempts do
		local ok, err = pcall(function()
			self._store:SetAsync(key, payload)
		end)
		if ok then
			success = true
			break
		end
		warn(("[DataService] Save attempt %d failed for %d: %s"):format(attempt, userId, tostring(err)))
		task.wait(0.4 * attempt)
	end

	self._saving[userId] = nil
	return success
end

function DataService:get(player: Player): Types.PlayerProfile?
	return self._profiles[player.UserId]
end

function DataService:getOrWait(player: Player): Types.PlayerProfile?
	local deadline = os.clock() + 15
	while os.clock() < deadline do
		local profile = self._profiles[player.UserId]
		if profile then
			return profile
		end
		if not player.Parent then
			return nil
		end
		task.wait(0.1)
	end
	return self._profiles[player.UserId]
end

function DataService:replicate(player: Player)
	local profile = self._profiles[player.UserId]
	if not profile then
		return
	end
	self._remotes.ProfileUpdated:FireClient(player, profile)
end

function DataService:mutate(player: Player, mutator: (Types.PlayerProfile) -> ())
	local profile = self._profiles[player.UserId]
	if not profile then
		return
	end
	mutator(profile)
	self:replicate(player)
end

function DataService:loadPlayer(player: Player)
	if self._profiles[player.UserId] then
		return
	end
	local profile = self:_loadWithRetry(player.UserId)
	self._profiles[player.UserId] = profile
	self:replicate(player)
end

function DataService:unloadPlayer(player: Player)
	local profile = self._profiles[player.UserId]
	if not profile then
		return
	end
	self:_saveWithRetry(player.UserId, profile)
	self._profiles[player.UserId] = nil
end

function DataService:startAutosave()
	task.spawn(function()
		while true do
			task.wait(Config.DataAutosaveSeconds)
			for _, player in Players:GetPlayers() do
				local profile = self._profiles[player.UserId]
				if profile then
					task.spawn(function()
						self:_saveWithRetry(player.UserId, profile)
					end)
				end
			end
		end
	end)
end

function DataService:bindShutdown()
	game:BindToClose(function()
		local threads = {}
		for userId, profile in self._profiles do
			table.insert(threads, task.spawn(function()
				self:_saveWithRetry(userId, profile)
			end))
		end
		-- Give saves a moment before the server dies
		task.wait(3)
	end)
end

return DataService
