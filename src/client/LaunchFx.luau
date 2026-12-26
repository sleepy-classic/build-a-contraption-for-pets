--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService('TweenService')
local RunService = game:GetService('RunService')
local Workspace = game:GetService('Workspace')
local Players = game:GetService('Players')
local TextService = game:GetService('TextService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local WorldCfg = require(Config:WaitForChild('World'))
local PartsCfg = require(Config:WaitForChild('Parts'))
local Pets = require(Config:WaitForChild('Pets'))
local Rarities = require(Config:WaitForChild('Rarities'))
local Mutations = require(Config:WaitForChild('Mutations'))
local Theme = require(Config:WaitForChild('Theme'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras
local Format = require(Shared:WaitForChild('Format'))
local Formula = require(Shared:WaitForChild('Formula'))
local PetFactory = require(Shared:WaitForChild('PetFactory'))
local PetAnimator = require(Shared:WaitForChild('PetAnimator'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)

local LaunchFx = {}

local queue: { any } = {}
local running = false
local remoteBusy: { [number]: boolean } = {}
local revealGui: ScreenGui? = nil
local revealCard: any = nil
local revealRarity: any = nil
local revealName: any = nil
local revealStatus: any = nil
local revealScale: any = nil
local revealStroke: any = nil
local revealSub: any = nil
local revealDesc: any = nil
local rarityPill: any = nil
local mutationPill: any = nil
local traitPill: any = nil
local critPill: any = nil
local bonusPill: any = nil
local newPill: any = nil
local colorSwatchA: any = nil
local colorSwatchB: any = nil
local colorHexLabel: any = nil
local priceLabel: any = nil
local incomeLabel: any = nil
local previewHolder: any = nil
local previewFrame: any = nil
local previewGradient: UIGradient? = nil
local previewCam: any = nil
local timerTrack: any = nil
local timerBar: any = nil
local timerTween: Tween? = nil
local previewModel: Model? = nil
local previewRig: any = nil
local previewStart = 0
local previewConn: RBXScriptConnection? = nil
local cardFitScale = 1
local choicesFrame: any = nil
local placeButton: any = nil
local sellButton: any = nil
local keepIcon: any = nil
local sellIcon: any = nil
local cardActive: any = nil
local cardQueue: { any } = {}
local cardToken = 0
local submitChoice: (string) -> ()
local displayCard: (any) -> ()

local PAD_TIME = 0.085
local Remotes: any = ReplicatedStorage:WaitForChild('Remotes')

local function formatHex(color: Color3): string
	return string.format('#%02X%02X%02X', math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
end

local function titleCase(text: string): string
	if text == '' then
		return text
	end
	return string.upper(string.sub(text, 1, 1)) .. string.sub(text, 2)
end

local function clearPreview()
	if previewModel then
		previewModel:Destroy()
		previewModel = nil
	end
	previewRig = nil
end

local function ensurePreviewLoop()
	if previewConn then
		return
	end
	previewConn = RunService.RenderStepped:Connect(function()
		if not previewModel or not previewModel.Parent or not previewRig or not revealCard or not revealCard.Visible then
			return
		end
		local t = os.clock() - previewStart
		local reduced = Client.reducedMotion()
		if reduced then
			PetAnimator.pose(previewRig, CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi, 0), 'idle', 0, 1)
			return
		end
		local yaw = t * 0.85
		local cycle = t % 7.2
		if cycle > 3.7 and cycle < 3.95 then
			local hopT = (cycle - 3.7) / 0.25
			local hop = math.sin(hopT * math.pi) * 0.55
			PetAnimator.pose(previewRig, CFrame.new(0, hop, 0) * CFrame.Angles(0, math.pi + yaw, 0), 'jump', t, 1, 1 + 0.1 * math.sin(hopT * math.pi))
			return
		end
		local mode = 'idle'
		if cycle >= 3.95 and cycle < 4.35 then
			mode = 'land'
		elseif cycle >= 4.5 and cycle < 5.3 then
			mode = 'dance'
		elseif cycle >= 5.4 and cycle < 6.0 then
			mode = 'wave'
		elseif cycle >= 6.1 and cycle < 6.8 then
			mode = 'spin'
		end
		local modeBob = if mode == 'dance' or mode == 'spin' then math.abs(math.sin(t * 5)) * 0.16 else 0
		PetAnimator.pose(previewRig, CFrame.new(0, modeBob, 0) * CFrame.Angles(0, math.pi + yaw, 0), mode, t, 1)
	end)
end

local function getRevealGui(): ScreenGui
	if not revealGui or not revealGui.Parent then
		local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
		local g = Instance.new('ScreenGui')
		g.Name = 'ContraptionReveal'
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 26
		g.Parent = playerGui
		revealGui = g
		local card = Ui.new('Frame', {
			Name = 'RevealCard',
			Size = UDim2.fromOffset(360, 424),
			Position = UDim2.new(0.5, 0, 1, -14),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = Theme.bg,
			BackgroundTransparency = 0.04,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 2,
			Parent = g,
		})
		Ui.corner(card, 26)
		revealStroke = Ui.stroke(card, Theme.gold, 0.25, 2.5)
		Ui.gradient(card, Theme.paper, Color3.fromRGB(74, 52, 198), 120)
		revealScale = Instance.new('UIScale')
		revealScale.Parent = card
		revealRarity = Ui.new('Frame', {
			Name = 'TopBar',
			Size = UDim2.new(1, -56, 0, 5),
			Position = UDim2.new(0.5, 0, 0, 10),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Theme.gold,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = card,
		})
		Ui.corner(revealRarity, 999)

		local function makePill(fontSize: number): TextLabel
			local pill = Ui.pill(card, {
				name = 'Tag',
				text = '',
				size = UDim2.fromOffset(60, 24),
				position = UDim2.fromOffset(0, 40),
				textSize = fontSize,
				color = Theme.gold,
				textColor = Theme.onAccent,
				z = 6,
			})
			pill.Visible = false
			pill.TextWrapped = false
			pill.TextTruncate = Enum.TextTruncate.None
			return pill
		end
		rarityPill = makePill(12)
		mutationPill = makePill(11)
		traitPill = makePill(11)
		critPill = makePill(11)
		bonusPill = makePill(11)
		newPill = makePill(11)

		previewHolder = Ui.new('Frame', {
			Name = 'Preview',
			Size = UDim2.fromOffset(132, 132),
			Position = UDim2.new(0.5, 0, 0, 52),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Theme.paperAlt,
			BackgroundTransparency = 0.08,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = card,
		})
		Ui.corner(previewHolder, 26)
		local previewGlow = Ui.new('Frame', {
			Name = 'Glow',
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.paper,
			BackgroundTransparency = 0.05,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = previewHolder,
		})
		Ui.corner(previewGlow, 26)
		previewGradient = Ui.gradient(previewGlow, Theme.gold, Theme.paper, 90)
		previewFrame = Ui.new('ViewportFrame', {
			Name = 'PetView',
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Ambient = Color3.fromRGB(168, 172, 198),
			LightColor = Color3.fromRGB(255, 255, 255),
			LightDirection = Vector3.new(-1, -1, -2),
			ZIndex = 4,
			Parent = previewHolder,
		})
		local cam = Instance.new('Camera')
		cam.FieldOfView = 28
		cam.CFrame = CFrame.lookAt(Vector3.new(0, 2.5, 9), Vector3.new(0, 2.5, 0))
		cam.Parent = previewFrame
		previewFrame.CurrentCamera = cam
		previewCam = cam

		revealName = Ui.label(card, {
			text = '',
			size = UDim2.new(1, -28, 0, 36),
			position = UDim2.fromOffset(14, 184),
			textSize = 30,
			font = Theme.fontDisplay,
			color = Theme.white,
			alignX = Enum.TextXAlignment.Center,
			stroke = true,
			strokeColor = Theme.bg,
			z = 5,
		})
		revealName.TextScaled = true
		revealName.TextWrapped = false
		revealSub = Ui.label(card, {
			text = '',
			size = UDim2.new(1, -28, 0, 16),
			position = UDim2.fromOffset(14, 219),
			textSize = 12,
			font = Theme.fontBold,
			color = Theme.inkSoft,
			alignX = Enum.TextXAlignment.Center,
			z = 5,
		})
		revealDesc = Ui.label(card, {
			text = '',
			size = UDim2.new(1, -32, 0, 28),
			position = UDim2.fromOffset(16, 236),
			textSize = 11,
			font = Theme.font,
			color = Theme.softInk,
			alignX = Enum.TextXAlignment.Center,
			wrapped = true,
			z = 5,
		})

		local statsRow = Ui.new('Frame', {
			Name = 'Stats',
			Size = UDim2.new(1, -24, 0, 58),
			Position = UDim2.fromOffset(12, 268),
			BackgroundTransparency = 1,
			Parent = card,
		})
		local function statCell(index: number, caption: string): Frame
			local cell = Ui.new('Frame', {
				Name = 'Cell_' .. caption,
				Size = UDim2.new(1 / 3, -4, 1, 0),
				Position = UDim2.new((index - 1) / 3, (index - 1) * 2, 0, 0),
				BackgroundColor3 = Theme.paperAlt,
				BackgroundTransparency = 0.26,
				BorderSizePixel = 0,
				ZIndex = 4,
				Parent = statsRow,
			})
			Ui.corner(cell, 12)
			Ui.stroke(cell, Theme.line, 0.55, 1)
			Ui.label(cell, {
				text = caption,
				size = UDim2.new(1, 0, 0, 12),
				position = UDim2.fromOffset(0, 4),
				textSize = 9,
				font = Theme.fontBold,
				color = Theme.softInk,
				alignX = Enum.TextXAlignment.Center,
				z = 5,
			})
			return cell
		end

		local colorCell = statCell(1, 'COLOR')
		colorSwatchA = Ui.new('Frame', {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.new(0.5, -18, 0, 19),
			BackgroundColor3 = Theme.white,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = colorCell,
		})
		Ui.corner(colorSwatchA, 8)
		Ui.stroke(colorSwatchA, Theme.white, 0.45, 1)
		colorSwatchB = Ui.new('Frame', {
			Size = UDim2.fromOffset(16, 16),
			Position = UDim2.new(0.5, 2, 0, 19),
			BackgroundColor3 = Theme.gold,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = colorCell,
		})
		Ui.corner(colorSwatchB, 8)
		Ui.stroke(colorSwatchB, Theme.white, 0.45, 1)
		colorHexLabel = Ui.label(colorCell, {
			text = '',
			size = UDim2.new(1, 0, 0, 12),
			position = UDim2.fromOffset(0, 39),
			textSize = 9,
			font = Theme.fontBold,
			color = Theme.inkSoft,
			alignX = Enum.TextXAlignment.Center,
			z = 5,
		})

		local valueCell = statCell(2, 'SELL VALUE')
		priceLabel = Ui.label(valueCell, {
			text = '',
			size = UDim2.new(1, -8, 0, 22),
			position = UDim2.fromOffset(4, 18),
			textSize = 17,
			font = Theme.fontDisplay,
			color = Theme.gold,
			alignX = Enum.TextXAlignment.Center,
			z = 5,
		})
		priceLabel.TextScaled = true
		Ui.label(valueCell, {
			text = 'coins',
			size = UDim2.new(1, 0, 0, 12),
			position = UDim2.fromOffset(0, 40),
			textSize = 9,
			font = Theme.fontBold,
			color = Theme.softInk,
			alignX = Enum.TextXAlignment.Center,
			z = 5,
		})

		local incomeCell = statCell(3, 'BASE INCOME')
		incomeLabel = Ui.label(incomeCell, {
			text = '',
			size = UDim2.new(1, -8, 0, 22),
			position = UDim2.fromOffset(4, 18),
			textSize = 17,
			font = Theme.fontDisplay,
			color = Theme.green,
			alignX = Enum.TextXAlignment.Center,
			z = 5,
		})
		incomeLabel.TextScaled = true
		Ui.label(incomeCell, {
			text = 'coins / sec',
			size = UDim2.new(1, 0, 0, 12),
			position = UDim2.fromOffset(0, 40),
			textSize = 9,
			font = Theme.fontBold,
			color = Theme.softInk,
			alignX = Enum.TextXAlignment.Center,
			z = 5,
		})

		revealStatus = Ui.label(card, {
			text = '',
			size = UDim2.new(1, -24, 0, 20),
			position = UDim2.fromOffset(12, 330),
			textSize = 12,
			font = Theme.fontBold,
			color = Theme.white,
			alignX = Enum.TextXAlignment.Center,
			wrapped = true,
			z = 5,
		})

		choicesFrame = Ui.new('Frame', {
			Name = 'Choices',
			Size = UDim2.new(1, -24, 0, 48),
			Position = UDim2.fromOffset(12, 356),
			BackgroundTransparency = 1,
			Visible = false,
			Parent = card,
		})
		placeButton = Ui.button(choicesFrame, {
			name = 'Keep',
			text = 'KEEP',
			size = UDim2.new(0.5, -4, 1, 0),
			position = UDim2.fromOffset(0, 0),
			color = Theme.green,
			textColor = Theme.onAccent,
			textSize = 17,
			font = Theme.fontDisplay,
			corner = 14,
			z = 6,
			strokeColor = Theme.white,
			strokeTransparency = 0.55,
			onClick = function()
				submitChoice('place')
			end,
		})
		keepIcon = Ui.icon(placeButton, 'check', 16, Theme.onAccent)
		keepIcon.Position = UDim2.new(0, 22, 0.5, 0)
		sellButton = Ui.button(choicesFrame, {
			name = 'Sell',
			text = 'SELL',
			size = UDim2.new(0.5, -4, 1, 0),
			position = UDim2.new(0.5, 4, 0, 0),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = 17,
			font = Theme.fontDisplay,
			corner = 14,
			z = 6,
			strokeColor = Theme.white,
			strokeTransparency = 0.55,
			onClick = function()
				submitChoice('sell')
			end,
		})
		sellIcon = Ui.icon(sellButton, 'coins', 16, Theme.onAccent)
		sellIcon.Position = UDim2.new(0, 20, 0.5, 0)
		local function paintZ(inst: Instance, z: number)
			if inst:IsA('GuiObject') then
				(inst :: GuiObject).ZIndex = z
			end
			for _, child in inst:GetChildren() do
				paintZ(child, z)
			end
		end
		paintZ(keepIcon, 8)
		paintZ(sellIcon, 8)

		timerTrack = Ui.new('Frame', {
			Name = 'TimerTrack',
			Size = UDim2.new(1, -32, 0, 4),
			Position = UDim2.new(0, 16, 1, -14),
			BackgroundColor3 = Theme.paperAlt,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 4,
			Parent = card,
		})
		Ui.corner(timerTrack, 999)
		timerBar = Ui.new('Frame', {
			Name = 'TimerBar',
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Theme.gold,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = timerTrack,
		})
		Ui.corner(timerBar, 999)
		revealCard = card
	end
	return revealGui :: ScreenGui
end

local function closeCard()
	local token = cardToken + 1
	cardToken = token
	cardActive = nil
	if timerTween then
		timerTween:Cancel()
		timerTween = nil
	end
	if timerTrack then
		timerTrack.Visible = false
	end
	if not revealCard then
		return
	end
	if Client.reducedMotion() then
		revealCard.Visible = false
		clearPreview()
	else
		TweenService:Create(revealScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = cardFitScale * 0.86 }):Play()
		task.delay(0.18, function()
			if cardToken == token and revealCard and cardActive == nil then
				revealCard.Visible = false
				revealScale.Scale = cardFitScale
				clearPreview()
			end
		end)
	end
	if #cardQueue > 0 then
		task.delay(0.1, function()
			if cardActive == nil and #cardQueue > 0 then
				displayCard(table.remove(cardQueue, 1))
			end
		end)
	end
end

submitChoice = function(action: string)
	local desc = cardActive
	if not desc or desc.submitted then
		return
	end
	local payload = desc.payload
	if type(payload.pendingId) ~= 'number' then
		return
	end
	desc.submitted = action
	Ui.setButtonEnabled(placeButton, false)
	Ui.setButtonEnabled(sellButton, false)
	if timerTween then
		timerTween:Cancel()
		timerTween = nil
	end
	if timerTrack then
		timerTrack.Visible = false
	end
	if revealStatus then
		revealStatus.Text = if action == 'sell' then 'Selling...' else 'Keeping your pet...'
		revealStatus.TextColor3 = Theme.white
	end
	Remotes.HatchChoice:FireServer(payload.pendingId, desc.index, action)
end

local function layoutPills(items: { any }, cardW: number)
	local visible: { any } = {}
	for _, item in items do
		if item.pill and item.text and item.text ~= '' then
			item.pill.Visible = true
			item.pill.Text = item.text
			item.pill.BackgroundColor3 = item.color
			item.pill.TextColor3 = Theme.onAccent
			local width = math.ceil(TextService:GetTextSize(item.text, item.pill.TextSize, Theme.fontDisplay, Vector2.new(1200, 100)).X) + 20
			item.pill.Size = UDim2.fromOffset(math.max(46, width), 24)
			table.insert(visible, item.pill)
		elseif item.pill then
			item.pill.Visible = false
		end
	end
	local gap = 5
	local total = gap * math.max(0, #visible - 1)
	for _, pill in visible do
		total += pill.Size.X.Offset
	end
	local available = cardW - 16
	if total > available then
		local shrink = available / total
		for _, pill in visible do
			pill.TextScaled = true
			pill.Size = UDim2.fromOffset(math.max(30, math.floor(pill.Size.X.Offset * shrink)), 24)
		end
		total = gap * math.max(0, #visible - 1)
		for _, pill in visible do
			total += pill.Size.X.Offset
		end
	else
		for _, pill in visible do
			pill.TextScaled = false
		end
	end
	local x = math.max(8, math.floor((cardW - total) / 2))
	for _, pill in visible do
		pill.Position = UDim2.fromOffset(x, 22)
		x += pill.Size.X.Offset + gap
	end
end

displayCard = function(desc: any)
	local g = getRevealGui()
	if not revealCard or not revealRarity or not revealName or not revealStatus or not revealScale or not revealStroke then
		return
	end
	cardToken += 1
	cardActive = desc
	if timerTween then
		timerTween:Cancel()
		timerTween = nil
	end
	clearPreview()
	local payload = desc.payload
	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local mutationDef = payload.mutation and Mutations.defs[payload.mutation] or nil
	local traitDef = if payload.trait then ExtrasAny.traits.defs[payload.trait] else nil
	local petDef = if type(payload.petId) == 'string' then Pets.byId[payload.petId] else nil
	local hasChoice = type(payload.pendingId) == 'number' and type(payload.sellValue) == 'number'
	local cardW = math.clamp(g.AbsoluteSize.X - 20, 286, 430)
	local cardH = if hasChoice then 424 else 372
	revealCard.Size = UDim2.fromOffset(cardW, cardH)
	revealCard.AnchorPoint = Vector2.new(0.5, 1)
	revealCard.Position = UDim2.new(0.5, 0, 1, -14)
	cardFitScale = math.clamp(math.min(g.AbsoluteSize.Y - 12, 760) / (cardH + 96), 0.62, 1)
	revealStroke.Color = rarityDef.color
	revealRarity.BackgroundColor3 = rarityDef.color
	if previewGradient then
		previewGradient.Color = ColorSequence.new(rarityDef.color:Lerp(Color3.new(1, 1, 1), 0.35), Theme.paper)
	end
	local nameY = 188
	revealName.Text = payload.petName or (if petDef then petDef.name else nil) or payload.petId or '???'
	revealName.TextColor3 = Theme.white
	if petDef then
		local tierName = Pets.tierNames[petDef.tier] or ''
		local archetype = titleCase(PetFactory.archetypeFor(petDef.id))
		revealSub.Text = archetype .. '  •  ' .. tierName
		revealDesc.Text = petDef.desc or ''
	else
		revealSub.Text = payload.petId or ''
		revealDesc.Text = ''
	end
	local bodyColor, accentColor = PetFactory.colorsFor(payload.petId, payload.mutation)
	colorSwatchA.BackgroundColor3 = bodyColor
	colorSwatchB.BackgroundColor3 = accentColor
	colorHexLabel.Text = formatHex(bodyColor)
	local price = if type(payload.sellValue) == 'number' then payload.sellValue else Formula.sellValue(payload.rarity, payload.mutation)
	priceLabel.Text = Format.num(price)
	local income = rarityDef.cps * Formula.mutationMult(payload.mutation)
	incomeLabel.Text = '+' .. Format.num(income) .. '/s'

	local raritySymbol = Ui.raritySymbol(payload.rarity or '')
	local rarityText = string.upper(payload.rarity or '')
	if raritySymbol ~= '' then
		rarityText = raritySymbol .. ' ' .. rarityText
	end
	local pillItems: { any } = {
		{ pill = rarityPill, text = rarityText, color = rarityDef.color },
		{ pill = mutationPill, text = if mutationDef then 'MUTATION: ' .. string.upper(payload.mutation or '') else nil, color = if mutationDef then mutationDef.color else Theme.pink },
		{ pill = traitPill, text = if traitDef then 'TRAIT: ' .. string.upper(traitDef.name) else nil, color = if traitDef then traitDef.color else Theme.sky },
		{ pill = critPill, text = if payload.crit then 'CRITICAL!' else nil, color = Theme.gold },
		{ pill = bonusPill, text = if desc.bonus then 'BONUS' else nil, color = Theme.violet },
		{ pill = newPill, text = if payload.status == 'new' then 'NEW PET!' else nil, color = Theme.green },
	}
	layoutPills(pillItems, cardW)

	revealName.Position = UDim2.fromOffset(14, nameY)
	revealSub.Position = UDim2.fromOffset(14, nameY + 35)
	revealDesc.Position = UDim2.fromOffset(16, nameY + 52)
	local statsY = nameY + 84
	local statsRow = revealCard:FindFirstChild('Stats')
	if statsRow and statsRow:IsA('GuiObject') then
		statsRow.Position = UDim2.fromOffset(12, statsY)
	end
	local statusY = statsY + 64
	revealStatus.Position = UDim2.fromOffset(12, statusY)
	choicesFrame.Position = UDim2.fromOffset(12, statusY + 24)

	if hasChoice then
		choicesFrame.Visible = true
		Ui.setButtonEnabled(placeButton, true)
		Ui.setButtonEnabled(sellButton, true)
		placeButton.Text = 'KEEP'
		sellButton.Text = 'SELL +' .. Format.num(payload.sellValue)
		timerTrack.Visible = true
		if timerBar then
			timerBar.BackgroundColor3 = rarityDef.color
			timerBar.Size = UDim2.fromScale(1, 1)
			if not Client.reducedMotion() then
				local tween = TweenService:Create(timerBar, TweenInfo.new(29, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
				timerTween = tween
				tween:Play()
			end
		end
		local notes: { string } = {}
		if mutationDef then
			table.insert(notes, mutationDef.name .. ' ' .. mutationDef.desc)
		end
		if traitDef then
			table.insert(notes, traitDef.name)
		end
		revealStatus.Text = if #notes > 0 then table.concat(notes, '  •  ') .. '  —  keep or sell?' else 'Keep it or sell it?'
		revealStatus.TextColor3 = Theme.white
	else
		choicesFrame.Visible = false
		timerTrack.Visible = false
		local statusText = ''
		local statusColor = Theme.gold
		if payload.status == 'new' then
			statusText = 'NEW PET!'
			statusColor = Theme.green
		elseif payload.status == 'dup' then
			statusText = 'x' .. tostring(payload.count or 1) .. ' in your collection'
		elseif payload.status == 'sold' then
			statusText = 'Sold for +' .. Format.num(payload.coins or 0) .. ' coins'
		else
			statusText = 'Hatched!'
			statusColor = rarityDef.glow
		end
		revealStatus.Text = statusText
		revealStatus.TextColor3 = statusColor
	end
	revealCard.Visible = true
	ensurePreviewLoop()
	local okPet, petModel = pcall(PetFactory.build, payload.petId, payload.mutation, nil, nil, payload.evo or 0)
	if okPet and petModel and previewFrame and previewCam then
		petModel.Parent = previewFrame
		local okRig, rig = pcall(PetAnimator.attach, petModel)
		previewModel = petModel
		previewRig = if okRig and rig then rig else nil
		previewStart = os.clock()
		local extents = petModel:GetExtentsSize()
		local maxDim = math.max(extents.X, extents.Y, extents.Z, 1)
		local centerY = extents.Y * 0.5
		local distance = math.max(4.5, maxDim * 2.05)
		previewCam.FieldOfView = 28
		previewCam.CFrame = CFrame.lookAt(Vector3.new(0, centerY + extents.Y * 0.08, distance), Vector3.new(0, centerY, 0))
		if previewRig then
			PetAnimator.pose(previewRig, CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi, 0), 'idle', 0, 1)
		end
	end
	local reduced = Client.reducedMotion()
	if reduced then
		revealScale.Scale = cardFitScale
	else
		revealScale.Scale = cardFitScale * 0.72
		TweenService:Create(revealScale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = cardFitScale }):Play()
	end
	if hasChoice then
		task.delay(29, function()
			if cardActive == desc and not desc.submitted then
				desc.submitted = 'place'
				Ui.setButtonEnabled(placeButton, false)
				Ui.setButtonEnabled(sellButton, false)
				Remotes.HatchChoice:FireServer(payload.pendingId, desc.index, 'place')
			end
		end)
	else
		task.delay(1.45, function()
			if cardActive == desc then
				closeCard()
			end
		end)
	end
end

local function enqueueCard(payload: any, bonus: boolean, index: number)
	local desc = { payload = payload, bonus = bonus, index = index, submitted = nil :: string? }
	if cardActive then
		table.insert(cardQueue, desc)
	else
		displayCard(desc)
	end
end

function LaunchFx.onHatchResult(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	local desc = cardActive
	if not desc or desc.payload.pendingId ~= payload.pendingId or desc.index ~= payload.index then
		return
	end
	if timerTween then
		timerTween:Cancel()
		timerTween = nil
	end
	if timerTrack then
		timerTrack.Visible = false
	end
	if revealStatus then
		local status = payload.status
		local coins = payload.coins or 0
		if status == 'sold' then
			if payload.choice == 'sell' then
				revealStatus.Text = 'Sold for +' .. Format.num(coins) .. ' coins'
			else
				revealStatus.Text = 'Pen full - sold for +' .. Format.num(coins) .. ' coins'
			end
			revealStatus.TextColor3 = Theme.gold
		elseif status == 'dup' then
			revealStatus.Text = 'Added to your pen (x' .. tostring(payload.count or 1) .. ')'
			revealStatus.TextColor3 = Theme.green
		elseif status == 'new' then
			revealStatus.Text = 'Placed in your pen!'
			revealStatus.TextColor3 = Theme.green
		else
			revealStatus.Text = 'Done!'
			revealStatus.TextColor3 = Theme.green
		end
	end
	Ui.setButtonEnabled(placeButton, false)
	Ui.setButtonEnabled(sellButton, false)
	local active = desc
	task.delay(1.2, function()
		if cardActive == active then
			closeCard()
		end
	end)
end

local function beginCamera(fov: number): any?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local state: any = {
		camera = camera,
		prevType = camera.CameraType,
		prevFov = camera.FieldOfView,
		targetCF = camera.CFrame,
		targetFov = fov,
		shake = 0,
		conn = nil :: RBXScriptConnection?,
	}
	camera.CameraType = Enum.CameraType.Scriptable
	state.conn = RunService.RenderStepped:Connect(function(dt: number)
		local alpha = math.min(1, dt * 4.5)
		local cf = camera.CFrame:Lerp(state.targetCF, alpha)
		if state.shake > 0 then
			state.shake = math.max(0, state.shake - dt * 2.4)
			local a = state.shake * 0.3
			local t = os.clock()
			cf = cf * CFrame.new(math.sin(t * 72) * a, math.cos(t * 59) * a, 0) * CFrame.Angles(0, 0, math.sin(t * 51) * a * 0.02)
		end
		camera.CFrame = cf
		camera.FieldOfView += (state.targetFov - camera.FieldOfView) * alpha
	end)
	return state
end

local function aimCamera(state: any, cf: CFrame, fov: number?)
	if state then
		state.targetCF = cf
		if fov then
			state.targetFov = fov
		end
	end
end

local function endCamera(state: any)
	if not state then
		return
	end
	if state.conn then
		state.conn:Disconnect()
		state.conn = nil
	end
	local camera = state.camera
	if camera then
		camera.CameraType = state.prevType
		camera.FieldOfView = state.prevFov
	end
end

local function wideShot(origin: Vector3, sway: number): CFrame
	return CFrame.lookAt(origin + Vector3.new(-2 + sway, 30, 48), origin + Vector3.new(0, 6, 0))
end

local function catcherShot(origin: Vector3): CFrame
	return CFrame.lookAt(origin + Vector3.new(45, 16, 25), origin + Vector3.new(33, 10.5, 2))
end

local function newPart(shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material, cf: CFrame): Part
	local p = Instance.new('Part')
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	return p
end

local function ringPuff(pos: Vector3, color: Color3, lowFx: boolean)
	if lowFx then
		return
	end
	local ring = newPart(Enum.PartType.Cylinder, Vector3.new(0.16, 1.4, 1.4), color, Enum.Material.Neon, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)))
	ring.Transparency = 0.1
	ring.Parent = Workspace
	TweenService:Create(ring, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, 5.4, 5.4), Transparency = 1 }):Play()
	task.delay(0.34, function()
		ring:Destroy()
	end)
end

local function burstFlash(pos: Vector3, color: Color3, size: number, duration: number)
	local flash = newPart(Enum.PartType.Ball, Vector3.new(1, 1, 1), color, Enum.Material.Neon, CFrame.new(pos))
	flash.Transparency = 0.15
	flash.Parent = Workspace
	TweenService:Create(flash, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(size, size, size), Transparency = 1 }):Play()
	task.delay(duration + 0.05, function()
		flash:Destroy()
	end)
end

local function lightPillar(origin: Vector3, color: Color3, height: number, duration: number)
	local part = newPart(Enum.PartType.Cylinder, Vector3.new(height, 5, 5), color, Enum.Material.Neon, CFrame.new(origin + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)))
	part.Transparency = 0.2
	part.Parent = Workspace
	TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	task.delay(duration + 0.15, function()
		part:Destroy()
	end)
