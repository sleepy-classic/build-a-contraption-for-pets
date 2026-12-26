--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService('TweenService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))
local Format = require(Shared:WaitForChild('Format'))
local Formula = require(Shared:WaitForChild('Formula'))
local LiveCfg = require(Config:WaitForChild('Live'))
local Launchers = require(Config:WaitForChild('Launchers'))
local Rarities = require(Config:WaitForChild('Rarities'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)

local Remotes: any = ReplicatedStorage:WaitForChild('Remotes')

local Hud = {}

local gui: ScreenGui
local overlay: ScreenGui
local wallet: Frame
local walletScale: UIScale
local topRight: Frame
local topRightScale: UIScale
local nav: Frame
local navScale: UIScale
local launchHolder: Frame
local launchScale: UIScale
local eventFrame: Frame
local eventLabel: TextLabel
local eventTimer: TextLabel
local boostFrame: Frame
local boostLabel: TextLabel
local bannerTopY = 8
local coinsLabel: TextLabel
local luckLabel: TextLabel
local gearsLabel: TextLabel
local petsLabel: TextLabel
local tierPill: TextLabel
local launchButton: TextButton
local cooldownRing: any
local pityRing: any
local navButtons: { [string]: { button: TextButton, icon: Frame, label: TextLabel, color: Color3 } } = {}
local anchorTargets: { [string]: TextButton } = {}
local announceFrame: any
local announceLabel: TextLabel
local announceScale: UIScale
local announceToken = 0
local toastHolder: Frame
local coinsTarget = 0
local coinsShown = 0
local hudScale = 1
local coinPunch = 0
local lastCoinsTarget = 0
local compact = false
local verticalNav = false

local WALLET_CHIPS = {
	{ key = 'coins', kind = 'coins', color = Theme.gold, width = 132 },
	{ key = 'luck', kind = 'clover', color = Theme.sky, width = 100 },
	{ key = 'gears', kind = 'gears', color = Theme.green, width = 86 },
	{ key = 'pets', kind = 'pets', color = Theme.violet, width = 118 },
}
local NAV_ITEMS = {
	{ key = 'shop', kind = 'shop', panel = 'shop', label = 'Shop', color = Theme.sky },
	{ key = 'build', kind = 'build', panel = 'build', label = 'Build', color = Theme.gold },
	{ key = 'pets', kind = 'pets', panel = 'pets', label = 'Pets', color = Theme.green },
	{ key = 'market', kind = 'market', panel = 'market', label = 'Market', color = Theme.orange },
	{ key = 'odds', kind = 'odds', panel = 'odds', label = 'Odds', color = Theme.pink },
}

local function glassCard(name: string, parent: Instance, color: Color3?, transparency: number?): Frame
	local frame = Ui.new('Frame', {
		Name = name,
		BackgroundColor3 = color or Theme.glass,
		BackgroundTransparency = transparency or Theme.glassTransparency,
		BorderSizePixel = 0,
		Parent = parent,
	})
	Ui.corner(frame, Theme.radius.card)
	Ui.stroke(frame, Theme.glassStroke, Theme.glassStrokeTransparency, 3)
	return frame
end

local function buildWallet(parent: Frame)
	wallet = Ui.new('Frame', { Name = 'Wallet', Size = UDim2.fromOffset(454, 44), Position = UDim2.fromOffset(8, 8), BackgroundTransparency = 1, Parent = parent })
	walletScale = Instance.new('UIScale')
	walletScale.Parent = wallet
	local x = 0
	for _, def in WALLET_CHIPS do
		local chip = glassCard('Chip_' .. def.key, wallet, nil, 0.2)
		chip.Size = UDim2.fromOffset(def.width, 44)
		chip.Position = UDim2.fromOffset(x, 0)
		Ui.corner(chip, 22)
		x += def.width + 6
		local iconBox = Ui.new('Frame', { Name = 'Icon', Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(8, 7), BackgroundTransparency = 1, Parent = chip })
		Ui.icon(iconBox, def.kind, 22, def.color)
		local label = Ui.label(chip, {
			name = 'Value',
			text = '0',
			position = UDim2.fromOffset(42, 0),
			size = UDim2.new(1, -48, 1, 0),
			textSize = 22,
			font = Theme.fontDisplay,
			color = Theme.white,
		})
		label.TextStrokeTransparency = 0.1
		label.TextStrokeColor3 = Theme.line
		if def.key == 'coins' then
			coinsLabel = label
		elseif def.key == 'luck' then
			luckLabel = label
		elseif def.key == 'pets' then
			petsLabel = label
		else
			gearsLabel = label
		end
	end
end

local function buildTopRight(parent: Frame)
	topRight = Ui.new('Frame', { Name = 'TopRight', Size = UDim2.fromOffset(284, 52), BackgroundTransparency = 1, Parent = parent })
	topRightScale = Instance.new('UIScale')
	topRightScale.Parent = topRight
	local gift = Ui.iconButton(topRight, {
		name = 'Rewards',
		kind = 'gift',
		size = 52,
		position = UDim2.fromOffset(0, 0),
		color = Theme.gold,
		transparency = 0,
		iconColor = Theme.onAccent,
		iconSize = 24,
		onClick = function()
			if Client.openPanel then
				Client.openPanel('rewards')
			end
		end,
	})
	local settings = Ui.iconButton(topRight, {
		name = 'Settings',
		kind = 'gear',
		size = 52,
		position = UDim2.fromOffset(58, 0),
		color = Theme.violet,
		transparency = 0,
		iconColor = Theme.white,
		iconSize = 24,
		onClick = function()
			if Client.openPanel then
				Client.openPanel('settings')
			end
		end,
	})
	anchorTargets.gift = gift
	anchorTargets.settings = settings
	local photo = Ui.iconButton(topRight, {
		name = 'Photo',
		kind = 'spark',
		size = 52,
		position = UDim2.fromOffset(116, 0),
		color = Theme.sky,
		transparency = 0,
		iconColor = Theme.white,
		iconSize = 24,
		onClick = function()
			if Client.togglePhoto then
				Client.togglePhoto()
			end
		end,
	})
	anchorTargets.photo = photo
	local musicBtn = Ui.iconButton(topRight, {
		name = 'Music',
		kind = 'note',
		size = 52,
		position = UDim2.fromOffset(174, 0),
		color = Theme.pink,
		transparency = 0,
		iconColor = Theme.white,
		iconSize = 24,
		onClick = function()
			local state = Client.state
			if not state or not state.settings then
				return
			end
			local nextOn = not (state.settings.music == true)
			state.settings.music = nextOn
			Remotes.SettingsRequest:FireServer('music', nextOn)
			Hud.toast(if nextOn then 'Music on' else 'Music off', 'info')
		end,
	})
	anchorTargets.music = musicBtn
	local expeditions = Ui.iconButton(topRight, {
		name = 'Expeditions',
		kind = 'compass',
		size = 52,
		position = UDim2.fromOffset(232, 0),
		color = Theme.green,
		transparency = 0,
		iconColor = Theme.white,
		iconSize = 24,
		onClick = function()
			if Client.openPanel then
				Client.openPanel('expeditions')
			end
		end,
	})
	anchorTargets.expeditions = expeditions
end

local function buildNav(parent: Frame)
	nav = Ui.new('Frame', { Name = 'Nav', Size = UDim2.fromOffset(290, 58), BackgroundTransparency = 1, Parent = parent })
	navScale = Instance.new('UIScale')
	navScale.Parent = nav
	for _, item in NAV_ITEMS do
		local button = Ui.button(nav, {
			name = 'Nav_' .. item.key,
			color = item.color,
			transparency = 0,
			corner = Theme.radius.card,
			strokeColor = Theme.line,
			strokeTransparency = 0.05,
			strokeThickness = 3,
			onClick = function()
				if Client.openPanel then
					Client.openPanel(item.panel)
				end
			end,
		})
		local iconBox = Ui.new('Frame', { Name = 'Icon', Size = UDim2.fromOffset(28, 28), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), BackgroundTransparency = 1, Parent = button })
		Ui.icon(iconBox, item.kind, 24, Theme.white)
		local label = Ui.label(button, {
			name = 'Name',
			text = item.label,
			size = UDim2.new(1, 0, 0, 15),
			position = UDim2.new(0.5, 0, 1, -4),
			anchor = Vector2.new(0.5, 1),
			textSize = Theme.text.small,
			font = Theme.fontBold,
			color = Theme.white,
			alignX = Enum.TextXAlignment.Center,
		})
		label.TextStrokeTransparency = 0.2
		label.TextStrokeColor3 = Theme.line
		navButtons[item.key] = { button = button, icon = iconBox, label = label, color = item.color }
		anchorTargets[item.key] = button
	end
end

local function buildLaunch(parent: Frame)
	launchHolder = Ui.new('Frame', { Name = 'Launch', Size = UDim2.fromOffset(136, 164), BackgroundTransparency = 1, Parent = parent })
	launchScale = Instance.new('UIScale')
	launchScale.Parent = launchHolder
	tierPill = Ui.label(launchHolder, {
		name = 'Tier',
		text = '',
		size = UDim2.fromOffset(136, 24),
		position = UDim2.fromOffset(0, 0),
		textSize = 14,
		font = Theme.fontDisplay,
		color = Theme.white,
		alignX = Enum.TextXAlignment.Center,
		z = 4,
	})
	tierPill.BackgroundTransparency = 0.28
	tierPill.BackgroundColor3 = Theme.glass
	Ui.corner(tierPill, 12)
	tierPill.TextTruncate = Enum.TextTruncate.AtEnd
	local rings = Ui.new('Frame', { Name = 'Rings', Size = UDim2.fromOffset(136, 136), Position = UDim2.fromOffset(0, 28), BackgroundTransparency = 1, Parent = launchHolder })
	pityRing = Ui.ring(rings, 130, Theme.gold, 3)
	cooldownRing = Ui.ring(rings, 114, Theme.sky, 3)
	launchButton = Ui.button(rings, {
		name = 'LaunchButton',
		text = 'LAUNCH',
		size = UDim2.fromOffset(104, 104),
		position = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5),
		color = Theme.sky,
		textColor = Theme.onAccent,
		textSize = 26,
		font = Theme.fontDisplay,
		corner = 999,
		strokeTransparency = 0.5,
		strokeThickness = 2,
		z = 6,
		onClick = function()
			Client.playSound('uiPress')
			if Client.requestLaunch then
				Client.requestLaunch()
			end
		end,
	})
	Ui.gradient(launchButton, Color3.fromRGB(120, 240, 255), Color3.fromRGB(110, 130, 255), 90)
	anchorTargets.launch = launchButton
