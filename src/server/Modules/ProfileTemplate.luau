--!strict
--[[
	Default DataStore profile shape. Bump Config.DataStoreName when breaking.
]]

local Types = require(game:GetService("ReplicatedStorage").Shared.Types)

local ProfileTemplate = {}

function ProfileTemplate.create(userId: number): Types.PlayerProfile
	return {
		userId = userId,
		xp = 0,
		level = 1,
		unlockedRecipes = {
			-- Starter recipes always known
			Campfire = true,
			WoodenSpear = true,
		},
		carried = {
			Wood = 10,
			Scrap = 5,
			Cloth = 2,
		},
		storage = {},
		bestDayReached = 0,
		deaths = 0,
		version = 1,
	}
end

function ProfileTemplate.reconcile(raw: any, userId: number): Types.PlayerProfile
	local base = ProfileTemplate.create(userId)
	if typeof(raw) ~= "table" then
		return base
	end

	if typeof(raw.xp) == "number" then
		base.xp = math.max(0, raw.xp)
	end
	if typeof(raw.level) == "number" then
		base.level = math.max(1, math.floor(raw.level))
	end
	if typeof(raw.unlockedRecipes) == "table" then
		for id, unlocked in raw.unlockedRecipes do
			if typeof(id) == "string" and unlocked then
				base.unlockedRecipes[id] = true
			end
		end
	end
	if typeof(raw.carried) == "table" then
		base.carried = {}
		for id, amount in raw.carried do
			if typeof(id) == "string" and typeof(amount) == "number" and amount > 0 then
				base.carried[id] = math.floor(amount)
			end
		end
	end
	if typeof(raw.storage) == "table" then
		base.storage = {}
		for id, amount in raw.storage do
			if typeof(id) == "string" and typeof(amount) == "number" and amount > 0 then
				base.storage[id] = math.floor(amount)
			end
		end
	end
	if typeof(raw.bestDayReached) == "number" then
		base.bestDayReached = math.max(0, math.floor(raw.bestDayReached))
	end
	if typeof(raw.deaths) == "number" then
		base.deaths = math.max(0, math.floor(raw.deaths))
	end

	return base
end

return ProfileTemplate
