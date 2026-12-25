--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService('TweenService')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))
local Format = require(Shared:WaitForChild('Format'))

local Ui = { Theme = Theme, Format = Format }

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
	stroke.Thickness = thickness or 1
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
	label.TextSize = opts.textSize or Theme.text.body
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
		TweenService:Create(scaleOf(button), TweenInfo.new(Theme.motion.press, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0.94 }):Play()
		TweenService:Create(button, TweenInfo.new(Theme.motion.press), { BackgroundColor3 = button.BackgroundColor3:Lerp(Theme.white, 0.16) }):Play()
	end)
	local function release()
		if not active then
			return
		end
		active = false
		TweenService:Create(scaleOf(button), TweenInfo.new(Theme.motion.fast, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if button:GetAttribute('BaseColor') ~= nil then
			TweenService:Create(button, TweenInfo.new(Theme.motion.fast), { BackgroundColor3 = button:GetAttribute('BaseColor') }):Play()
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
	button.TextSize = opts.textSize or Theme.text.body
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.ZIndex = opts.z or 4
	button.Active = true
	Ui.corner(button, opts.corner or Theme.radius.button)
	local strokeTransparency = opts.strokeTransparency or 0.8
	if opts.stroke ~= false then
		Ui.stroke(button, opts.strokeColor or Theme.white, strokeTransparency, opts.strokeThickness or 1)
	end
	button:SetAttribute('BaseStroke', strokeTransparency)
	scaleOf(button)
	button:SetAttribute('BaseColor', opts.color or Theme.sky)
	pressAnim(button)
	if opts.onClick then
		button.Activated:Connect(opts.onClick)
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
		font = Theme.fontBold,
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

local function makeGlyph(box: Frame, color: Color3)
	local function part(px: number, py: number, w: number, h: number, rot: number?, round: boolean?): Frame
		local f = Instance.new('Frame')
		f.Size = UDim2.fromOffset(w, h)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset(px, py)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		if rot then
			f.Rotation = rot
		end
		if round then
			Ui.corner(f, 99)
		end
		f.Parent = box
		return f
	end
	return part
end

function Ui.icon(parent: Instance, kind: string, size: number, color: Color3): Frame
	local box = Instance.new('Frame')
	box.Name = 'Icon_' .. kind
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(size, size)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Parent = parent
	local part = makeGlyph(box, color)
	local s = size
	if kind == 'shop' then
		part(s * 0.5, s * 0.62, s * 0.62, s * 0.46, 0, true)
		part(s * 0.5, s * 0.3, s * 0.42, s * 0.2, 0, true)
		part(s * 0.34, s * 0.54, s * 0.12, s * 0.12, 0, true)
		part(s * 0.66, s * 0.54, s * 0.12, s * 0.12, 0, true)
	elseif kind == 'build' then
		part(s * 0.42, s * 0.6, s * 0.16, s * 0.62, 38, true)
		part(s * 0.64, s * 0.3, s * 0.56, s * 0.24, -46, true)
	elseif kind == 'pets' then
		part(s * 0.5, s * 0.66, s * 0.46, s * 0.38, 0, true)
		part(s * 0.26, s * 0.36, s * 0.17, s * 0.17, 0, true)
		part(s * 0.5, s * 0.26, s * 0.17, s * 0.17, 0, true)
		part(s * 0.74, s * 0.36, s * 0.17, s * 0.17, 0, true)
	elseif kind == 'odds' then
		part(s * 0.24, s * 0.66, s * 0.15, s * 0.32, 0, true)
		part(s * 0.5, s * 0.52, s * 0.15, s * 0.6, 0, true)
		part(s * 0.76, s * 0.38, s * 0.15, s * 0.88, 0, true)
	elseif kind == 'gift' then
		part(s * 0.5, s * 0.64, s * 0.62, s * 0.44, 0, true)
		part(s * 0.5, s * 0.42, s * 0.7, s * 0.14, 0, true)
		part(s * 0.5, s * 0.68, s * 0.1, s * 0.36, 0)
	elseif kind == 'gear' or kind == 'gears' then
		part(s * 0.5, s * 0.5, s * 0.44, s * 0.44, 0, true)
		part(s * 0.5, s * 0.16, s * 0.15, s * 0.24, 0, true)
		part(s * 0.5, s * 0.84, s * 0.15, s * 0.24, 0, true)
		part(s * 0.16, s * 0.5, s * 0.24, s * 0.15, 0, true)
		part(s * 0.84, s * 0.5, s * 0.24, s * 0.15, 0, true)
	elseif kind == 'trophy' then
		part(s * 0.5, s * 0.38, s * 0.46, s * 0.36, 0, true)
		part(s * 0.5, s * 0.64, s * 0.13, s * 0.2, 0)
		part(s * 0.5, s * 0.82, s * 0.44, s * 0.13, 0, true)
	elseif kind == 'close' then
		part(s * 0.5, s * 0.5, s * 0.15, s * 0.62, 45, true)
		part(s * 0.5, s * 0.5, s * 0.15, s * 0.62, -45, true)
	elseif kind == 'coins' then
		part(s * 0.42, s * 0.56, s * 0.56, s * 0.56, 0, true)
		part(s * 0.64, s * 0.4, s * 0.42, s * 0.42, 0, true)
	elseif kind == 'clover' then
		part(s * 0.34, s * 0.36, s * 0.32, s * 0.32, 0, true)
		part(s * 0.66, s * 0.36, s * 0.32, s * 0.32, 0, true)
		part(s * 0.34, s * 0.64, s * 0.32, s * 0.32, 0, true)
		part(s * 0.66, s * 0.64, s * 0.32, s * 0.32, 0, true)
		part(s * 0.5, s * 0.86, s * 0.1, s * 0.24, 0, true)
	elseif kind == 'check' then
		part(s * 0.36, s * 0.56, s * 0.16, s * 0.36, -42, true)
		part(s * 0.62, s * 0.46, s * 0.16, s * 0.58, 46, true)
	elseif kind == 'arrow' then
		part(s * 0.36, s * 0.5, s * 0.16, s * 0.5, 42, true)
		part(s * 0.66, s * 0.5, s * 0.16, s * 0.5, -42, true)
	elseif kind == 'spark' then
		part(s * 0.5, s * 0.5, s * 0.18, s * 0.86, 0, true)
		part(s * 0.5, s * 0.5, s * 0.86, s * 0.18, 0, true)
	else
		part(s * 0.5, s * 0.5, s * 0.72, s * 0.72, 0, true)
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