end

local function buildEvent(parent: Frame)
	eventFrame = glassCard('EventBanner', parent, Theme.glass, 0.1)
	eventFrame.Size = UDim2.fromOffset(340, 40)
	eventFrame.Visible = false
	Ui.corner(eventFrame, 20)
	Ui.gradient(eventFrame, Color3.fromRGB(255, 128, 96), Color3.fromRGB(255, 84, 168), 90)
	eventLabel = Ui.label(eventFrame, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -80, 1, 0), textSize = 16, font = Theme.fontBold, color = Theme.white })
	eventLabel.TextStrokeTransparency = 0.1
	eventLabel.TextStrokeColor3 = Theme.line
	eventTimer = Ui.label(eventFrame, { text = '', position = UDim2.new(1, -70, 0, 0), size = UDim2.fromOffset(58, 40), textSize = 16, font = Theme.fontBold, color = Theme.gold, alignX = Enum.TextXAlignment.Right })
	eventTimer.TextStrokeTransparency = 0.1
	eventTimer.TextStrokeColor3 = Theme.line

	boostFrame = glassCard('BoostBanner', parent, Theme.glass, 0.08)
	boostFrame.Size = UDim2.fromOffset(340, 36)
	boostFrame.Visible = false
	Ui.corner(boostFrame, 18)
	Ui.gradient(boostFrame, Color3.fromRGB(72, 122, 255), Color3.fromRGB(170, 96, 255), 90)
	boostLabel = Ui.label(boostFrame, { text = '', position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -24, 1, 0), textSize = 15, font = Theme.fontBold, color = Theme.white, alignX = Enum.TextXAlignment.Center })
	boostLabel.TextStrokeTransparency = 0.12
	boostLabel.TextStrokeColor3 = Theme.line