end

local function edgeGlow(color: Color3, duration: number)
	if Client.reducedMotion() then
		return
	end
	local g = getRevealGui()
	local frame = Instance.new('Frame')
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0.72
	frame.BorderSizePixel = 0
	frame.ZIndex = 1
	frame.Active = false
	frame.Parent = g
	TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	task.delay(duration + 0.1, function()
		frame:Destroy()
	end)
end

local function makeOrb(pos: Vector3, color: Color3, lowFx: boolean): Part
	local orb = newPart(Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2), color, Enum.Material.Neon, CFrame.new(pos))
	orb.Name = 'LaunchOrb'
	orb.Parent = Workspace
	local light = Instance.new('PointLight')
	light.Color = color
	light.Brightness = 2.2
	light.Range = 12
	light.Parent = orb
	if not lowFx then
		local top = Instance.new('Attachment')
		top.Name = 'TrailTop'
		top.Position = Vector3.new(0, 0.32, 0)
		top.Parent = orb
		local bottom = Instance.new('Attachment')
		bottom.Name = 'TrailBottom'
		bottom.Position = Vector3.new(0, -0.32, 0)
		bottom.Parent = orb
		local trail = Instance.new('Trail')
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Lifetime = 0.24
		trail.MinLength = 0
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(color, color:Lerp(Color3.fromRGB(255, 255, 255), 0.5))
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0),
		})
		trail.Parent = orb
		local emitter = Instance.new('ParticleEmitter')
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = 26
		emitter.Lifetime = NumberRange.new(0.2, 0.45)
		emitter.Speed = NumberRange.new(0.6, 1.6)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.3)
		emitter.Color = ColorSequence.new(color)
		emitter.Parent = orb
	end
	return orb
