--!strict
--[[
	Server day clock for the 100-day survival cycle.
]]

local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)

export type DayReachedCallback = (day: number) -> ()

local DayService = {}
DayService.__index = DayService

export type Service = typeof(setmetatable(
	{} :: {
		_day: number,
		_secondsIntoDay: number,
		_running: boolean,
		_remotes: Remotes.RemoteBundle,
		_onDayReached: DayReachedCallback?,
	},
	DayService
))

function DayService.new(remotes: Remotes.RemoteBundle): Service
	return setmetatable({
		_day = 1,
		_secondsIntoDay = 0,
		_running = false,
		_remotes = remotes,
		_onDayReached = nil,
	}, DayService)
end

function DayService:getState(): Types.DayState
	local half = Config.SecondsPerDay * 0.5
	return {
		day = self._day,
		maxDay = Config.SurvivalDays,
		secondsIntoDay = self._secondsIntoDay,
		secondsPerDay = Config.SecondsPerDay,
		isNight = self._secondsIntoDay >= half,
	}
end

function DayService:onDayReached(callback: DayReachedCallback)
	self._onDayReached = callback
end

function DayService:_broadcast()
	local state = self:getState()
	self._remotes.DayUpdated:FireAllClients(state)
	-- Simple day/night lighting cue
	if state.isNight then
		Lighting.ClockTime = 0
		Lighting.Brightness = 0.4
	else
		Lighting.ClockTime = 14
		Lighting.Brightness = 2
	end
end

function DayService:syncPlayer(player: Player)
	self._remotes.DayUpdated:FireClient(player, self:getState())
end

function DayService:_advanceDay()
	if self._day >= Config.SurvivalDays then
		-- Cycle complete — restart campaign clock for the server session
		self._day = 1
	else
		self._day += 1
	end
	self._secondsIntoDay = 0
	if self._onDayReached then
		self._onDayReached(self._day)
	end
	self:_broadcast()
end

function DayService:start()
	if self._running then
		return
	end
	self._running = true
	self:_broadcast()

	task.spawn(function()
		local last = os.clock()
		local lastBroadcastBucket = -1
		while self._running do
			task.wait(0.5)
			local now = os.clock()
			local dt = now - last
			last = now
			self._secondsIntoDay += dt
			if self._secondsIntoDay >= Config.SecondsPerDay then
				self:_advanceDay()
				lastBroadcastBucket = -1
			else
				-- Broadcast about once every 10s so HUD timers stay fresh
				local bucket = math.floor(self._secondsIntoDay / 10)
				if bucket ~= lastBroadcastBucket then
					lastBroadcastBucket = bucket
					self:_broadcast()
				end
			end
		end
	end)
end

function DayService:getDay(): number
	return self._day
end

return DayService