end

local function buildOverlay(playerGui: Instance)
	overlay = Instance.new('ScreenGui')
	overlay.Name = 'ContraptionOverlay'
	overlay.ResetOnSpawn = false
	overlay.IgnoreGuiInset = false
	overlay.DisplayOrder = 45
	overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	overlay.Parent = playerGui

	announceFrame = Ui.new('CanvasGroup', {
		Name = 'Announce',
		Size = UDim2.fromOffset(360, 44),
		Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.glass,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Visible = false,
		GroupTransparency = 1,
		Parent = overlay,
	})
	Ui.corner(announceFrame, 22)
	Ui.stroke(announceFrame, Theme.gold, 0.5, 1.5)
	announceScale = Instance.new('UIScale')
	announceScale.Parent = announceFrame
	announceLabel = Ui.label(announceFrame, {
		text = '',
		size = UDim2.new(1, -24, 1, 0),
		position = UDim2.fromOffset(12, 0),
		textSize = Theme.text.body,
		font = Theme.fontBold,
		color = Theme.white,
		alignX = Enum.TextXAlignment.Center,
		wrapped = true,
	})
	announceLabel.TextWrapped = true

	toastHolder = Ui.new('Frame', {
		Name = 'Toasts',
		Size = UDim2.fromOffset(340, 0),
		Position = UDim2.new(0.5, 0, 0, 58),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = overlay,
	})
	local layout = Instance.new('UIListLayout')
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.Parent = toastHolder
end

