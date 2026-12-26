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
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)
local WorldFx = require(script.Parent.WorldFx)

local Remotes: any = ReplicatedStorage:WaitForChild('Remotes')

local Panels = {}

local gui: ScreenGui
local scrim: TextButton
local sheet: Frame
local sheetScale: UIScale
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
local expeditionSelected: { [string]: boolean } = {}
local expeditionOrder: { string } = {}
local sheetWidth = 480
local builtWidth = 0
local animToken = 0
local slideTween: Tween? = nil
local marketData: any = nil
local marketTab = 'Buy'
local marketPrices: { [string]: number } = {}
local tradeData: any = nil
local guildData: any = nil
local guildSig = ''

local PANEL_META: { [string]: { title: string, kind: string, color: Color3 } } = {
	shop = { title = 'Shop', kind = 'shop', color = Theme.sky },
	build = { title = 'Build', kind = 'build', color = Theme.gold },
	pets = { title = 'Pets', kind = 'pets', color = Theme.green },
	odds = { title = 'Odds', kind = 'odds', color = Theme.danger },
	rewards = { title = 'Rewards', kind = 'gift', color = Theme.gold },
	settings = { title = 'Settings', kind = 'gear', color = Theme.softInk },
	visit = { title = 'Sky Board', kind = 'trophy', color = Theme.sky },
	expeditions = { title = 'Expeditions', kind = 'compass', color = Theme.sky },
	market = { title = 'Market', kind = 'market', color = Theme.orange },
	trade = { title = 'Trade', kind = 'shop', color = Theme.violet },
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
	Ui.stroke(row, Theme.line, 0.05, 2.5)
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
			textSize = if #names >= 5 then 12 else 14,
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

local function buildBoostShop()
	section('Coin boosts and power-ups')
	for _, item in ExtrasAny.boosts.items do
		local row = card(70)
		Ui.label(row, { text = item.name, position = UDim2.fromOffset(14, 9), size = UDim2.new(1, -130, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		Ui.label(row, { text = item.desc, position = UDim2.fromOffset(14, 30), size = UDim2.new(1, -134, 0, 30), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
		local button = Ui.button(row, {
			text = Format.num(item.cost),
			size = UDim2.fromOffset(104, 36),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.MetaAction:FireServer('boost', item.id)
			end,
		})
		onRefresh(function()
			local st = Client.state
			if st then
				Ui.setButtonEnabled(button, st.coins >= item.cost)
			end
		end)
		addRow(row)
	end
	section('Code')
	codeRow()
end

local function buildShop()
	local tab = panelTab.shop or 'Luck'
	tabs({ 'Luck', 'Machines', 'Coins', 'VIP', 'Boosts' }, tab, function(name)
		panelTab.shop = name
		show('shop')
	end)
	if tab == 'Boosts' then
		buildBoostShop()
		return
	end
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

	local info = card(168)
	local title = Ui.label(info, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	local sub = Ui.label(info, { text = '', position = UDim2.fromOffset(14, 32), size = UDim2.new(1, -28, 0, 18), textSize = Theme.text.tiny, color = Theme.softInk })
	Ui.label(info, { text = 'Build mode: 1-stud grid snap, 15 degree rotation', position = UDim2.fromOffset(14, 96), size = UDim2.new(1, -28, 0, 16), textSize = 10, font = Theme.fontBold, color = Theme.softInk })
	local nudgeDefs = { { 'X-', -1, 0, 0 }, { 'X+', 1, 0, 0 }, { 'Z-', 0, -1, 0 }, { 'Z+', 0, 1, 0 }, { 'Rot-', 0, 0, -math.pi / 12 }, { 'Rot+', 0, 0, math.pi / 12 } }
	local nudgeButtons: { TextButton } = {}
	for i, nd in nudgeDefs do
		local nudgeBtn = Ui.button(info, {
			text = nd[1],
			size = UDim2.fromOffset(62, 32),
			position = UDim2.fromOffset(12 + (i - 1) * 68, 122),
			color = if i <= 4 then Theme.sky else Theme.violet,
			textColor = if i <= 4 then Theme.onAccent else Theme.white,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PartRequest:FireServer({ action = 'nudge', padId = buildSelectedPad, dx = nd[2], dz = nd[3], drot = nd[4] })
			end,
		})
		nudgeButtons[i] = nudgeBtn
	end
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
			for _, nb in nudgeButtons do
				Ui.setButtonEnabled(nb, true)
			end
		else
			title.Text = 'Pad ' .. tostring(buildSelectedPad) .. ' - empty'
			sub.Text = 'Pick a part below to place it here.'
			upgradeButton.Text = 'Upgrade'
			Ui.setButtonEnabled(upgradeButton, false)
			Ui.setButtonEnabled(moveButton, false)
			Ui.setButtonEnabled(sellButton, false)
			for _, nb in nudgeButtons do
				Ui.setButtonEnabled(nb, false)
			end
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
	section('Launcher tier')
	local top = card(100)
	local title = Ui.label(top, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.title, font = Theme.fontBold, color = Theme.ink })
	local stats = Ui.label(top, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -28, 0, 18), textSize = Theme.text.tiny, color = Theme.softInk })
	local tierButton = Ui.button(top, {
		size = UDim2.fromOffset(200, 36),
		position = UDim2.fromOffset(12, 56),
		color = Theme.gold,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		holdConfirm = true,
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
		stats.Text = string.format('Luck %.2fx  |  Cooldown %.2fs  |  Value x%.2f', Formula.launcherLuck(state.launcher), Formula.cooldown(state.launcher, state), Formula.valueMult(state.launcher))
		if nextTier then
			tierButton.Text = 'Buy ' .. nextTier.name .. ' - ' .. Format.num(nextTier.cost)
			Ui.setButtonEnabled(tierButton, state.coins >= nextTier.cost)
		else
			tierButton.Text = 'All launchers owned'
			Ui.setButtonEnabled(tierButton, false)
		end
	end)
	addRow(top)

	section('Launcher upgrades')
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
			holdConfirm = true,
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
		holdConfirm = true,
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

	local multiRow = card(58)
	local multiLabel = Ui.label(multiRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -140, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	local multiButton = Ui.button(multiRow, {
		text = '',
		size = UDim2.fromOffset(110, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.sky,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		holdConfirm = true,
		onClick = function()
			Remotes.UpgradeRequest:FireServer('multi')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		multiLabel.Text = 'Multi-Launch  ' .. tostring(Formula.multiLaunches(state)) .. ' pets per launch'
		local cost = Formula.multiLaunchCost(state)
		if cost then
			multiButton.Text = Format.num(cost)
			Ui.setButtonEnabled(multiButton, state.coins >= cost)
		else
			multiButton.Text = 'MAX'
			Ui.setButtonEnabled(multiButton, false)
		end
	end)
	addRow(multiRow)

	local offlineRow = card(58)
	local offlineLabel = Ui.label(offlineRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -140, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	local offlineButton = Ui.button(offlineRow, {
		text = '',
		size = UDim2.fromOffset(110, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.gold,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		holdConfirm = true,
		onClick = function()
			Remotes.UpgradeRequest:FireServer('offline')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		offlineLabel.Text = 'Offline earnings  ' .. tostring(Formula.offlineCapSeconds(state) / 3600) .. 'h cap'
		local cost = Formula.offlineUpgradeCost(state)
		if cost then
			offlineButton.Text = Format.num(cost)
			Ui.setButtonEnabled(offlineButton, state.coins >= cost)
		else
			offlineButton.Text = 'MAX'
			Ui.setButtonEnabled(offlineButton, false)
		end
	end)
	addRow(offlineRow)

	local gauntletRow = card(104)
	Ui.label(gauntletRow, { text = 'Gauntlet', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.title, font = Theme.fontBold, color = Theme.ink })
	local gauntletSub = Ui.label(gauntletRow, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -28, 0, 28), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local gauntletButton = Ui.button(gauntletRow, {
		text = 'START',
		size = UDim2.fromOffset(190, 34),
		position = UDim2.fromOffset(12, 64),
		color = Theme.orange,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.MetaAction:FireServer('gauntlet')
		end,
	})
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local now = os.time()
		local endAt = st.flags.gauntletEnd or 0
		local last = st.flags.lastGauntlet or 0
		local best = st.stats.gauntletBest or 0
		if endAt > now then
			gauntletSub.Text = 'Running! ' .. tostring(endAt - now) .. 's left. Every launch has x' .. string.format('%.1f', ExtrasAny.gauntlet.luckMult) .. ' luck. Best run: ' .. tostring(best) .. ' launches.'
			gauntletButton.Text = 'RUNNING'
			Ui.setButtonEnabled(gauntletButton, false)
		elseif now - last < ExtrasAny.gauntlet.cooldown then
			gauntletSub.Text = 'Recharging for ' .. Format.time(ExtrasAny.gauntlet.cooldown - (now - last)) .. '. Best run: ' .. tostring(best) .. ' launches.'
			gauntletButton.Text = 'RECHARGING'
			Ui.setButtonEnabled(gauntletButton, false)
		else
			gauntletSub.Text = tostring(ExtrasAny.gauntlet.duration) .. ' seconds of boosted launches, then coins and Gears for every launch. Best run: ' .. tostring(best) .. ' launches.'
			gauntletButton.Text = 'START GAUNTLET'
			Ui.setButtonEnabled(gauntletButton, true)
		end
	end)
	addRow(gauntletRow)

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

local function buildBaseTab()
	section('Base level - bigger base, bigger bonuses')
	local baseRow = card(140)
	local baseTitleLabel = Ui.label(baseRow, { text = 'Base Level', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -140, 0, 22), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	local baseSub = Ui.label(baseRow, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -140, 0, 56), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local baseLimits = Ui.label(baseRow, { text = '', position = UDim2.fromOffset(14, 92), size = UDim2.new(1, -140, 0, 40), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local baseButton = Ui.button(baseRow, {
		text = '',
		size = UDim2.fromOffset(118, 40),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.gold,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		holdConfirm = true,
		onClick = function()
			Remotes.MetaAction:FireServer('base_upgrade')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local level = Formula.baseLevel(state)
		baseTitleLabel.Text = 'Base Lv ' .. tostring(level) .. ' - ' .. Formula.baseTitle(state)
		local boost = math.floor(Formula.buildingBoost(state) * 100 + 0.5)
		baseSub.Text = string.format('Buildings work %d%% stronger. Every level adds +%d pen space, decor slots and new decorations.', boost, ExtrasAny.base.penPerLevel)
		baseLimits.Text = 'Pen: ' .. tostring(Formula.penUsed(state)) .. '/' .. tostring(Formula.penCapacity(state)) .. '  |  Decor: ' .. tostring(Formula.decorSlots(state)) .. '/' .. tostring(ExtrasAny.decor.maxSlots) .. '  |  Pads: ' .. tostring(Formula.filledPads(state)) .. '/' .. tostring(Parts.padCount)
		local cost = Formula.baseUpgradeCost(state)
		if cost then
			baseButton.Text = 'Upgrade ' .. Format.num(cost)
			Ui.setButtonEnabled(baseButton, state.coins >= cost)
		else
			baseButton.Text = 'MAX LEVEL'
			Ui.setButtonEnabled(baseButton, false)
		end
	end)
	addRow(baseRow)
	section('Base buildings - they work while you are away')
	for _, id in Extras.buildingsOrder do
		local def = ExtrasAny.buildings[id]
		if def then
			local row = card(72)
			local title = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 9), size = UDim2.new(1, -130, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
			local sub = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 30), size = UDim2.new(1, -136, 0, 34), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
			local button = Ui.button(row, {
				text = '',
				size = UDim2.fromOffset(104, 36),
				position = UDim2.new(1, -12, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.green,
				textSize = Theme.text.small,
				holdConfirm = true,
				onClick = function()
					Remotes.MetaAction:FireServer('build', id)
				end,
			})
			onRefresh(function()
				local state = Client.state
				if not state then
					return
				end
				local level = Formula.buildingLevel(state, id)
				title.Text = def.name .. '  Lv ' .. tostring(level)
				if id == 'feeder' then
					sub.Text = 'Feeds your hungriest pet for free every ' .. tostring(ExtrasAny.buildings.feeder.interval) .. 's.'
				elseif id == 'mint' then
					sub.Text = '+' .. tostring(math.floor(level * def.perLevel * 100 + 0.5)) .. '% coins per level.'
				elseif id == 'well' then
					sub.Text = '+' .. tostring(level * ExtrasAny.bonus.well.coinsPerLevel) .. ' coins every minute and pet affinity over time.'
				else
					sub.Text = '+' .. tostring(math.floor(level * def.perLevel * 100 + 0.5)) .. '% luck per level.'
				end
				local cost = Formula.buildingCost(id, level)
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
	end
	section('Sky deck')
	local deckRow = card(78)
	Ui.label(deckRow, { text = 'Second deck', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -130, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	local deckSub = Ui.label(deckRow, { text = '', position = UDim2.fromOffset(14, 32), size = UDim2.new(1, -136, 0, 34), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local deckButton = Ui.button(deckRow, {
		text = '',
		size = UDim2.fromOffset(104, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.sky,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		holdConfirm = true,
		onClick = function()
			Remotes.UpgradeRequest:FireServer('deck')
		end,
	})
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		deckSub.Text = '+' .. tostring(ExtrasAny.deck.penBonus) .. ' pen space on a new floating deck above the base.'
		if (st.deck or 0) > 0 then
			deckButton.Text = 'BUILT'
			Ui.setButtonEnabled(deckButton, false)
		else
			deckButton.Text = Format.num(ExtrasAny.deck.cost)
			Ui.setButtonEnabled(deckButton, st.coins >= ExtrasAny.deck.cost)
		end
	end)
	addRow(deckRow)
	section('Ascension')
	local ascRow = card(118)
	Ui.label(ascRow, { text = 'Ascend', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.title, font = Theme.fontBold, color = Theme.ink })
	local ascSub = Ui.label(ascRow, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -28, 0, 40), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local ascButton = Ui.button(ascRow, {
		text = 'ASCEND',
		size = UDim2.fromOffset(200, 36),
		position = UDim2.fromOffset(12, 76),
		color = Theme.pink,
		textSize = Theme.text.small,
		holdConfirm = true,
		onClick = function()
			Remotes.MetaAction:FireServer('ascend')
		end,
	})
	onRefresh(function()
		local state = Client.state
		if not state then
			return
		end
		local level = state.ascension or 0
		local bonus = math.floor(Formula.ascensionBonus(state) * 100 + 0.5)
		local ready = Formula.launcherLevel(state.launcher) >= 10
		ascSub.Text = string.format('Ascension %d: +%d%% coins and luck forever. Resets pets, coins, gears, parts and launcher. Keeps index, buildings and decor. Needs launcher lvl 10.', level, bonus)
		if ready then
			ascButton.Text = 'ASCEND TO ' .. tostring(level + 1)
			Ui.setButtonEnabled(ascButton, true)
		else
			ascButton.Text = 'Needs launcher lvl 10'
			Ui.setButtonEnabled(ascButton, false)
		end
	end)
	addRow(ascRow)
end

local function buildDecorTab()
	section('Decor shop - make your base stand out')
	for _, item in ExtrasAny.decor.items do
		local row = card(62)
		local name = Ui.label(row, { text = item.name, position = UDim2.fromOffset(14, 9), size = UDim2.new(1, -130, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = '',
			size = UDim2.fromOffset(104, 36),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.MetaAction:FireServer('decor_buy', item.id)
			end,
		})
		onRefresh(function()
			local state = Client.state
			if not state then
				return
			end
			local owned = state.decor ~= nil and state.decor.owned ~= nil and state.decor.owned[item.id] == true
			if owned then
				name.Text = item.name .. '  -  owned'
				button.Text = 'OWNED'
				Ui.setButtonEnabled(button, false)
			else
				name.Text = item.name .. '  -  ' .. Format.num(item.cost)
				button.Text = 'Buy'
				Ui.setButtonEnabled(button, state.coins >= item.cost)
			end
		end)
		addRow(row)
	end
	section('Decor slots - build mode (1-stud grid, 15 degree rotation)')
	for slot = 1, (ExtrasAny.decor.maxSlots or ExtrasAny.decor.slots) do
		local row = card(100)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -180, 0, 32), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, wrapped = true })
		local slotButtons: { TextButton } = {}
		table.insert(slotButtons, Ui.button(row, {
			text = 'Place',
			size = UDim2.fromOffset(84, 34),
			position = UDim2.new(1, -102, 0, 8),
			anchor = Vector2.new(1, 0),
			color = Theme.sky,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				local state = Client.state
				if not state or not state.decor then
					return
				end
				local owned = state.decor.owned or {}
				local slots = state.decor.slots or {}
				local options = { '' }
				for _, item in ExtrasAny.decor.items do
					if owned[item.id] then
						table.insert(options, item.id)
					end
				end
				local current = slots[slot] or ''
				local idx = table.find(options, current) or 0
				local nextId = options[(idx % #options) + 1]
				Remotes.MetaAction:FireServer('decor_place', slot, nextId)
			end,
		}))
		table.insert(slotButtons, Ui.button(row, {
			text = 'Clear',
			size = UDim2.fromOffset(64, 34),
			position = UDim2.new(1, -10, 0, 8),
			anchor = Vector2.new(1, 0),
			color = Theme.paperAlt,
			textColor = Theme.ink,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.MetaAction:FireServer('decor_place', slot, '')
			end,
		}))
		local moves = { { 'x-', 'X-' }, { 'x+', 'X+' }, { 'z-', 'Z-' }, { 'z+', 'Z+' }, { 'rot-', 'Rot-' }, { 'rot+', 'Rot+' } }
		for mi, move in moves do
			table.insert(slotButtons, Ui.button(row, {
				text = move[2],
				size = UDim2.fromOffset(56, 32),
				position = UDim2.fromOffset(12 + (mi - 1) * 62, 58),
				color = if mi <= 4 then Theme.sky else Theme.violet,
				textColor = if mi <= 4 then Theme.onAccent else Theme.white,
				textSize = 11,
				onClick = function()
					Remotes.MetaAction:FireServer('decor_move', slot, move[1])
				end,
			}))
		end
		onRefresh(function()
			local state = Client.state
			if not state then
				return
			end
			local unlocked = slot <= Formula.decorSlots(state)
			for _, btn in slotButtons do
				Ui.setButtonEnabled(btn, unlocked)
			end
			if not unlocked then
				label.Text = 'Slot ' .. tostring(slot) .. ': Locked - upgrade your base'
				return
			end
			local slots = if state.decor then state.decor.slots else nil
			local itemId = if slots then slots[slot] else nil
			local itemName = 'Empty'
			if type(itemId) == 'string' then
				for _, item in ExtrasAny.decor.items do
					if item.id == itemId then
						itemName = item.name
					end
				end
			end
			label.Text = 'Slot ' .. tostring(slot) .. ': ' .. itemName
		end)
		addRow(row)
	end
	section('Base themes')
	local classicRow = card(56)
	Ui.label(classicRow, { text = 'Classic Base', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
	local classicButton = Ui.button(classicRow, {
		text = 'Equip',
		size = UDim2.fromOffset(96, 34),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.sky,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.MetaAction:FireServer('theme_equip', 'Day')
		end,
	})
	onRefresh(function()
		local st = Client.state
		local skin = if st and st.flags then st.flags.skin or '' else ''
		if skin == '' then
			classicButton.Text = 'ACTIVE'
			Ui.setButtonEnabled(classicButton, false)
		else
			classicButton.Text = 'Equip'
			Ui.setButtonEnabled(classicButton, true)
		end
	end)
	addRow(classicRow)
	for _, id in ExtrasAny.themes.order do
		local def = ExtrasAny.themes.defs[id]
		local row = card(64)
		local name = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 9), size = UDim2.new(1, -130, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = '',
			size = UDim2.fromOffset(104, 36),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.violet,
			textSize = Theme.text.small,
			onClick = function()
				local st = Client.state
				local owned = st ~= nil and st.flags.themes ~= nil and st.flags.themes[id] == true
				if owned then
					Remotes.MetaAction:FireServer('theme_equip', id)
				else
					Remotes.MetaAction:FireServer('theme_buy', id)
				end
			end,
		})
		onRefresh(function()
			local st = Client.state
			if not st then
				return
			end
			local owned = st.flags.themes ~= nil and st.flags.themes[id] == true
			local active = owned and st.flags.skin == id
			name.Text = def.name .. '  -  ' .. Format.num(def.cost)
			if active then
				button.Text = 'ACTIVE'
				Ui.setButtonColor(button, Theme.green)
				button.TextColor3 = Theme.onAccent
				Ui.setButtonEnabled(button, false)
			elseif owned then
				button.Text = 'Equip'
				Ui.setButtonColor(button, Theme.sky)
				button.TextColor3 = Theme.onAccent
				Ui.setButtonEnabled(button, true)
			else
				button.Text = 'Buy'
				Ui.setButtonColor(button, Theme.violet)
				button.TextColor3 = Theme.white
				Ui.setButtonEnabled(button, st.coins >= def.cost)
			end
		end)
		addRow(row)
	end
end

local function buildBuild()
	local tab = panelTab.build or 'Parts'
	tabs({ 'Parts', 'Launcher', 'Base', 'Decor' }, tab, function(name)
		panelTab.build = name
		buildMoveFrom = nil
		show('build')
	end)
	if tab == 'Parts' then
		buildPartsTab()
	elseif tab == 'Base' then
		buildBaseTab()
	elseif tab == 'Decor' then
		buildDecorTab()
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
			caption.Text = (if Client.colorblind() then Ui.raritySymbol(pet.rarity) .. ' ' else '') .. pet.name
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

local function petDisplayName(petId: string): string
	local def = Pets.byId[petId]
	return if def then def.name else tostring(petId)
end

local function entryKeyOf(entry: any): string
	return tostring(entry.petId) .. '|' .. tostring(entry.mutation or '')
end

local function rarityColor(rarity: string): Color3
	local def = Rarities.defs[rarity]
	return if def then def.color else Theme.softInk
end

local function penSignature(state: any): string
	local keys: { string } = {}
	for _, entry in state.pets do
		keys[#keys + 1] = entryKeyOf(entry) .. ':' .. tostring(entry.count or 1) .. ':' .. tostring(entry.grow or 0) .. ':' .. tostring(entry.hat or '') .. ':' .. tostring(entry.trait or '')
	end
	table.sort(keys)
	return table.concat(keys, ',')
end

local function buildRanks()
	section('Your luck breakdown')
	local breakdownHolder = Ui.new('Frame', { Name = 'Breakdown', Size = UDim2.new(1, 0, 0, 10), BackgroundTransparency = 1 })
	local breakdownLayout = Instance.new('UIListLayout')
	breakdownLayout.Padding = UDim.new(0, 4)
	breakdownLayout.SortOrder = Enum.SortOrder.LayoutOrder
	breakdownLayout.Parent = breakdownHolder
	addRow(breakdownHolder)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		for _, child in breakdownHolder:GetChildren() do
			if not child:IsA('UIListLayout') then
				child:Destroy()
			end
		end
		local items = Formula.luckBreakdown(st, Client.env)
		local order = 0
		for _, item in items do
			order += 1
			local row = Ui.new('Frame', { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = order, Parent = breakdownHolder })
			Ui.label(row, { text = item.label, position = UDim2.fromOffset(6, 0), size = UDim2.new(0.6, 0, 1, 0), textSize = Theme.text.small, color = Theme.softInk })
			Ui.label(row, {
				text = string.format('x%.3f', item.value),
				position = UDim2.new(0.6, 0, 0, 0),
				size = UDim2.new(0.4, -6, 1, 0),
				textSize = Theme.text.small,
				font = Theme.fontBold,
				color = if item.value >= 1 then Theme.green else Theme.danger,
				alignX = Enum.TextXAlignment.Right,
			})
		end
		breakdownHolder.Size = UDim2.new(1, 0, 0, #items * 28)
	end)
	section('Records')
	local recordsLabel = Ui.label(content, { text = '', size = UDim2.new(1, -8, 0, 96), position = UDim2.fromOffset(4, 6), textSize = Theme.text.small, color = Theme.ink, wrapped = true })
	addRow(recordsLabel)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local best = Rarities.order[math.clamp(st.stats.bestRarity or 1, 1, #Rarities.order)]
		recordsLabel.Text = string.format(
			'Best rarity: %s\nLaunches: %s   Crits: %d\nBest combo: x%d   Evolutions: %d\nPets sold: %d   Fusions: %d\nGauntlet best: %d launches',
			best,
			Format.num(st.stats.launches or 0),
			st.stats.crits or 0,
			st.stats.comboBest or 0,
			st.stats.evolutions or 0,
			st.stats.sold or 0,
			st.stats.fusions or 0,
			st.stats.gauntletBest or 0
		)
	end)
	local replayRow = card(58)
	Ui.label(replayRow, { text = 'Replay your best hatch', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -140, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
	local replayButton = Ui.button(replayRow, {
		text = 'Replay',
		size = UDim2.fromOffset(110, 34),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.violet,
		textSize = Theme.text.small,
		onClick = function()
			if Client.replay and Client.bestHatch then
				Client.replay(Client.bestHatch)
			else
				Hud.toast('No Legendary+ hatch recorded yet', 'info')
			end
		end,
	})
	onRefresh(function()
		local best = Client.bestHatch
		replayButton.Text = if best then (best.petName or 'Replay') else 'None yet'
		Ui.setButtonEnabled(replayButton, best ~= nil)
	end)
	addRow(replayRow)
	local sections = { { key = 'luck', title = 'Luckiest Contraption' }, { key = 'rarest', title = 'Rarest Pet' }, { key = 'pets', title = 'Top Collectors' }, { key = 'overclocks', title = 'Top Overclockers' }, { key = 'gears', title = 'Gear Hoarders' }, { key = 'ascension', title = 'Most Ascended' } }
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
end

local function buildIndexTab()
	section('Index rewards - discover pets to earn them')
	local w = bodyWidth()
	local chipGap = 6
	local chipW = math.floor((w - chipGap * 4) / 5)
	local rewardRow = Ui.new('Frame', { Name = 'IndexRewards', Size = UDim2.new(1, 0, 0, 92), BackgroundTransparency = 1 })
	for i, reward in Extras.indexRewards do
		local chip = Ui.new('Frame', { Size = UDim2.fromOffset(chipW, 92), Position = UDim2.fromOffset((i - 1) * (chipW + chipGap), 0), BackgroundColor3 = Theme.paperAlt, BorderSizePixel = 0, Parent = rewardRow })
		Ui.corner(chip, 12)
		Ui.stroke(chip, Theme.line, 0.3, 1)
		Ui.label(chip, { text = tostring(reward.need), size = UDim2.new(1, 0, 0, 26), position = UDim2.fromOffset(0, 6), textSize = 20, font = Theme.fontDisplay, color = Theme.ink, alignX = Enum.TextXAlignment.Center })
		local parts: { string } = {}
		if reward.coins then
			table.insert(parts, Format.num(reward.coins))
		end
		if reward.gears then
			table.insert(parts, '+' .. tostring(reward.gears) .. ' Gears')
		end
		if reward.luck then
			table.insert(parts, '+' .. tostring(math.floor(reward.luck * 100 + 0.5)) .. '% Luck')
		end
		Ui.label(chip, { text = table.concat(parts, '\n'), size = UDim2.new(1, -6, 0, 26), position = UDim2.fromOffset(3, 32), textSize = 10, font = Theme.fontBold, color = Theme.softInk, alignX = Enum.TextXAlignment.Center, wrapped = true })
		local button = Ui.button(chip, {
			text = 'Locked',
			size = UDim2.new(1, -12, 0, 24),
			position = UDim2.new(0.5, 0, 1, -8),
			anchor = Vector2.new(0.5, 1),
			color = Theme.green,
			textSize = 12,
			onClick = function()
				Remotes.ClaimRequest:FireServer('index:' .. tostring(reward.need))
			end,
		})
		onRefresh(function()
			local state = Client.state
			if not state then
				return
			end
			local claimed = state.flags.indexClaimed ~= nil and state.flags.indexClaimed[reward.need] == true
			local count = Formula.indexCount(state)
			if claimed then
				button.Text = 'DONE'
				Ui.setButtonEnabled(button, false)
				chip.BackgroundColor3 = Theme.paperAlt
			elseif count >= reward.need then
				button.Text = 'Claim'
				Ui.setButtonEnabled(button, true)
				chip.BackgroundColor3 = Theme.green:Lerp(Theme.paperAlt, 0.8)
			else
				button.Text = tostring(reward.need - count) .. ' to go'
				Ui.setButtonEnabled(button, false)
				chip.BackgroundColor3 = Theme.paperAlt
			end
		end)
	end
	addRow(rewardRow)

	section('Pet families - discover all 20 in a family for a bonus')
	for _, id in ExtrasAny.sets.order do
		local def = ExtrasAny.sets.defs[id]
		local row = card(48)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -28, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		onRefresh(function()
			local st = Client.state
			if not st then
				return
			end
			local found = Formula.setProgress(st, def.tier)
			local bonusText = string.format('+%d%% coins, +%d%% luck', math.floor((def.coins or 0) * 100 + 0.5), math.floor((def.luck or 0) * 100 + 0.5))
			label.Text = string.format('%s  %d/20  %s%s', def.name, found, bonusText, if found >= 20 then '  -  COMPLETE' else '')
			label.TextColor3 = if found >= 20 then Theme.green else Theme.ink
		end)
		addRow(row)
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

local function buildPenTab()
	local state = Client.state
	local pets = if state then state.pets else {}
	local builtSig = if state then penSignature(state) else ''
	section('Your base pets - feed, dress up, equip or reroll traits')
	if #pets == 0 then
		addRow(Ui.label(content, { text = 'No pets yet. Launch to hatch your first pet!', size = UDim2.new(1, 0, 0, 36), position = UDim2.fromOffset(4, 6), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true }))
		return
	end
	local junkRow = card(56)
	Ui.label(junkRow, { text = 'Quick sell', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -190, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.softInk })
	local junkButton = Ui.button(junkRow, {
		text = 'Sell Commons',
		size = UDim2.fromOffset(170, 34),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.danger,
		textSize = 12,
		onClick = function()
			local st = Client.state
			if not st then
				return
			end
			for _, e in st.pets do
				if e.rarity == 'Common' then
					Remotes.PetAction:FireServer('sellall', e.petId, e.mutation)
				end
			end
		end,
	})
	onRefresh(function()
		local st = Client.state
		local total = 0
		if st then
			for _, e in st.pets do
				if e.rarity == 'Common' then
					total += Formula.sellValue(e.rarity, e.mutation) * (e.count or 1)
				end
			end
		end
		junkButton.Text = 'Sell Commons +' .. Format.num(total)
		Ui.setButtonEnabled(junkButton, total > 0)
	end)
	addRow(junkRow)
	local daycareRow = card(58)
	local daycareLabel = Ui.label(daycareRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -28, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local bestLvl = 0
		for _, e in st.pets do
			local lvl = Formula.affinityLevel(e.affinity or 0)
			if lvl > bestLvl then
				bestLvl = lvl
			end
		end
		daycareLabel.Text = string.format('Pet daycare: pets build affinity over time. Best level %d / %d  |  affinity bonus +%d%% coins', bestLvl, ExtrasAny.affinity.maxLevel, math.floor(Formula.affinityBonus(st) * 100 + 0.5))
	end)
	addRow(daycareRow)
	for _, entry in pets do
		local key = entryKeyOf(entry)
		local row = card(224)
		local title = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		local sub = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 31), size = UDim2.new(1, -28, 0, 32), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
		local feedButton = Ui.button(row, {
			text = 'Feed',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.fromOffset(12, 68),
			color = Theme.green,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PetAction:FireServer('feed', entry.petId, entry.mutation)
			end,
		})
		local equipButton = Ui.button(row, {
			text = 'Equip',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.new(0.5, 6, 0, 68),
			color = Theme.sky,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				local st = Client.state
				local comp = st and st.flags and st.flags.companion
				if comp and comp.petId == entry.petId and (comp.mutation or '') == (entry.mutation or '') then
					Remotes.PetAction:FireServer('unequip')
				else
					Remotes.PetAction:FireServer('equip', entry.petId, entry.mutation)
				end
			end,
		})
		local hatButton = Ui.button(row, {
			text = 'Next hat',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.fromOffset(12, 106),
			color = Theme.violet,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PetAction:FireServer('hat', entry.petId, entry.mutation)
			end,
		})
		local traitButton = Ui.button(row, {
			text = 'Reroll trait',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.new(0.5, 6, 0, 106),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PetAction:FireServer('reroll', entry.petId, entry.mutation)
			end,
		})
		local sellButton = Ui.button(row, {
			text = 'Sell 1',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.fromOffset(12, 144),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PetAction:FireServer('sell', entry.petId, entry.mutation)
			end,
		})
		local sellAllButton = Ui.button(row, {
			text = 'Sell all',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.new(0.5, 6, 0, 144),
			color = Theme.danger,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PetAction:FireServer('sellall', entry.petId, entry.mutation)
			end,
		})
		local evolveButton = Ui.button(row, {
			text = 'Evolve',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.fromOffset(12, 182),
			color = Theme.pink,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PetAction:FireServer('evolve', entry.petId, entry.mutation)
			end,
		})
		local craftButton = Ui.button(row, {
			text = 'Craft mutation',
			size = UDim2.new(0.5, -18, 0, 34),
			position = UDim2.new(0.5, 6, 0, 182),
			color = Theme.violet,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.PetAction:FireServer('craft', entry.petId, entry.mutation)
			end,
		})
		onRefresh(function()
			local st = Client.state
			if not st then
				return
			end
			if penSignature(st) ~= builtSig then
				if currentName == 'pets' and panelTab.pets == 'Pen' then
					show('pets')
				end
				return
			end
			local live = nil
			for _, e in st.pets do
				if entryKeyOf(e) == key then
					live = e
				end
			end
			if not live then
				return
			end
			local grow = live.grow or 0
			local cost = Formula.feedCost(live.rarity, grow)
			local name = petDisplayName(live.petId)
			if live.mutation then
				name ..= ' - ' .. string.upper(live.mutation)
			end
			title.Text = name .. '  x' .. tostring(live.count or 1)
			title.TextColor3 = rarityColor(live.rarity)
			local traitDef = if live.trait then ExtrasAny.traits.defs[live.trait] else nil
			local hatDef = if live.hat then ExtrasAny.hats.defs[live.hat] else nil
			local personaDef = if live.persona then ExtrasAny.personalities.defs[live.persona] else nil
			local evo = live.evo or 0
			local affLvl = Formula.affinityLevel(live.affinity or 0)
			local bits: { string } = {
				'Grow ' .. tostring(grow) .. '/' .. tostring(Extras.grow.max),
				'+' .. string.format('%.1f', grow * Extras.grow.luckPerLevel * 100) .. '% luck',
				'Hat: ' .. (if hatDef then hatDef.name else 'none'),
				'Trait: ' .. (if traitDef then traitDef.name else 'none'),
				'Persona: ' .. (if personaDef then personaDef.name else 'none'),
				'Evo ' .. tostring(evo) .. '/' .. tostring(Extras.evolution.max),
				'Affinity Lv ' .. tostring(affLvl),
			}
			sub.Text = table.concat(bits, '  |  ')
			if cost then
				feedButton.Text = 'Feed ' .. Format.num(cost)
				Ui.setButtonEnabled(feedButton, st.coins >= cost)
			else
				feedButton.Text = 'MAX SIZE'
				Ui.setButtonEnabled(feedButton, false)
			end
			if evo >= Extras.evolution.max then
				evolveButton.Text = 'FULLY EVOLVED'
				Ui.setButtonEnabled(evolveButton, false)
			elseif grow < Extras.grow.max then
				evolveButton.Text = 'Evolve (grow max)'
				Ui.setButtonEnabled(evolveButton, false)
			else
				local evoCost = Formula.evolutionCost(evo)
				evolveButton.Text = 'Evolve ' .. Format.num(evoCost)
				Ui.setButtonEnabled(evolveButton, st.coins >= evoCost)
			end
			if live.mutation then
				craftButton.Text = 'MUTATED'
				Ui.setButtonEnabled(craftButton, false)
			else
				local essenceCost = ExtrasAny.crafting.essenceCost
				craftButton.Text = 'Craft ' .. tostring(essenceCost) .. ' essence'
				Ui.setButtonEnabled(craftButton, (st.essence or 0) >= essenceCost and st.coins >= ExtrasAny.crafting.coinCost)
			end
			local comp = st.flags and st.flags.companion
			local equipped = comp and comp.petId == live.petId and (comp.mutation or '') == (live.mutation or '')
			equipButton.Text = if equipped then 'Unequip' else 'Equip'
			Ui.setButtonColor(equipButton, if equipped then Theme.violet else Theme.sky)
			equipButton.TextColor3 = if equipped then Theme.white else Theme.onAccent
			hatButton.Text = 'Next hat'
			local rerollCost = ExtrasAny.traits.rerollCost
			traitButton.Text = 'Reroll ' .. Format.num(rerollCost)
			Ui.setButtonEnabled(traitButton, st.coins >= rerollCost)
			local unit = Formula.sellValue(live.rarity, live.mutation)
			sellButton.Text = 'Sell +' .. Format.num(unit)
			sellAllButton.Text = 'Sell x' .. tostring(live.count or 1) .. ' +' .. Format.num(unit * (live.count or 1))
		end)
		addRow(row)
	end
end

local function buildFuseTab()
	section('Fuse 3 pets of the same rarity into the next rarity up')
	for _, rarity in Rarities.order do
		local nextRarity = Formula.fuseNextRarity(rarity)
		if nextRarity then
			local row = card(66)
			local nameLabel = Ui.label(row, { text = rarity, position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -160, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = rarityColor(rarity) })
			local subLabel = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 30), size = UDim2.new(1, -160, 0, 30), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
			local button = Ui.button(row, {
				text = 'Fuse 3',
				size = UDim2.fromOffset(130, 38),
				position = UDim2.new(1, -12, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.violet,
				textSize = Theme.text.small,
				onClick = function()
					Remotes.PetAction:FireServer('fuse', rarity)
				end,
			})
			onRefresh(function()
				local st = Client.state
				if not st then
					return
				end
				local count = 0
				for _, e in st.pets do
					if e.rarity == rarity then
						count += e.count
					end
				end
				nameLabel.Text = rarity .. '  (' .. tostring(count) .. ')'
				subLabel.Text = '3 ' .. rarity .. '  ->  1 ' .. nextRarity .. '  |  ' .. tostring(Extras.fuse.mutationChance) .. '% mutation chance'
				Ui.setButtonEnabled(button, count >= 3)
			end)
			addRow(row)
		end
	end
end

local function buildPets()
	local tab = panelTab.pets or 'Index'
	tabs({ 'Index', 'Pen', 'Fuse', 'Ranks' }, tab, function(name)
		panelTab.pets = name
		show('pets')
	end)
	if tab == 'Ranks' then
		buildRanks()
	elseif tab == 'Pen' then
		buildPenTab()
	elseif tab == 'Fuse' then
		buildFuseTab()
	else
		buildIndexTab()
	end
end

local function buildMarket()
	local tab = marketTab
	tabs({ 'Buy', 'Sell' }, tab, function(name)
		marketTab = name
		show('market')
	end)
	local data = marketData
	if data and ((data.mailCoins or 0) > 0 or (data.mailPets or 0) > 0) then
		local mailRow = card(46)
		Ui.label(mailRow, { text = 'Mail: ' .. Format.num(data.mailCoins or 0) .. ' coins, ' .. tostring(data.mailPets or 0) .. ' pets', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -110, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.gold })
		Ui.button(mailRow, { text = 'Collect', size = UDim2.fromOffset(86, 32), position = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), color = Theme.gold, textColor = Theme.onAccent, textSize = Theme.text.small, onClick = function()
			Remotes.MarketAction:FireServer('collect')
		end })
		addRow(mailRow)
	end
	if tab == 'Buy' then
		local listings = if data then data.listings else {}
		if #listings == 0 then
			addRow(Ui.label(content, { text = 'No listings right now. Put a pet up on the Sell tab!', size = UDim2.new(1, 0, 0, 36), position = UDim2.fromOffset(4, 6), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true }))
		end
		for _, item in listings do
			local row = card(64)
			local name = petDisplayName(item.petId)
			if item.mutation then
				name ..= ' - ' .. string.upper(item.mutation)
			end
			Ui.label(row, { text = name, position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -140, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = rarityColor(item.rarity) })
			Ui.label(row, { text = 'Grow ' .. tostring(item.grow or 0) .. '  |  by ' .. tostring(item.sellerName), position = UDim2.fromOffset(14, 30), size = UDim2.new(1, -140, 0, 20), textSize = Theme.text.tiny, color = Theme.softInk })
			local button = Ui.button(row, { text = 'Buy ' .. Format.num(item.price), size = UDim2.fromOffset(112, 36), position = UDim2.new(1, -12, 0.5, 0), anchor = Vector2.new(1, 0.5), color = Theme.gold, textColor = Theme.onAccent, textSize = Theme.text.small, onClick = function()
				Remotes.MarketAction:FireServer('buy', item.id)
			end })
			if item.mine then
				button.Text = 'Yours'
				Ui.setButtonEnabled(button, false)
			end
			addRow(row)
		end
		if data then
			local pageRow = Ui.new('Frame', { Name = 'Pager', Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1 })
			Ui.button(pageRow, { text = 'Prev', size = UDim2.fromOffset(84, 36), position = UDim2.fromOffset(0, 3), color = Theme.paperAlt, textColor = Theme.ink, textSize = Theme.text.small, onClick = function()
				Remotes.MarketAction:FireServer('browse', (data.page or 1) - 1)
			end })
			Ui.label(pageRow, { text = 'Page ' .. tostring(data.page or 1) .. ' / ' .. tostring(data.pages or 1), position = UDim2.new(0.5, 0, 0, 0), anchor = Vector2.new(0.5, 0), size = UDim2.fromOffset(140, 42), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.softInk, alignX = Enum.TextXAlignment.Center })
			Ui.button(pageRow, { text = 'Next', size = UDim2.fromOffset(84, 36), position = UDim2.new(1, 0, 0, 3), anchor = Vector2.new(1, 0), color = Theme.paperAlt, textColor = Theme.ink, textSize = Theme.text.small, onClick = function()
				Remotes.MarketAction:FireServer('browse', (data.page or 1) + 1)
			end })
			addRow(pageRow)
		else
			local refreshRow = Ui.new('Frame', { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1 })
			Ui.button(refreshRow, { text = 'Refresh', size = UDim2.fromOffset(120, 36), position = UDim2.fromOffset(0, 3), color = Theme.sky, textColor = Theme.onAccent, textSize = Theme.text.small, onClick = function()
				Remotes.MarketAction:FireServer('browse', 1)
			end })
			addRow(refreshRow)
		end
	else
		section('List a pet for sale')
		local state = Client.state
		local pets = if state then state.pets else {}
		if #pets == 0 then
			addRow(Ui.label(content, { text = 'You have no pets to list.', size = UDim2.new(1, 0, 0, 32), position = UDim2.fromOffset(4, 6), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true }))
		end
		for _, entry in pets do
			local key = entryKeyOf(entry)
			local suggested = math.floor(math.max(25, Formula.sellValue(entry.rarity, entry.mutation) * 1.8 * (1 + 0.1 * (entry.grow or 0))))
			if marketPrices[key] == nil then
				marketPrices[key] = suggested
			end
			local row = card(106)
			local name = petDisplayName(entry.petId)
			if entry.mutation then
				name ..= ' - ' .. string.upper(entry.mutation)
			end
			Ui.label(row, { text = name .. '  x' .. tostring(entry.count or 1) .. '  |  Grow ' .. tostring(entry.grow or 0), position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -20, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = rarityColor(entry.rarity) })
			local priceLabel = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -20, 0, 26), textSize = 18, font = Theme.fontDisplay, color = Theme.gold })
			local function refreshPrice()
				priceLabel.Text = 'Price: ' .. Format.num(marketPrices[key] or suggested)
			end
			refreshPrice()
			Ui.button(row, { text = '-25%', size = UDim2.fromOffset(56, 30), position = UDim2.fromOffset(12, 66), color = Theme.paperAlt, textColor = Theme.ink, textSize = 12, onClick = function()
				marketPrices[key] = math.max(10, math.floor((marketPrices[key] or suggested) * 0.75))
				refreshPrice()
			end })
			Ui.button(row, { text = '+25%', size = UDim2.fromOffset(56, 30), position = UDim2.fromOffset(74, 66), color = Theme.paperAlt, textColor = Theme.ink, textSize = 12, onClick = function()
				marketPrices[key] = math.min(1000000000, math.floor((marketPrices[key] or suggested) * 1.25))
				refreshPrice()
			end })
			Ui.button(row, { text = 'List', size = UDim2.fromOffset(132, 32), position = UDim2.new(1, -12, 0, 64), anchor = Vector2.new(1, 0), color = Theme.gold, textColor = Theme.onAccent, textSize = Theme.text.small, onClick = function()
				Remotes.MarketAction:FireServer('list', key, marketPrices[key] or suggested)
			end })
			addRow(row)
		end
		local own = if data then data.own else nil
		if own and #own > 0 then
			section('Your listings')
			for _, item in own do
				local row = card(56)
				local name = petDisplayName(item.petId)
				if item.mutation then
					name ..= ' - ' .. string.upper(item.mutation)
				end
				Ui.label(row, { text = name .. '  -  ' .. Format.num(item.price) .. ' coins', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
				Ui.button(row, { text = 'Cancel', size = UDim2.fromOffset(92, 34), position = UDim2.new(1, -12, 0.5, 0), anchor = Vector2.new(1, 0.5), color = Theme.danger, textSize = Theme.text.small, onClick = function()
					Remotes.MarketAction:FireServer('cancel', item.id)
				end })
				addRow(row)
			end
		end
	end
end

local function buildTrade()
	local trade = tradeData
	if not trade then
		addRow(Ui.label(content, { text = 'No trade open. Open the Sky Board and tap Trade next to a player.', size = UDim2.new(1, 0, 0, 40), position = UDim2.fromOffset(4, 6), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true }))
		return
	end
	if trade.state == 'pending' then
		if trade.role == 'receiver' then
			addRow(Ui.label(content, { text = tostring(trade.otherName) .. ' wants to trade with you!', size = UDim2.new(1, 0, 0, 30), position = UDim2.fromOffset(4, 6), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink }))
			local row = Ui.new('Frame', { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1 })
			Ui.button(row, { text = 'Accept', size = UDim2.fromOffset(120, 38), position = UDim2.fromOffset(0, 3), color = Theme.green, textSize = Theme.text.body, onClick = function()
				Remotes.TradeAction:FireServer('respond', true)
			end })
			Ui.button(row, { text = 'Decline', size = UDim2.fromOffset(120, 38), position = UDim2.fromOffset(132, 3), color = Theme.danger, textSize = Theme.text.body, onClick = function()
				Remotes.TradeAction:FireServer('respond', false)
			end })
			addRow(row)
		else
			addRow(Ui.label(content, { text = 'Waiting for ' .. tostring(trade.otherName) .. ' to accept...', size = UDim2.new(1, 0, 0, 34), position = UDim2.fromOffset(4, 6), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.softInk }))
			local row = Ui.new('Frame', { Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1 })
			Ui.button(row, { text = 'Cancel', size = UDim2.fromOffset(120, 36), position = UDim2.fromOffset(0, 3), color = Theme.danger, textSize = Theme.text.body, onClick = function()
				Remotes.TradeAction:FireServer('cancel')
			end })
			addRow(row)
		end
		return
	end
	if trade.state ~= 'open' then
		return
	end
	section('Your offer')
	if #trade.myOffer.pets == 0 and trade.myOffer.coins == 0 then
		addRow(Ui.label(content, { text = 'Nothing offered yet.', size = UDim2.new(1, 0, 0, 26), position = UDim2.fromOffset(4, 4), textSize = Theme.text.tiny, color = Theme.softInk }))
	end
	for _, item in trade.myOffer.pets do
		local row = card(46)
		Ui.label(row, { text = item.name .. '  x' .. tostring(item.count), position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -110, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = rarityColor(item.rarity) })
		Ui.button(row, { text = 'Remove', size = UDim2.fromOffset(86, 30), position = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), color = Theme.danger, textSize = 12, onClick = function()
			Remotes.TradeAction:FireServer('offer', item.key, -item.count)
		end })
		addRow(row)
	end
	local coinRow = card(50)
	Ui.label(coinRow, { text = 'Coins: ' .. Format.num(trade.myOffer.coins), position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -230, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.gold })
	for i, delta in { -1000, -100, 100, 1000 } do
		Ui.button(coinRow, { text = if delta > 0 then '+' .. tostring(delta) else tostring(delta), size = UDim2.fromOffset(52, 30), position = UDim2.fromOffset(116 + (i - 1) * 56, 10), color = Theme.paperAlt, textColor = Theme.ink, textSize = 11, onClick = function()
			Remotes.TradeAction:FireServer('coins', delta)
		end })
	end
	addRow(coinRow)
	section('Add your pets')
	local state = Client.state
	local pets = if state then state.pets else {}
	if #pets == 0 then
		addRow(Ui.label(content, { text = 'No pets to offer.', size = UDim2.new(1, 0, 0, 28), position = UDim2.fromOffset(4, 4), textSize = Theme.text.tiny, color = Theme.softInk }))
	end
	for _, entry in pets do
		local key = entryKeyOf(entry)
		local offered = 0
		for _, item in trade.myOffer.pets do
			if item.key == key then
				offered = item.count
			end
		end
		local row = card(46)
		local name = petDisplayName(entry.petId)
		if entry.mutation then
			name ..= ' - ' .. string.upper(entry.mutation)
		end
		Ui.label(row, { text = name .. '  x' .. tostring((entry.count or 1) - offered) .. ' left', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -96, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = rarityColor(entry.rarity) })
		Ui.button(row, { text = 'Add', size = UDim2.fromOffset(72, 30), position = UDim2.new(1, -10, 0.5, 0), anchor = Vector2.new(1, 0.5), color = Theme.sky, textColor = Theme.onAccent, textSize = 12, enabled = (entry.count or 1) - offered > 0, onClick = function()
			Remotes.TradeAction:FireServer('offer', key, 1)
		end })
		addRow(row)
	end
	section(tostring(trade.otherName) .. "'s offer")
	if #trade.theirOffer.pets == 0 and trade.theirOffer.coins == 0 then
		addRow(Ui.label(content, { text = 'Nothing offered yet.', size = UDim2.new(1, 0, 0, 26), position = UDim2.fromOffset(4, 4), textSize = Theme.text.tiny, color = Theme.softInk }))
	end
	for _, item in trade.theirOffer.pets do
		local row = card(40)
		Ui.label(row, { text = item.name .. '  x' .. tostring(item.count), position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -28, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = rarityColor(item.rarity) })
		addRow(row)
	end
	if trade.theirOffer.coins > 0 then
		addRow(Ui.label(content, { text = 'Their coins: ' .. Format.num(trade.theirOffer.coins), size = UDim2.new(1, 0, 0, 26), position = UDim2.fromOffset(4, 4), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.gold }))
	end
	local actionRow = Ui.new('Frame', { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 })
	local confirmText = if trade.myConfirm then 'Waiting for them...' else if trade.theirConfirm then 'Confirm trade' else 'Confirm trade'
	Ui.button(actionRow, { text = confirmText, size = UDim2.fromOffset(180, 38), position = UDim2.fromOffset(0, 4), color = Theme.green, textSize = Theme.text.body, enabled = not trade.myConfirm, onClick = function()
		Remotes.TradeAction:FireServer('confirm')
	end })
	Ui.button(actionRow, { text = 'Cancel', size = UDim2.fromOffset(110, 38), position = UDim2.fromOffset(190, 4), color = Theme.danger, textSize = Theme.text.body, onClick = function()
		Remotes.TradeAction:FireServer('cancel')
	end })
	addRow(actionRow)
end

local function buildOdds()
	addRow(Ui.label(content, { text = '', name = 'OddsNote', size = UDim2.new(1, 0, 0, 34), position = UDim2.fromOffset(4, 4), textSize = Theme.text.tiny, font = Theme.fontBold, color = Theme.softInk, wrapped = true }))
	local note = content:FindFirstChild('OddsNote') :: TextLabel
	for _, rarity in Rarities.order do
		local def = Rarities.defs[rarity]
		local row = card(44)
		Ui.label(row, { text = Ui.rarityText(rarity), name = 'OddsRarity', position = UDim2.fromOffset(14, 0), size = UDim2.fromOffset(84, 44), textSize = Theme.text.small, font = Theme.fontBold, color = def.color })
		local barBg = Ui.new('Frame', { Size = UDim2.new(1, -190, 0, 12), Position = UDim2.new(0, 102, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Theme.paperAlt, BorderSizePixel = 0, Parent = row })
		Ui.corner(barBg, 6)
		local fill = Ui.new('Frame', { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = def.color, BorderSizePixel = 0, Parent = barBg })
		Ui.corner(fill, 6)
		local pct = Ui.label(row, { text = '', position = UDim2.new(1, -76, 0, 0), size = UDim2.fromOffset(64, 44), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, alignX = Enum.TextXAlignment.Right })
		onRefresh(function()
			local state = Client.state
			local rarityLabel = row:FindFirstChild('OddsRarity')
			if rarityLabel and rarityLabel:IsA('TextLabel') then
				rarityLabel.Text = Ui.rarityText(rarity)
			end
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
	section('Odds simulator')
	local simRow = card(74)
	local simLabel = Ui.label(simRow, { text = 'Run 100 simulated launches with your current luck.', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -124, 0, 52), textSize = Theme.text.tiny, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	Ui.button(simRow, {
		text = 'Simulate',
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.pink,
		textSize = Theme.text.small,
		onClick = function()
			local st = Client.state
			if not st then
				return
			end
			local luck = Client.luck()
			local forced = st.stats.pity >= LiveCfg.pityThreshold
			local counts: { [string]: number } = {}
			for _ = 1, 100 do
				local rarity = Formula.rollRarity(luck, forced, function()
					return math.random()
				end)
				counts[rarity] = (counts[rarity] or 0) + 1
			end
			local parts: { string } = {}
			for _, rarity in Rarities.order do
				local n = counts[rarity] or 0
				if n > 0 then
					table.insert(parts, Ui.rarityText(rarity) .. ' ' .. tostring(n))
				end
			end
			simLabel.Text = '100 launches: ' .. table.concat(parts, ', ')
		end,
	})
	addRow(simRow)
end

local function buildRewardsTab()
	local offRow = card(66)
	local offLabel = Ui.label(offRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -122, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.gold, wrapped = true })
	local offButton = Ui.button(offRow, {
		text = 'Collect',
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.gold,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.ClaimRequest:FireServer('offline')
		end,
	})
	onRefresh(function()
		local st = Client.state
		local offer = if st and st.flags then math.floor(tonumber(st.flags.offlineOffer) or 0) else 0
		offRow.Visible = offer > 0
		local digest = if st and st.flags then st.flags.offlineDigest else nil
		if digest then
			local hours = math.floor((tonumber(digest.elapsed) or 0) / 360) / 10
			local extra: { string } = {}
			if digest.capped then
				table.insert(extra, 'cap reached')
			end
			if digest.feeder then
				table.insert(extra, 'Auto Feeder worked')
			end
			if (tonumber(digest.affinity) or 0) > 0 then
				table.insert(extra, '+' .. tostring(digest.affinity) .. ' affinity')
			end
			offLabel.Text = string.format('Welcome back! %s h away. Offline coins: %s. %s', tostring(hours), Format.num(offer), table.concat(extra, '  |  '))
		else
			offLabel.Text = 'Welcome back! Offline earnings: ' .. Format.num(offer) .. ' coins from your pets while away'
		end
		Ui.setButtonEnabled(offButton, offer > 0)
	end)
	addRow(offRow)
	section('Gifts from friends')
	local giftRows: { Frame } = {}
	local giftLabels: { TextLabel } = {}
	local giftButtons: { TextButton } = {}
	for i = 1, 5 do
		local row = card(48)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = 'Collect',
			size = UDim2.fromOffset(88, 32),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.ClaimRequest:FireServer('gift:' .. tostring(i))
			end,
		})
		giftRows[i] = row
		giftLabels[i] = label
		giftButtons[i] = button
		addRow(row)
	end
	onRefresh(function()
		local st = Client.state
		local gifts = if st and st.flags then st.flags.gifts else nil
		for i = 1, 5 do
			local gift = gifts and gifts[i]
			if gift then
				giftRows[i].Visible = true
				giftLabels[i].Text = tostring(gift.from) .. ' sent ' .. Format.num(tonumber(gift.coins) or 0) .. ' coins'
				giftButtons[i].Text = 'Collect'
				Ui.setButtonEnabled(giftButtons[i], true)
			else
				giftRows[i].Visible = i == 1
				giftLabels[i].Text = if i == 1 then 'No gifts yet. Send one from the Sky Board!' else ''
				Ui.setButtonEnabled(giftButtons[i], false)
			end
		end
	end)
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

	section('Daily Wheel')
	local wheelRow = card(78)
	local wheelInfo = Ui.label(wheelRow, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -122, 0, 58), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	local wheelButton = Ui.button(wheelRow, {
		text = 'Spin',
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.pink,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.ClaimRequest:FireServer('wheel')
		end,
	})
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local today = os.date('!%Y-%m-%d')
		local spun = st.flags.lastWheel == today
		wheelInfo.Text = 'One free spin every day. Prizes: coins, Gears, pets, luck boosts and Lucky Balls.' .. (if spun then '  -  spun today' else '')
		if spun then
			wheelButton.Text = 'DONE'
			Ui.setButtonEnabled(wheelButton, false)
		else
			wheelButton.Text = 'Spin'
			Ui.setButtonEnabled(wheelButton, true)
		end
	end)
	addRow(wheelRow)

	section('Daily Contracts')
	local contractLabels: { TextLabel } = {}
	local contractButtons: { TextButton } = {}
	for i = 1, ExtrasAny.contracts.count do
		local row = card(52)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(88, 34),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.orange,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				local item = Client.state and Client.state.flags.contracts and Client.state.flags.contracts.items[i]
				if item then
					Remotes.ClaimRequest:FireServer('contract:' .. tostring(item.id))
				end
			end,
		})
		contractLabels[i] = label
		contractButtons[i] = button
		addRow(row)
	end
	onRefresh(function()
		local st = Client.state
		local contracts = st and st.flags and st.flags.contracts
		for i = 1, ExtrasAny.contracts.count do
			local item = contracts and contracts.items[i]
			local def: any = nil
			if item then
				for _, d in ExtrasAny.contracts.defs do
					if d.id == item.id then
						def = d
					end
				end
			end
			if item and def and st then
				local stat = def.stat
				local value = if stat == 'petsOwned' or stat == 'discoveries' or stat == 'gears' or stat == 'ascension' then Formula.achievementValue(st, stat) else (st.stats[stat] or 0)
				local progress = math.clamp(value - (item.base or 0), 0, def.goal)
				local rewardText = Format.num(def.coins or 0) .. ' coins' .. (if def.gears then ' + ' .. tostring(def.gears) .. ' Gears' else '')
				contractLabels[i].Text = string.format('%s  %d/%d  (+%s)', def.name, progress, def.goal, rewardText)
				contractButtons[i].Text = if item.claimed then 'DONE' else 'Claim'
				Ui.setButtonEnabled(contractButtons[i], not item.claimed and progress >= def.goal)
			else
				contractLabels[i].Text = '-'
				Ui.setButtonEnabled(contractButtons[i], false)
			end
		end
	end)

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

local function buildAchievementsTab()
	section('Achievements - claim rewards as you play')
	for _, def in ExtrasAny.achievements do
		local row = card(56)
		Ui.label(row, { text = def.name, position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -120, 0, 18), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		local sub = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 28), size = UDim2.new(1, -120, 0, 18), textSize = 10, color = Theme.softInk })
		local button = Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(88, 32),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.MetaAction:FireServer('ach', def.id)
			end,
		})
		onRefresh(function()
			local st = Client.state
			if not st then
				return
			end
			local claimed = st.flags.achClaimed ~= nil and st.flags.achClaimed[def.id] == true
			local value = Formula.achievementValue(st, def.stat)
			sub.Text = string.format('%d / %d  |  +%s coins%s', math.min(value, def.goal), def.goal, Format.num(def.coins), if def.gears then '  +' .. tostring(def.gears) .. ' Gears' else '')
			if claimed then
				button.Text = 'DONE'
				Ui.setButtonEnabled(button, false)
			elseif value >= def.goal then
				button.Text = 'Claim'
				Ui.setButtonEnabled(button, true)
			else
				button.Text = 'Locked'
				Ui.setButtonEnabled(button, false)
			end
		end)
		addRow(row)
	end
end

local function buildSeasonTab()
	local idxNow = Formula.seasonIndex()
	local header = card(110)
	Ui.label(header, { text = 'Season Pass', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 22), textSize = Theme.text.title, font = Theme.fontBold, color = Theme.ink })
	local info = Ui.label(header, { text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -28, 0, 30), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	local premButton = Ui.button(header, {
		text = 'Buy pass',
		size = UDim2.fromOffset(170, 34),
		position = UDim2.fromOffset(12, 68),
		color = Theme.pink,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.MetaAction:FireServer('season_premium')
		end,
	})
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local season = st.season
		local xp = 0
		local premium = false
		if season and season.id == idxNow then
			xp = season.xp or 0
			premium = season.premium == true
		end
		local tier = Formula.seasonTier(xp)
		info.Text = string.format('Tier %d / %d  |  %s XP  |  %s', tier, Extras.season.tiers, Format.num(xp), if premium then 'PREMIUM ACTIVE' else 'Free track')
		if premium then
			premButton.Text = 'PASS ACTIVE'
			Ui.setButtonEnabled(premButton, false)
		else
			premButton.Text = 'Premium ' .. Format.num(Extras.season.premiumCost)
			Ui.setButtonEnabled(premButton, st.coins >= Extras.season.premiumCost)
		end
	end)
	addRow(header)
	section('Tiers')
	for tier = 1, Extras.season.tiers do
		local row = card(48)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -110, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(86, 30),
			position = UDim2.new(1, -10, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.green,
			textSize = 12,
			onClick = function()
				Remotes.MetaAction:FireServer('season_claim', tier)
			end,
		})
		onRefresh(function()
			local st = Client.state
			if not st then
				return
			end
			local season = st.season
			local xp = 0
			local claimed: any = {}
			if season and season.id == idxNow then
				xp = season.xp or 0
				claimed = season.claimed or {}
			end
			local current = Formula.seasonTier(xp)
			local isClaimed = claimed[tostring(tier)] == true
			local gears = if tier % 5 == 0 then 2 else 1
			label.Text = string.format('Tier %d  -  %s coins + %d Gear%s', tier, Format.num(tier * 400), gears, if gears > 1 then 's' else '')
			if isClaimed then
				button.Text = 'DONE'
				Ui.setButtonEnabled(button, false)
			elseif current >= tier then
				button.Text = 'Claim'
				Ui.setButtonEnabled(button, true)
			else
				button.Text = 'Locked'
				Ui.setButtonEnabled(button, false)
			end
		end)
		addRow(row)
	end
end

local function buildGuildTab()
	local data = guildData
	if data then
		local head = card(130)
		Ui.label(head, { text = data.name or 'Guild', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 24), textSize = Theme.text.title, font = Theme.fontDisplay, color = Theme.ink })
		Ui.label(head, { text = string.format('Code: %s  |  Level %d / %d', tostring(data.id or ''), data.level or 0, data.maxLevel or 20), position = UDim2.fromOffset(14, 38), size = UDim2.new(1, -28, 0, 18), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.violet })
		Ui.label(head, { text = string.format('Bank %s / %s  |  +%d%% luck for every member', Format.num(data.bank or 0), Format.num(data.next or 0), math.floor((data.bonus or 0) * 100 + 0.5)), position = UDim2.fromOffset(14, 58), size = UDim2.new(1, -28, 0, 32), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
		addRow(head)
		section('Donate to level up the guild')
		local donateRow = card(56)
		Ui.label(donateRow, { text = 'Donate coins', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -260, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink })
		for i, amount in { 1000, 10000, 100000 } do
			Ui.button(donateRow, {
				text = Format.num(amount),
				size = UDim2.fromOffset(78, 32),
				position = UDim2.new(1, -12 - (3 - i) * 84, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.gold,
				textColor = Theme.onAccent,
				textSize = 11,
				onClick = function()
					Remotes.MetaAction:FireServer('guild_donate', amount)
				end,
			})
		end
		addRow(donateRow)
		section('Members')
		for _, member in data.members or {} do
			local row = card(42)
			Ui.label(row, { text = tostring(member.name) .. (if member.owner then '  (Leader)' else ''), position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -28, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = if member.owner then Theme.gold else Theme.ink })
			addRow(row)
		end
		local leaveRow = card(54)
		Ui.button(leaveRow, {
			text = 'Leave guild',
			size = UDim2.fromOffset(140, 34),
			position = UDim2.new(0.5, 0, 0.5, 0),
			anchor = Vector2.new(0.5, 0.5),
			color = Theme.danger,
			textSize = Theme.text.small,
			onClick = function()
				Remotes.MetaAction:FireServer('guild_leave')
			end,
		})
		addRow(leaveRow)
		return
	end
	section('Create a guild')
	local createRow = card(60)
	local nameBox = Ui.new('TextBox', {
		Name = 'GuildName',
		Size = UDim2.new(1, -116, 0, 38),
		Position = UDim2.fromOffset(10, 11),
		BackgroundColor3 = Theme.paperAlt,
		BackgroundTransparency = 0,
		Text = '',
		PlaceholderText = 'Guild name',
		PlaceholderColor3 = Theme.softInk,
		TextColor3 = Theme.ink,
		TextSize = Theme.text.small,
		Font = Theme.fontBold,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		Parent = createRow,
	})
	Ui.corner(nameBox, 12)
	Ui.padding(nameBox, 0, 10, 0, 10)
	Ui.button(createRow, {
		text = 'Create',
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.violet,
		textSize = Theme.text.small,
		onClick = function()
			if #nameBox.Text >= 3 then
				Remotes.MetaAction:FireServer('guild_create', nameBox.Text)
			end
		end,
	})
	addRow(createRow)
	section('Join a guild')
	local joinRow = card(60)
	local codeBox = Ui.new('TextBox', {
		Name = 'GuildCode',
		Size = UDim2.new(1, -116, 0, 38),
		Position = UDim2.fromOffset(10, 11),
		BackgroundColor3 = Theme.paperAlt,
		BackgroundTransparency = 0,
		Text = '',
		PlaceholderText = 'Guild code',
		PlaceholderColor3 = Theme.softInk,
		TextColor3 = Theme.ink,
		TextSize = Theme.text.small,
		Font = Theme.fontBold,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		Parent = joinRow,
	})
	Ui.corner(codeBox, 12)
	Ui.padding(codeBox, 0, 10, 0, 10)
	Ui.button(joinRow, {
		text = 'Join',
		size = UDim2.fromOffset(96, 36),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.sky,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			if #codeBox.Text >= 3 then
				Remotes.MetaAction:FireServer('guild_join', codeBox.Text)
			end
		end,
	})
	addRow(joinRow)
	addRow(Ui.label(content, { text = 'Guild members share bonus luck that grows as the guild bank levels up. Donate coins to level it.', size = UDim2.new(1, -8, 0, 32), position = UDim2.fromOffset(4, 4), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true }))
end

local function bonusCard(action: string, color: Color3): (TextLabel, TextButton)
	local row = card(78)
	local info = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -132, 0, 58), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	local button = Ui.button(row, {
		text = '',
		size = UDim2.fromOffset(104, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = color,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.MetaAction:FireServer(action)
		end,
	})
	addRow(row)
	return info, button
end

local function buildExtrasTab()
	section('Companion ability')
	local abRow = card(96)
	local abLabel = Ui.label(abRow, { text = '', position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -132, 0, 80), textSize = Theme.text.tiny, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	local abButton = Ui.button(abRow, {
		text = 'Use',
		size = UDim2.fromOffset(104, 38),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.pink,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		onClick = function()
			local st = Client.state
			local companion = st and Formula.companionActive(st)
			local persona = companion and companion.persona
			local def = if persona then ExtrasAny.abilities.defs[persona] else nil
			Remotes.MetaAction:FireServer('ability')
			if def then
				local color = Color3.fromRGB(255, 150, 220)
				WorldFx.sayCompanion(Client.player, tostring(def.voice or '!'), color)
				WorldFx.abilityBurst(Client.player, color)
				Client.playSound('petPop', 0.8, 0.9 + math.random() * 0.5)
			end
		end,
	})
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local companion = Formula.companionActive(st)
		if not companion then
			abLabel.Text = 'Equip a companion pet in Pets > Index to unlock its personality ability.'
			abButton.Text = 'None'
			Ui.setButtonEnabled(abButton, false)
			return
		end
		local persona = companion.persona
		local def = if persona then ExtrasAny.abilities.defs[persona] else nil
		if not def then
			abLabel.Text = petDisplayName(companion.petId) .. ' has no personality ability yet. Hatch or fuse pets to find one.'
			abButton.Text = 'None'
			Ui.setButtonEnabled(abButton, false)
			return
		end
		local pdef = if persona then ExtrasAny.personalities.defs[persona] else nil
		local left = math.max(0, math.floor((tonumber(st.flags.abilityAt) or 0) + ExtrasAny.abilities.cooldown - os.time()))
		abLabel.Text = petDisplayName(companion.petId) .. ' (' .. (if pdef then pdef.name else tostring(persona)) .. ') - ' .. def.name .. ': ' .. def.desc
		if left > 0 then
			abButton.Text = Format.time(left)
			Ui.setButtonEnabled(abButton, false)
		else
			abButton.Text = 'Use'
			Ui.setButtonEnabled(abButton, true)
		end
	end)
	addRow(abRow)
	section('Daily freebies')
	local today = os.date('!%Y-%m-%d', os.time())
	local chestInfo, chestButton = bonusCard('daily_chest', Theme.gold)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local claimed = st.flags.dailyChest == today
		chestInfo.Text = 'Daily Gift Chest - free coins, with a chance at Gears and a Lucky Ball.' .. (if claimed then '  Opened today.' else '  Ready to open!')
		chestButton.Text = if claimed then 'OPENED' else 'Open'
		Ui.setButtonEnabled(chestButton, not claimed)
	end)
	local cafeInfo, cafeButton = bonusCard('cafe', Theme.pink)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local done = st.flags.lastCafe == today
		cafeInfo.Text = 'Pet Café - every pet gets +' .. tostring(ExtrasAny.bonus.cafe.growth) .. ' growth and +' .. tostring(ExtrasAny.bonus.cafe.affinity) .. ' affinity.' .. (if done then '  Visited today.' else '  Open today!')
		cafeButton.Text = if done then 'VISITED' else 'Visit'
		Ui.setButtonEnabled(cafeButton, not done)
	end)
	local toyInfo, toyButton = bonusCard('toybox', Theme.sky)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local done = st.flags.lastToybox == today
		toyInfo.Text = 'Pet Toybox - every pet gains +' .. tostring(ExtrasAny.bonus.toybox.affinity) .. ' affinity.' .. (if done then '  Played today.' else '  Ready to play!')
		toyButton.Text = if done then 'PLAYED' else 'Play'
		Ui.setButtonEnabled(toyButton, not done)
	end)
	section('Timed bonuses')
	local supplyInfo, supplyButton = bonusCard('supply', Theme.green)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local cooldown = ExtrasAny.bonus.supply.cooldown
		local left = math.max(0, cooldown - (os.time() - (tonumber(st.flags.lastSupply) or 0)))
		supplyInfo.Text = 'Supply Drop - coins and a chance at Gears and a Lucky Ball. Cooldown ' .. Format.time(cooldown) .. '.'
		if left > 0 then
			supplyButton.Text = Format.time(left)
			Ui.setButtonEnabled(supplyButton, false)
		else
			supplyButton.Text = 'Open'
			Ui.setButtonEnabled(supplyButton, true)
		end
	end)
	local paradeInfo, paradeButton = bonusCard('parade', Theme.violet)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local def = ExtrasAny.bonus.parade
		local now = os.time()
		local left = math.max(0, def.cooldown - (now - (tonumber(st.flags.lastParade) or 0)))
		local active = (tonumber(st.flags.paradeUntil) or 0) > now
		paradeInfo.Text = string.format('Pet Parade - pets celebrate with +%d%% coins and luck for %ds. Cooldown %s.', math.floor(def.coinMult * 100 + 0.5), def.duration, Format.time(def.cooldown))
		if active then
			paradeButton.Text = 'ACTIVE'
			Ui.setButtonEnabled(paradeButton, false)
		elseif left > 0 then
			paradeButton.Text = Format.time(left)
			Ui.setButtonEnabled(paradeButton, false)
		else
			paradeButton.Text = 'Start'
			Ui.setButtonEnabled(paradeButton, true)
		end
	end)
	local meteorInfo, meteorButton = bonusCard('meteor', Theme.orange)
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local def = ExtrasAny.bonus.meteor
		local now = os.time()
		local left = math.max(0, def.cooldown - (now - (tonumber(st.flags.lastMeteor) or 0)))
		local active = (tonumber(st.flags.meteorUntil) or 0) > now
		meteorInfo.Text = string.format('Meteor Shower - +%d%% luck for %ds and extra mutation chance.', def.luckBoost / 2, def.duration)
		if active then
			meteorButton.Text = 'ACTIVE'
			Ui.setButtonEnabled(meteorButton, false)
		elseif left > 0 then
			meteorButton.Text = Format.time(left)
			Ui.setButtonEnabled(meteorButton, false)
		else
			meteorButton.Text = 'Call'
			Ui.setButtonEnabled(meteorButton, true)
		end
	end)
	section('Map landmarks')
	local lmRow = card(58)
	local lmLabel = Ui.label(lmRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -28, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local marks = st.flags.landmarks or {}
		local found = 0
		for _ in pairs(marks) do
			found += 1
		end
		lmLabel.Text = 'Landmarks discovered: ' .. tostring(found) .. ' / 13 - explore every island in Sky Harbor for one-time rewards!'
	end)
	addRow(lmRow)
	section('Hatch history')
	local logRow = card(150)
	local logLabel = Ui.label(logRow, { text = '', position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -28, 0, 130), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	onRefresh(function()
		local st = Client.state
		if not st then
			return
		end
		local log = st.flags.hatchLog
		if type(log) ~= 'table' or #log == 0 then
			logLabel.Text = 'No hatches yet - launch a pet from your machine!'
			return
		end
		local lines: { string } = {}
		local count = math.min(#log, 8)
		for i = 1, count do
			local entry = log[i]
			local name = petDisplayName(tostring(entry.petId))
			local rarity = tostring(entry.rarity or '?')
			local mut = if type(entry.mutation) == 'string' and entry.mutation ~= '' then ' [' .. entry.mutation .. ']' else ''
			local ago = math.max(0, os.time() - (tonumber(entry.at) or os.time()))
			table.insert(lines, string.format('%s%s - %s (%s ago)', name, mut, rarity, Format.time(ago)))
		end
		logLabel.Text = table.concat(lines, '\n')
	end)
	addRow(logRow)
end

local function buildRewards()
	local tab = panelTab.rewards or 'Rewards'
	tabs({ 'Rewards', 'Ach', 'Season', 'Guild', 'Extras' }, tab, function(name)
		panelTab.rewards = name
		show('rewards')
	end)
	if tab == 'Ach' then
		buildAchievementsTab()
	elseif tab == 'Season' then
		buildSeasonTab()
	elseif tab == 'Guild' then
		buildGuildTab()
		Remotes.MetaAction:FireServer('guild_sync')
	elseif tab == 'Extras' then
		buildExtrasTab()
	else
		buildRewardsTab()
	end
end

local settingsDefs = {
	{ key = 'reduceMotion', label = 'Reduce Motion' },
	{ key = 'music', label = 'Music' },
	{ key = 'sound', label = 'Sound' },
	{ key = 'lowFx', label = 'Low Effects' },
	{ key = 'shake', label = 'Camera Shake' },
	{ key = 'colorblind', label = 'Colorblind Rarity Symbols' },
	{ key = 'holdConfirm', label = 'Hold to Confirm Big Purchases' },
	{ key = 'autoSellDupes', label = 'Auto-Sell Duplicate Pets' },
	{ key = 'autoFeed', label = 'Auto-Feed Pets (coins)' },
	{ key = 'autoDaily', label = 'Auto-Claim Daily Reward' },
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
	local scaleRow = card(54)
	local scaleLabel = Ui.label(scaleRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -160, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	Ui.button(scaleRow, {
		text = '-',
		size = UDim2.fromOffset(44, 32),
		position = UDim2.new(1, -112, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		onClick = function()
			Remotes.SettingsRequest:FireServer('uiScale', math.clamp(Client.uiScale() - 0.1, 0.8, 1.3))
		end,
	})
	Ui.button(scaleRow, {
		text = '+',
		size = UDim2.fromOffset(44, 32),
		position = UDim2.new(1, -62, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		onClick = function()
			Remotes.SettingsRequest:FireServer('uiScale', math.clamp(Client.uiScale() + 0.1, 0.8, 1.3))
		end,
	})
	onRefresh(function()
		scaleLabel.Text = string.format('UI Scale  %d%%', math.floor(Client.uiScale() * 100 + 0.5))
	end)
	addRow(scaleRow)
	local textRow = card(54)
	local textLabel = Ui.label(textRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -160, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	Ui.button(textRow, {
		text = '-',
		size = UDim2.fromOffset(44, 32),
		position = UDim2.new(1, -112, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		onClick = function()
			Remotes.SettingsRequest:FireServer('textScale', math.clamp(math.floor(Client.textScale() * 20 + 0.5) / 20 - 0.1, 0.8, 1.3))
		end,
	})
	Ui.button(textRow, {
		text = '+',
		size = UDim2.fromOffset(44, 32),
		position = UDim2.new(1, -62, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		onClick = function()
			Remotes.SettingsRequest:FireServer('textScale', math.clamp(math.floor(Client.textScale() * 20 + 0.5) / 20 + 0.1, 0.8, 1.3))
		end,
	})
	onRefresh(function()
		textLabel.Text = string.format('Text Size  %d%%', math.floor(Client.textScale() * 100 + 0.5))
	end)
	addRow(textRow)
	local volRow = card(54)
	local volLabel = Ui.label(volRow, { text = '', position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -160, 1, 0), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
	Ui.button(volRow, {
		text = '-',
		size = UDim2.fromOffset(44, 32),
		position = UDim2.new(1, -112, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		onClick = function()
			Remotes.SettingsRequest:FireServer('musicVolume', math.clamp(Client.musicVolume() - 0.1, 0, 1))
		end,
	})
	Ui.button(volRow, {
		text = '+',
		size = UDim2.fromOffset(44, 32),
		position = UDim2.new(1, -62, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		onClick = function()
			Remotes.SettingsRequest:FireServer('musicVolume', math.clamp(Client.musicVolume() + 0.1, 0, 1))
		end,
	})
	onRefresh(function()
		volLabel.Text = string.format('Music Volume  %d%%', math.floor(Client.musicVolume() * 100 + 0.5))
	end)
	addRow(volRow)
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
		local coverData = Client.leaderboard and Client.leaderboard.covers or {}
		local ids: { string } = {}
		for _, player in players do
			table.insert(ids, tostring(player.UserId))
			local cover = coverData[tostring(player.UserId)]
			if type(cover) == 'table' then
				table.insert(ids, tostring(cover.filter or '') .. ':' .. tostring(cover.image or ''))
			end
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
			local row = card(100)
			Ui.label(row, { name = 'Name', text = player.DisplayName, position = UDim2.fromOffset(14, 10), size = UDim2.new(1, -220, 0, 22), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
			local cover = coverData[tostring(player.UserId)]
			local coverLabel = Ui.label(row, { name = 'Cover', text = '', position = UDim2.fromOffset(14, 34), size = UDim2.new(1, -220, 0, 18), textSize = Theme.text.tiny, color = Theme.softInk })
			if type(cover) == 'table' then
				coverLabel.Text = 'Cover photo: ' .. tostring(cover.filter or 'None') .. ' filter'
				local image = tostring(cover.image or '')
				if image ~= '' then
					local frameImg = Ui.new('ImageLabel', {
						Name = 'CoverImage',
						Size = UDim2.fromOffset(84, 42),
						Position = UDim2.new(1, -94, 0, 52),
						BackgroundColor3 = Color3.fromRGB(40, 48, 100),
						BorderSizePixel = 0,
						ScaleType = Enum.ScaleType.Crop,
						Image = if string.sub(image, 1, 13) == 'rbxassetid://' then image else 'rbxassetid://' .. image,
						Parent = row,
					})
					Ui.corner(frameImg, 8)
				end
			else
				coverLabel.Text = 'No cover photo yet'
			end
			Ui.button(row, {
				text = 'Trade',
				size = UDim2.fromOffset(60, 34),
				position = UDim2.new(1, -188, 0, 10),
				anchor = Vector2.new(1, 0),
				color = Theme.violet,
				textSize = Theme.text.small,
				onClick = function()
					if player.UserId ~= Client.player.UserId then
						Remotes.TradeAction:FireServer('request', player.UserId)
						Hud.toast('Trade request sent', 'info')
					end
				end,
			})
			Ui.button(row, {
				text = 'Like',
				size = UDim2.fromOffset(56, 34),
				position = UDim2.new(1, -122, 0, 10),
				anchor = Vector2.new(1, 0),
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
				position = UDim2.new(1, -12, 0, 10),
				anchor = Vector2.new(1, 0),
				color = Theme.sky,
				textColor = Theme.onAccent,
				textSize = Theme.text.small,
				onClick = function()
					Remotes.VisitRequest:FireServer(player.UserId)
					Panels.close()
				end,
			})
			Ui.button(row, {
				text = 'Gift ' .. Format.num(ExtrasAny.gifts.coinCost),
				size = UDim2.fromOffset(136, 34),
				position = UDim2.fromOffset(12, 56),
				color = Theme.gold,
				textColor = Theme.onAccent,
				textSize = Theme.text.small,
				onClick = function()
					if player.UserId ~= Client.player.UserId then
						Remotes.MetaAction:FireServer('gift', player.UserId)
					end
				end,
			})
			Ui.button(row, {
				text = 'Wave + sign',
				size = UDim2.fromOffset(136, 34),
				position = UDim2.fromOffset(156, 56),
				color = Theme.pink,
				textSize = Theme.text.small,
				onClick = function()
					if player.UserId ~= Client.player.UserId then
						Remotes.MetaAction:FireServer('guest', player.UserId, 'Waved at your workshop!')
					end
				end,
			})
			addRow(row)
			visitRows[player.UserId] = row
		end
	end
	onRefresh(refreshVisit)
	refreshVisit()
	section('Your guestbook')
	local bookLabel = Ui.label(content, { text = '', size = UDim2.new(1, -8, 0, 30), position = UDim2.fromOffset(4, 6), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
	addRow(bookLabel)
	onRefresh(function()
		local st = Client.state
		local book = if st and st.flags then st.flags.guestbook else nil
		if book and #book > 0 then
			local lines: { string } = {}
			for _, note in book do
				table.insert(lines, tostring(note.from) .. ': ' .. tostring(note.text))
			end
			bookLabel.Text = table.concat(lines, '\n')
			bookLabel.Size = UDim2.new(1, -8, 0, 18 * #book + 10)
		else
			bookLabel.Text = 'No notes yet. Wave at a friend to sign their guestbook and they will sign yours!'
			bookLabel.Size = UDim2.new(1, -8, 0, 30)
		end
	end)
end

local function buildExpeditions()
	section('Report card')
	local reportRow = card(96)
	local reportLabel = Ui.label(reportRow, { text = '', position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -132, 0, 80), textSize = Theme.text.tiny, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	local reportButton = Ui.button(reportRow, {
		text = 'Dismiss',
		size = UDim2.fromOffset(104, 36),
		position = UDim2.new(1, -12, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.small,
		onClick = function()
			Remotes.MetaAction:FireServer('expedition_dismiss')
		end,
	})
	onRefresh(function()
		local st = Client.state
		local report = st and st.expeditions and st.expeditions.lastReport
		if type(report) ~= 'table' then
			reportLabel.Text = 'No report yet. Send pets on an expedition and come back when the timer ends!'
			reportButton.Visible = false
			return
		end
		reportButton.Visible = true
		local lines: { string } = {}
		table.insert(lines, tostring(report.missionName or 'Expedition') .. ' complete!')
		table.insert(lines, '+' .. Format.num(tonumber(report.coins) or 0) .. ' coins, ' .. tostring(report.gears or 0) .. ' Gears, +' .. tostring(report.xp or 0) .. ' Season XP')
		if type(report.essence) == 'number' and report.essence > 0 then
			table.insert(lines, '+' .. tostring(report.essence) .. ' mutation essence')
		end
		if type(report.pets) == 'table' then
			for _, found in report.pets do
				local mut = if type(found.mutation) == 'string' and found.mutation ~= '' then ' [' .. found.mutation .. ']' else ''
				table.insert(lines, 'Found ' .. tostring(found.name) .. mut .. ' (' .. tostring(found.rarity) .. ')' .. (if found.sold then ' - sold for ' .. Format.num(tonumber(found.value) or 0) else ' - added to pen'))
			end
		end
		reportLabel.Text = table.concat(lines, '\n')
	end)
	addRow(reportRow)
	section('Active expeditions')
	local slots: { any } = {}
	for i = 1, ExtrasAny.expeditions.maxSlots do
		local row = card(76)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -124, 0, 60), textSize = Theme.text.tiny, font = Theme.fontBold, color = Theme.ink, wrapped = true })
		local button = Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(104, 36),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.green,
			textSize = Theme.text.small,
			onClick = function()
				local st = Client.state
				local item = st and st.expeditions and st.expeditions.active[i]
				if type(item) == 'table' then
					Remotes.MetaAction:FireServer('expedition_claim', item.uid)
				end
			end,
		})
		slots[i] = { row = row, label = label, button = button }
		addRow(row)
	end
	onRefresh(function()
		local st = Client.state
		local active = if st and st.expeditions and st.expeditions.active then st.expeditions.active else {}
		for i, slot in slots do
			local item = active[i]
			if type(item) == 'table' then
				slot.row.Visible = true
				local names: { string } = {}
				for _, sent in item.pets or {} do
					table.insert(names, petDisplayName(tostring(sent.petId)))
				end
				local left = (tonumber(item.endsAt) or 0) - os.time()
				if left > 0 then
					slot.label.Text = tostring(item.name) .. '  -  ' .. Format.time(left) .. ' left\nPets: ' .. table.concat(names, ', ')
					slot.button.Text = 'Busy'
					Ui.setButtonEnabled(slot.button, false)
				else
					slot.label.Text = tostring(item.name) .. '  -  READY!\nPets: ' .. table.concat(names, ', ')
					slot.button.Text = 'Claim'
					Ui.setButtonEnabled(slot.button, true)
				end
			else
				slot.row.Visible = i == 1
				if i == 1 then
					slot.label.Text = 'No active expeditions. Pick 1-3 pets and send them on a mission below.'
					slot.button.Text = 'Empty'
					Ui.setButtonEnabled(slot.button, false)
				end
			end
		end
	end)
	section('Choose 1-3 pets to send')
	local st = Client.state
	local petKeys: { any } = {}
	if st then
		for _, entry in st.pets do
			local avail = (entry.count or 1) - (entry.busy or 0)
			if avail > 0 then
				table.insert(petKeys, { key = entryKeyOf(entry), label = petDisplayName(entry.petId) .. '  x' .. tostring(avail), rarity = entry.rarity })
			end
		end
	end
	if #petKeys == 0 then
		addRow(Ui.label(content, { text = 'No free pets to send right now.', size = UDim2.new(1, -8, 0, 26), position = UDim2.fromOffset(4, 4), textSize = Theme.text.small, color = Theme.softInk, wrapped = true }))
	else
		local selectButtons: { [string]: TextButton } = {}
		for _, pk in petKeys do
			local row = card(50)
			Ui.label(row, { text = pk.label, position = UDim2.fromOffset(14, 0), size = UDim2.new(1, -120, 1, 0), textSize = Theme.text.small, font = Theme.fontBold, color = rarityColor(pk.rarity) })
			local pick = Ui.button(row, {
				text = 'Pick',
				size = UDim2.fromOffset(88, 32),
				position = UDim2.new(1, -12, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.sky,
				textColor = Theme.onAccent,
				textSize = Theme.text.small,
				onClick = function()
					if expeditionSelected[pk.key] then
						expeditionSelected[pk.key] = nil
						local idx = table.find(expeditionOrder, pk.key)
						if idx then
							table.remove(expeditionOrder, idx)
						end
					elseif #expeditionOrder < 3 then
						expeditionSelected[pk.key] = true
						table.insert(expeditionOrder, pk.key)
					end
					runRefresh()
				end,
			})
			selectButtons[pk.key] = pick
			addRow(row)
		end
		onRefresh(function()
			for key, pick in selectButtons do
				local picked = expeditionSelected[key] == true
				pick.Text = if picked then 'Picked' else 'Pick'
				Ui.setButtonColor(pick, if picked then Theme.green else Theme.sky)
				Ui.setButtonEnabled(pick, picked or #expeditionOrder < 3)
			end
		end)
	end
	section('Missions')
	for _, def in ExtrasAny.expeditions.missions do
		local row = card(84)
		local duration = math.floor((tonumber(def.minutes) or 5) * 60)
		local rewardBits: { string } = { '+' .. Format.num(def.coins) .. ' coins' }
		if (def.gears or 0) > 0 then
			table.insert(rewardBits, '+' .. tostring(def.gears) .. ' Gears')
		end
		if (def.petChance or 0) > 0 then
			table.insert(rewardBits, tostring(math.floor(def.petChance * 100 + 0.5)) .. '% rare pet')
		end
		Ui.label(row, { text = def.name, position = UDim2.fromOffset(14, 8), size = UDim2.new(1, -130, 0, 20), textSize = Theme.text.body, font = Theme.fontBold, color = Theme.ink })
		Ui.label(row, { text = Format.time(duration) .. '  |  ' .. table.concat(rewardBits, '  |  '), position = UDim2.fromOffset(14, 30), size = UDim2.new(1, -130, 0, 42), textSize = Theme.text.tiny, color = Theme.softInk, wrapped = true })
		local missionId = def.id
		local send = Ui.button(row, {
			text = 'Send',
			size = UDim2.fromOffset(104, 38),
			position = UDim2.new(1, -12, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.pink,
			textColor = Theme.onAccent,
			textSize = Theme.text.small,
			onClick = function()
				if #expeditionOrder == 0 then
					Hud.toast('Pick 1-3 pets first', 'warn')
					return
				end
				local keysCopy = table.clone(expeditionOrder)
				Remotes.MetaAction:FireServer('expedition_start', missionId, keysCopy)
				expeditionSelected = {}
				expeditionOrder = {}
				runRefresh()
			end,
		})
		onRefresh(function()
			local state = Client.state
			local activeList = state and state.expeditions and state.expeditions.active
			local activeCount = if type(activeList) == 'table' then #activeList else 0
			local freeSlots = ExtrasAny.expeditions.maxSlots - activeCount
			local pickedCount = #expeditionOrder
			if pickedCount == 0 then
				send.Text = 'Pick pets'
			elseif freeSlots <= 0 then
				send.Text = 'Slots full'
			else
				send.Text = 'Send (' .. tostring(pickedCount) .. ')'
			end
			Ui.setButtonEnabled(send, pickedCount > 0 and freeSlots > 0)
		end)
		addRow(row)
	end
end

local builders: { [string]: () -> () } = {
	shop = buildShop,
	build = buildBuild,
	pets = buildPets,
	odds = buildOdds,
	rewards = buildRewards,
	settings = buildSettings,
	visit = buildVisit,
	market = buildMarket,
	trade = buildTrade,
	expeditions = buildExpeditions,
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
		panelTab.pets = 'Ranks'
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
	if name == 'market' and marketData == nil then
		Remotes.MarketAction:FireServer('browse', 1)
	end
	scroll.CanvasPosition = Vector2.new(0, 0)
	builtWidth = bodyWidth()
	if name == 'pets' and (panelTab.pets == nil or panelTab.pets == 'Index') then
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
	if Client.reducedMotion() then
		scrim.BackgroundTransparency = 0.42
		sheet.Position = UDim2.fromScale(0.5, 0.5)
		sheetScale.Scale = 1
	else
		scrim.BackgroundTransparency = 0.85
		TweenService:Create(scrim, TweenInfo.new(Theme.motion.base), { BackgroundTransparency = 0.42 }):Play()
		sheet.Position = UDim2.new(0.5, 0, 0.5, 22)
		sheetScale.Scale = 0.94
		local tween = TweenService:Create(sheet, TweenInfo.new(Theme.motion.base, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.fromScale(0.5, 0.5) })
		slideTween = tween
		tween:Play()
		TweenService:Create(sheetScale, TweenInfo.new(Theme.motion.base, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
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

	sheet = Ui.new('Frame', {
		Name = 'Sheet',
		Size = UDim2.fromOffset(480, 520),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.paper,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 2,
		Parent = gui,
	})
	sheetScale = Instance.new('UIScale')
	sheetScale.Parent = sheet
	Ui.corner(sheet, Theme.radius.panel)
	Ui.stroke(sheet, Theme.line, 0.0, 4)
	Ui.gradient(sheet, Theme.paper, Color3.fromRGB(74, 52, 198), 115)

	local header = Ui.new('Frame', { Name = 'Header', Size = UDim2.new(1, 0, 0, 62), BackgroundTransparency = 1, Parent = sheet })
	badge = Ui.new('Frame', { Name = 'Badge', Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(14, 13), BackgroundColor3 = Theme.paperAlt, BorderSizePixel = 0, Parent = header })
	Ui.corner(badge, 12)
	badgeIcon = Ui.new('Frame', { Name = 'Icon', Size = UDim2.fromOffset(36, 36), BackgroundTransparency = 1, Parent = badge })
	titleLabel = Ui.label(header, { name = 'Title', text = '', position = UDim2.fromOffset(60, 0), size = UDim2.new(1, -124, 1, 0), textSize = 30, font = Theme.fontDisplay, color = Theme.ink })
	titleLabel.TextStrokeTransparency = 0.2
	titleLabel.TextStrokeColor3 = Theme.line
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
	local tween = TweenService:Create(sheet, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0.5, 16) })
	slideTween = tween
	tween:Play()
	TweenService:Create(sheetScale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.95 }):Play()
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
		panelTab.pets = 'Ranks'
		name = 'pets'
	end
	if currentName == name then
		Panels.close()
		return
	end
	show(name)
end

function Panels.setMarket(payload: any)
	marketData = payload
	if currentName == 'market' then
		show('market')
	end
end

function Panels.setGuild(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	local guild = payload.guild
	local members = if type(guild) == 'table' and type(guild.members) == 'table' then guild.members else {}
	local sig = if type(guild) == 'table' then tostring(guild.id) .. ':' .. tostring(guild.name) .. ':' .. tostring(guild.bank) .. ':' .. tostring(#members) .. ':' .. tostring(guild.owner) else 'none'
	guildData = if type(guild) == 'table' then guild else nil
	if sig ~= guildSig then
		guildSig = sig
		if currentName == 'rewards' and panelTab.rewards == 'Guild' then
			show('rewards')
		end
	end
end

function Panels.setTrade(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	if payload.state == 'closed' then
		tradeData = nil
		local message = payload.message
		if type(message) == 'string' and message ~= '' then
			Hud.toast(message, if message == 'Trade complete!' then 'good' else 'info')
		end
		if currentName == 'trade' then
			Panels.close()
		end
		return
	end
	tradeData = payload
	if payload.state == 'pending' then
		if payload.role == 'receiver' then
			Hud.toast(tostring(payload.otherName) .. ' wants to trade', 'info')
		else
			Hud.toast('Trade request sent', 'info')
		end
	end
	show('trade')
	Client.playSound('uiOpen', 0.4)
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