end

local function flyOrb(orb: BasePart, toCF: CFrame, duration: number, arc: number)
	local from = orb.CFrame.Position
	local target = toCF.Position
	local start = os.clock()
	while true do
		local t = math.clamp((os.clock() - start) / duration, 0, 1)
		local pos = from:Lerp(target, t) + Vector3.new(0, math.sin(t * math.pi) * arc, 0)
		orb.CFrame = CFrame.new(pos)
		if t >= 1 then
			break
		end
		task.wait()
	end
end

local function buildRig(pet: Model): any
	return PetAnimator.attach(pet)
end

local function poseRig(rig: any, pivot: CFrame, scale: number)
	PetAnimator.pose(rig, pivot, 'idle', os.clock(), scale)
end

local function easeOutBack(t: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	local x = t - 1
	return 1 + c3 * x * x * x + c1 * x * x
end

local function addAura(pet: Model, color: Color3, lowFx: boolean)
	local head = pet:FindFirstChild('Head')
	if not head or not head:IsA('BasePart') then
		return
	end
	local light = Instance.new('PointLight')
	light.Color = color
	light.Brightness = 2.4
	light.Range = 12
	light.Parent = head
	if lowFx then
		return
	end
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Rate = 22
	emitter.Lifetime = NumberRange.new(0.4, 0.9)
	emitter.Speed = NumberRange.new(1, 2.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.4)
	emitter.Color = ColorSequence.new(color)
	emitter.Parent = head
end

local function poseCapsule(outer: Part, core: Part, pivot: CFrame, scale: number, wobble: Vector3?, yaw: number?)
	local cf = pivot
	if yaw then
		cf = cf * CFrame.Angles(0, yaw, 0)
	end
	if wobble then
		cf = cf * CFrame.new(wobble)
	end
	outer.Size = Vector3.new(3.2, 3.2, 3.2) * scale
	outer.CFrame = cf
	core.Size = Vector3.new(1.5, 1.5, 1.5) * scale
	core.CFrame = cf
end

local function makeCapsule(pos: Vector3, color: Color3, glow: Color3): (Model, Part, Part, { Model }, { Part })
	local model = Instance.new('Model')
	model.Name = 'Capsule'
	local outer = newPart(Enum.PartType.Ball, Vector3.new(3.2, 3.2, 3.2), color, Enum.Material.Glass, CFrame.new(pos))
	outer.Transparency = 0.25
	outer.Parent = model
	local core = newPart(Enum.PartType.Ball, Vector3.new(1.5, 1.5, 1.5), glow, Enum.Material.Neon, CFrame.new(pos))
	core.Parent = model
	local light = Instance.new('PointLight')
	light.Color = glow
	light.Brightness = 2.5
	light.Range = 14
	light.Parent = core
	local rings: { Model } = {}
	for ringIndex = 1, 3 do
		local ring = Instance.new('Model')
		ring.Name = 'CapsuleRing' .. ringIndex
		ring.Parent = model
		local radius = 2.05 + ringIndex * 0.14
		for i = 0, 9 do
			local a = (i / 10) * math.pi * 2
			local ringColor = if i % 2 == 0 then glow else color
			local seg = newPart(Enum.PartType.Block, Vector3.new(0.42, 0.22, 0.22), ringColor, Enum.Material.Neon, CFrame.new(math.cos(a) * radius, 0, math.sin(a) * radius) * CFrame.Angles(0, -a, 0))
			seg.Transparency = 0.15
			seg.Parent = ring
		end
		ring.WorldPivot = CFrame.new(0, 0, 0)
		table.insert(rings, ring)
	end
	local shards: { Part } = {}
	for i = 0, 5 do
		local a = (i / 6) * math.pi * 2
		local shard = newPart(Enum.PartType.Block, Vector3.new(0.26, 1.0, 0.26), glow, Enum.Material.Neon, CFrame.new(pos + Vector3.new(math.cos(a) * 2.8, 0, math.sin(a) * 2.8)) * CFrame.Angles(0, a, 0.6))
		shard.Transparency = 1
		shard.Parent = model
		table.insert(shards, shard)
	end
	model.PrimaryPart = outer
	model.Parent = Workspace
	return model, outer, core, rings, shards
end

local function spawnShards(pos: Vector3, color: Color3, count: number, lowFx: boolean)
	if lowFx then
		return
	end
	for i = 1, count do
		local angle = (i / count) * math.pi * 2
		local dir = Vector3.new(math.cos(angle), 0.5 + math.random() * 0.5, math.sin(angle)) * (5 + math.random() * 3)
		local shard = newPart(Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), color, Enum.Material.Neon, CFrame.new(pos))
		shard.Parent = Workspace
		TweenService:Create(shard, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(pos + dir), Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }):Play()
		task.delay(0.5, function()
			shard:Destroy()
		end)
	end
