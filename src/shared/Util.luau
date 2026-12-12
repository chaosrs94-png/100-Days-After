--!strict

local Util = {}

function Util.deepCopy<T>(value: T): T
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value :: any do
		copy[k] = Util.deepCopy(v)
	end
	return copy :: any
end

function Util.clamp(n: number, minN: number, maxN: number): number
	return math.clamp(n, minN, maxN)
end

function Util.xpRequiredForLevel(level: number, base: number): number
	return math.max(1, math.floor(base * level))
end

return Util
