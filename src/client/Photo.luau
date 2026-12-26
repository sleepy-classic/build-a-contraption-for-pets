--!strict

local Players = game:GetService('Players')
local RunService = game:GetService('RunService')
local Workspace = game:GetService('Workspace')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Theme = require(Config:WaitForChild('Theme'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)
local Hud = require(script.Parent.Hud)

local Photo = {}

local gui: ScreenGui? = nil
local active = false
local azimuth = 0.6
local elevation = 0.35
local distance = 22
local filterIndex = 1
local filterEffect: ColorCorrectionEffect? = nil
local renderConn: RBXScriptConnection? = nil
local filterLabel: TextLabel? = nil

local FILTERS = {
	{ name = 'None', tint = Color3.fromRGB(255, 255, 255), sat = 0, bright = 0, contrast = 0 },
	{ name = 'Golden', tint = Color3.fromRGB(255, 232, 190), sat = 0.15, bright = 0.04, contrast = 0.06 },
	{ name = 'Cool', tint = Color3.fromRGB(200, 226, 255), sat = 0.05, bright = 0.02, contrast = 0.05 },
	{ name = 'Vivid', tint = Color3.fromRGB(255, 246, 250), sat = 0.4, bright = 0.02, contrast = 0.12 },
	{ name = 'Noir', tint = Color3.fromRGB(226, 232, 244), sat = -0.9, bright = 0.02, contrast = 0.2 },
}

local function applyFilter()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if not filterEffect or filterEffect.Parent ~= camera then
		local created = Instance.new('ColorCorrectionEffect')
		created.Name = 'PhotoFilter'
		created.Parent = camera
		filterEffect = created
	end
	local effect = filterEffect :: ColorCorrectionEffect
	local def = FILTERS[filterIndex]
	effect.TintColor = def.tint
	effect.Saturation = def.sat
	effect.Brightness = def.bright
	effect.Contrast = def.contrast
	if filterLabel then
		filterLabel.Text = 'Filter: ' .. def.name
	end
end

local function updateCamera()
	if not active then
		return
	end
	local camera = Workspace.CurrentCamera
	local character = Client.player.Character
	if not camera or not character then
		return
	end
	local root = character:FindFirstChild('HumanoidRootPart')
	local center = if root and root:IsA('BasePart') then root.Position + Vector3.new(0, 1.5, 0) else camera.CFrame.Position
	local offset = Vector3.new(math.cos(azimuth) * math.cos(elevation), math.sin(elevation), math.sin(azimuth) * math.cos(elevation)) * distance
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(center + offset, center)
	camera.FieldOfView = 50
end

local function setActive(on: boolean)
	active = on
	if gui then
		gui.Enabled = on
	end
	Hud.setModal(on)
	if on then
		applyFilter()
		if not renderConn then
			renderConn = RunService.RenderStepped:Connect(updateCamera)
		end
	else
		if renderConn then
			renderConn:Disconnect()
			renderConn = nil
		end
		if filterEffect then
			filterEffect:Destroy()
			filterEffect = nil
		end
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
		end
	end
end

function Photo.build()
	local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
	local screen = Instance.new('ScreenGui')
	screen.Name = 'ContraptionPhoto'
	screen.ResetOnSpawn = false
	screen.IgnoreGuiInset = true
	screen.DisplayOrder = 50
	screen.Enabled = false
	screen.Parent = playerGui
	gui = screen

	local drag = Ui.new('TextButton', {
		Name = 'Drag',
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = '',
		AutoButtonColor = false,
		ZIndex = 1,
		Parent = screen,
	})
	drag.InputChanged:Connect(function(input: InputObject)
		if not active then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			azimuth -= input.Delta.X * 0.01
			elevation = math.clamp(elevation + input.Delta.Y * 0.008, -0.3, 1.1)
		end
	end)

	local gridColor = Theme.white
	for _, x in { 0.333, 0.667 } do
		Ui.new('Frame', {
			Size = UDim2.new(0, 1, 1, 0),
			Position = UDim2.fromScale(x, 0),
			BackgroundColor3 = gridColor,
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = screen,
		})
	end
	for _, y in { 0.333, 0.667 } do
		Ui.new('Frame', {
			Size = UDim2.new(1, 0, 0, 1),
			Position = UDim2.fromScale(0, y),
			BackgroundColor3 = gridColor,
			BackgroundTransparency = 0.7,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = screen,
		})
	end
	Ui.new('Frame', { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.fromScale(0, 0), BackgroundColor3 = Theme.bg, BorderSizePixel = 0, ZIndex = 2, Parent = screen })
	Ui.new('Frame', { Size = UDim2.new(1, 0, 0, 34), Position = UDim2.new(0, 0, 1, -34), BackgroundColor3 = Theme.bg, BorderSizePixel = 0, ZIndex = 2, Parent = screen })

	filterLabel = Ui.label(screen, { text = 'Filter: None', position = UDim2.new(0, 14, 0, 6), size = UDim2.fromOffset(200, 22), textSize = Theme.text.small, font = Theme.fontBold, color = Theme.white, z = 4 })
	Ui.button(screen, {
		name = 'FilterBtn',
		text = 'Filter',
		size = UDim2.fromOffset(90, 36),
		position = UDim2.new(0, 14, 1, -48),
		color = Theme.violet,
		textSize = Theme.text.small,
		z = 4,
		onClick = function()
			filterIndex = (filterIndex % #FILTERS) + 1
			applyFilter()
		end,
	})
	Ui.button(screen, {
		name = 'ZoomIn',
		text = '+',
		size = UDim2.fromOffset(44, 36),
		position = UDim2.new(0, 112, 1, -48),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		z = 4,
		onClick = function()
			distance = math.clamp(distance - 4, 8, 44)
		end,
	})
	Ui.button(screen, {
		name = 'ZoomOut',
		text = '-',
		size = UDim2.fromOffset(44, 36),
		position = UDim2.new(0, 162, 1, -48),
		color = Theme.paperAlt,
		textColor = Theme.ink,
		textSize = Theme.text.title,
		z = 4,
		onClick = function()
			distance = math.clamp(distance + 4, 8, 44)
		end,
	})
	Ui.button(screen, {
		name = 'Snap',
		text = 'Snap',
		size = UDim2.fromOffset(90, 36),
		position = UDim2.new(0.5, -45, 1, -48),
		color = Theme.sky,
		textColor = Theme.onAccent,
		textSize = Theme.text.small,
		z = 4,
		onClick = function()
			local f = Instance.new('Frame')
			f.Size = UDim2.fromScale(1, 1)
			f.BackgroundColor3 = Theme.white
			f.BackgroundTransparency = 0.25
			f.BorderSizePixel = 0
			f.ZIndex = 3
			f.Active = false
			f.Parent = screen
			task.delay(0.12, function()
				if f.Parent then
					f:Destroy()
				end
			end)
			Hud.toast('Photo snapped! Use your device screenshot to save it.', 'good')
		end,
	})
	Ui.button(screen, {
		name = 'Exit',
		text = 'Exit',
		size = UDim2.fromOffset(80, 36),
		position = UDim2.new(1, -94, 1, -48),
		color = Theme.danger,
		textSize = Theme.text.small,
		z = 4,
		onClick = function()
			setActive(false)
		end,
	})
end

function Photo.toggle()
	if not gui then
		Photo.build()
	end
	if active then
		setActive(false)
	else
		setActive(true)
	end
end

function Photo.isActive(): boolean
	return active
end

return Photo
