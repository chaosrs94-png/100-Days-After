--!strict
--[[
	Shared type definitions. Keep gameplay types here so server + client stay aligned.
]]

export type ResourceId = string
export type RecipeId = string

export type ResourceStack = {
	id: ResourceId,
	amount: number,
}

export type PlayerProfile = {
	userId: number,
	xp: number,
	level: number,
	unlockedRecipes: { [RecipeId]: boolean },
	-- Resources on the character / backpack (at risk on death)
	carried: { [ResourceId]: number },
	-- Resources in the player's base (safe on death)
	storage: { [ResourceId]: number },
	-- Highest day reached this profile (meta)
	bestDayReached: number,
	-- Soft stats
	deaths: number,
	version: number,
}

export type DayState = {
	day: number,
	maxDay: number,
	secondsIntoDay: number,
	secondsPerDay: number,
	isNight: boolean,
}

export type PlotInfo = {
	index: number,
	ownerUserId: number?,
	cframe: CFrame,
	model: Model,
}

export type DeathResult = {
	dropped: { ResourceStack },
	keptCarried: { [ResourceId]: number },
	respawnCFrame: CFrame,
}

return {}
