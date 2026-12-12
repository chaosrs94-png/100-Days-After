--!strict
--[[
	100 Days After — server bootstrap.
	Wires services in dependency order. Add new systems here, not as loose Scripts.
]]

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local DataService = require(script.Services.DataService)
local PlotService = require(script.Services.PlotService)
local DayService = require(script.Services.DayService)
local ProgressionService = require(script.Services.ProgressionService)
local DeathService = require(script.Services.DeathService)

-- Soft cap matching locked design (also set MaxPlayers in Game Settings)
Players.PlayerAdded:Connect(function(player)
	if #Players:GetPlayers() > Config.MaxPlayers then
		player:Kick(("This server is full (%d players)."):format(Config.MaxPlayers))
	end
end)

local remotes = Remotes.get()
local data = DataService.new(remotes)
local plots = PlotService.new(remotes)
local days = DayService.new(remotes)
local progression = ProgressionService.new(data)
local death = DeathService.new(data, plots, remotes)

data:startAutosave()
data:bindShutdown()
days:start()
death:start()

days:onDayReached(function(day)
	for _, player in Players:GetPlayers() do
		progression:noteDayReached(player, day)
		-- Small survival XP drip each day survived
		progression:addXp(player, 15)
	end
end)

local function onCharacter(player: Player, character: Model)
	death:bindCharacter(player, character)
end

local function onPlayerAdded(player: Player)
	task.spawn(function()
		data:loadPlayer(player)
		local plot = plots:assignPlot(player)
		if not plot then
			player:Kick("No base plot available on this server.")
			return
		end
		days:syncPlayer(player)
		data:replicate(player)

		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		if player.Character then
			onCharacter(player, player.Character)
		else
			player:LoadCharacter()
		end
	end)
end

local function onPlayerRemoving(player: Player)
	death:unbindPlayer(player)
	plots:releasePlot(player)
	data:unloadPlayer(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

print(("[100 Days After] Server ready — %d players max, %d-day cycle, individual protected plots."):format(
	Config.MaxPlayers,
	Config.SurvivalDays
))
