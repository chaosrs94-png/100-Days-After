--!strict
--[[
	Authoritative game constants for 100 Days After.
	Change design here — services read from Config, not magic numbers.
]]

local Config = {
	GameName = "100 Days After",

	-- Session
	MaxPlayers = 6,
	SurvivalDays = 100,
	SecondsPerDay = 120, -- real-time length of one in-game day (tweak in playtests)

	-- Plots / bases
	PlotCount = 6,
	PlotSize = Vector3.new(48, 1, 48),
	PlotSpacing = 72,
	PlotY = 4,
	ProtectedPlotAttribute = "ProtectedPlotOwner",

	-- Progression
	StartingLevel = 1,
	XpPerLevelBase = 100, -- level N needs Base * N XP into that level
	MaxLevel = 50,

	-- Death
	-- Keep: XP, level, unlockedRecipes, base storage
	-- Drop: fraction of carried resources (not equipped tool slots later)
	DeathDropFraction = 0.35,
	DeathKeepMinStack = 0, -- after drop, floor remaining stacks at this

	-- DataStore
	DataStoreName = "HundredDaysAfter_Player_v1",
	DataAutosaveSeconds = 60,
	DataRetryAttempts = 5,

	-- Remotes folder
	RemotesFolderName = "HundredDaysAfterRemotes",
}

return Config
