--!strict
--[[
	100 Days After — client bootstrap.
]]

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local HUDController = require(script.Controllers.HUDController)
local PlotController = require(script.Controllers.PlotController)

local remotes = Remotes.get()
HUDController.new(remotes)
PlotController.new(remotes)

print("[100 Days After] Client ready")