function Hud.layout()
	if not gui then
		return
	end
	local size = gui.AbsoluteSize
	local w, h = size.X, size.Y
	if w <= 0 or h <= 0 then
		return
	end
	compact = h < 480 or w < 800
	verticalNav = w >= 980 and h >= 540
	local scale = math.clamp(math.min(w / 860, h / 520), 0.7, 1.05) * Client.uiScale()
	hudScale = scale

	walletScale.Scale = scale
	topRightScale.Scale = scale
	wallet.Position = UDim2.fromOffset(8, 8)
	topRight.AnchorPoint = Vector2.new(1, 0)
	topRight.Position = UDim2.new(1, -8, 0, 8)

	local walletH = 44 * scale

	navScale.Scale = scale
	local navIconSize = if compact then 26 else 30
	for _, item in NAV_ITEMS do
		local entry = navButtons[item.key]
		local button = entry.button
		local bw = if verticalNav then 82 else 80
		local bh = if verticalNav then 74 else 74
		button.Size = UDim2.fromOffset(bw, bh)
		entry.icon:ClearAllChildren()
		Ui.icon(entry.icon, item.kind, navIconSize, Theme.white)
		entry.icon.Size = UDim2.fromOffset(navIconSize + 4, navIconSize + 4)
		entry.icon.Position = UDim2.fromScale(0.5, 0.36)
		entry.label.TextSize = if compact then 11 else 14
		entry.label.Position = UDim2.new(0.5, 0, 1, -5)
	end
	if verticalNav then
		nav.Size = UDim2.fromOffset(82, 74 * #NAV_ITEMS + 6 * (#NAV_ITEMS - 1))
		nav.Position = UDim2.fromOffset(10, math.floor(8 + walletH + 14))
		for index, item in NAV_ITEMS do
			local entry = navButtons[item.key]
			entry.button.Position = UDim2.fromOffset(0, (index - 1) * 80)
		end
	else
		nav.Size = UDim2.fromOffset(80 * #NAV_ITEMS + 4 * (#NAV_ITEMS - 1), 74)
		nav.Position = UDim2.fromOffset(8, math.floor(8 + walletH + 8))
		for index, item in NAV_ITEMS do
			local entry = navButtons[item.key]
			entry.button.Position = UDim2.fromOffset((index - 1) * 84, 0)
		end
	end

	launchScale.Scale = scale
	launchHolder.AnchorPoint = Vector2.new(0.5, 1)
	launchHolder.Position = UDim2.new(0.5, 0, 1, -10)

	local bannerTop = if verticalNav then 8 else math.floor(8 + walletH + 8 + 74 * scale + 8)
	eventFrame.Position = UDim2.new(0.5, 0, 0, bannerTop)
	eventFrame.AnchorPoint = Vector2.new(0.5, 0)
	eventFrame.Size = UDim2.fromOffset(math.clamp(w - 300, 260, 380), 40)
	bannerTopY = bannerTop
	boostFrame.AnchorPoint = Vector2.new(0.5, 0)
	boostFrame.Position = UDim2.new(0.5, 0, 0, bannerTop)
	boostFrame.Size = UDim2.fromOffset(math.clamp(w - 300, 260, 380), 36)

	announceFrame.Size = UDim2.fromOffset(math.clamp(w - 40, 220, 380), 44)
	toastHolder.Size = UDim2.fromOffset(math.clamp(w - 40, 240, 360), 0)
	if overlay then
		toastHolder.Position = UDim2.new(0.5, 0, 0, if compact then 54 else 60)
	end
end

function Hud.build()
	local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
	gui = Instance.new('ScreenGui')
	gui.Name = 'ContraptionGui'
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local root = Ui.new('Frame', { Name = 'Root', Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = gui })
	buildWallet(root)
	buildTopRight(root)
	buildNav(root)
	buildLaunch(root)
	buildEvent(root)
	buildOverlay(playerGui)

	gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(Hud.layout)
	Hud.layout()
	Client.onUpdate(Hud.refresh)
end

function Hud.setModal(open: boolean)
	if gui then
		gui.Enabled = not open
	end
end

function Hud.isModal(): boolean
	return gui ~= nil and not gui.Enabled
end

function Hud.anchor(name: string): Vector2?
	local target = anchorTargets[name]
	if not target or not gui or not gui.Enabled or not target.Visible then
		return nil
	end
	return target.AbsolutePosition + target.AbsoluteSize / 2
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
	elseif kind == 'gold' then
		color = Theme.gold
	end
	local card = Ui.new('CanvasGroup', {
		Name = 'Toast',
		Size = UDim2.fromOffset(toastHolder.AbsoluteSize.X, 34),
		BackgroundColor3 = Theme.glass,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		GroupTransparency = 1,
		Parent = toastHolder,
	})
	Ui.corner(card, 17)
	Ui.stroke(card, color, 0.55, 1.5)
	local bar = Ui.new('Frame', {
		Size = UDim2.fromOffset(4, 20),
		Position = UDim2.fromOffset(10, 7),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		Parent = card,
	})
	Ui.corner(bar, 2)
	Ui.label(card, {
		text = text,
		position = UDim2.fromOffset(22, 0),
		size = UDim2.new(1, -32, 1, 0),
		textSize = Theme.text.small,
		font = Theme.fontBold,
		color = Theme.white,
	})
	TweenService:Create(card, TweenInfo.new(Theme.motion.base), { GroupTransparency = 0 }):Play()
	task.delay(3, function()
		if card.Parent then
			TweenService:Create(card, TweenInfo.new(Theme.motion.base), { GroupTransparency = 1 }):Play()
			task.wait(Theme.motion.base + 0.05)
			card:Destroy()
		end
	end)
end

function Hud.announce(text: string, rarity: string?)
	if not announceFrame then
		return
	end
	announceToken += 1
	local token = announceToken
	local color = Theme.gold
	if rarity then
		local def = Rarities.defs[rarity]
		if def then
			color = def.glow
		end
	end
	announceLabel.Text = text
	announceLabel.TextColor3 = color
	for _, child in announceFrame:GetChildren() do
		if child:IsA('UIStroke') then
			child.Color = color
		end
	end
	announceFrame.Visible = true
	announceScale.Scale = 0.9
	announceFrame.GroupTransparency = 1
	TweenService:Create(announceFrame, TweenInfo.new(Theme.motion.base, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
	TweenService:Create(announceScale, TweenInfo.new(Theme.motion.slow, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(4.4, function()
		if token == announceToken and announceFrame then
			TweenService:Create(announceFrame, TweenInfo.new(Theme.motion.base), { GroupTransparency = 1 }):Play()
			task.wait(Theme.motion.base + 0.05)
			if token == announceToken and announceFrame then
				announceFrame.Visible = false
			end
		end
	end)
end

function Hud.refresh()
	local state = Client.state
	if not state or not gui then
		return
	end
	coinsTarget = state.coins
	if coinsTarget > lastCoinsTarget and lastCoinsTarget > 0 then
		coinPunch = 1
	end
	lastCoinsTarget = coinsTarget
	luckLabel.Text = Format.luck(Client.luck())
	gearsLabel.Text = Format.num(state.gears or 0)
	petsLabel.Text = tostring(Formula.penUsed(state)) .. '/' .. tostring(Formula.penCapacity(state))

	local event = Client.event
	if event and event.active then
		eventFrame.Visible = true
		eventLabel.Text = event.name .. ': ' .. (event.desc or '')
	else
		eventFrame.Visible = false
	end

	local tier = state.launcher and Launchers.tiers[state.launcher.tier]
	if tier then
		tierPill.Text = tier.name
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
	if coinPunch > 0 then
		coinPunch = math.max(0, coinPunch - dt * 3.2)
	end
	walletScale.Scale = hudScale * (1 + coinPunch * coinPunch * 0.09)
	coinsLabel.TextColor3 = if coinPunch > 0.35 then Theme.gold else Theme.white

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
		launchButton.BackgroundTransparency = if ready then 0 else 0.35
		launchButton.TextTransparency = if ready then 0 else 0.25
	end
	if tierPill and Client.state then
		local tier = Launchers.tiers[Client.state.launcher.tier]
		local text = if Client.queued then 'Launch queued' else if tier then tier.name else ''
		if tierPill.Text ~= text then
			tierPill.Text = text
		end
	end
	if Client.queued and remaining <= 0 then
		Client.queued = false
		if Client.requestLaunch then
			Client.requestLaunch()
		end
	end
	local event = Client.event
	local eventOn = event ~= nil and event.active == true and eventFrame.Visible
	if eventOn then
		local left = math.max(0, (event.endsAt or 0) - os.time())
		eventTimer.Text = Format.time(left)
	end
	local parts: { string } = {}
	local state = Client.state
	local weather = Client.weather
	if weather and weather.name then
		table.insert(parts, weather.name .. ' x' .. string.format('%.2f', weather.luck or 1) .. ' luck')
	end
	if state then
		local combo = state.stats and state.stats.combo or 0
		if combo > 0 then
			table.insert(parts, 'Combo x' .. tostring(combo))
		end
		local gEnd = state.flags and state.flags.gauntletEnd or 0
		if gEnd > os.time() then
			table.insert(parts, 'GAUNTLET ' .. Format.time(gEnd - os.time()))
		end
	end
	if state and state.boosts then
		local nowT = os.time()
		local boosts = state.boosts
		if (boosts.goldenUntil or 0) > nowT then
			table.insert(parts, 'Golden x3 ' .. Format.time(boosts.goldenUntil - nowT))
		end
		if (boosts.coinsUntil or 0) > nowT then
			table.insert(parts, '2x Coins ' .. Format.time(boosts.coinsUntil - nowT))
		end
		if (boosts.luckUntil or 0) > nowT then
			table.insert(parts, '2x Luck ' .. Format.time(boosts.luckUntil - nowT))
		end
	end
	if boostFrame then
		local text = table.concat(parts, '  |  ')
		if text ~= '' then
			boostFrame.Visible = true
			if boostLabel.Text ~= text then
				boostLabel.Text = text
			end
			boostFrame.Position = UDim2.new(0.5, 0, 0, bannerTopY + (if eventOn then 46 else 0))
		else
			boostFrame.Visible = false
		end
	end
end

return Hud
