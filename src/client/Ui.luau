--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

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
	stroke.Transparency = transparency or 0.58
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
	label.TextSize = opts.textSize or 16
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

local function pressAnim(button: GuiButton, baseColor: Color3)
	local active = false
	button.MouseButton1Down:Connect(function()
		if not button.Active or not button.Visible then
			return
		end
		active = true
		local scale = button:FindFirstChildOfClass('UIScale')
		if scale then
			scale.Scale = 0.96
		end
		button.BackgroundColor3 = baseColor:Lerp(Color3.new(1, 1, 1), 0.12)
	end)
	local function release()
		if not active then
			return
		end
		active = false
		local scale = button:FindFirstChildOfClass('UIScale')
		if scale then
			scale.Scale = 1
		end
		button.BackgroundColor3 = baseColor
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
	button.BackgroundTransparency = opts.transparency or 0.08
	button.Text = opts.text or ''
	button.TextColor3 = opts.textColor or Theme.white
	button.Font = opts.font or Theme.fontBold
	button.TextSize = opts.textSize or 16
	button.AutoButtonColor = false
	button.BorderSizePixel = 0
	button.ZIndex = opts.z or 4
	button.Active = true
	Ui.corner(button, opts.corner or 999)
	Ui.stroke(button, Theme.white, 0.55, 1)
	local scale = Instance.new('UIScale')
	scale.Parent = button
	pressAnim(button, opts.color or Theme.sky)
	if opts.onClick then
		button.Activated:Connect(opts.onClick)
	end
	button.Parent = parent
	return button
end

function Ui.setButtonEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	local scale = button:FindFirstChildOfClass('UIScale')
	if scale then
		scale.Scale = 1
	end
	if enabled then
		button.BackgroundTransparency = 0.08
		button.TextTransparency = 0
	else
		button.BackgroundTransparency = 0.5
		button.TextTransparency = 0.4
	end
	for _, child in button:GetChildren() do
		if child:IsA('UIStroke') then
			child.Transparency = if enabled then 0.55 else 0.85
		end
	end
end

function Ui.panel(parent: Instance, opts: any): Frame
	local frame = Instance.new('Frame')
	frame.Name = opts.name or 'Panel'
	frame.Size = opts.size or UDim2.fromOffset(320, 440)
	frame.Position = opts.position or UDim2.new(1, -8, 0.5, 0)
	frame.AnchorPoint = opts.anchor or Vector2.new(1, 0.5)
	frame.BackgroundColor3 = Theme.white
	frame.BackgroundTransparency = Theme.glassTransparency
	frame.BorderSizePixel = 0
	frame.ZIndex = opts.z or 30
	Ui.corner(frame, opts.radius or 28)
	Ui.stroke(frame, Theme.white, 0.5, 1.5)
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
	local count = 28
	local tickSize = thickness or 3
	for i = 1, count do
		local angle = (i - 1) / count * math.pi * 2
		local radius = diameter / 2 - tickSize / 2
		local tick = Instance.new('Frame')
		tick.Size = UDim2.fromOffset(tickSize, tickSize)
		tick.AnchorPoint = Vector2.new(0.5, 0.5)
		tick.Position = UDim2.new(0.5 + math.cos(angle) * radius / diameter, 0, 0.5 + math.sin(angle) * radius / diameter, 0)
		tick.BackgroundColor3 = color
		tick.BackgroundTransparency = 0.75
		tick.BorderSizePixel = 0
		Ui.corner(tick, 999)
		tick.Parent = ringFrame
		ticks[i] = tick
	end
	local function setFraction(fraction: number)
		fraction = math.clamp(fraction, 0, 1)
		local filled = math.floor(fraction * count + 0.5)
		for i, tick in ticks do
			tick.BackgroundTransparency = if i <= filled then 0.05 else 0.75
		end
	end
	return { frame = ringFrame, setFraction = setFraction }
end

function Ui.icon(parent: Instance, kind: string, size: number, color: Color3): Frame
	local box = Instance.new('Frame')
	box.Name = 'Icon_' .. kind
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromOffset(size, size)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Parent = parent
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
	if kind == 'shop' then
		part(size * 0.5, size * 0.56, size * 0.62, size * 0.42, 0, true)
		part(size * 0.72, size * 0.22, size * 0.5, size * 0.12, 0, true)
		part(size * 0.28, size * 0.85, size * 0.18, size * 0.18, 0, true)
		part(size * 0.72, size * 0.85, size * 0.18, size * 0.18, 0, true)
	elseif kind == 'build' then
		part(size * 0.4, size * 0.58, size * 0.16, size * 0.62, 40, true)
		part(size * 0.62, size * 0.32, size * 0.56, size * 0.22, -45, true)
	elseif kind == 'pets' then
		part(size * 0.5, size * 0.62, size * 0.42, size * 0.36, 0, true)
		part(size * 0.24, size * 0.3, size * 0.17, size * 0.17, 0, true)
		part(size * 0.5, size * 0.2, size * 0.17, size * 0.17, 0, true)
		part(size * 0.76, size * 0.3, size * 0.17, size * 0.17, 0, true)
	elseif kind == 'odds' then
		part(size * 0.24, size * 0.65, size * 0.14, size * 0.32, 0, true)
		part(size * 0.5, size * 0.5, size * 0.14, size * 0.62, 0, true)
		part(size * 0.76, size * 0.36, size * 0.14, size * 0.9, 0, true)
	elseif kind == 'gift' then
		part(size * 0.5, size * 0.62, size * 0.6, size * 0.44, 0, true)
		part(size * 0.5, size * 0.4, size * 0.68, size * 0.14, 0, true)
		part(size * 0.5, size * 0.58, size * 0.1, size * 0.56)
	elseif kind == 'gear' then
		part(size * 0.5, size * 0.5, size * 0.42, size * 0.42, 0, true)
		part(size * 0.5, size * 0.5, size * 0.16, size * 0.16, 0, true)
		part(size * 0.5, size * 0.16, size * 0.14, size * 0.22, 0, true)
		part(size * 0.5, size * 0.84, size * 0.14, size * 0.22, 0, true)
		part(size * 0.16, size * 0.5, size * 0.22, size * 0.14, 0, true)
		part(size * 0.84, size * 0.5, size * 0.22, size * 0.14, 0, true)
	elseif kind == 'trophy' then
		part(size * 0.5, size * 0.4, size * 0.44, size * 0.36, 0, true)
		part(size * 0.5, size * 0.66, size * 0.12, size * 0.22)
		part(size * 0.5, size * 0.82, size * 0.42, size * 0.12, 0, true)
	elseif kind == 'close' then
		part(size * 0.5, size * 0.5, size * 0.16, size * 0.62, 45, true)
		part(size * 0.5, size * 0.5, size * 0.16, size * 0.62, -45, true)
	elseif kind == 'ball' then
		part(size * 0.5, size * 0.5, size * 0.72, size * 0.72, 0, true)
	else
		part(size * 0.5, size * 0.5, size * 0.5, size * 0.5, 0, true)
	end
	return box
end

return Ui