end

local function spawnSparks(pos: Vector3, color: Color3, count: number, lowFx: boolean)
	if lowFx then
		return
	end
	local host = newPart(Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2), color, Enum.Material.Neon, CFrame.new(pos))
	host.Transparency = 1
	host.Parent = Workspace
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new(4, 9)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.45)
	emitter.Color = ColorSequence.new(color)
	emitter.Parent = host
	emitter:Emit(count)
	task.delay(1.1, function()
		host:Destroy()
	end)
end

local function spawnConfetti(pos: Vector3, colors: { Color3 }, count: number, lowFx: boolean)
	if lowFx then
		return
	end
	for i = 1, count do
		local color = colors[(i % #colors) + 1]
		local piece = newPart(Enum.PartType.Block, Vector3.new(0.38, 0.38, 0.12), color, Enum.Material.SmoothPlastic, CFrame.new(pos))
		piece.Parent = Workspace
		local dir = Vector3.new((math.random() - 0.5) * 18, 7 + math.random() * 9, (math.random() - 0.5) * 18)
		local spin = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		TweenService:Create(piece, TweenInfo.new(0.95 + math.random() * 0.35, Enum.EasingStyle.Linear), { CFrame = CFrame.new(pos + dir + Vector3.new(0, -11, 0)) * spin, Transparency = 1 }):Play()
		task.delay(1.45, function()
			piece:Destroy()
		end)
	end
end

local function screenFlash(color: Color3, strength: number)
	if Client.reducedMotion() then
		return
	end
	local g = getRevealGui()
	local frame = Instance.new('Frame')
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - strength
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.ZIndex = 1
	frame.Parent = g
	TweenService:Create(frame, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	task.delay(0.42, function()
		frame:Destroy()
	end)
end

local function playRaritySting(rarityIndex: number)
	if rarityIndex == 3 then
		Client.playSound('stingRare', 0.6)
	elseif rarityIndex == 4 then
		Client.playSound('stingEpic', 0.7)
	elseif rarityIndex == 5 then
		Client.playSound('stingLegendary', 0.8)
	elseif rarityIndex == 6 then
		Client.playSound('stingMythic', 0.9)
	elseif rarityIndex == 7 then
		Client.playSound('stingSecret', 1)
	end
end

local function revealPet(origin: Vector3, base: Instance, payload: any, bonus: boolean, cam: any, lowFx: boolean, shakeOn: boolean)
	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local rarityIndex = rarityDef.index
	local popPos = origin + WorldCfg.catcherMouth + Vector3.new(4, 9.6, 0)
	local petDef = if type(payload.petId) == 'string' then Pets.byId[payload.petId] else nil
	local displayName = payload.petName or (if petDef then petDef.name else nil) or payload.petId or '???'
	local isCrit = payload.crit == true
	local glowColor = if isCrit then Color3.fromRGB(255, 222, 120) else rarityDef.glow

	playRaritySting(rarityIndex)
	if cam then
		aimCamera(cam, CFrame.lookAt(popPos + Vector3.new(12, 5, 20), popPos + Vector3.new(0, -1, 0)), 56)
		if shakeOn then
			cam.shake = math.max(cam.shake, 0.16 + 0.055 * rarityIndex)
		end
	end
	if rarityIndex >= 3 or isCrit then
		edgeGlow(glowColor, if rarityIndex >= 6 or isCrit then 0.9 else 0.45)
	end
	if rarityIndex == 5 or isCrit then
		lightPillar(popPos, glowColor, 70, 1.0)
	elseif rarityIndex == 6 then
		lightPillar(popPos, rarityDef.glow, 110, 1.3)
		task.delay(0.08, function()
			lightPillar(popPos, Theme.white, 110, 1.1)
		end)
	elseif rarityIndex == 7 then
		lightPillar(popPos, Color3.fromRGB(255, 90, 90), 150, 1.8)
		lightPillar(popPos, Color3.fromRGB(255, 220, 90), 150, 1.8)
		lightPillar(popPos, Color3.fromRGB(120, 220, 255), 150, 1.8)
	end
	if rarityIndex >= 4 then
		for pad = 1, WorldCfg.padCount do
			local model = base:FindFirstChild('PadPart_' .. pad)
			if model then
				LaunchFx.triggerPart(model, model:GetAttribute('PartId'))
			end
		end
	end
	burstFlash(popPos, glowColor, if rarityIndex >= 5 then 14 else 9, 0.4)
	spawnSparks(popPos, glowColor, if rarityIndex >= 5 then 46 else 24, lowFx)
	spawnShards(popPos, glowColor, 10, lowFx)
	ringPuff(popPos + Vector3.new(0, -1.5, 0), glowColor, lowFx)
	task.delay(0.08, function()
		ringPuff(popPos + Vector3.new(0, -1.2, 0), glowColor, lowFx)
	end)
	if rarityIndex >= 5 or isCrit then
		spawnConfetti(popPos, { glowColor, Color3.fromRGB(255, 197, 61), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 110, 170) }, 28, lowFx)
	end
	if rarityIndex >= 6 or isCrit then
		screenFlash(rarityDef.glow, if rarityIndex == 7 then 0.55 else 0.4)
		task.wait(0.07)
	end
	Client.playSound('capsulePop', 0.8)
	Client.playSound('petPop', 0.75)

	enqueueCard(payload, bonus, if type(payload.index) == 'number' then payload.index else 1)

	local ok, pet = pcall(PetFactory.build, payload.petId, payload.mutation, nil, nil, payload.evo or 0)
	if not ok or not pet then
		task.wait(0.8)
		return
	end
	local rig = buildRig(pet)
	if not rig then
		pet:Destroy()
		task.wait(0.8)
		return
	end
	local camera = Workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else popPos + Vector3.new(0, 6, 20)
	local toCam = camPos - popPos
	local facing = math.atan2(-toCam.X, -toCam.Z)
	local basePivot = CFrame.new(popPos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, facing, 0)
	poseRig(rig, basePivot, 0.06)
	pet.Parent = Workspace
	if payload.mutation and Mutations.defs[payload.mutation] then
		addAura(pet, Mutations.defs[payload.mutation].color, lowFx)
	end
	local rootPart = pet.PrimaryPart
	if rootPart and rootPart:IsA('BasePart') then
		local billboard = Instance.new('BillboardGui')
		billboard.Name = 'RevealNameTag'
		billboard.Size = UDim2.fromScale(5.2, 1.8)
		billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.6, 0)
		billboard.MaxDistance = 260
		billboard.Adornee = rootPart
		billboard.Parent = rootPart
		local nameLabel = Instance.new('TextLabel')
		nameLabel.BackgroundTransparency = 1
		nameLabel.Size = UDim2.new(1, 0, 0.66, 0)
		nameLabel.Text = displayName
		nameLabel.TextColor3 = glowColor
		nameLabel.Font = Theme.fontDisplay
		nameLabel.TextScaled = true
		nameLabel.TextStrokeTransparency = 0.15
		nameLabel.TextStrokeColor3 = Theme.bg
		nameLabel.Parent = billboard
		local subLabel = Instance.new('TextLabel')
		subLabel.BackgroundTransparency = 1
		subLabel.Size = UDim2.new(1, 0, 0.3, 0)
		subLabel.Position = UDim2.fromScale(0, 0.68)
		local subText = string.upper(payload.rarity or '')
		local subSymbol = Ui.raritySymbol(payload.rarity or '')
		if subSymbol ~= '' then
			subText = subSymbol .. ' ' .. subText
		end
		if payload.mutation then
			subText ..= '  •  ' .. string.upper(payload.mutation)
		end
		if isCrit then
			subText = 'CRITICAL  •  ' .. subText
		end
		subLabel.Text = subText
		subLabel.TextColor3 = Color3.fromRGB(240, 244, 255)
		subLabel.Font = Theme.fontBold
		subLabel.TextScaled = true
		subLabel.TextStrokeTransparency = 0.35
		subLabel.TextStrokeColor3 = Theme.bg
		subLabel.Parent = billboard
	end

	local start = os.clock()
	while true do
		local t = math.clamp((os.clock() - start) / 0.42, 0, 1)
		local scale = math.max(0.06, 0.06 + 0.94 * easeOutBack(t))
		local hop = math.sin(t * math.pi) * 2.2
		local spin = (1 - t) * math.pi * 2
		local mode = if t < 0.55 then 'jump' else 'celebrate'
		local stretch = 1 + math.sin(t * math.pi) * 0.16
		PetAnimator.pose(rig, basePivot * CFrame.new(0, hop, 0) * CFrame.Angles(0, spin, 0), mode, os.clock(), scale, stretch)
		if cam then
			local ca = facing + math.pi + t * 0.8
			aimCamera(cam, CFrame.lookAt(popPos + Vector3.new(math.cos(ca) * (16 - 4 * t), 3.4 + hop * 0.35, math.sin(ca) * (16 - 4 * t)), popPos + Vector3.new(0, 1.6 + hop * 0.25, 0)), 56 - 4 * t)
		end
		if t >= 1 then
			break
		end
		task.wait()
	end
	ringPuff(basePivot.Position, glowColor, lowFx)

	local settleStart = os.clock()
	while true do
		local t = math.clamp((os.clock() - settleStart) / 0.26, 0, 1)
		local bounce = math.abs(math.sin(t * math.pi * 2)) * 0.35 * (1 - t)
		PetAnimator.pose(rig, basePivot * CFrame.new(0, bounce, 0), if t < 0.45 then 'land' else 'idle', os.clock(), 1, 1 - 0.1 * math.sin(t * math.pi))
		if t >= 1 then
			break
		end
		task.wait()
	end

	local hold = 0.85 + 0.16 * rarityIndex + (if bonus then 0.2 else 0)
	local holdStart = os.clock()
	while os.clock() - holdStart < hold do
		local t = os.clock() - holdStart
		local rare = rarityIndex >= 5
		local spin = if rare then (t / hold) * math.pi * 2 else math.sin(t * 2.4) * 0.14
		local hop = math.abs(math.sin(t * 3.4)) * 0.24 + (if rare then math.abs(math.sin(t * 4.4)) * 0.55 else 0)
		local beat = math.sin(t * 4.2)
		local mode = if hop > 0.45 then 'jump' else 'celebrate'
		local stretch = 1 + math.max(0, beat) * 0.08
		PetAnimator.pose(rig, basePivot * CFrame.new(0, hop, 0) * CFrame.Angles(0, spin, 0), mode, t, 1, stretch)
		if cam then
			local orbit = facing + math.pi + 0.6 + t * 0.8
			local camDist = if rare then 14.5 else 16.5
			aimCamera(cam, CFrame.lookAt(popPos + Vector3.new(math.cos(orbit) * camDist, 4.2 + math.sin(t * 1.8) * 0.8, math.sin(orbit) * camDist), popPos + Vector3.new(0, 1.8, 0)), 50)
		end
		task.wait()
	end

	local penTarget = origin + Vector3.new(WorldCfg.penCenter.X, 0.5, WorldCfg.penCenter.Z - WorldCfg.penSize / 2 + 2)
	local runFrom = basePivot.Position
	local runStart = os.clock()
	Client.playSound('petRun', 0.4)
	while true do
		local t = math.clamp((os.clock() - runStart) / 0.66, 0, 1)
		local pos = runFrom:Lerp(penTarget, t) + Vector3.new(0, math.abs(math.sin(t * math.pi * 2.2)) * 1.5, 0)
		local scaleOut = 1 - 0.85 * math.max(0, t - 0.82) / 0.18
		PetAnimator.pose(rig, CFrame.new(pos), 'run', os.clock(), scaleOut)
		if t >= 1 then
			break
		end
		task.wait()
	end
	ringPuff(penTarget, glowColor, lowFx)
	pet:Destroy()
end

local function popCapsuleAndReveal(origin: Vector3, base: Instance, payload: any, bonus: boolean, cam: any, lowFx: boolean, shakeOn: boolean)
	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local color = if payload.crit then Color3.fromRGB(255, 215, 90) else rarityDef.color
	local glow = if payload.crit then Color3.fromRGB(255, 236, 150) else rarityDef.glow
	local mouth = origin + WorldCfg.catcherMouth
	local hoverPos = mouth + Vector3.new(4, 9.6, 0)
	if cam then
		aimCamera(cam, catcherShot(origin), 58)
	end
	Client.playSound('catcherThud', 0.6)
	local catcher = base:FindFirstChild('Catcher')
	local lid = catcher and catcher:FindFirstChild('Lid')
	if lid and lid:IsA('BasePart') then
		local lidCF = lid.CFrame
		TweenService:Create(lid, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = lidCF * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(-16)) }):Play()
		task.delay(0.3, function()
			if lid.Parent then
				TweenService:Create(lid, TweenInfo.new(0.32, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = lidCF }):Play()
			end
		end)
	end

	local capsule, outer, core, rings, shards = makeCapsule(mouth + Vector3.new(0, 1.6, 0), color, glow)
	local riseStart = os.clock()
	while true do
		local t = math.clamp((os.clock() - riseStart) / 0.34, 0, 1)
		local eased = 1 - (1 - t) * (1 - t)
		local pos = (mouth + Vector3.new(0, 1.6, 0)):Lerp(hoverPos, eased)
		poseCapsule(outer, core, CFrame.new(pos), 0.25 + 0.75 * math.min(1, easeOutBack(t)), nil, t * 6)
		core.Transparency = 0.1 + 0.12 * math.abs(math.sin(t * 18))
		for idx, ring in rings do
			ring:PivotTo(CFrame.new(pos) * CFrame.Angles(idx * 0.9 + t * 2.4, t * (4 + idx * 2), idx * 1.2))
		end
		for idx, shard in shards do
			local a = idx * 1.05 + t * 1.5
			shard.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 2.6, math.sin(a * 1.7) * 0.8, math.sin(a) * 2.6)) * CFrame.Angles(0, a, 0.5)
			shard.Transparency = 1 - 0.85 * math.max(0, t - 0.3 - idx * 0.08) / 0.42
		end
		if t >= 1 then
			break
		end
		task.wait()
	end
	Client.playSound('capsuleRattle', 0.5)
	local orbiters: { Part } = {}
	if not lowFx then
		for _ = 1, 2 do
			local orbiter = newPart(Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), glow, Enum.Material.Neon, CFrame.new(hoverPos))
			orbiter.Parent = Workspace
			table.insert(orbiters, orbiter)
		end
	end
	local windup = 0.62 + 0.11 * rarityDef.index
	local windStart = os.clock()
	local rattledHalf = false
	while true do
		local t = math.clamp((os.clock() - windStart) / windup, 0, 1)
		local amp = (0.05 + 0.45 * t) * (if rarityDef.index >= 5 then 1.35 else 1)
		local wobble = Vector3.new(math.sin(t * 46) * amp, math.abs(math.sin(t * 19)) * amp * 0.35, math.cos(t * 39) * amp * 0.6)
		poseCapsule(outer, core, CFrame.new(hoverPos), 1 + 0.12 * math.sin(t * 26), wobble, t * 12)
		core.Transparency = 0.08 + 0.15 * math.abs(math.sin(t * 34))
		for idx, ring in rings do
			local speed = 5 + idx * 2 + t * 16
			ring:PivotTo(CFrame.new(hoverPos) * CFrame.Angles(idx * 0.9 + t * speed * 0.5, t * speed, idx * 1.2))
		end
		for idx, shard in shards do
			local a = idx * 1.05 + t * 3.2
			local r = 2.9 + math.sin(t * 12 + idx) * 0.4
			shard.CFrame = CFrame.new(hoverPos + Vector3.new(math.cos(a) * r, math.sin(a * 1.7 + t * 6) * 1.4, math.sin(a) * r)) * CFrame.Angles(t * 8, a, 0.5)
			shard.Transparency = 0.05 + 0.3 * math.abs(math.sin(t * 18 + idx))
		end
		for idx, orbiter in orbiters do
			local angle = t * (8 + idx * 3) + idx * math.pi
			local radius = 3.4 - 1.4 * t
			local pos = hoverPos + Vector3.new(math.cos(angle) * radius, math.sin(angle * 1.7 + idx) * 0.8, math.sin(angle) * radius)
			orbiter.CFrame = CFrame.new(pos)
			orbiter.Size = Vector3.new(0.5, 0.5, 0.5) * (0.8 + 0.5 * t)
		end
		if cam then
			local ca = -0.6 + t * 1.3
			aimCamera(cam, CFrame.lookAt(hoverPos + Vector3.new(math.cos(ca) * 17, 5 + 3 * t, math.sin(ca) * 17), hoverPos), 54 + 4 * t)
		end
		if not rattledHalf and t > 0.55 then
			rattledHalf = true
			Client.playSound('capsuleRattle', 0.55, 1.2)
		end
		if t >= 1 then
			break
		end
		task.wait()
	end
	local implodeStart = os.clock()
	while os.clock() - implodeStart < 0.1 do
		local ct = math.clamp((os.clock() - implodeStart) / 0.1, 0, 1)
		poseCapsule(outer, core, CFrame.new(hoverPos), 1.2 - 0.7 * ct, nil, 0)
		for idx, ring in rings do
			ring:PivotTo(CFrame.new(hoverPos) * CFrame.Angles(ct * 10 * idx, ct * 30 + idx, idx * 1.2))
		end
		task.wait()
	end
	burstFlash(hoverPos, glow, if rarityDef.index >= 5 then 12 else 8, 0.32)
	spawnSparks(hoverPos, glow, if rarityDef.index >= 5 then 36 else 18, lowFx)
	if not lowFx and rarityDef.index >= 4 then
		spawnConfetti(hoverPos, { color, glow, Color3.fromRGB(255, 255, 255) }, if rarityDef.index >= 6 then 20 else 10, lowFx)
	end
	if payload.crit then
		lightPillar(hoverPos, Color3.fromRGB(255, 220, 110), 80, 0.9)
	end
	for _, orbiter in orbiters do
		orbiter:Destroy()
	end
	capsule:Destroy()
	revealPet(origin, base, payload, bonus, cam, lowFx, shakeOn)
