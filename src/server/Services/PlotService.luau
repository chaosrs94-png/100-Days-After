--!strict
--[[
	One protected plot / base per player (MaxPlayers = 6).
	Other players cannot claim your plot; death respawns here; storage stays safe.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)

local PlotService = {}
PlotService.__index = PlotService

export type Service = typeof(setmetatable(
	{} :: {
		_plots: { Types.PlotInfo },
		_byUserId: { [number]: number },
		_remotes: Remotes.RemoteBundle,
		_folder: Folder,
	},
	PlotService
))

local function buildPlotModel(index: number, cframe: CFrame): Model
	local model = Instance.new("Model")
	model.Name = ("Plot_%d"):format(index)

	local pad = Instance.new("Part")
	pad.Name = "Pad"
	pad.Anchored = true
	pad.Size = Config.PlotSize
	pad.CFrame = cframe
	pad.Material = Enum.Material.Ground
	pad.Color = Color3.fromRGB(72, 92, 64)
	pad.TopSurface = Enum.SurfaceType.Smooth
	pad.Parent = model

	local spawn = Instance.new("Part")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Transparency = 1
	spawn.Size = Vector3.new(4, 1, 4)
	spawn.CFrame = cframe * CFrame.new(0, 3, 0)
	spawn.Parent = model

	local billboardPart = Instance.new("Part")
	billboardPart.Name = "SignAnchor"
	billboardPart.Anchored = true
	billboardPart.CanCollide = false
	billboardPart.Transparency = 1
	billboardPart.Size = Vector3.new(1, 1, 1)
	billboardPart.CFrame = cframe * CFrame.new(0, 8, -Config.PlotSize.Z / 2 + 2)
	billboardPart.Parent = model

	local gui = Instance.new("BillboardGui")
	gui.Name = "OwnerSign"
	gui.Size = UDim2.fromOffset(200, 50)
	gui.StudsOffset = Vector3.new(0, 2, 0)
	gui.AlwaysOnTop = false
	gui.Parent = billboardPart

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.35
	label.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
	label.TextColor3 = Color3.fromRGB(230, 230, 230)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = ("Base %d — Empty"):format(index)
	label.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = label

	model.PrimaryPart = pad
	model:SetAttribute("PlotIndex", index)
	model:SetAttribute(Config.ProtectedPlotAttribute, 0)
	return model
end

function PlotService.new(remotes: Remotes.RemoteBundle): Service
	local folder = Workspace:FindFirstChild("Plots")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Plots"
		folder.Parent = Workspace
	end

	local self = setmetatable({
		_plots = {},
		_byUserId = {},
		_remotes = remotes,
		_folder = folder :: Folder,
	}, PlotService)

	self:_ensurePlots()
	return self
end

function PlotService:_ensurePlots()
	-- Prefer designer-placed plots under Workspace.Plots; otherwise generate a ring.
	local existing = {}
	for _, child in self._folder:GetChildren() do
		if child:IsA("Model") and child:GetAttribute("PlotIndex") ~= nil then
			table.insert(existing, child)
		end
	end

	if #existing >= Config.PlotCount then
		table.sort(existing, function(a, b)
			return (a:GetAttribute("PlotIndex") :: number) < (b:GetAttribute("PlotIndex") :: number)
		end)
		for i = 1, Config.PlotCount do
			local model = existing[i]
			local pad = model:FindFirstChild("Pad")
			local cframe = if pad and pad:IsA("BasePart") then pad.CFrame else model:GetPivot()
			self._plots[i] = {
				index = i,
				ownerUserId = nil,
				cframe = cframe,
				model = model,
			}
		end
		return
	end

	-- Clear partial / empty folder and generate
	for _, child in self._folder:GetChildren() do
		child:Destroy()
	end

	local radius = Config.PlotSpacing
	for i = 1, Config.PlotCount do
		local angle = ((i - 1) / Config.PlotCount) * math.pi * 2
		local x = math.cos(angle) * radius
		local z = math.sin(angle) * radius
		local cframe = CFrame.new(x, Config.PlotY, z)
		local model = buildPlotModel(i, cframe)
		model.Parent = self._folder
		self._plots[i] = {
			index = i,
			ownerUserId = nil,
			cframe = cframe,
			model = model,
		}
	end
end

function PlotService:_setSign(plot: Types.PlotInfo, text: string)
	local anchor = plot.model:FindFirstChild("SignAnchor")
	if not anchor then
		return
	end
	local gui = anchor:FindFirstChild("OwnerSign")
	if not gui then
		return
	end
	local label = gui:FindFirstChild("Label")
	if label and label:IsA("TextLabel") then
		label.Text = text
	end
end

function PlotService:getPlotForPlayer(player: Player): Types.PlotInfo?
	local index = self._byUserId[player.UserId]
	if not index then
		return nil
	end
	return self._plots[index]
end

function PlotService:getSpawnCFrame(player: Player): CFrame?
	local plot = self:getPlotForPlayer(player)
	if not plot then
		return nil
	end
	local spawn = plot.model:FindFirstChild("Spawn")
	if spawn and spawn:IsA("BasePart") then
		return spawn.CFrame + Vector3.new(0, 3, 0)
	end
	return plot.cframe * CFrame.new(0, 5, 0)
end

function PlotService:assignPlot(player: Player): Types.PlotInfo?
	if self._byUserId[player.UserId] then
		return self:getPlotForPlayer(player)
	end

	for _, plot in self._plots do
		if plot.ownerUserId == nil then
			plot.ownerUserId = player.UserId
			self._byUserId[player.UserId] = plot.index
			plot.model:SetAttribute(Config.ProtectedPlotAttribute, player.UserId)
			self:_setSign(plot, ("%s's Base"):format(player.DisplayName))
			self._remotes.PlotAssigned:FireClient(player, {
				index = plot.index,
				cframe = plot.cframe,
			})
			return plot
		end
	end

	warn(("[PlotService] No free plot for %s"):format(player.Name))
	return nil
end

function PlotService:releasePlot(player: Player)
	local index = self._byUserId[player.UserId]
	if not index then
		return
	end
	local plot = self._plots[index]
	if plot then
		plot.ownerUserId = nil
		plot.model:SetAttribute(Config.ProtectedPlotAttribute, 0)
		self:_setSign(plot, ("Base %d — Empty"):format(index))
	end
	self._byUserId[player.UserId] = nil
end

function PlotService:teleportToBase(player: Player)
	local cframe = self:getSpawnCFrame(player)
	local character = player.Character
	if not cframe or not character then
		return
	end
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.CFrame = cframe
	end
end

function PlotService:isPlotOwner(player: Player, plotModel: Model): boolean
	local owner = plotModel:GetAttribute(Config.ProtectedPlotAttribute)
	return typeof(owner) == "number" and owner == player.UserId
end

-- Soft protection: tag touch for future build/raid rules
function PlotService:bindProtectionHint()
	Players.PlayerAdded:Connect(function() end) -- lifecycle owned by bootstrap
end

return PlotService
