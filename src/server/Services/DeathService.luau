--!strict
--[[
	Death rules (locked):
	- Keep permanent XP, level, unlocked recipes
	- Drop some carried resources as world loot
	- Respawn at own base
	- Base + stored resources remain safe
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)

local DataService = require(script.Parent.DataService)
local PlotService = require(script.Parent.PlotService)

local DeathService = {}
DeathService.__index = DeathService

export type Service = typeof(setmetatable(
	{} :: {
		_data: DataService.Service,
		_plots: PlotService.Service,
		_remotes: Remotes.RemoteBundle,
		_lootFolder: Folder,
		_bound: { [number]: RBXScriptConnection },
	},
	DeathService
))

local function spawnLootPile(position: Vector3, dropped: { Types.ResourceStack })
	if #dropped == 0 then
		return
	end

	local part = Instance.new("Part")
	part.Name = "DroppedLoot"
	part.Size = Vector3.new(2.5, 1, 2.5)
	part.Anchored = true
	part.CanCollide = false
	part.Material = Enum.Material.Slate
	part.Color = Color3.fromRGB(120, 90, 50)
	part.Position = position + Vector3.new(0, 1, 0)
	part:SetAttribute("IsLoot", true)

	local summary = {}
	for _, stack in dropped do
		table.insert(summary, ("%s x%d"):format(stack.id, stack.amount))
		part:SetAttribute("Loot_" .. stack.id, stack.amount)
	end

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 40)
	gui.StudsOffset = Vector3.new(0, 2, 0)
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.4
	label.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
	label.TextColor3 = Color3.fromRGB(255, 220, 160)
	label.Font = Enum.Font.Gotham
	label.TextScaled = true
	label.Text = table.concat(summary, ", ")
	label.Parent = gui

	part.Parent = Workspace:FindFirstChild("WorldLoot") or Workspace

	-- Auto-despawn so the map does not fill forever
	task.delay(120, function()
		if part.Parent then
			part:Destroy()
		end
	end)
end

function DeathService.new(
	data: DataService.Service,
	plots: PlotService.Service,
	remotes: Remotes.RemoteBundle
): Service
	local lootFolder = Workspace:FindFirstChild("WorldLoot")
	if not lootFolder then
		lootFolder = Instance.new("Folder")
		lootFolder.Name = "WorldLoot"
		lootFolder.Parent = Workspace
	end

	return setmetatable({
		_data = data,
		_plots = plots,
		_remotes = remotes,
		_lootFolder = lootFolder :: Folder,
		_bound = {},
	}, DeathService)
end

function DeathService:_applyDrop(profile: Types.PlayerProfile): { Types.ResourceStack }
	local dropped: { Types.ResourceStack } = {}
	local kept: { [string]: number } = {}

	for id, amount in profile.carried do
		if amount <= 0 then
			continue
		end
		local lose = math.floor(amount * Config.DeathDropFraction)
		if lose < 1 and amount > 1 then
			lose = 1
		end
		local remain = math.max(Config.DeathKeepMinStack, amount - lose)
		if lose > 0 then
			table.insert(dropped, { id = id, amount = lose })
		end
		if remain > 0 then
			kept[id] = remain
		end
	end

	profile.carried = kept
	-- storage untouched — base stays safe
	profile.deaths += 1
	return dropped
end

function DeathService:_handleDeath(player: Player, character: Model)
	local profile = self._data:get(player)
	if not profile then
		return
	end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	local dropPos = if hrp and hrp:IsA("BasePart") then hrp.Position else Vector3.new(0, 5, 0)

	local dropped = self:_applyDrop(profile)
	self._data:replicate(player)
	spawnLootPile(dropPos, dropped)

	self._remotes.Notify:FireClient(player, {
		title = "You died",
		body = "XP, level, recipes and base storage kept. Some carried loot dropped. Respawning at your base.",
	})

	-- LoadCharacter after a short beat so death feel lands
	task.delay(2, function()
		if player.Parent then
			player:LoadCharacter()
		end
	end)
end

function DeathService:bindCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end

	local conn = humanoid.Died:Connect(function()
		self:_handleDeath(player, character)
	end)
	self._bound[player.UserId] = conn

	-- Always place living characters at their base spawn on (re)spawn
	task.defer(function()
		self._plots:teleportToBase(player)
	end)
end

function DeathService:unbindPlayer(player: Player)
	local conn = self._bound[player.UserId]
	if conn then
		conn:Disconnect()
		self._bound[player.UserId] = nil
	end
end

function DeathService:start()
	self._remotes.RequestRespawnAtBase.OnServerEvent:Connect(function(player: Player)
		-- Soft request: only valid while alive (death already auto-respawns)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			self._plots:teleportToBase(player)
		end
	end)

	-- Loot pickup: walk onto dropped pile to reclaim (carried only)
	self._lootFolder.ChildAdded:Connect(function(child)
		if not child:IsA("BasePart") or not child:GetAttribute("IsLoot") then
			return
		end
		child.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			if not character then
				return
			end
			local player = Players:GetPlayerFromCharacter(character)
			if not player then
				return
			end
			local profile = self._data:get(player)
			if not profile then
				return
			end

			local claimed = false
			for attrName, value in child:GetAttributes() do
				if typeof(attrName) == "string" and string.sub(attrName, 1, 5) == "Loot_" and typeof(value) == "number" then
					local id = string.sub(attrName, 6)
					profile.carried[id] = (profile.carried[id] or 0) + value
					claimed = true
				end
			end
			if claimed then
				self._data:replicate(player)
				child:Destroy()
			end
		end)
	end)
end

return DeathService