end

local function playOwnSequence(base: Instance, payload: any)
	local origin = Client.originOf(base)
	local reduced = Client.reducedMotion()
	local settings = Client.state and Client.state.settings
	local lowFx = settings ~= nil and settings.lowFx == true
	local shakeOn = settings == nil or settings.shake ~= false
	local rolls = if type(payload.rolls) == 'table' and #payload.rolls > 0 then payload.rolls else { payload }
	local main = rolls[1]
	local rarityDef = Rarities.defs[main.rarity] or Rarities.defs.Common
	local color = rarityDef.glow

	if payload.wild then
		local cam: any = nil
		if not reduced then
			cam = beginCamera(60)
		end
		local ok, err = pcall(function()
			for index, roll in rolls do
				if index > 1 then
					task.wait(0.25)
				end
				popCapsuleAndReveal(origin, base, roll, roll.bonus == true, cam, lowFx, shakeOn)
			end
		end)
		endCamera(cam)
		if not ok then
			warn('[LaunchFx] ' .. tostring(err))
		end
		return
	end

	local launcher = base:FindFirstChild('Launcher')
	local door = launcher and launcher:FindFirstChild('Door')
	if door and door:IsA('BasePart') then
		local doorCF = door.CFrame
		local hinge = doorCF * CFrame.new(0, door.Size.Y / 2, 0)
		local openCF = hinge * CFrame.Angles(0, 0, math.rad(-105)) * hinge:Inverse() * doorCF
		TweenService:Create(door, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = openCF }):Play()
		task.delay(2.2, function()
			if door.Parent then
				TweenService:Create(door, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = doorCF }):Play()
			end
		end)
	end
	Client.playSound('launcherOpen', 0.55)

	local cam: any = nil
	if not reduced then
		cam = beginCamera(62)
		if cam then
			aimCamera(cam, CFrame.lookAt(origin + Vector3.new(-24, 15, 21), origin + Vector3.new(-38, 9.5, 0)), 62)
		end
	end
	Client.playSound('launcherOpen', 0.55)
	local dome = launcher and launcher:FindFirstChild('Dome')
	local domeLight = dome and dome:FindFirstChild('Light')
	if domeLight and domeLight:IsA('PointLight') then
		TweenService:Create(domeLight, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 4.2 }):Play()
		task.delay(0.5, function()
			if domeLight.Parent then
				TweenService:Create(domeLight, TweenInfo.new(0.35), { Brightness = 1.6 }):Play()
			end
		end)
	end
	if cam then
		task.wait(0.15)
	end

	local orb = makeOrb(origin + WorldCfg.launcherMouth + Vector3.new(1.2, 0, 0), color, lowFx)
	local ok, err = pcall(function()
		Client.playSound('ballDrop', 0.45)
		local grow = TweenService:Create(orb, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(1.5, 1.5, 1.5) })
		grow:Play()
		grow.Completed:Wait()
		ringPuff(origin + WorldCfg.launcherMouth, color, lowFx)
		spawnSparks(origin + WorldCfg.launcherMouth, color, 8, lowFx)
		if cam then
			aimCamera(cam, wideShot(origin, 0), 64)
		end

		local firstTarget = origin + WorldCfg.padPos(1) + Vector3.new(0, 4.6, 0)
		flyOrb(orb, CFrame.new(firstTarget), 0.16, 1.0)
		for pad = 1, WorldCfg.padCount do
			local model = base:FindFirstChild('PadPart_' .. pad)
			local partId = if model then model:GetAttribute('PartId') else nil
			local target = origin + WorldCfg.padPos(pad) + Vector3.new(0, 4.6, 0)
			if pad > 1 then
				local hop = 0.9
				if type(partId) == 'string' and PartsCfg.byId[partId] then
					hop = PartsCfg.byId[partId].hop
				end
				flyOrb(orb, CFrame.new(target), PAD_TIME, math.clamp(hop * 0.6, 0.8, 4.2))
			end
			if model and type(partId) == 'string' then
				LaunchFx.triggerPart(model, partId)
				Client.playSound(partId, 0.4, 0.95 + math.random() * 0.12)
			end
			ringPuff(target - Vector3.new(0, 1.1, 0), color, lowFx)
			if cam then
				aimCamera(cam, wideShot(origin, math.sin(os.clock() * 1.4) * 2.5), 64)
			end
		end
		flyOrb(orb, CFrame.new(origin + WorldCfg.catcherMouth + Vector3.new(0, 1.2, 0)), 0.16, 1.6)
		ringPuff(origin + WorldCfg.catcherMouth, color, lowFx)
		burstFlash(origin + WorldCfg.catcherMouth + Vector3.new(0, 1.2, 0), color, 6, 0.25)
		if cam and shakeOn then
			cam.shake = math.max(cam.shake, 0.16)
		end
		orb:Destroy()

		for index, roll in rolls do
			if index > 1 then
				task.wait(0.25)
			end
			popCapsuleAndReveal(origin, base, roll, roll.bonus == true, cam, lowFx, shakeOn)
		end
	end)
	if orb.Parent then
		orb:Destroy()
	end
	endCamera(cam)
	if not ok then
		warn('[LaunchFx] ' .. tostring(err))
	end
