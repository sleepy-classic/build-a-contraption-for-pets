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
local sideRoot: Frame
local sideTitle: TextLabel
local sideScroll: ScrollingFrame
local sideContent: Frame
local fullBackdrop: Frame
local fullRoot: Frame
local fullTitle: TextLabel
local fullScroll: ScrollingFrame
local fullContent: Frame

local currentName = ''
local currentRefresh: { () -> () } = {}
local rowIndex = 0
local panelTab: { [string]: string } = {}
local buildSelectedPad = 1
local buildMoveFrom = nil :: number?

local content: Frame = nil :: any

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

local function makeRow(height: number): Frame
	local row = Ui.new('Frame', {
		Name = 'Row',
		Size = UDim2.new(1, -10, 0, height),
		BackgroundColor3 = Theme.white,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
	})
	Ui.corner(row, 16)
	Ui.stroke(row, Theme.white, 0.5, 1)
	return row
end

local function makeTabs(names: { string }, active: string, onSelect: (string) -> ())
	local holder = Ui.new('Frame', { Name = 'Tabs', Size = UDim2.new(1, -10, 0, 34), BackgroundTransparency = 1 })
	for i, name in names do
		local button = Ui.button(holder, {
			text = name,
			size = UDim2.new(1 / #names, -4, 1, 0),
			position = UDim2.new((i - 1) / #names, 2, 0, 0),
			color = if name == active then Theme.sky else Theme.softInk,
			textSize = 13,
			corner = 17,
			onClick = function()
				onSelect(name)
			end,
		})
		button.TextTruncate = Enum.TextTruncate.AtEnd
	end
	addRow(holder)
end

local function sectionLabel(text: string)
	local label = Ui.label(content, { text = text, size = UDim2.new(1, -12, 0, 24), position = UDim2.fromOffset(6, 0), textSize = 13, font = Theme.fontBold, color = Theme.softInk })
	addRow(label)
	return label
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
	local row = makeRow(60)
	Ui.label(row, { text = pass.name, position = UDim2.fromOffset(12, 6), size = UDim2.fromOffset(180, 20), textSize = 14, font = Theme.fontBold, color = Theme.ink })
	Ui.label(row, { text = pass.desc, position = UDim2.fromOffset(12, 26), size = UDim2.fromOffset(176, 28), textSize = 11, color = Theme.softInk, wrapped = true })
	local button = Ui.button(row, {
		size = UDim2.fromOffset(84, 32),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.green,
		textSize = 13,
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
	local row = makeRow(60)
	Ui.label(row, { text = product.name, position = UDim2.fromOffset(12, 6), size = UDim2.fromOffset(180, 20), textSize = 14, font = Theme.fontBold, color = Theme.ink })
	Ui.label(row, { text = product.desc or '', position = UDim2.fromOffset(12, 26), size = UDim2.fromOffset(176, 28), textSize = 11, color = Theme.softInk, wrapped = true })
	Ui.button(row, {
		text = 'R$ ' .. tostring(product.price),
		size = UDim2.fromOffset(84, 32),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.gold,
		textSize = 13,
		onClick = function()
			buyProduct(product)
		end,
	})
	addRow(row)
end

local function codeRow()
	local row = makeRow(44)
	local box = Ui.new('TextBox', {
		Name = 'CodeBox',
		Size = UDim2.new(1, -104, 1, -8),
		Position = UDim2.fromOffset(8, 4),
		BackgroundColor3 = Theme.white,
		BackgroundTransparency = 0.3,
		Text = '',
		PlaceholderText = 'Enter code',
		PlaceholderColor3 = Theme.softInk,
		TextColor3 = Theme.ink,
		TextSize = 14,
		Font = Theme.fontBold,
		ClearTextOnFocus = false,
		BorderSizePixel = 0,
		Parent = row,
	})
	Ui.corner(box, 16)
	Ui.button(row, {
		text = 'Redeem',
		size = UDim2.fromOffset(84, 32),
		position = UDim2.new(1, -6, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.gold,
		textSize = 13,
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
	makeTabs({ 'Luck', 'Machines', 'Coins', 'VIP' }, tab, function(name)
		panelTab.shop = name
		Panels.open('shop')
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
	sectionLabel('Code')
	codeRow()
end

local function padRow()
	local row = Ui.new('Frame', { Name = 'Pads', Size = UDim2.new(1, -10, 0, 38), BackgroundTransparency = 1 })
	local buttons: { [number]: TextButton } = {}
	for pad = 1, 8 do
		local btn = Ui.button(row, {
			text = tostring(pad),
			size = UDim2.fromOffset(30, 30),
			position = UDim2.fromOffset((pad - 1) * 34, 4),
			color = Theme.softInk,
			textSize = 13,
			corner = 10,
			onClick = function()
				if buildMoveFrom then
					local from = buildMoveFrom
					buildMoveFrom = nil
					if pad ~= from then
						Remotes.PartRequest:FireServer({ action = 'move', fromPad = from, padId = pad })
					end
				end
				buildSelectedPad = pad
				Panels.open('build')
			end,
		})
		buttons[pad] = btn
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
		for pad, btn in buttons do
			local part = byPad[pad]
			if pad == buildSelectedPad then
				btn.BackgroundColor3 = Theme.gold
			elseif part then
				local def = Parts.byId[part.id]
				btn.BackgroundColor3 = if def then def.color else Theme.green
			else
				btn.BackgroundColor3 = Theme.softInk
			end
		end
	end)
	addRow(row)
end

local function buildPartsTab()
	padRow()
	local info = makeRow(78)
	local title = Ui.label(info, { text = '', position = UDim2.fromOffset(12, 6), size = UDim2.new(1, -24, 0, 20), textSize = 14, font = Theme.fontBold, color = Theme.ink })
	local sub = Ui.label(info, { text = '', position = UDim2.fromOffset(12, 26), size = UDim2.new(1, -24, 0, 16), textSize = 11, color = Theme.softInk })
	Ui.button(info, {
		text = 'Upgrade',
		size = UDim2.fromOffset(84, 26),
		position = UDim2.fromOffset(10, 46),
		color = Theme.green,
		textSize = 12,
		onClick = function()
			Remotes.PartRequest:FireServer({ action = 'upgrade', padId = buildSelectedPad })
		end,
	})
	Ui.button(info, {
		text = 'Sell',
		size = UDim2.fromOffset(60, 26),
		position = UDim2.fromOffset(100, 46),
		color = Theme.danger,
		textSize = 12,
		onClick = function()
			Remotes.PartRequest:FireServer({ action = 'sell', padId = buildSelectedPad })
			buildMoveFrom = nil
		end,
	})
	Ui.button(info, {
		text = 'Move',
		size = UDim2.fromOffset(60, 26),
		position = UDim2.fromOffset(166, 46),
		color = Theme.sky,
		textSize = 12,
		onClick = function()
			buildMoveFrom = buildSelectedPad
			Hud.toast('Tap an empty pad to move it')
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
			title.Text = 'Pad ' .. tostring(buildSelectedPad) .. ': ' .. (def and def.name or part.id) .. ' Lv ' .. tostring(part.level)
			sub.Text = if cost then 'Next level: ' .. Format.num(cost) .. ' coins' else 'Maxed out. Sell: ' .. Format.num(Formula.partSellValue(part.id, part.level))
		else
			title.Text = 'Pad ' .. tostring(buildSelectedPad) .. ': empty'
			sub.Text = 'Pick a part below to place it here.'
		end
	end)
	addRow(info)
	sectionLabel('Parts')
	for _, def in Parts.list do
		local row = makeRow(50)
		Ui.label(row, { text = def.name, position = UDim2.fromOffset(12, 5), size = UDim2.fromOffset(150, 20), textSize = 13, font = Theme.fontBold, color = Theme.ink })
		Ui.label(row, { text = '+' .. tostring(math.floor(def.luck * 1000) / 10) .. '% luck per level', position = UDim2.fromOffset(12, 24), size = UDim2.fromOffset(160, 18), textSize = 11, color = Theme.softInk })
		local button = Ui.button(row, {
			text = Format.num(def.cost),
			size = UDim2.fromOffset(92, 30),
			position = UDim2.new(1, -8, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = def.color,
			textSize = 12,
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
	local top = makeRow(96)
	local title = Ui.label(top, { text = '', position = UDim2.fromOffset(12, 6), size = UDim2.new(1, -24, 0, 20), textSize = 15, font = Theme.fontBold, color = Theme.ink })
	local stats = Ui.label(top, { text = '', position = UDim2.fromOffset(12, 28), size = UDim2.new(1, -24, 0, 30), textSize = 11, color = Theme.softInk, wrapped = true })
	local tierButton = Ui.button(top, {
		size = UDim2.fromOffset(170, 28),
		position = UDim2.fromOffset(10, 60),
		color = Theme.gold,
		textSize = 12,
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
			tierButton.Text = 'Buy ' .. nextTier.name .. '  ' .. Format.num(nextTier.cost)
			Ui.setButtonEnabled(tierButton, state.coins >= nextTier.cost)
		else
			tierButton.Text = 'All launchers owned'
			Ui.setButtonEnabled(tierButton, false)
		end
	end)
	addRow(top)

	local statNames: { [string]: string } = { luck = 'Luck', speed = 'Speed', value = 'Value' }
	for _, stat in { 'luck', 'speed', 'value' } do
		local row = makeRow(46)
		local nameLabel = Ui.label(row, { text = '', position = UDim2.fromOffset(12, 0), size = UDim2.fromOffset(140, 46), textSize = 13, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = '',
			size = UDim2.fromOffset(110, 30),
			position = UDim2.new(1, -8, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.sky,
			textSize = 12,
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

	local penRow = makeRow(46)
	local penLabel = Ui.label(penRow, { text = '', position = UDim2.fromOffset(12, 0), size = UDim2.fromOffset(160, 46), textSize = 13, font = Theme.fontBold, color = Theme.ink })
	local penButton = Ui.button(penRow, {
		text = '',
		size = UDim2.fromOffset(110, 30),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.green,
		textSize = 12,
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

	local ocRow = makeRow(96)
	Ui.label(ocRow, { text = 'Overclock', position = UDim2.fromOffset(12, 6), size = UDim2.new(1, -24, 0, 20), textSize = 15, font = Theme.fontBold, color = Theme.ink })
	local ocSub = Ui.label(ocRow, { text = '', position = UDim2.fromOffset(12, 28), size = UDim2.new(1, -24, 0, 32), textSize = 11, color = Theme.softInk, wrapped = true })
	local ocButton = Ui.button(ocRow, {
		text = 'OVERCLOCK',
		size = UDim2.fromOffset(140, 28),
		position = UDim2.fromOffset(10, 62),
		color = Theme.danger,
		textSize = 12,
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
		ocSub.Text = string.format('Turns %d pets into %d Gears. New Luck: %.2fx.', #state.pets, gears, Formula.overclockNewLuck(state, Client.env))
		if ready then
			Ui.setButtonEnabled(ocButton, true)
			ocButton.Text = 'OVERCLOCK +' .. Format.num(gears) .. ' Gears'
		else
			Ui.setButtonEnabled(ocButton, false)
			ocButton.Text = 'Launcher lvl 10 (' .. tostring(level) .. ')'
		end
	end)
	addRow(ocRow)
end

local function buildBuild()
	local tab = panelTab.build or 'Parts'
	makeTabs({ 'Parts', 'Launcher' }, tab, function(name)
		panelTab.build = name
		Panels.open('build')
	end)
	if tab == 'Parts' then
		buildPartsTab()
	else
		buildLauncherTab()
	end
end

local function petCard(pet: any): Frame
	local frame = Ui.new('Frame', {
		Name = pet.id,
		BackgroundColor3 = Color3.fromRGB(150, 160, 172),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
	})
	Ui.corner(frame, 12)
	Ui.stroke(frame, Theme.white, 0.4, 2)
	local name = Ui.label(frame, { text = '?', size = UDim2.new(1, -4, 0, 24), position = UDim2.fromOffset(2, 0), anchor = Vector2.new(0, 1), textSize = 9, font = Theme.fontBold, color = Theme.white, alignX = Enum.TextXAlignment.Center, wrapped = true, z = 3 })
	name.AnchorPoint = Vector2.new(0, 1)
	name.Position = UDim2.new(0, 2, 1, -2)
	local count = Ui.label(frame, { text = '', size = UDim2.fromOffset(34, 14), position = UDim2.new(1, -4, 0, 2), anchor = Vector2.new(1, 0), textSize = 10, font = Theme.fontBold, color = Theme.white, alignX = Enum.TextXAlignment.Right, z = 3 })
	local mutDot = Ui.new('Frame', { Size = UDim2.fromOffset(10, 10), Position = UDim2.fromOffset(6, 6), BackgroundColor3 = Theme.gold, BorderSizePixel = 0, Visible = false, ZIndex = 3 })
	Ui.corner(mutDot, 99)
	mutDot.Parent = frame
	onRefresh(function()
		local state = Client.state
		local caught = state and state.index[pet.id]
		local def = Rarities.defs[pet.rarity]
		if caught then
			frame.BackgroundColor3 = def.color
			frame.BackgroundTransparency = 0.05
			name.Text = pet.name
			count.Text = if (caught.count or 0) > 1 then 'x' .. tostring(caught.count) else ''
			mutDot.Visible = caught.mutated == true
		else
			frame.BackgroundColor3 = Color3.fromRGB(150, 160, 172)
			frame.BackgroundTransparency = 0.35
			name.Text = '?'
			count.Text = ''
			mutDot.Visible = false
		end
	end)
	return frame
end

local function buildPetsTab(tab: string)
	if tab == 'Leaders' then
		local sections = { { key = 'luck', title = 'Luckiest Contraption' }, { key = 'rarest', title = 'Rarest Pet' }, { key = 'pets', title = 'Top Collectors' }, { key = 'overclocks', title = 'Top Overclockers' } }
		for _, section in sections do
			sectionLabel(section.title)
			local rows: { TextLabel } = {}
			for i = 1, 5 do
				local row = makeRow(30)
				local label = Ui.label(row, { text = '', position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -24, 0, 30), textSize = 12, font = Theme.fontBold, color = Theme.ink })
				rows[i] = label
				addRow(row)
			end
			onRefresh(function()
				local board = Client.leaderboard
				local list = board and board[section.key] or {}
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

	sectionLabel('Show Pedestals pick the 3 rarest pets you own.')
	local grid = Ui.new('Frame', { Name = 'Grid', Size = UDim2.new(1, -10, 0, 1560), BackgroundTransparency = 1 })
	local layout = Instance.new('UIGridLayout')
	layout.CellSize = UDim2.fromOffset(56, 72)
	layout.CellPadding = UDim2.fromOffset(4, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = grid
	for index, pet in Pets.all do
		local card = petCard(pet)
		card.LayoutOrder = index
		card.Parent = grid
	end
	addRow(grid)
end

local function buildPets()
	local tab = panelTab.pets or 'Collection'
	makeTabs({ 'Collection', 'Leaders' }, tab, function(name)
		panelTab.pets = name
		Panels.open('pets')
	end)
	buildPetsTab(tab)
end

local function buildOdds()
	local note = Ui.label(content, { text = '', size = UDim2.new(1, -10, 0, 36), position = UDim2.fromOffset(6, 0), textSize = 12, font = Theme.fontBold, color = Theme.softInk, wrapped = true })
	addRow(note)
	for _, rarity in Rarities.order do
		local def = Rarities.defs[rarity]
		local row = makeRow(38)
		Ui.label(row, { text = rarity, position = UDim2.fromOffset(12, 0), size = UDim2.fromOffset(74, 38), textSize = 13, font = Theme.fontBold, color = def.color })
		local barBg = Ui.new('Frame', { Size = UDim2.fromOffset(120, 10), Position = UDim2.fromOffset(88, 14), BackgroundColor3 = Theme.ink, BackgroundTransparency = 0.82, BorderSizePixel = 0, Parent = row })
		Ui.corner(barBg, 5)
		local fill = Ui.new('Frame', { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = def.color, BorderSizePixel = 0, Parent = barBg })
		Ui.corner(fill, 5)
		local pct = Ui.label(row, { text = '', position = UDim2.new(1, -70, 0, 0), size = UDim2.fromOffset(62, 38), textSize = 12, font = Theme.fontBold, color = Theme.ink, alignX = Enum.TextXAlignment.Right })
		onRefresh(function()
			local state = Client.state
			local forced = state ~= nil and state.stats.pity >= LiveCfg.pityThreshold
			local odds = Formula.odds(Client.luck(), forced)
			local p = odds[rarity] or 0
			TweenService:Create(fill, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(p, 0, 1, 0) }):Play()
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
	sectionLabel('Daily Reward')
	local dailyRow = makeRow(64)
	local dailyInfo = Ui.label(dailyRow, { text = '', position = UDim2.fromOffset(12, 6), size = UDim2.new(1, -110, 0, 52), textSize = 12, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	Ui.button(dailyRow, {
		text = 'Claim',
		size = UDim2.fromOffset(80, 32),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.green,
		textSize = 13,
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
		dailyInfo.Text = string.format('Day %d: %s  (streak %d)', day, reward and reward.label or '', streak)
	end)
	addRow(dailyRow)

	sectionLabel('Daily Quests')
	local questItems: { TextLabel } = {}
	local questButtons: { TextButton } = {}
	for i = 1, 3 do
		local row = makeRow(44)
		local label = Ui.label(row, { text = '', position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -100, 1, 0), textSize = 12, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(72, 28),
			position = UDim2.new(1, -8, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.gold,
			textSize = 12,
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

	sectionLabel('Lucky Ball')
	local luckyRow = makeRow(56)
	local luckyInfo = Ui.label(luckyRow, { text = '', position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -100, 1, 0), textSize = 12, font = Theme.fontBold, color = Theme.ink, wrapped = true })
	Ui.button(luckyRow, {
		text = 'Arm',
		size = UDim2.fromOffset(72, 30),
		position = UDim2.new(1, -8, 0.5, 0),
		anchor = Vector2.new(1, 0.5),
		color = Theme.sky,
		textSize = 12,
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

	sectionLabel('Playtime Gifts')
	for _, gift in LiveCfg.playtime do
		local row = makeRow(40)
		Ui.label(row, { text = tostring(gift.minutes) .. ' min  -  ' .. gift.label, position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -100, 1, 0), textSize = 12, font = Theme.fontBold, color = Theme.ink })
		Ui.button(row, {
			text = 'Claim',
			size = UDim2.fromOffset(72, 28),
			position = UDim2.new(1, -8, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.green,
			textSize = 12,
			onClick = function()
				Remotes.ClaimRequest:FireServer('playtime:' .. tostring(gift.minutes))
			end,
		})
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
		local row = makeRow(42)
		Ui.label(row, { text = def.label, position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -100, 1, 0), textSize = 13, font = Theme.fontBold, color = Theme.ink })
		local button = Ui.button(row, {
			text = '',
			size = UDim2.fromOffset(72, 28),
			position = UDim2.new(1, -8, 0.5, 0),
			anchor = Vector2.new(1, 0.5),
			color = Theme.sky,
			textSize = 12,
			onClick = function()
				local state = Client.state
				if not state then
					return
				end
				local value = not state.settings[def.key]
				Remotes.SettingsRequest:FireServer(def.key, value)
			end,
		})
		onRefresh(function()
			local state = Client.state
			local on = state ~= nil and state.settings[def.key] == true
			button.Text = if on then 'ON' else 'OFF'
			button.BackgroundColor3 = if on then Theme.green else Theme.softInk
		end)
		addRow(row)
	end
	sectionLabel('Help')
	local tips = {
		'Luck: higher luck makes Rare or better pets much more likely.',
		'Parts: every part adds Luck. Fill all 8 pads for a +25% bonus.',
		'Overclock: once your launcher is level 10, pets turn into Gears and each Gear is +1% Luck forever.',
		'Free rewards: daily reward, quests, playtime gifts and the Lucky Ball all cost nothing.',
	}
	for _, tip in tips do
		local label = Ui.label(content, { text = tip, size = UDim2.new(1, -14, 0, 36), position = UDim2.fromOffset(8, 0), textSize = 12, color = Theme.softInk, wrapped = true })
		addRow(label)
	end
end

local function buildVisit()
	sectionLabel('Players in this server')
	local rows: { Frame } = {}
	local refreshFn = function()
		for _, row in rows do
			row:Destroy()
		end
		table.clear(rows)
		for _, player in Players:GetPlayers() do
			local row = makeRow(46)
			Ui.label(row, { text = player.DisplayName, position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -150, 1, 0), textSize = 13, font = Theme.fontBold, color = Theme.ink })
			Ui.button(row, {
				text = 'Visit',
				size = UDim2.fromOffset(60, 28),
				position = UDim2.new(1, -8, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.sky,
				textSize = 12,
				onClick = function()
					Remotes.VisitRequest:FireServer(player.UserId)
					Panels.close()
				end,
			})
			Ui.button(row, {
				text = 'Like',
				size = UDim2.fromOffset(56, 28),
				position = UDim2.new(1, -72, 0.5, 0),
				anchor = Vector2.new(1, 0.5),
				color = Theme.gold,
				textSize = 12,
				onClick = function()
					Remotes.LikeRequest:FireServer(player.UserId)
				end,
			})
			addRow(row)
			table.insert(rows, row)
		end
	end
	onRefresh(refreshFn)
	refreshFn()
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

local function clearBody(body: Frame)
	for _, child in body:GetChildren() do
		if not child:IsA('UIListLayout') then
			child:Destroy()
		end
	end
end

local function open(name: string)
	if name == 'leaders' then
		panelTab.pets = 'Leaders'
		name = 'pets'
	end
	local isFull = name == 'pets'
	currentName = name
	currentRefresh = {}
	rowIndex = 0

	if isFull then
		sideRoot.Visible = false
		fullBackdrop.Visible = true
		fullRoot.Visible = true
		content = fullContent
		clearBody(fullContent)
		fullScroll.CanvasPosition = Vector2.new(0, 0)
		fullTitle.Text = 'Pet Index'
	else
		fullBackdrop.Visible = false
		fullRoot.Visible = false
		sideRoot.Visible = true
		content = sideContent
		clearBody(sideContent)
		sideScroll.CanvasPosition = Vector2.new(0, 0)
		local titleMap: { [string]: string } = { shop = 'Shop', build = 'Build', odds = 'Odds', rewards = 'Rewards', settings = 'Settings', visit = 'Sky Board' }
		sideTitle.Text = titleMap[name] or 'Panel'
		TweenService:Create(sideRoot, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = UDim2.new(1, -8, 0.52, 0) }):Play()
	end
	local builder = builders[name]
	if builder then
		builder()
	end
	runRefresh()
	if name == 'pets' then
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
			fullTitle.Text = string.format('Pet Index  %d / 100', total)
		end)
		runRefresh()
	end
	Client.playSound('uiOpen')
end

function Panels.build()
	local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
	gui = Instance.new('ScreenGui')
	gui.Name = 'ContraptionPanels'
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false
	gui.DisplayOrder = 4
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = playerGui

	local side = Ui.new('Frame', {
		Name = 'SidePanel',
		Size = UDim2.new(0, 300, 0, 430),
		Position = UDim2.new(1, 320, 0.52, 0),
		AnchorPoint = Vector2.new(1, 0.5),
		BackgroundColor3 = Theme.white,
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	})
	Ui.corner(side, 28)
	Ui.stroke(side, Theme.white, 0.5, 1.5)
	sideRoot = side
	sideTitle = Ui.label(side, { text = '', size = UDim2.new(1, -60, 0, 38), position = UDim2.fromOffset(18, 8), textSize = 20, font = Theme.fontBold, color = Theme.ink, z = 32 })
	local sideClose = Ui.button(side, {
		text = '',
		size = UDim2.fromOffset(36, 36),
		position = UDim2.new(1, -12, 0, 10),
		anchor = Vector2.new(1, 0),
		color = Theme.danger,
		z = 33,
		onClick = function()
			Panels.close()
		end,
	})
	Ui.icon(sideClose, 'close', 18, Theme.white)
	sideScroll = Ui.new('ScrollingFrame', {
		Name = 'Scroll',
		Size = UDim2.new(1, -20, 1, -62),
		Position = UDim2.fromOffset(10, 52),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.softInk,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 31,
		Parent = side,
	})
	sideContent = Ui.new('Frame', { Name = 'Content', Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 31, Parent = sideScroll })
	local sideLayout = Instance.new('UIListLayout')
	sideLayout.Padding = UDim.new(0, 8)
	sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
	sideLayout.Parent = sideContent

	fullBackdrop = Ui.new('Frame', {
		Name = 'FullBackdrop',
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 35,
		Parent = gui,
	})
	fullRoot = Ui.new('Frame', {
		Name = 'FullPanel',
		Size = UDim2.new(0.94, 0, 0.86, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.white,
		BackgroundTransparency = 0.06,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 36,
		Parent = fullBackdrop,
	})
	Ui.corner(fullRoot, 28)
	Ui.stroke(fullRoot, Theme.white, 0.5, 1.5)
	fullTitle = Ui.label(fullRoot, { text = 'Pet Index', size = UDim2.new(1, -70, 0, 40), position = UDim2.fromOffset(18, 8), textSize = 20, font = Theme.fontBold, color = Theme.ink, z = 38 })
	local fullClose = Ui.button(fullRoot, {
		text = '',
		size = UDim2.fromOffset(38, 38),
		position = UDim2.new(1, -12, 0, 10),
		anchor = Vector2.new(1, 0),
		color = Theme.danger,
		z = 39,
		onClick = function()
			Panels.close()
		end,
	})
	Ui.icon(fullClose, 'close', 18, Theme.white)
	fullScroll = Ui.new('ScrollingFrame', {
		Name = 'Scroll',
		Size = UDim2.new(1, -24, 1, -64),
		Position = UDim2.fromOffset(12, 54),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = Theme.softInk,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 37,
		Parent = fullRoot,
	})
	fullContent = Ui.new('Frame', { Name = 'Content', Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 37, Parent = fullScroll })
	local fullLayout = Instance.new('UIListLayout')
	fullLayout.Padding = UDim.new(0, 8)
	fullLayout.SortOrder = Enum.SortOrder.LayoutOrder
	fullLayout.Parent = fullContent

	Client.onUpdate(function()
		if currentName ~= '' then
			runRefresh()
		end
	end)
end

function Panels.close()
	local wasOpen = currentName ~= ''
	currentName = ''
	currentRefresh = {}
	sideRoot.Visible = false
	fullBackdrop.Visible = false
	fullRoot.Visible = false
	if wasOpen then
		Client.playSound('uiClose')
	end
end

function Panels.open(name: string)
	if not gui then
		return
	end
	if currentName == name and name ~= 'build' and name ~= 'shop' then
		Panels.close()
		return
	end
	open(name)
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
