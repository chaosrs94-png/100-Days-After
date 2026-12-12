--!strict
--[[
	XP, levels, recipe unlocks — persisted via DataService.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local DataService = require(script.Parent.DataService)

local ProgressionService = {}
ProgressionService.__index = ProgressionService

export type Service = typeof(setmetatable(
	{} :: {
		_data: DataService.Service,
	},
	ProgressionService
))

function ProgressionService.new(data: DataService.Service): Service
	return setmetatable({
		_data = data,
	}, ProgressionService)
end

function ProgressionService:addXp(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	self._data:mutate(player, function(profile)
		profile.xp += amount
		while profile.level < Config.MaxLevel do
			local need = Util.xpRequiredForLevel(profile.level, Config.XpPerLevelBase)
			if profile.xp < need then
				break
			end
			profile.xp -= need
			profile.level += 1
		end
		if profile.level >= Config.MaxLevel then
			profile.xp = 0
		end
	end)
end

function ProgressionService:unlockRecipe(player: Player, recipeId: string)
	self._data:mutate(player, function(profile)
		profile.unlockedRecipes[recipeId] = true
	end)
end

function ProgressionService:hasRecipe(player: Player, recipeId: string): boolean
	local profile = self._data:get(player)
	if not profile then
		return false
	end
	return profile.unlockedRecipes[recipeId] == true
end

function ProgressionService:noteDayReached(player: Player, day: number)
	self._data:mutate(player, function(profile)
		if day > profile.bestDayReached then
			profile.bestDayReached = day
		end
	end)
end

return ProgressionService