end

function LaunchFx.triggerPart(model: Instance, partId: any)
	if type(partId) ~= 'string' then
		return
	end
	model:SetAttribute('TriggerAt', os.clock())
end

function LaunchFx.playOwn(payload: any)
	table.insert(queue, payload)
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #queue > 0 do
			local item = table.remove(queue, 1)
			local base = Client.findBase(Client.player.UserId)
			if base then
				local ok, err = pcall(playOwnSequence, base, item)
				if not ok then
					warn('[LaunchFx] ' .. tostring(err))
				end
			end
		end
		running = false
	end)
end

function LaunchFx.playReplay(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	local base = Client.findBase(Client.player.UserId)
	if not base then
		return
	end
	local origin = Client.originOf(base)
	local copy = table.clone(payload)
	copy.pendingId = nil
	copy.sellValue = nil
	local reduced = Client.reducedMotion()
	local cam: any = nil
	if not reduced then
		cam = beginCamera(62)
		if cam then
			aimCamera(cam, catcherShot(origin), 52)
		end
	end
	task.spawn(function()
		local ok, err = pcall(function()
			popCapsuleAndReveal(origin, base, copy, false, cam, true, false)
		end)
		endCamera(cam)
		if not ok then
			warn('[LaunchFx] replay: ' .. tostring(err))
		end
	end)
end

function LaunchFx.playRemote(userId: number, payload: any)
	if remoteBusy[userId] then
		return
	end
	local base = Client.findBase(userId)
	if not base then
		return
	end
	local origin = Client.originOf(base)
	local camera = Workspace.CurrentCamera
	if camera and (origin - camera.CFrame.Position).Magnitude > 340 then
		return
	end
	remoteBusy[userId] = true
	task.spawn(function()
		local ok, err = pcall(function()
			local settings = Client.state and Client.state.settings
			local lowFx = settings ~= nil and settings.lowFx == true
			local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
			local orb = makeOrb(origin + WorldCfg.launcherMouth, rarityDef.glow, lowFx)
			orb.Size = Vector3.new(1.3, 1.3, 1.3)
			for pad = 1, WorldCfg.padCount do
				local target = origin + WorldCfg.padPos(pad) + Vector3.new(0, 4.6, 0)
				flyOrb(orb, CFrame.new(target), 0.075, 0.9)
				local model = base:FindFirstChild('PadPart_' .. pad)
				if model then
					LaunchFx.triggerPart(model, model:GetAttribute('PartId'))
				end
				ringPuff(target - Vector3.new(0, 1.1, 0), rarityDef.glow, lowFx)
			end
			flyOrb(orb, CFrame.new(origin + WorldCfg.catcherMouth + Vector3.new(0, 1.2, 0)), 0.12, 1.3)
			orb:Destroy()
			local popPos = origin + WorldCfg.catcherMouth + Vector3.new(4, 9.6, 0)
			burstFlash(popPos, rarityDef.glow, if rarityDef.index >= 5 then 12 else 7, 0.4)
			if rarityDef.index >= 5 then
				lightPillar(popPos, rarityDef.glow, 80, 1.1)
			end
			if payload.bonus then
				task.wait(0.2)
				burstFlash(popPos, rarityDef.glow, 8, 0.35)
			end
		end)
		remoteBusy[userId] = nil
		if not ok then
			warn('[LaunchFx] remote: ' .. tostring(err))
		end
	end)
end

return LaunchFx
