--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService('TweenService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))
local Format = require(Shared:WaitForChild('Format'))
local LiveCfg = require(Config:WaitForChild('Live'))
local Launchers = require(Config:WaitForChild('Launchers'))
local Rarities = require(Config:WaitForChild('Rarities'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)

local Hud = {}

local gui: ScreenGui
local coinsLabel: TextLabel
local luckLabel: TextLabel
local gearsLabel: TextLabel
local launchButton: TextButton
local cooldownRing: any
local pityRing: any
local eventFrame: Frame
local eventLabel: TextLabel
local eventTimer: TextLabel
local announceFrame: Frame
local announceLabel: TextLabel
local toastHolder: Frame
local coinsTarget = 0
local coinsShown = 0
local announceToken = 0
local launchHint: TextLabel

function Hud.build()
	local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
	gui = Instance.new('ScreenGui')
	gui.Name = 'ContraptionGui'
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local strip = Ui.new('Frame', {
		Name = 'TopStrip',
		Size = UDim2.fromOffset(280, 44),
		Position = UDim2.new(0.5, 0, 0, 4),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.white,
		BackgroundTransparency = 0.84,
		BorderSizePixel = 0,
		Parent = gui,
	})
	Ui.corner(strip, 22)
	Ui.stroke(strip, Theme.white, 0.55, 1)

	local function dot(x: number, color: Color3)
		local d = Ui.new('Frame', {
			Size = UDim2.fromOffset(12, 12),
			Position = UDim2.fromOffset(x, 22),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			Parent = strip,
		})
		Ui.corner(d, 99)
	end

	dot(16, Theme.gold)
	coinsLabel = Ui.label(strip, { text = '0', position = UDim2.fromOffset(28, 0), size = UDim2.fromOffset(88, 44), textSize = 15, font = Theme.fontBold, color = Theme.ink })
	dot(122, Theme.sky)
	luckLabel = Ui.label(strip, { text = '1.0x', position = UDim2.fromOffset(134, 0), size = UDim2.fromOffset(56, 44), textSize = 14, font = Theme.fontBold, color = Theme.ink })
	dot(196, Theme.green)
	gearsLabel = Ui.label(strip, { text = '0', position = UDim2.fromOffset(208, 0), size = UDim2.fromOffset(36, 44), textSize = 14, font = Theme.fontBold, color = Theme.ink })

	local trophy = Ui.button(strip, {
		name = 'Leaders',
		text = '',
		size = UDim2.fromOffset(34, 34),
		position = UDim2.fromOffset(242, 5),
		color = Theme.gold,
		corner = 999,
		textSize = 10,
		onClick = function()
			if Client.openPanel then
				Client.openPanel('leaders')
			end
		end,
	})
	Ui.icon(trophy, 'trophy', 20, Theme.white)

	local gift = Ui.button(gui, {
		name = 'Rewards',
		text = '',
		size = UDim2.fromOffset(44, 44),
		position = UDim2.new(0, 6, 0, 4),
		color = Theme.green,
		onClick = function()
			if Client.openPanel then
				Client.openPanel('rewards')
			end
		end,
	})
	Ui.icon(gift, 'gift', 24, Theme.white)

	local settingsBtn = Ui.button(gui, {
		name = 'Settings',
		text = '',
		size = UDim2.fromOffset(44, 44),
		position = UDim2.new(1, -6, 0, 4),
		anchor = Vector2.new(1, 0),
		color = Theme.softInk,
		onClick = function()
			if Client.openPanel then
				Client.openPanel('settings')
			end
		end,
	})
	Ui.icon(settingsBtn, 'gear', 24, Theme.white)

	local sideDefs = {
		{ kind = 'shop', panel = 'shop', color = Theme.sky },
		{ kind = 'build', panel = 'build', color = Theme.gold },
		{ kind = 'pets', panel = 'pets', color = Theme.green },
		{ kind = 'odds', panel = 'odds', color = Theme.danger },
	}
	for index, def in sideDefs do
		local btn = Ui.button(gui, {
			name = 'Side_' .. def.kind,
			text = '',
			size = UDim2.fromOffset(46, 46),
			position = UDim2.new(0, 8, 0.36, (index - 1) * 52),
			color = def.color,
			onClick = function()
				if Client.openPanel then
					Client.openPanel(def.panel)
				end
			end,
		})
		Ui.icon(btn, def.kind, 24, Theme.white)
	end

	local launchHolder = Ui.new('Frame', {
		Name = 'LaunchHolder',
		Size = UDim2.fromOffset(120, 120),
		Position = UDim2.new(0.5, 0, 1, -26),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	pityRing = Ui.ring(launchHolder, 114, Theme.gold, 3)
	cooldownRing = Ui.ring(launchHolder, 100, Theme.sky, 3)

	launchButton = Ui.button(launchHolder, {
		name = 'LaunchButton',
		text = 'LAUNCH',
		size = UDim2.fromOffset(86, 86),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = Theme.sky,
		textSize = 17,
		z = 6,
		onClick = function()
			Client.playSound('uiPress')
			if Client.requestLaunch then
				Client.requestLaunch()
			end
		end,
	})

	launchHint = Ui.label(gui, {
		name = 'LaunchHint',
		text = '',
		size = UDim2.new(0.9, 0, 0, 20),
		position = UDim2.new(0.5, 0, 1, -152),
		anchor = Vector2.new(0.5, 1),
		textSize = 13,
		font = Theme.fontBold,
		color = Theme.white,
		alignX = Enum.TextXAlignment.Center,
		stroke = true,
		z = 6,
	})

	eventFrame = Ui.new('Frame', {
		Name = 'EventBanner',
		Size = UDim2.fromOffset(250, 28),
		Position = UDim2.new(0.5, 0, 0, 52),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		Visible = false,
		Parent = gui,
	})
	Ui.corner(eventFrame, 14)
	eventLabel = Ui.label(eventFrame, { text = '', position = UDim2.fromOffset(12, 0), size = UDim2.fromOffset(170, 28), textSize = 13, font = Theme.fontBold, color = Theme.white })
	eventTimer = Ui.label(eventFrame, { text = '', position = UDim2.new(1, -58, 0, 0), size = UDim2.fromOffset(48, 28), textSize = 13, font = Theme.fontBold, color = Theme.gold, alignX = Enum.TextXAlignment.Right })

	announceFrame = Ui.new('Frame', {
		Name = 'Announce',
		Size = UDim2.fromOffset(320, 34),
		Position = UDim2.new(0.5, 0, 0, 88),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Visible = false,
		Parent = gui,
	})
	Ui.corner(announceFrame, 17)
	announceLabel = Ui.label(announceFrame, { text = '', size = UDim2.new(1, -20, 1, 0), position = UDim2.fromOffset(10, 0), textSize = 13, font = Theme.fontBold, color = Theme.white, alignX = Enum.TextXAlignment.Center })

	toastHolder = Ui.new('Frame', {
		Name = 'Toasts',
		Size = UDim2.fromOffset(300, 0),
		Position = UDim2.new(0.5, 0, 0, 48),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = gui,
	})
	local layout = Instance.new('UIListLayout')
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = toastHolder
	Ui.padding(toastHolder, 0)

	Client.onUpdate(Hud.refresh)
end

function Hud.toast(text: string, kind: string?)
	if not toastHolder then
		return
	end
	local color = Theme.sky
	if kind == 'good' then
		color = Theme.green
	elseif kind == 'warn' then
		color = Theme.danger
	end
	local frame = Ui.new('Frame', {
		Size = UDim2.fromOffset(300, 30),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		Parent = toastHolder,
	})
	Ui.corner(frame, 15)
	local bar = Ui.new('Frame', {
		Size = UDim2.fromOffset(4, 18),
		Position = UDim2.fromOffset(10, 6),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = frame,
	})
	Ui.corner(bar, 2)
	Ui.label(frame, { text = text, position = UDim2.fromOffset(22, 0), size = UDim2.fromOffset(270, 30), textSize = 13, font = Theme.fontBold, color = Theme.white })
	frame.Position = UDim2.new(0, 0, 0, -14)
	TweenService:Create(frame, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0, 0, 0, 0) }):Play()
	task.delay(3, function()
		if frame.Parent then
			TweenService:Create(frame, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
			task.wait(0.25)
			frame:Destroy()
		end
	end)
end

function Hud.announce(text: string, rarity: string?)
	if not announceFrame then
		return
	end
	announceToken += 1
	local token = announceToken
	local color = Theme.white
	if rarity then
		local def = Rarities.defs[rarity]
		if def then
			color = def.color
		end
	end
	announceLabel.Text = text
	announceLabel.TextColor3 = color
	announceFrame.Visible = true
	announceFrame.Position = UDim2.new(0.5, 0, 0, 76)
	TweenService:Create(announceFrame, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 88) }):Play()
	task.delay(4, function()
		if token == announceToken and announceFrame then
			announceFrame.Visible = false
		end
	end)
end

function Hud.refresh()
	local state = Client.state
	if not state or not gui then
		return
	end
	coinsTarget = state.coins
	luckLabel.Text = Format.luck(Client.luck())
	gearsLabel.Text = Format.num(state.gears or 0)

	local event = Client.event
	if event and event.active then
		eventFrame.Visible = true
		eventLabel.Text = event.name .. ': ' .. (event.desc or '')
	else
		eventFrame.Visible = false
	end

	local tier = state.launcher and Launchers.tiers[state.launcher.tier]
	if tier then
		launchHint.Text = tier.name
	end
end

function Hud.update(dt: number)
	if not gui then
		return
	end
	if coinsShown ~= coinsTarget then
		coinsShown += (coinsTarget - coinsShown) * math.min(1, dt * 9)
		if math.abs(coinsTarget - coinsShown) < 0.6 then
			coinsShown = coinsTarget
		end
		coinsLabel.Text = Format.num(coinsShown)
	end

	local now = os.clock()
	local remaining = Client.cooldownEnd - now
	local total = math.max(0.1, Client.cooldownTotal)
	local fraction = 1 - math.clamp(remaining / total, 0, 1)
	if cooldownRing then
		cooldownRing.setFraction(fraction)
	end
	if pityRing and Client.state then
		pityRing.setFraction(math.clamp((Client.state.stats.pity or 0) / LiveCfg.pityThreshold, 0, 1))
	end
	if launchButton then
		local ready = remaining <= 0
		launchButton.BackgroundTransparency = if ready then 0.05 else 0.3
		launchButton.TextTransparency = if ready then 0 else 0.25
	end
	if Client.queued and remaining <= 0 then
		Client.queued = false
		if Client.requestLaunch then
			Client.requestLaunch()
		end
	end
	local event = Client.event
	if event and event.active and eventFrame.Visible then
		local left = math.max(0, (event.endsAt or 0) - os.time())
		eventTimer.Text = Format.time(left)
	end
end

return Hud
