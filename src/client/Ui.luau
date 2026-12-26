--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService('TweenService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))
local Format = require(Shared:WaitForChild('Format'))
local Client = require(script.Parent.Client)

local Ui = { Theme = Theme, Format = Format }

local RARITY_SHAPES: { [string]: string } = {
	Common = '●',
	Uncommon = '▲',
	Rare = '◆',
	Epic = '★',
	Legendary = '♠',
	Mythic = '♣',
	Secret = '♦',
}

function Ui.raritySymbol(rarity: string): string
	if not Client.colorblind() then
		return ''
	end
	return RARITY_SHAPES[rarity] or '?'
end

function Ui.rarityText(rarity: string): string
	local symbol = Ui.raritySymbol(rarity)
	if symbol == '' then
		return rarity
	end
	return symbol .. ' ' .. rarity
end

function Ui.applyTextScale(scale: number)
	local player = game:GetService('Players').LocalPlayer
	if not player then
		return
	end
	local playerGui = player:FindFirstChildOfClass('PlayerGui')
	if not playerGui then
		return
	end
	local factor = math.clamp(scale, 0.8, 1.3)
	for _, inst in playerGui:GetDescendants() do
		if inst:IsA('TextLabel') or inst:IsA('TextButton') then
			local obj: any = inst
			local base = obj:GetAttribute('BaseTextSize')
			if type(base) == 'number' then
				obj.TextSize = math.clamp(math.floor(base * factor + 0.5), 8, 72)
			end
		end
	end
end

local PIXEL_ICONS: { [string]: { string } } = {
	coins = {
		'..###..',
		'.#...#.',
		'#..#..#',
		'#.###.#',
		'#..#..#',
		'.#...#.',
		'..###..',
	},
	clover = {
		'.##.##.',
		'#######',
		'.##.##.',
		'...#...',
		'...#...',
		'..#....',
		'..#....',
	},
	gear = {
		'..#.#..',
		'..###..',
		'.##.##.',
		'###.###',
		'.##.##.',
		'..###..',
		'..#.#..',
	},
	market = {
		'#######',
		'#.#.#.#',
		'.#.#.#.',
		'.......',
		'.#####.',
		'.#...#.',
		'.#...#.',
	},
	shop = {
		'..###..',
		'.#...#.',
		'.#####.',
		'#######',
		'##.#.##',
		'#######',
		'.#####.',
	},
	build = {
		'#######',
		'#######',
		'..###..',
		'...#...',
		'...#...',
		'...#...',
		'...#...',
	},
	pets = {
		'#.#.#.#',
		'.#.#.#.',
		'..###..',
		'.#####.',
		'#######',
		'#######',
		'.#####.',
	},
	odds = {
		'......#',
		'......#',
		'...##.#',
		'...##.#',
		'##.##.#',
		'##.##.#',
		'##.##.#',
	},
	gift = {
		'..#.#..',
		'.#####.',
		'#######',
		'###.###',
		'#######',
		'#######',
		'.#####.',
	},
	trophy = {
		'#######',
		'#.###.#',
		'.#####.',
		'..###..',
		'...#...',
		'..###..',
		'.#####.',
	},
	close = {
		'#.....#',
		'.#...#.',
		'..#.#..',
		'...#...',
		'..#.#..',
		'.#...#.',
		'#.....#',
	},
	check = {
		'......#',
		'.....##',
		'....##.',
		'#..##..',
		'####...',
		'.##....',
		'.#.....',
	},
	arrow = {
		'.......',
		'#.....#',
		'.#...#.',
		'..#.#..',
		'...#...',
		'.......',
		'.......',
	},
	spark = {
		'...#...',
		'...#...',
		'.#####.',
		'#######',
		'.#####.',
		'..#.#..',
		'.#...#.',
	},
	ball = {
		'..###..',
		'.#####.',
		'#######',
		'#######',
		'#######',
		'.#####.',
		'..###..',
	},
	note = {
		'.....##',
		'.....##',
		'....#.#',
		'....#..',
		'....#..',
		'..###..',
		'.####..',
	},
	compass = {
		'..###..',
		'.#...#.',
		'#..#..#',
		'#.###.#',
		'#..#..#',
		'.#...#.',
		'..###..',
	},
}

PIXEL_ICONS.gears = PIXEL_ICONS.gear

function Ui.new(className: string, props: any?, children: { Instance }?): any
	local inst: any = Instance.new(className)
	local parent = nil
	if props then
		for key, value in props do
			if key == 'Parent' then
				parent = value
			else
				inst[key] = value
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if parent then
		inst.Parent = parent
	end
	return inst
end

function Ui.corner(parent: Instance, radius: number): UICorner
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

function Ui.stroke(parent: Instance, color: Color3?, transparency: number?, thickness: number?): UIStroke
	local stroke = Instance.new('UIStroke')
	stroke.Color = color or Theme.white
	stroke.Transparency = transparency or Theme.glassStrokeTransparency
	stroke.Thickness = thickness or 2
	stroke.Parent = parent
	return stroke
end

function Ui.padding(parent: Instance, top: number, right: number?, bottom: number?, left: number?): UIPadding
	local padding = Instance.new('UIPadding')
	padding.PaddingTop = UDim.new(0, top)
	padding.PaddingRight = UDim.new(0, right or top)
	padding.PaddingBottom = UDim.new(0, bottom or top)
	padding.PaddingLeft = UDim.new(0, left or right or top)
	padding.Parent = parent
	return padding
end

function Ui.gradient(inst: Instance, colorA: Color3, colorB: Color3, rotation: number?): UIGradient
	local gradient = Instance.new('UIGradient')
	gradient.Color = ColorSequence.new(colorA, colorB)
	gradient.Rotation = rotation or 90
	gradient.Parent = inst
	return gradient
end

function Ui.label(parent: Instance, opts: any): TextLabel
	local label = Instance.new('TextLabel')
	label.Name = opts.name or 'Label'
	label.BackgroundTransparency = 1
	label.Size = opts.size or UDim2.fromOffset(100, 22)
	label.Position = opts.position or UDim2.fromOffset(0, 0)
	label.AnchorPoint = opts.anchor or Vector2.new(0, 0)
	label.Text = opts.text or ''
	label.TextColor3 = opts.color or Theme.ink
	label.Font = opts.font or Theme.font
	local baseSize = opts.textSize or Theme.text.body
	label:SetAttribute('BaseTextSize', baseSize)
	label.TextSize = math.clamp(math.floor(baseSize * Client.textScale() + 0.5), 8, 72)
	label.TextXAlignment = opts.alignX or Enum.TextXAlignment.Left
	label.TextYAlignment = opts.alignY or Enum.TextYAlignment.Center
	label.TextWrapped = opts.wrapped == true
	label.TextTruncate = if opts.wrapped then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
	label.RichText = false
	label.ZIndex = opts.z or 2
	if opts.stroke then
		local stroke = Instance.new('UIStroke')
		stroke.Color = opts.strokeColor or Theme.ink
		stroke.Transparency = 0.35
		stroke.Thickness = 1.5
		stroke.Parent = label
	end
	label.Parent = parent
	return label
end

local function scaleOf(button: GuiButton): UIScale
	local existing = button:FindFirstChildOfClass('UIScale')
	if existing then
		return existing
	end
	local scale = Instance.new('UIScale')
	scale.Parent = button
	return scale
end

local function pressAnim(button: GuiButton)
	local active = false
	button.MouseButton1Down:Connect(function()
		if not button.Active or not button.Visible then
			return
		end
		active = true
		TweenService:Create(scaleOf(button), TweenInfo.new(Theme.motion.press, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.93 }):Play()
		TweenService:Create(button, TweenInfo.new(Theme.motion.press), { BackgroundColor3 = button.BackgroundColor3:Lerp(Theme.white, 0.18) }):Play()
	end)
	local function release()
		if not active then
			return
		end
		active = false
		TweenService:Create(scaleOf(button), TweenInfo.new(Theme.motion.fast, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local base = button:GetAttribute('BaseColor')
		if base ~= nil then
			TweenService:Create(button, TweenInfo.new(Theme.motion.fast), { BackgroundColor3 = base }):Play()
		end
	end
	button.MouseButton1Up:Connect(release)
	button.MouseLeave:Connect(release)
end

function Ui.button(parent: Instance, opts: any): TextButton
	local button = Instance.new('TextButton')
	button.Name = opts.name or 'Button'
	button.Size = opts.size or UDim2.fromOffset(120, 44)
	button.Position = opts.position or UDim2.fromOffset(0, 0)
	button.AnchorPoint = opts.anchor or Vector2.new(0, 0)
	button.BackgroundColor3 = opts.color or Theme.sky
	button.BackgroundTransparency = opts.transparency or 0
	button.Text = opts.text or ''
	button.TextColor3 = opts.textColor or Theme.white
	button.Font = opts.font or Theme.fontBold
	local baseSize = opts.textSize or Theme.text.body
	button:SetAttribute('BaseTextSize', baseSize)
	button.TextSize = math.clamp(math.floor(baseSize * Client.textScale() + 0.5), 8, 72)
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.ZIndex = opts.z or 4
	button.Active = true
	Ui.corner(button, opts.corner or Theme.radius.button)
	local strokeTransparency = opts.strokeTransparency or 0.05
	if opts.stroke ~= false then
		Ui.stroke(button, opts.strokeColor or Theme.line, strokeTransparency, opts.strokeThickness or 3)
	end
	local baseColor: Color3 = opts.color or Theme.sky
	button.TextStrokeTransparency = if opts.textStroke == false then 1 else 0.25
	button.TextStrokeColor3 = Theme.line
	if opts.gradient ~= false then
		local topColor: Color3 = baseColor:Lerp(Color3.new(1, 1, 1), 0.26)
		local bottomColor: Color3 = baseColor:Lerp(Color3.new(0, 0, 0), 0.08)
		Ui.gradient(button, topColor, bottomColor, 90)
	end
	button:SetAttribute('BaseStroke', strokeTransparency)
	scaleOf(button)
	button:SetAttribute('BaseColor', opts.color or Theme.sky)
	pressAnim(button)
	if opts.onClick then
		local onClick: any = opts.onClick
		if opts.holdConfirm == true and Client.holdConfirm() then
			local startAt = 0
			button.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					startAt = os.clock()
				end
			end)
			button.InputEnded:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					if startAt > 0 and os.clock() - startAt >= 0.55 then
						startAt = 0
						onClick()
					else
						startAt = 0
					end
				end
			end)
		else
			button.Activated:Connect(onClick)
		end
	end
	button.Parent = parent
	if opts.enabled == false then
		Ui.setButtonEnabled(button, false)
	end
	return button
end

function Ui.iconButton(parent: Instance, opts: any): TextButton
	local size = opts.size or 44
	local button = Ui.button(parent, {
		name = opts.name or 'IconButton',
		size = UDim2.fromOffset(size, size),
		position = opts.position,
		anchor = opts.anchor,
		color = opts.color or Theme.glass,
		transparency = opts.transparency or Theme.glassTransparency,
		corner = 999,
		z = opts.z or 4,
		strokeColor = opts.strokeColor or Theme.glassStroke,
		strokeTransparency = opts.strokeTransparency,
		onClick = opts.onClick,
		enabled = opts.enabled,
	})
	Ui.icon(button, opts.kind or 'ball', opts.iconSize or math.floor(size * 0.5), opts.iconColor or Theme.white)
	return button
end

function Ui.setButtonEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button:SetAttribute('Enabled', enabled)
	local base = button.BackgroundTransparency
	local stored = button:GetAttribute('BaseTransparency')
	if type(stored) == 'number' then
		base = stored
	else
		button:SetAttribute('BaseTransparency', base)
	end
	local scale = button:FindFirstChildOfClass('UIScale')
	if scale then
		scale.Scale = 1
	end
	if enabled then
		button.BackgroundTransparency = base
		button.TextTransparency = 0
	else
		button.BackgroundTransparency = math.min(1, base + 0.45)
		button.TextTransparency = 0.35
	end
	local strokeBase = 0.8
	local storedStroke = button:GetAttribute('BaseStroke')
	if type(storedStroke) == 'number' then
		strokeBase = storedStroke
	end
	for _, child in button:GetChildren() do
		if child:IsA('UIStroke') then
			child.Transparency = if enabled then strokeBase else 0.92
		end
	end
end

function Ui.setButtonColor(button: TextButton, color: Color3)
	button.BackgroundColor3 = color
	button:SetAttribute('BaseColor', color)
end

function Ui.pill(parent: Instance, opts: any): TextLabel
	local label = Ui.label(parent, {
		name = opts.name or 'Pill',
		text = opts.text or '',
		size = opts.size or UDim2.fromOffset(64, 24),
		position = opts.position,
		anchor = opts.anchor,
		color = opts.textColor or Theme.white,
		font = Theme.fontDisplay,
		textSize = opts.textSize or Theme.text.small,
		alignX = Enum.TextXAlignment.Center,
		z = opts.z or 3,
	})
	label.BackgroundTransparency = 0
	label.BackgroundColor3 = opts.color or Theme.sky
	Ui.corner(label, opts.corner or Theme.radius.chip)
	Ui.padding(label, 0, 8, 0, 8)
	return label
end

function Ui.icon(parent: Instance, kind: string, size: number, color: Color3): Frame
	local box = Instance.new('Frame')
	box.Name = 'Icon_' .. kind
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(size, size)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Parent = parent
	local map = PIXEL_ICONS[kind] or PIXEL_ICONS.ball
	local rows = #map
	local cols = 0
	for _, line in map do
		cols = math.max(cols, #line)
	end
	local cell = size / math.max(rows, cols)
	local offsetX = (size - cols * cell) / 2
	local offsetY = (size - rows * cell) / 2
	for r = 1, rows do
		local line = map[r]
		local c = 1
		while c <= #line do
			if string.sub(line, c, c) == '#' then
				local run = 1
				while string.sub(line, c + run, c + run) == '#' do
					run += 1
				end
				local px = Instance.new('Frame')
				px.Size = UDim2.fromOffset(cell * run, cell)
				px.Position = UDim2.fromOffset(offsetX + (c - 1) * cell, offsetY + (r - 1) * cell)
				px.BackgroundColor3 = color
				px.BorderSizePixel = 0
				px.Parent = box
				c += run
			else
				c += 1
			end
		end
	end
	return box
end

function Ui.panel(parent: Instance, opts: any): Frame
	local frame = Instance.new('Frame')
	frame.Name = opts.name or 'Panel'
	frame.Size = opts.size or UDim2.fromOffset(320, 440)
	frame.Position = opts.position or UDim2.fromScale(0.5, 0.5)
	frame.AnchorPoint = opts.anchor or Vector2.new(0.5, 0.5)
	frame.BackgroundColor3 = opts.color or Theme.paper
	frame.BackgroundTransparency = opts.transparency or 0.02
	frame.BorderSizePixel = 0
	frame.ZIndex = opts.z or 30
	Ui.corner(frame, opts.radius or Theme.radius.panel)
	Ui.stroke(frame, opts.strokeColor or Theme.line, opts.strokeTransparency or 0.2, 1.5)
	frame.Parent = parent
	return frame
end

function Ui.ring(parent: Instance, diameter: number, color: Color3, thickness: number?): any
	local ringFrame = Instance.new('Frame')
	ringFrame.Name = 'Ring'
	ringFrame.Size = UDim2.fromOffset(diameter, diameter)
	ringFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	ringFrame.Position = UDim2.fromScale(0.5, 0.5)
	ringFrame.BackgroundTransparency = 1
	ringFrame.Parent = parent
	local ticks = {}
	local count = 32
	local tickSize = thickness or 3
	for i = 1, count do
		local angle = (i - 1) / count * math.pi * 2
		local radius = diameter / 2 - tickSize / 2
		local tick = Instance.new('Frame')
		tick.Name = 'Tick'
		tick.Size = UDim2.fromOffset(tickSize, tickSize)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.new(0.5 + math.cos(angle) * radius / diameter, 0, 0.5 + math.sin(angle) * radius / diameter, 0)
		tick.BackgroundColor3 = color
		tick.BackgroundTransparency = 0.78
		tick.BorderSizePixel = 0
		Ui.corner(tick, 999)
		tick.Parent = ringFrame
		ticks[i] = tick
	end
	local function setFraction(fraction: number)
		fraction = math.clamp(fraction, 0, 1)
		local filled = math.floor(fraction * count + 0.5)
		for i, tick in ticks do
			tick.BackgroundTransparency = if i <= filled then 0.05 else 0.78
		end
	end
	setFraction(0)
	return { frame = ringFrame, setFraction = setFraction }
end

return Ui
