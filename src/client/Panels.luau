--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local MarketplaceService = game:GetService('MarketplaceService')
local TweenService = game:GetService('TweenService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))
local Format = require(Shared:WaitForChild('Format'))
local Formula = require(Shared:WaitForChild('Formula'))
local Launchers = require(Config:WaitForChild('Launchers'))
local Parts = require(Config:WaitForChild('Parts'))
local Pets = require(Config:WaitForChild('Pets'))
local Rarities = require(Config:WaitForChild('Rarities'))
local ShopCfg = require(Config:WaitForChild('Shop'))
local LiveCfg = require(Config:WaitForChild('Live'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)

local Remotes: any = ReplicatedStorage:WaitForChild('Remotes')

local Panels = {}

local gui: ScreenGui
local scrim: TextButton
local sheet: CanvasGroup
local badge: Frame
local badgeIcon: Frame
local titleLabel: TextLabel
local scroll: ScrollingFrame
local content: Frame

local currentName = ''
local currentRefresh: { () -> () } = {}
local rowIndex = 0
local panelTab: { [string]: string } = {}
local buildSelectedPad = 1
local buildMoveFrom: number? = nil
local sheetWidth = 480
local builtWidth = 0
local animToken = 0
local slideTween: Tween? = nil

local PANEL_META: { [string]: { title: string, kind: string, color: Color3 } } = {
	shop = { title = 'Shop', kind = 'shop', color = Theme.sky },
	build = { title = 'Build', kind = 'build', color = Theme.gold },
	pets = { title = 'Pet Index', kind = 'pets', color = Theme.green },
	odds = { title = 'Odds', kind = 'odds', color = Theme.danger },
	rewards = { title = 'Rewards', kind = 'gift', color = Theme.gold },
	settings = { title = 'Settings', kind = 'gear', color = Theme.softInk },
	visit = { title = 'Sky Board', kind = 'trophy', color = Theme.sky },
}

local function contrastText(color: Color3): Color3
	if color.R * 0.3 + color.G * 0.6 + color.B * 0.1 > 0.6 then
		return Theme.onAccent
	end
	return Theme.white
end

local show: (string) -> ()

local function bodyWidth(): number
	return math.max(200, sheetWidth - 30)
end

local function onRefresh(fn: () -> ())
	table.insert(currentRefresh, fn)
end

local function runRefresh()
	for _, fn in currentRefresh do
		local ok, err = pcall(fn)
		if not ok then
			warn('[Panels] refresh failed: ' .. tostring(err))
		end
	end
end

local function addRow(child: Instance): Instance
	rowIndex += 1
	(child :: any).LayoutOrder = rowIndex
	child.Parent = content
	return child
end

local function card(height: number): Frame
	local row = Ui.new('Frame', {
		Name = 'Row',
		Size = UDim2.new(1, 0, 0, height),
		BackgroundColor3 = Theme.paperAlt,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	})
	Ui.corner(row, Theme.radius.row)
	Ui.stroke(row, Theme.line, 0.35, 1)
	return row
end

local function section(text: string)
	addRow(Ui.label(content, {
		text = string.upper(text),
		size = UDim2.new(1, 0, 0, 20),
		position = UDim2.fromOffset(4, 6),
		textSize = 11,
		font = Theme.fontBold,
		color = Theme.softInk,
	}))
end

local function tabs(names: { string }, active: string, onSelect: (string) -> ())
	local holder = Ui.new('Frame', { Name = 'Tabs', Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Theme.paperAlt, BorderSizePixel = 0 })
	Ui.corner(holder, 13)
	Ui.padding(holder, 3)
	for i, name in names do
		local isActive = name == active
		Ui.button(holder, {
			text = name,
			size = UDim2.new(1 / #names, -4, 1, 0),
			position = UDim2.new((i - 1) / #names, 2, 0, 0),
			color = if isActive then Theme.sky else Theme.paperAlt,
			textColor = if isActive then Theme.onAccent else Theme.softInk,
			corner = 10,
			stroke = false,
			textSize = 14,
			font = Theme.fontDisplay,
			onClick = function()
				onSelect(name)
			end,
		})
	end
	addRow(holder)
end

local function buyPass(pass: any)
	if pass.gamePassId and pass.gamePassId > 0 then
		MarketplaceService:PromptGamePassPurchase(Client.player, pass.gamePassId)
	else
		Hud.toast('Not on sale yet: pass id missing', 'warn')
	end
end

local function buyProduct(product: any)
	if product.productId and product.productId > 0 then
		MarketplaceService:PromptProductPurchase(Client.player, product.productId)
	else
		Hud.toast('Not on sale yet: product id missing', 'warn')
	end
end

local function passRow(pass: any)
	local row = card(64)
	Ui.label(row, { text = pass.name, position = UDim2.fromOffset(14, 9), size = UDim2.new(1, -124, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	Ui.label(row, { text = pass.desc, position = UDim2.fromOffset(14, 29), size = UDim2.new(1, -128, 0, 30), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local button = Ui.button(row, {
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.green,
		textSize = Theme.text.small,
		onClick = function()
			buyPass(pass)
		end,
	})
	onRefresh(function()
		local state = Client.state
		local owned = state and state.passes and state.passes[pass.id]
		if owned then
			button.Text = 'OWNED'
			Ui.setButtonEnabled(button, false)
		else
			button.Text = 'R$ ' .. tostring(pass.price)
			Ui.setButtonEnabled(button, true)
		end
	end)
	addRow(row)
end

local function productRow(product: any)
	local row = card(64)
	Ui.label(row, { text = product.name, position = UDim2.fromOffset(14, 9), size = UDim2.new(1, -124, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	Ui.label(row, { text = product.desc or '', position = UDim2.fromOffset(14, 29), size = UDim2.new(1, -128, 0, 30), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	Ui.button(row, {
		text = 'R$ ' .. tostring(product.price),
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.gold,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			buyProduct(product)
		end,
	})
	addRow(row)
end

local function codeRow()
	local row = card(52)
	local box = Ui.new('TextBox', {
		Name = 'CodeBox',
		Size = UDim2.new(1, -116, 1, -12),
		Position = UDim2.fromOffset(10, 6),
		BackgroundColor3 = Theme.paperAlt,
		BackgroundTransparency = 0,
		Text = '',
		PlaceholderText = 'Enter code',
		PlaceholderColor3 = Theme.softInk,
		TextColor3 = Theme.ink,
		TextSize = Theme.text.body,
		Font = Theme.fontBold,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		Parent = row,
	})
	Ui.corner(box, 12)
	Ui.padding(box, 0, 10, 0, 10)
	Ui.button(row, {
		text = 'Redeem',
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.gold,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			local text = box.Text
			if text and #text > 0 then
				Remotes.ClaimRequest:FireServer('code:' .. text)
				box.Text = ''
			end
		end,
	})
	addRow(row)
end

local shopGroups: { [string]: any } = {
	Luck = { passes = { 'starter', 'luckx2' }, products = { 'boost_luck', 'ticket' } },
	Machines = { passes = { 'autolaunch', 'gearx2', 'luckyball', 'skin_neon', 'skin_aurora' }, products = {} },
	Coins = { passes = { 'coinx2' }, products = { 'coins_small', 'coins_med', 'coins_big', 'boost_coins' } },
	VIP = { passes = { 'vip', 'eternal' }, products = { 'bundle_starter', 'bundle_sky' } },
}

local function buildShop()
	local tab = panelTab.shop or 'Luck'
	tabs({ 'Luck', 'Machines', 'Coins', 'VIP' }, tab, function(name)
		panelTab.shop = name
		show('shop')
	end)
	local group = shopGroups[tab]
	if group then
		for _, passId in group.passes do
			local pass = ShopCfg.passById[passId]
			if pass then
				passRow(pass)
			end
		end
		for _, productId in group.products do
			local product = ShopCfg.productById[productId]
			if product then
				productRow(product)
			end
		end
	end
	section('Code')
	codeRow()
end

local function buildPartsTab()
	local padRow = card(58)
	local padButtons: { [number]: TextButton } = {}
	local padGap = 6
	local padW = math.floor((bodyWidth() - 20 - padGap * 7) / 8)
	for pad = 1, 8 do
		local btn = Ui.button(padRow, {
			text = tostring(pad),
			size = UDim2.fromOffset(padW, 40),
			position = UDim2.fromOffset(10 + (pad - 1) * (padW + padGap), 9),
			color = Theme.paperAlt,
			textColor = Theme.softInk,
			corner = 12,
			stroke = true,
			strokeColor = Theme.line,
			strokeTransparency = 0.2,
			textSize = Theme.text.body,
			onClick = function()
				if buildMoveFrom then
					local from = buildMoveFrom
					buildMoveFrom = nil
					if pad ~= from then
						Remotes.PartRequest:FireServer({ action = 'move', fromPad = from, padId = pad })
					end
				end
				buildSelectedPad = pad
				show('build')
			end,
		})
		padButtons[pad] = btn
	end
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local byPad: { [number]: any } = {}
		for _, part in state.parts do
			byPad[part.pad] = part
		end
		for pad, btn in padButtons do
			local part = byPad[pad]
			if pad == buildSelectedPad then
				Ui.setButtonColor(btn, Theme.gold)
				btn.TextColor3 = Theme.onAccent
			elseif part then
				local def = Parts.byId[part.id]
				local color = if def then def.color else Theme.green
				Ui.setButtonColor(btn, color)
				btn.TextColor3 = contrastText(color)
			else
				Ui.setButtonColor(btn, Theme.paperAlt)
				btn.TextColor3 = Theme.softInk
			end
		end
	end)
	addRow(padRow)

	local info = card(104)
	local title = Ui.label(info, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	local sub = Ui.label(info, { text = '', position = UDim2.fromOffset(14, 32), size = UDim2.new(1, -28, 0, 18), textSize = Theme.text.tiny, color = Theme.softInk })
	local upgradeButton = Ui.button(info, {
		text = 'Upgrade',
		size = UDim2.fromOffset(104, 36),
		position = UDim2.fromOffset(12, 58),
		color = Theme.green,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.PartRequest:FireServer({ action = 'upgrade', padId = buildSelectedPad })
		end,
	})
	local moveButton = Ui.button(info, {
		text = 'Move',
		size = UDim2.fromOffset(76, 36),
		position = UDim2.fromOffset(124, 58),
		color = Theme.sky,
		textSize = Theme.text.small,
		onClick = function()
			if buildMoveFrom == buildSelectedPad then
				buildMoveFrom = nil
			else
				buildMoveFrom = buildSelectedPad
				Hud.toast('Tap an empty pad to move it')
			end
			runRefresh()
		end,
	})
	local sellButton = Ui.button(info, {
		text = 'Sell',
		size = UDim2.fromOffset(76, 36),
		position = UDim2.fromOffset(208, 58),
		color = Theme.danger,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.PartRequest:FireServer({ action = 'sell', padId = buildSelectedPad })
			buildMoveFrom = nil
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local part = nil
		for _, entry in state.parts do
			if entry.pad == buildSelectedPad then
				part = entry
			end
		end
		if part then
			local def = Parts.byId[part.id]
			local cost = Formula.partCost(part.id, part.level + 1)
			title.Text = 'Pad ' .. tostring(buildSelectedPad) .. ' - ' .. (def and def.name or part.id) .. ' Lv ' .. tostring(part.level)
			sub.Text = if cost then 'Next level: ' .. Format.num(cost) .. ' coins' else 'Maxed out. Sell: ' .. Format.num(Formula.partSellValue(part.id, part.level))
			upgradeButton.Text = if cost then ('Upgrade ' .. Format.num(cost)) else 'MAX'
			Ui.setButtonEnabled(upgradeButton, cost ~= nil and state.coins >= cost)
			Ui.setButtonEnabled(moveButton, true)
			Ui.setButtonEnabled(sellButton, true)
		else
			title.Text = 'Pad ' .. tostring(buildSelectedPad) .. ' - empty'
			sub.Text = 'Pick a part below to place it here.'
			upgradeButton.Text = 'Upgrade'
			Ui.setButtonEnabled(upgradeButton, false)
			Ui.setButtonEnabled(moveButton, false)
			Ui.setButtonEnabled(sellButton, false)
		end
		if buildMoveFrom == buildSelectedPad then
			Ui.setButtonColor(moveButton, Theme.gold)
			moveButton.TextColor3 = Theme.onAccent
			moveButton.Text = 'Cancel'
		else
			Ui.setButtonColor(moveButton, Theme.sky)
			moveButton.TextColor3 = Theme.onAccent
			moveButton.Text = 'Move'
		end
	end)
	addRow(info)
	section('Parts')
	for _, def in Parts.list do
		local row = card(68)
		Ui.label(row, { text = def.name, position = UDim2.fromOffset(14, 9), size = UDim2.new(1, -128, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		Ui.label(row, { text = def.desc, position = UDim2.fromOffset(14, 29), size = UDim2.new(1, -130, 0, 16), textSize = Theme.text.tiny, color = Theme.softInk })
		Ui.label(row, { text = '+' .. tostring(math.floor(def.luck * 1000) / 10) .. '% luck per level', position = UDim2.fromOffset(14, 46), size = UDim2.new(1, -130, 0, 14), textSize = 10, font = Theme.fontBold, color = if def.color then def.color:Lerp(Theme.white, 0.2) else Theme.green })
		local button = Ui.button(row, {
			text = Format.num(def.cost),
			size = UDim2.fromOffset(98, 36),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = def.color,
			textColor = contrastText(def.color),
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PartRequest:FireServer({ action = 'place', partId = def.id, padId = buildSelectedPad })
			end,
		})
		onRefresh(function()
			local state = Client.state
			if not state then
				return
			end
			local taken = false
			for _, entry in state.parts do
				if entry.pad == buildSelectedPad then
					taken = true
				end
			end
			if taken then
				button.Text = 'Pad taken'
				Ui.setButtonEnabled(button, false)
			else
				button.Text = Format.num(def.cost)
				Ui.setButtonEnabled(button, state.coins >= def.cost)
			end
		end)
		addRow(row)
	end
end

local function buildLauncherTab()
	local top = card(100)
	local title = Ui.label(top, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.title, font = Theme.fontBold, color = Theme.ink })
	local stats = Ui.label(top, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -28, 0, 18), textSize = Theme.text.tiny, color = Theme.softInk })
	local tierButton = Ui.button(top, {
		size = UDim2.fromOffset(200, 36),
		position = UDim2.fromOffset(12, 56),
		color = Theme.gold,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.UpgradeRequest:FireServer('tier')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local tier = Launchers.tiers[state.launcher.tier] or Launchers.tiers[1]
		local nextTier = Launchers.tiers[state.launcher.tier + 1]
		title.Text = tier.name
		stats.Text = string.format('Luck %.2fx  |  Cooldown %.2fs  |  Value x%.2f', Formula.launcherLuck(state.launcher), Formula.cooldown(state.launcher), Formula.valueMult(state.launcher))
		if nextTier then
			tierButton.Text = 'Buy ' .. nextTier.name .. ' - ' .. Format.num(nextTier.cost)
			Ui.setButtonEnabled(tierButton, state.coins >= nextTier.cost)
		else
			tierButton.Text = 'All launchers owned'
			Ui.setButtonEnabled(tierButton, false)
		end
	end)
	addRow(top)

	local statNames: { [string]: string } = { luck = 'Luck', speed = 'Speed', value = 'Value' }
	local statColors: { [string]: Color3 } = { luck = Theme.sky, speed = Theme.violet, value = Theme.green }
	for _, stat in { 'luck', 'speed', 'value' } do
		local row = card(58)
		local nameLabel = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -140, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = '',
			size = UDim2.fromOffset(110, 36),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = statColors[stat],
			textColor = contrastText(statColors[stat]),
			textSize = Theme.text.small,
			onClick = function()
				Remotes.UpgradeRequest:FireServer(stat)
			end,
		})
		onRefresh(function()
			local state = Client.state
			if not state then
				return
			end
			local level = state.launcher[stat .. 'Lvl']
			nameLabel.Text = statNames[stat] .. '  Lv ' .. tostring(level)
			local cost = Formula.upgradeCost(stat, level)
			if cost then
				button.Text = Format.num(cost)
				Ui.setButtonEnabled(button, state.coins >= cost)
			else
				button.Text = 'MAX'
				Ui.setButtonEnabled(button, false)
			end
		end)
		addRow(row)
	end

	local penRow = card(58)
	local penLabel = Ui.label(penRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -140, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	local penButton = Ui.button(penRow, {
		text = '',
		size = UDim2.fromOffset(110, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.orange,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.UpgradeRequest:FireServer('pen')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local level = state.penLvl or 1
		penLabel.Text = 'Pen  ' .. tostring(Formula.penCapacity(state)) .. ' pets'
		local cost = Formula.upgradeCost('pen', level)
		if cost then
			penButton.Text = Format.num(cost)
			Ui.setButtonEnabled(penButton, state.coins >= cost)
		else
			penButton.Text = 'MAX'
			Ui.setButtonEnabled(penButton, false)
		end
	end)
	addRow(penRow)

	local ocRow = card(112)
	Ui.label(ocRow, { text = 'Overclock', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.title, font = Theme.fontBold, color = Theme.ink })
	local ocSub = Ui.label(ocRow, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -28, 0, 32), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local ocButton = Ui.button(ocRow, {
		text = 'OVERCLOCK',
		size = UDim2.fromOffset(190, 36),
		position = UDim2.fromOffset(12, 68),
		color = Theme.violet,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.OverclockRequest:FireServer()
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local gears = Formula.overclockGears(state)
		local ready = Formula.overclockReady(state)
		local level = Formula.launcherLevel(state.launcher)
		ocSub.Text = string.format('Turns %d pets into %d Gears. New Luck: %.2fx. Each Gear is +1%% Luck forever.', #state.pets, gears, Formula.overclockNewLuck(state, Client.env))
		if ready then
			Ui.setButtonEnabled(ocButton, true)
			ocButton.Text = 'OVERCLOCK +' .. Format.num(gears) .. ' Gears'
		else
			Ui.setButtonEnabled(ocButton, false)
			ocButton.Text = 'Needs launcher lvl 10 (' .. tostring(level) .. ')'
		end
	end)
	addRow(ocRow)
end

local function buildBuild()
	local tab = panelTab.build or 'Parts'
	tabs({ 'Parts', 'Launcher' }, tab, function(name)
		panelTab.build = name
		buildMoveFrom = nil
		show('build')
	end)
	if tab == 'Parts' then
		buildPartsTab()
	else
		buildLauncherTab()
	end
end

local function petCard(pet: any, cellW: number): Frame
	local frame = Ui.new('Frame', {
		Name = pet.id,
		BackgroundColor3 = Theme.paperAlt,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
	})
	Ui.corner(frame, 12)
	Ui.stroke(frame, Theme.line, 0.3, 1)
	local rarityDef = Rarities.defs[pet.rarity]
	local count = Ui.label(frame, { text = '', size = UDim2.fromOffset(cellW - 12, 14), position = UDim2.new(1, -6, 0, 4), anchor = Vector2.new(1, 0), textSize = 10, font = Theme.fontBold, color = Theme.white, alignX = Enum.TextXAlignment.Right, z = 3 })
	local mutDot = Ui.new('Frame', { Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = Theme.gold, BorderSizePixel = 0, Visible = false, ZIndex = 3, Parent = frame })
	Ui.corner(mutDot, 99)
	local caption = Ui.label(frame, { text = pet.name, size = UDim2.new(1, -8, 0, 26), position = UDim2.new(0.5, 0, 1, -4), anchor = Vector2.new(0.5, 1), textSize = 10, font = Theme.fontBold, color = Theme.inkSoft, alignX = Enum.TextXAlignment.Center, wrapped = true, z = 3 })
	onRefresh(function()
		local state = Client.state
		local caught = state and state.index[pet.id]
		if caught then
			frame.BackgroundColor3 = rarityDef.color
			caption.Text = pet.name
			caption.TextColor3 = contrastText(rarityDef.color)
			count.Text = if (caught.count or 0) > 1 then 'x' .. tostring(caught.count) else ''
			mutDot.Visible = caught.mutated == true
		else
			frame.BackgroundColor3 = Theme.paperAlt
			caption.Text = '???'
			caption.TextColor3 = Theme.softInk
			count.Text = ''
			mutDot.Visible = false
		end
	end)
	return frame
end

local function buildPets()
	local tab = panelTab.pets or 'Collection'
	tabs({ 'Collection', 'Leaders' }, tab, function(name)
		panelTab.pets = name
		show('pets')
	end)
	if tab == 'Leaders' then
		local sections = { { key = 'luck', title = 'Luckiest Contraption' }, { key = 'rarest', title = 'Rarest Pet' }, { key = 'pets', title = 'Top Collectors' }, { key = 'overclocks', title = 'Top Overclockers' } }
		for _, sec in sections do
			section(sec.title)
			local rows: { TextLabel } = {}
			for i = 1, 5 do
				local row = card(34)
				local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -28, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
				rows[i] = label
				addRow(row)
			end
			onRefresh(function()
				local board = Client.leaderboard
				local list = board and board[sec.key] or {}
				for i = 1, 5 do
					local entry = list[i]
					if entry then
						rows[i].Text = tostring(i) .. '. ' .. entry.name .. '  -  ' .. (entry.label or '')
					else
						rows[i].Text = tostring(i) .. '.  -'
					end
				end
			end)
		end
		return
	end

	section('Show pedestals pick the 3 rarest pets you own')
	local gap = 6
	local cellW = 64
	local cellH = 78
	local cols = math.clamp(math.floor((bodyWidth() - 12 + gap) / (cellW + gap)), 3, 8)
	local rowsCount = math.ceil(#Pets.all / cols)
	local grid = Ui.new('Frame', { Name = 'Grid', Size = UDim2.new(1, -6, 0, rowsCount * (cellH + gap)), BackgroundTransparency = 1 })
	local layout = Instance.new('UIGridLayout')
	layout.CellSize = UDim2.fromOffset(cellW, cellH)
	layout.CellPadding = UDim2.fromOffset(gap, gap)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.FillDirectionMaxCells = cols
	layout.Parent = grid
	for index, pet in Pets.all do
		local petFrame = petCard(pet, cellW)
		petFrame.LayoutOrder = index
		petFrame.Parent = grid
	end
	addRow(grid)
end

local function buildOdds()
	addRow(Ui.label(content, { text = '', name = 'OddsNote', size = UDim2.new(1, 0, 0, 34), position = UDim2.fromOffset(4, 4), textSize = Theme.text.tiny, font = Theme.fontBold, color = Theme.softInk, wrapped = true }))
	local note = content:FindFirstChild('OddsNote') :: TextLabel
	for _, rarity in Rarities.order do
		local def = Rarities.defs[rarity]
		local row = card(44)
		Ui.label(row, { text = rarity, position = UDim2.fromOffset(14, 0), size = UDim2.fromOffset(84, 44), textSize = Theme.text.small, font = Theme.fontBold, color = def.color })
		local barBg = Ui.new('Frame', { Size = UDim2.new(1, -190, 0, 12), Position = UDim2.new(0, 102, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Theme.paperAlt, BorderSizePixel = 0, Parent = row })
		Ui.corner(barBg, 6)
		local fill = Ui.new('Frame', { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = def.color, BorderSizePixel = 0, Parent = barBg })
		Ui.corner(fill, 6)
		local pct = Ui.label(row, { text = '', position = UDim2.new(1, -76, 0, 0), size = UDim2.fromOffset(64, 44), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, alignX = Enum.TextXAlignment.Right })
		onRefresh(function()
			local state = Client.state
			local forced = state ~= nil and state.stats.pity >= LiveCfg.pityThreshold
			local odds = Formula.odds(Client.luck(), forced)
			local p = odds[rarity] or 0
			TweenService:Create(fill, TweenInfo.new(Theme.motion.slow, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(p, 0, 1, 0) }):Play()
			pct.Text = Format.percent(p)
			if forced then
				note.Text = 'Pity active: the next launch is Epic or better.'
			else
				note.Text = string.format('Luck %s. Pity %d / %d.', Format.luck(Client.luck()), state and state.stats.pity or 0, LiveCfg.pityThreshold)
			end
		end)
		addRow(row)
	end
end

local function buildRewards()
	section('Daily Reward')
	local dailyRow = card(78)
	local dailyInfo = Ui.label(dailyRow, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -122, 0, 58), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	Ui.button(dailyRow, {
		text = 'Claim',
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.green,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.ClaimRequest:FireServer('daily')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local today = os.date('!%Y-%m-%d')
		local claimed = state.flags.lastDaily == today
		local streak = state.flags.streak or 0
		local day = if claimed then ((math.max(streak, 1) - 1) % 7) + 1 else ((streak % 7) + 1)
		local reward = LiveCfg.daily[day]
		dailyInfo.Text = string.format('Day %d: %s  (streak %d)%s', day, reward and reward.label or '', streak, if claimed then '  -  claimed today' else '')
	end)
	addRow(dailyRow)

	section('Daily Quests')
	local questItems: { TextLabel } = {}
	local questButtons: { TextButton } = {}
	for i = 1, 3 do
		local row = card(52)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(88, 34),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				local item = Client.state and Client.state.flags.quests and Client.state.flags.quests.items[i]
				if item then
					Remotes.ClaimRequest:FireServer('quest:' .. item.id)
				end
			end,
		})
		questItems[i] = label
		questButtons[i] = button
		addRow(row)
	end
	onRefresh(function()
		local state = Client.state
		local quests = state and state.flags.quests
		for i = 1, 3 do
			local item = quests and quests.items[i]
			if item then
				local def = LiveCfg.questById[item.id]
				questItems[i].Text = string.format('%s  %d/%d  (+%s)', def and def.name or item.id, item.progress, def and def.goal or 0, Format.num(def and def.coins or 0))
				questButtons[i].Text = if item.claimed then 'DONE' else 'Claim'
				Ui.setButtonEnabled(questButtons[i], not item.claimed and item.progress >= (def and def.goal or 0))
			else
				questItems[i].Text = '-'
				Ui.setButtonEnabled(questButtons[i], false)
			end
		end
	end)

	section('Lucky Ball')
	local luckyRow = card(64)
	local luckyInfo = Ui.label(luckyRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	Ui.button(luckyRow, {
		text = 'Arm',
		size = UDim2.fromOffset(88, 34),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.sky,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.ClaimRequest:FireServer('lucky')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local cap = Formula.luckyCap(state)
		local armed = state.flags.luckyReady == true
		luckyInfo.Text = string.format('Lucky Balls: %d / %d  |  next launch x%d Luck%s', state.luckyBalls, cap, LiveCfg.pityLuckyMult, if armed then '  (ARMED)' else '')
	end)
	addRow(luckyRow)

	section('Playtime Gifts')
	for _, gift in LiveCfg.playtime do
		local row = card(48)
		Ui.label(row, { text = tostring(gift.minutes) .. ' min  -  ' .. gift.label, position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(88, 34),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.green,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.ClaimRequest:FireServer('playtime:' .. tostring(gift.minutes))
			end,
		})
		onRefresh(function()
			local state = Client.state
			local claimed = state ~= nil and state.flags.playtime ~= nil and state.flags.playtime[tostring(gift.minutes)] == true
			if claimed then
				button.Text = 'DONE'
				Ui.setButtonEnabled(button, false)
			else
				button.Text = 'Claim'
				Ui.setButtonEnabled(button, true)
			end
		end)
		addRow(row)
	end
end

local settingsDefs = {
	{ key = 'reduceMotion', label = 'Reduce Motion' },
	{ key = 'music', label = 'Music' },
	{ key = 'sound', label = 'Sound' },
	{ key = 'lowFx', label = 'Low Effects' },
	{ key = 'shake', label = 'Camera Shake' },
}

local function buildSettings()
	for _, def in settingsDefs do
		local row = card(54)
		Ui.label(row, { text = def.label, position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -100, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		local toggle = Ui.button(row, {
			text = '',
			size = UDim2.fromOffset(58, 32),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.softInk,
			corner = 16,
			stroke = false,
			onClick = function()
				local state = Client.state
				if not state then
					return
				end
				local value = not state.settings[def.key]
				Remotes.SettingsRequest:FireServer(def.key, value)
			end,
		})
		local knob = Ui.new('Frame', { Name = 'Knob', Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(4, 4), BackgroundColor3 = Theme.white, BorderSizePixel = 0, Parent = toggle })
		Ui.corner(knob, 12)
		onRefresh(function()
			local state = Client.state
			local on = state ~= nil and state.settings[def.key] == true
			Ui.setButtonColor(toggle, if on then Theme.green else Theme.paperAlt)
			knob.Position = if on then UDim2.fromOffset(30, 4) else UDim2.fromOffset(4, 4)
		end)
		addRow(row)
	end
	section('How it works')
	local tips = {
		'Luck makes Rare or better pets much more likely.',
		'Every part adds Luck. Fill all 8 pads for a +25% bonus.',
		'Once your launcher is level 10 you can Overclock: pets turn into Gears and every Gear is +1% Luck forever.',
		'Daily reward, quests, playtime gifts and the Lucky Ball are all free.',
	}
	for _, tip in tips do
		addRow(Ui.label(content, { text = tip, size = UDim2.new(1, -8, 0, 32), position = UDim2.fromOffset(4, 4), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true }))
	end
end

local function buildVisit()
	section('Players in this server')
	local visitRows: { [number]: Frame } = {}
	local visitSig = ''
	local refreshVisit = function()
		local players = Players:GetPlayers()
		local ids: { string } = {}
		for _, player in players do
			table.insert(ids, tostring(player.UserId))
		end
		table.sort(ids)
		local sig = table.concat(ids, ',')
		if sig == visitSig then
			for _, player in players do
				local row = visitRows[player.UserId]
				if row then
					local nameLabel = row:FindFirstChild('Name') :: TextLabel
					if nameLabel then
						nameLabel.Text = player.DisplayName
					end
				end
			end
			return
		end
		visitSig = sig
		for _, row in visitRows do
			row:Destroy()
		end
		table.clear(visitRows)
		for _, player in players do
			local row = card(56)
			Ui.label(row, { name = 'Name', text = player.DisplayName, position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -170, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
			Ui.button(row, {
				text = 'Like',
				size = UDim2.fromOffset(64, 34),
				position = UDim2.new(1, -96, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.gold,
				textColor = Theme.onAccent,
				textSize = Theme.text.small,
				onClick = function()
					Remotes.LikeRequest:FireServer(player.UserId)
				end,
			})
			Ui.button(row, {
				text = 'Visit',
				size = UDim2.fromOffset(64, 34),
				position = UDim2.new(1, -12, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.sky,
				textColor = Theme.onAccent,
				textSize = Theme.text.small,
				onClick = function()
					Remotes.VisitRequest:FireServer(player.UserId)
					Panels.close()
				end,
			})
			addRow(row)
			visitRows[player.UserId] = row
		end
	end
	onRefresh(refreshVisit)
	refreshVisit()
end

local builders: { [string]: () -> () } = {
	shop = buildShop,
	build = buildBuild,
	pets = buildPets,
	odds = buildOdds,
	rewards = buildRewards,
	settings = buildSettings,
	visit = buildVisit,
}

local function clearBody()
	for _, child in content:GetChildren() do
		if not child:IsA('UIListLayout') then
			child:Destroy()
		end
	end
end

local function applyLayout()
	if not gui then
		return
	end
	local w, h = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
	if w <= 0 or h <= 0 then
		return
	end
	local wide = currentName == 'pets'
	local maxW = if wide then 760 else 560
	sheetWidth = math.clamp(w - 24, 280, maxW)
	local sheetH = math.clamp(h - 20, 200, if wide then 680 else 620)
	sheet.Size = UDim2.fromOffset(sheetWidth, sheetH)
	sheet.Position = UDim2.fromScale(0.5, 0.5)
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
end

show = function(name: string)
	if not builders[name] then
		return
	end
	if name == 'leaders' then
		panelTab.pets = 'Leaders'
		name = 'pets'
	end
	local wasOpen = currentName ~= ''
	currentName = name
	currentRefresh = {}
	rowIndex = 0
	local meta = PANEL_META[name] or PANEL_META.shop
	titleLabel.Text = meta.title
	badgeIcon:ClearAllChildren()
	Ui.icon(badgeIcon, meta.kind, 20, meta.color)
	badge.BackgroundColor3 = meta.color:Lerp(Theme.paperAlt, 0.72)
	applyLayout()
	clearBody()
	local builder = builders[name]
	builder()
	runRefresh()
	scroll.CanvasPosition = Vector2.new(0, 0)
	builtWidth = bodyWidth()
	if name == 'pets' and panelTab.pets ~= 'Leaders' then
		onRefresh(function()
			local state = Client.state
			local total = 0
			if state then
				for _, pet in Pets.all do
					if state.index[pet.id] then
						total += 1
					end
				end
			end
			titleLabel.Text = string.format('Pet Index  %d / 100', total)
		end)
		runRefresh()
	end
	Hud.setModal(true)
	animToken += 1
	local token = animToken
	if slideTween then
		slideTween:Cancel()
		slideTween = nil
	end
	scrim.Visible = true
	sheet.Visible = true
	scrim.BackgroundTransparency = 0.42
	if Client.reducedMotion() then
		sheet.GroupTransparency = 0
		sheet.Position = UDim2.fromScale(0.5, 0.5)
	else
		sheet.GroupTransparency = 1
		sheet.Position = UDim2.new(0.5, 0, 0.5, 26)
		local tween = TweenService:Create(sheet, TweenInfo.new(Theme.motion.base, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { GroupTransparency = 0, Position = UDim2.fromScale(0.5, 0.5) })
		slideTween = tween
		tween:Play()
		task.delay(Theme.motion.base + 0.1, function()
			if token == animToken and slideTween == tween then
				slideTween = nil
			end
		end)
	end
	if not wasOpen then
		Client.playSound('uiOpen')
	end
end

function Panels.build()
	local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
	gui = Instance.new('ScreenGui')
	gui.Name = 'ContraptionPanels'
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 20
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	scrim = Ui.new('TextButton', {
		Name = 'Scrim',
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.scrim,
		BackgroundTransparency = 0.42,
		BorderSizePixel = 0,
		Text = '',
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 1,
		Parent = gui,
	})
	scrim.Activated:Connect(function()
		Panels.close()
	end)

	sheet = Ui.new('CanvasGroup', {
		Name = 'Sheet',
		Size = UDim2.fromOffset(480, 520),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.paper,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		GroupTransparency = 0,
		ZIndex = 2,
		Parent = gui,
	})
	Ui.corner(sheet, Theme.radius.panel)
	Ui.stroke(sheet, Theme.line, 0.15, 2)
	Ui.gradient(sheet, Theme.paper, Color3.fromRGB(26, 32, 66), 115)

	local header = Ui.new('Frame', { Name = 'Header', Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1, Parent = sheet })
	badge = Ui.new('Frame', { Name = 'Badge', Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(14, 13), BackgroundColor3 = Theme.paperAlt, BorderSizePixel = 0, Parent = header })
	Ui.corner(badge, 12)
	badgeIcon = Ui.new('Frame', { Name = 'Icon', Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1, Parent = badge })
	titleLabel = Ui.label(header, { name = 'Title', text = '', position = UDim2.fromOffset(60, 0), size = UDim2.new(1, -124, 1, 0), textSize = 26, font = Theme.fontDisplay, color = Theme.ink })
	local closeButton = Ui.iconButton(header, {
		name = 'Close',
		kind = 'close',
		size = 36,
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		transparency = 0,
		iconColor = Theme.inkSoft,
		iconSize = 16,
		onClick = function()
			Panels.close()
		end,
	})
	closeButton.BackgroundTransparency = 0
	closeButton:SetAttribute('BaseTransparency', 0)
	Ui.new('Frame', { Name = 'Divider', Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 62), BackgroundColor3 = Theme.line, BackgroundTransparency = 0.3, BorderSizePixel = 0, Parent = sheet })

	scroll = Ui.new('ScrollingFrame', {
		Name = 'Scroll',
		Size = UDim2.new(1, -20, 1, -76),
		Position = UDim2.fromOffset(10, 68),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.line,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 3,
		Parent = sheet,
	})
	content = Ui.new('Frame', { Name = 'Content', Size = UDim2.new(1, -8, 0, 0), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 3, Parent = scroll })
	local listLayout = Instance.new('UIListLayout')
	listLayout.Padding = UDim.new(0, 8)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = content
	Ui.new('Frame', { Name = 'BottomPad', Size = UDim2.new(1, 0, 0, 6), BackgroundTransparency = 1, LayoutOrder = 999999, Parent = content })

	gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
		applyLayout()
		if currentName ~= '' and math.abs(builtWidth - bodyWidth()) > 10 then
			show(currentName)
		end
	end)

	Client.onUpdate(function()
		if currentName ~= '' then
			runRefresh()
		end
	end)
end

function Panels.close()
	if not gui or currentName == '' then
		return
	end
	currentName = ''
	currentRefresh = {}
	buildMoveFrom = nil
	animToken += 1
	local token = animToken
	if slideTween then
		slideTween:Cancel()
		slideTween = nil
	end
	scrim.Visible = false
	Hud.setModal(false)
	Client.playSound('uiClose')
	if Client.reducedMotion() then
		sheet.Visible = false
		return
	end
	local tween = TweenService:Create(sheet, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 })
	slideTween = tween
	tween:Play()
	tween.Completed:Once(function()
		if token == animToken then
			sheet.Visible = false
			slideTween = nil
		end
	end)
end

function Panels.open(name: string)
	if not gui then
		return
	end
	if name == 'leaders' then
		panelTab.pets = 'Leaders'
		name = 'pets'
	end
	if currentName == name then
		Panels.close()
		return
	end
	show(name)
end

function Panels.show(name: string)
	if not gui then
		return
	end
	show(name)
end

function Panels.isOpen(): boolean
	return currentName ~= ''
end

function Panels.current(): string
	return currentName
end

function Panels.refresh()
	if currentName ~= '' then
		runRefresh()
	end
end

return Panels
