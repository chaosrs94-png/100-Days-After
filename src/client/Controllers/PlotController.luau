--!strict
--[[
	Client-side plot feedback (highlight own base pad).
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)

local PlotController = {}
PlotController.__index = PlotController

export type Controller = typeof(setmetatable(
	{} :: {
		_myIndex: number?,
		_remotes: Remotes.RemoteBundle,
	},
	PlotController
))

function PlotController.new(remotes: Remotes.RemoteBundle): Controller
	local self = setmetatable({
		_myIndex = nil,
		_remotes = remotes,
	}, PlotController)
	self:_bind()
	return self
end

function PlotController:_refreshHighlights()
	local plots = Workspace:FindFirstChild("Plots")
	if not plots then
		return
	end
	local me = Players.LocalPlayer.UserId
	for _, model in plots:GetChildren() do
		if not model:IsA("Model") then
			continue
		end
		local pad = model:FindFirstChild("Pad")
		if not (pad and pad:IsA("BasePart")) then
			continue
		end
		local owner = model:GetAttribute(Config.ProtectedPlotAttribute)
		if owner == me then
			pad.Color = Color3.fromRGB(90, 140, 90)
			pad.Material = Enum.Material.LeafyGrass
		elseif typeof(owner) == "number" and owner ~= 0 then
			pad.Color = Color3.fromRGB(70, 70, 80)
			pad.Material = Enum.Material.Ground
		else
			pad.Color = Color3.fromRGB(72, 92, 64)
			pad.Material = Enum.Material.Ground
		end
	end
end

function PlotController:_bind()
	self._remotes.PlotAssigned.OnClientEvent:Connect(function(info: any)
		if typeof(info) == "table" and typeof(info.index) == "number" then
			self._myIndex = info.index
		end
		self:_refreshHighlights()
	end)

	local plots = Workspace:WaitForChild("Plots", 30)
	if plots then
		plots.ChildAdded:Connect(function()
			task.defer(function()
				self:_refreshHighlights()
			end)
		end)
	end

	task.defer(function()
		self:_refreshHighlights()
	end)
end

return PlotController
