--!strict
--[[
	Minimal survival HUD: day clock, XP/level, notifications.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Types = require(Shared.Types)
local Config = require(Shared.Config)
local Util = require(Shared.Util)

local HUDController = {}
HUDController.__index = HUDController

export type Controller = typeof(setmetatable(
	{} :: {
		_gui: ScreenGui,
		_dayLabel: TextLabel,
		_xpLabel: TextLabel,
		_notifyLabel: TextLabel,
		_remotes: Remotes.RemoteBundle,
	},
	HUDController
))

local function makeLabel(parent: Instance, name: string, size: UDim2, position: UDim2): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.BackgroundColor3 = Color3.fromRGB(12, 14, 18)
	label.BackgroundTransparency = 0.25
	label.TextColor3 = Color3.fromRGB(235, 235, 235)
	label.Font = Enum.Font.GothamMedium
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = label

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 8)
	corner.Parent = label

	return label
end

function HUDController.new(remotes: Remotes.RemoteBundle): Controller
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "HundredDaysAfterHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.Parent = playerGui

	local dayLabel = makeLabel(gui, "DayLabel", UDim2.fromOffset(220, 36), UDim2.new(0, 16, 0, 16))
	dayLabel.Text = "Day 1 / 100"

	local xpLabel = makeLabel(gui, "XpLabel", UDim2.fromOffset(220, 36), UDim2.new(0, 16, 0, 58))
	xpLabel.Text = "Level 1 · 0 XP"

	local notifyLabel = makeLabel(gui, "NotifyLabel", UDim2.new(0.5, 0, 0, 48), UDim2.new(0.25, 0, 0.12, 0))
	notifyLabel.TextXAlignment = Enum.TextXAlignment.Center
	notifyLabel.Visible = false
	notifyLabel.Text = ""

	local self = setmetatable({
		_gui = gui,
		_dayLabel = dayLabel,
		_xpLabel = xpLabel,
		_notifyLabel = notifyLabel,
		_remotes = remotes,
	}, HUDController)

	self:_bind()
	return self
end

function HUDController:_showNotify(title: string, body: string)
	self._notifyLabel.Text = ("%s — %s"):format(title, body)
	self._notifyLabel.Visible = true
	self._notifyLabel.TextTransparency = 0
	task.delay(4, function()
		local tween = TweenService:Create(self._notifyLabel, TweenInfo.new(0.6), { TextTransparency = 1 })
		tween:Play()
		tween.Completed:Wait()
		self._notifyLabel.Visible = false
	end)
end

function HUDController:_bind()
	self._remotes.DayUpdated.OnClientEvent:Connect(function(state: Types.DayState)
		local phase = if state.isNight then "Night" else "Day"
		local remaining = math.max(0, math.ceil(state.secondsPerDay - state.secondsIntoDay))
		self._dayLabel.Text = ("Day %d / %d · %s · %ds"):format(state.day, state.maxDay, phase, remaining)
	end)

	self._remotes.ProfileUpdated.OnClientEvent:Connect(function(profile: Types.PlayerProfile)
		local need = Util.xpRequiredForLevel(profile.level, Config.XpPerLevelBase)
		self._xpLabel.Text = ("Level %d · %d / %d XP"):format(profile.level, profile.xp, need)
	end)

	self._remotes.Notify.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) == "table" then
			self:_showNotify(tostring(payload.title or "Notice"), tostring(payload.body or ""))
		end
	end)

	self._remotes.PlotAssigned.OnClientEvent:Connect(function(info: any)
		if typeof(info) == "table" and typeof(info.index) == "number" then
			self:_showNotify("Base claimed", ("You own plot %d. Your storage stays safe on death."):format(info.index))
		end
	end)
end

return HUDController
