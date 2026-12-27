--!strict

local Lighting = game:GetService('Lighting')
local Workspace = game:GetService('Workspace')
local Players = game:GetService('Players')
local CollectionService = game:GetService('CollectionService')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local WorldCfg = require(Config:WaitForChild('World'))
local Launchers = require(Config:WaitForChild('Launchers'))
local Parts = require(Config:WaitForChild('Parts'))
local Rarities = require(Config:WaitForChild('Rarities'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras
local Formula = require(Shared:WaitForChild('Formula'))
local PetFactory = require(Shared:WaitForChild('PetFactory'))
local PartFactory = require(Shared:WaitForChild('PartFactory'))

local World = {}

type Skin = {
	grass: Color3,
	cliff: Color3,
	deck: Color3,
	rail: Color3,
	accent: Color3,
}

local skins: { [string]: Skin } = {
	Day = {
		grass = Color3.fromRGB(84, 220, 92),
		cliff = Color3.fromRGB(176, 126, 92),
		deck = Color3.fromRGB(255, 252, 242),
		rail = Color3.fromRGB(64, 90, 140),
		accent = Color3.fromRGB(72, 226, 255),
	},
	Sunset = {
		grass = Color3.fromRGB(255, 178, 140),
		cliff = Color3.fromRGB(182, 112, 106),
		deck = Color3.fromRGB(255, 240, 226),
		rail = Color3.fromRGB(148, 86, 98),
		accent = Color3.fromRGB(255, 140, 66),
	},
	Neon = {
		grass = Color3.fromRGB(62, 46, 128),
		cliff = Color3.fromRGB(46, 36, 96),
		deck = Color3.fromRGB(92, 84, 158),
		rail = Color3.fromRGB(118, 88, 190),
		accent = Color3.fromRGB(255, 84, 220),
	},
	Aurora = {
		grass = Color3.fromRGB(96, 210, 196),
		cliff = Color3.fromRGB(100, 146, 156),
		deck = Color3.fromRGB(228, 255, 246),
		rail = Color3.fromRGB(74, 156, 154),
		accent = Color3.fromRGB(146, 255, 224),
	},
	Gold = {
		grass = Color3.fromRGB(220, 194, 116),
		cliff = Color3.fromRGB(156, 120, 66),
		deck = Color3.fromRGB(255, 248, 222),
		rail = Color3.fromRGB(202, 164, 88),
		accent = Color3.fromRGB(255, 220, 126),
	},
}

local WOOD = Color3.fromRGB(156, 114, 78)
local DARKWOOD = Color3.fromRGB(112, 80, 54)
local LIGHTWOOD = Color3.fromRGB(188, 148, 106)
local METAL = Color3.fromRGB(62, 74, 100)
local DARKMETAL = Color3.fromRGB(44, 52, 72)
local STEEL = Color3.fromRGB(196, 206, 224)
local STONE = Color3.fromRGB(152, 162, 182)
local DARKSTONE = Color3.fromRGB(108, 118, 140)
local WATER = Color3.fromRGB(78, 186, 244)
local GLASS = Color3.fromRGB(176, 230, 255)
local BRICK = Color3.fromRGB(206, 214, 230)
local LEAF = Color3.fromRGB(76, 174, 100)
local LEAF_DARK = Color3.fromRGB(56, 144, 86)
local LEAF_LIGHT = Color3.fromRGB(104, 198, 116)
local HUB_POS = Vector3.new(200, 440, -700)
local HUB_ARRIVAL = HUB_POS + Vector3.new(0, 4, 49)

local ferryCooldown: { [number]: number } = {}
local luckyCatHandler: ((Player) -> ())? = nil
local landmarkHandler: ((Player, string) -> ())? = nil

function World.setLuckyCatHandler(fn: (Player) -> ())
	luckyCatHandler = fn
end

function World.setLandmarkHandler(fn: (Player, string) -> ())
	landmarkHandler = fn
end

local function hash01(n: number): number
	local x = math.sin(n * 127.1 + 311.7) * 43758.5453
	return x - math.floor(x)
end

local function newPart(name: string, shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material, cf: CFrame, parent: Instance): Part
	local p = Instance.new('Part')
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function block(name: string, size: Vector3, color: Color3, material: Enum.Material, cf: CFrame, parent: Instance, collide: boolean?, transparency: number?): Part
	if material ~= Enum.Material.Neon and material ~= Enum.Material.Glass then
		material = Enum.Material.SmoothPlastic
		local h, s, v = color:ToHSV()
		color = Color3.fromHSV(h, math.min(1, s * 1.5), math.min(1, v * 1.06))
	end
	local p = newPart(name, Enum.PartType.Block, size, color, material, cf, parent)
	if collide then
		p.CanCollide = true
	else
		p.CastShadow = false
	end
	if transparency then
		p.Transparency = transparency
	end
	return p
end

local function stud(p: Part): Part
	p.TopSurface = Enum.SurfaceType.Studs
	return p
end

local function toonModel(model: Instance, thickness: number?): Instance?
	if not (model:IsA('Model') or model:IsA('BasePart')) then
		return nil
	end
	local existing = model:FindFirstChild('ToonOutline')
	if existing then
		return existing
	end
	local highlight = Instance.new('Highlight')
	highlight.Name = 'ToonOutline'
	highlight.FillTransparency = 1
	highlight.OutlineColor = Color3.fromRGB(30, 18, 48)
	highlight.OutlineTransparency = 0.08
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = model
	local stroke = Instance.new('UIStroke')
	stroke.Name = 'ToonStroke'
	stroke.Thickness = thickness or 2
	stroke.Color = Color3.fromRGB(30, 18, 48)
	stroke.Transparency = 0.08
	stroke.Parent = highlight
	return highlight
end

local function cyl(name: string, diameter: number, length: number, color: Color3, material: Enum.Material, cf: CFrame, parent: Instance): Part
	local p = newPart(name, Enum.PartType.Cylinder, Vector3.new(length, diameter, diameter), color, material, cf, parent)
	p.CastShadow = false
	return p
end

local function skinPart(p: Part, role: string): Part
	p:SetAttribute('Skin', role)
	return p
end

local function bob(inst: Instance, amp: number, speed: number): Instance
	inst:SetAttribute('BobAmp', amp)
	inst:SetAttribute('BobSpeed', speed)
	CollectionService:AddTag(inst, 'BobPart')
	return inst
end

local function spin(inst: Instance, speed: number, axis: string?): Instance
	inst:SetAttribute('SpinSpeed', speed)
	inst:SetAttribute('SpinAxis', axis or 'y')
	CollectionService:AddTag(inst, 'SpinPart')
	return inst
end

local function label3D(board: BasePart, title: string, subtitle: string, accent: Color3, face: Enum.NormalId?)
	local surface = Instance.new('SurfaceGui')
	surface.Name = 'Sign'
	surface.Face = face or Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(400, 200)
	surface.LightInfluence = 0
	surface.Parent = board
	local titleLabel = Instance.new('TextLabel')
	titleLabel.BackgroundTransparency = 1
	titleLabel.Size = UDim2.new(1, 0, 0.62, 0)
	titleLabel.Position = UDim2.fromScale(0, 0.05)
	titleLabel.Text = title
	titleLabel.TextColor3 = accent
	titleLabel.Font = Enum.Font.GothamBlack
	titleLabel.TextScaled = true
	titleLabel.Parent = surface
	local sub = Instance.new('TextLabel')
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, 0, 0.3, 0)
	sub.Position = UDim2.fromScale(0, 0.66)
	sub.Text = subtitle
	sub.TextColor3 = Color3.fromRGB(210, 222, 240)
	sub.Font = Enum.Font.GothamMedium
	sub.TextScaled = true
	sub.Parent = surface
end

local function signBoard(parent: Instance, pos: Vector3, size: Vector3, rotY: number, title: string, subtitle: string, accent: Color3): Part
	local board = block('SignBoard', size, Color3.fromRGB(28, 38, 64), Enum.Material.Metal, CFrame.new(pos) * CFrame.Angles(0, rotY, 0), parent)
	label3D(board, title, subtitle, accent, Enum.NormalId.Front)
	label3D(board, title, subtitle, accent, Enum.NormalId.Back)
	return board
end

local function makePrompt(parent: BasePart, name: string, objectText: string, actionText: string, hold: number, onTrigger: (Player) -> ()): ProximityPrompt
	local prompt = Instance.new('ProximityPrompt')
	prompt.Name = name
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = parent
	prompt.Triggered:Connect(function(player: Player)
		onTrigger(player)
	end)
	return prompt
end

local function teleportCharacter(player: Player, pos: Vector3)
	local character = player.Character
	if not character then
		return
	end
	local now = os.clock()
	if now < (ferryCooldown[player.UserId] or 0) then
		return
	end
	ferryCooldown[player.UserId] = now + 1.5
	character:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
end

local function addGear(parent: Instance, pos: Vector3, radius: number, thickness: number, bodyColor: Color3, toothColor: Color3, axis: string, speed: number?): Model
	local model = Instance.new('Model')
	model.Name = 'Gear'
	model.Parent = parent
	local hub = block('GearHub', Vector3.new(radius * 0.9, radius * 0.9, thickness * 1.3), toothColor, Enum.Material.Metal, CFrame.new(0, 0, 0), model)
	local teeth = 8
	for i = 0, teeth - 1 do
		local a = (i / teeth) * math.pi * 2
		local offset = Vector3.new(math.cos(a) * radius * 0.8, math.sin(a) * radius * 0.8, 0)
		local tooth = if axis == 'y'
			then CFrame.new(math.cos(a) * radius * 0.8, 0, math.sin(a) * radius * 0.8) * CFrame.Angles(0, -a, 0)
			else CFrame.new(offset) * CFrame.Angles(0, 0, a)
		block('GearTooth', Vector3.new(radius * 0.42, radius * 0.42, thickness), bodyColor, Enum.Material.Metal, tooth, model)
	end
	model.PrimaryPart = hub
	model:PivotTo(CFrame.new(pos))
	if speed then
		spin(model, speed, axis)
	end
	return model
end

local BIRCH = Color3.fromRGB(236, 232, 222)
local BLOSSOM = Color3.fromRGB(255, 176, 206)
local BLOSSOM_DARK = Color3.fromRGB(236, 140, 178)
local BLOSSOM_LIGHT = Color3.fromRGB(255, 214, 230)
local TEXTURE_SPARKLE = 'rbxasset://textures/particles/sparkles_main.dds'
local TEXTURE_SMOKE = 'rbxasset://textures/particles/smoke_main.dds'

local function inRect(x: number, z: number, cx: number, cz: number, hx: number, hz: number): boolean
	return math.abs(x - cx) <= hx and math.abs(z - cz) <= hz
end

local function openGround(x: number, z: number): boolean
	if inRect(x, z, -3, 0, 78, 19) then
		return false
	end
	if inRect(x, z, -8, 30, 9, 18) then
		return false
	end
	if inRect(x, z, 62, 50, 21, 21) then
		return false
	end
	if inRect(x, z, 40, 88, 8, 7) then
		return false
	end
	if inRect(x, z, -60, -74, 12, 10) then
		return false
	end
	if inRect(x, z, 22, 128, 15, 15) then
		return false
	end
	if inRect(x, z, -44, 56, 24, 12) then
		return false
	end
	if inRect(x, z, -92, -38, 14, 12) then
		return false
	end
	if inRect(x, z, 94, -46, 13, 11) then
		return false
	end
	if inRect(x, z, -8, 38, 10, 5) then
		return false
	end
	if inRect(x, z, -68, 42, 6, 6) then
		return false
	end
	if inRect(x, z, -114, 16, 26, 26) then
		return false
	end
	if inRect(x, z, -104, -70, 20, 20) then
		return false
	end
	if inRect(x, z, 22, 128, 18, 18) then
		return false
	end
	if inRect(x, z, -30, -36, 8, 8) then
		return false
	end
	if inRect(x, z, 0, -38, 8, 8) then
		return false
	end
	if inRect(x, z, 30, -36, 8, 8) then
		return false
	end
	if inRect(x, z, -62, -34, 8, 8) then
		return false
	end
	if inRect(x, z, -34, -62, 11, 11) then
		return false
	end
	if inRect(x, z, 0, 76, 8, 8) then
		return false
	end
	if inRect(x, z, 20, 90, 9, 9) then
		return false
	end
	return true
end

local function addTree(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local basePos = origin + pos
	local seed = hash01(basePos.X * 0.17 + basePos.Z * 0.23)
	local trunkColor = Color3.fromRGB(118, 84, 58)
	block('TreeRoot', Vector3.new(2.8 * scale, 0.8 * scale, 2.8 * scale), trunkColor, Enum.Material.Wood, CFrame.new(basePos + Vector3.new(0, 0.4 * scale, 0)), parent, true)
	if seed < 0.3 then
		block('TreeTrunk', Vector3.new(1.7 * scale, 3.6 * scale, 1.7 * scale), trunkColor, Enum.Material.Wood, CFrame.new(basePos + Vector3.new(0, 2.4 * scale, 0)), parent, true)
		local greens = { LEAF_DARK, LEAF, LEAF_LIGHT }
		local tiers = { { 5.8, 4.9 }, { 4.6, 7.1 }, { 3.2, 9.0 }, { 1.9, 10.5 } }
		for i, tier in tiers do
			local size = tier[1] * scale
			block('TreeLeaves', Vector3.new(size, 1.7 * scale, size), greens[(i % 3) + 1], Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, tier[2] * scale, 0)) * CFrame.Angles(0, seed * 1.2 + i * 0.4, 0), parent).CastShadow = true
		end
	elseif seed < 0.48 then
		block('TreeTrunk', Vector3.new(1.6 * scale, 5.4 * scale, 1.6 * scale), BIRCH, Enum.Material.WoodPlanks, CFrame.new(basePos + Vector3.new(0, 3.1 * scale, 0)), parent, true)
		for i = 1, 3 do
			block('BirchMark', Vector3.new(1.66 * scale, 0.28 * scale, 1.66 * scale), Color3.fromRGB(70, 62, 56), Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, (1.4 + i * 1.25) * scale, 0)), parent)
		end
		block('TreeLeaves', Vector3.new(5.4 * scale, 4.2 * scale, 5.4 * scale), Color3.fromRGB(140, 206, 120), Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, 8.0 * scale, 0)), parent).CastShadow = true
		block('TreeLeaves', Vector3.new(3.6 * scale, 2.8 * scale, 3.6 * scale), Color3.fromRGB(168, 224, 138), Enum.Material.Grass, CFrame.new(basePos + Vector3.new(1.8 * scale, 7.0 * scale, -1.2 * scale)), parent)
		block('TreeLeaves', Vector3.new(3.2 * scale, 2.6 * scale, 3.2 * scale), Color3.fromRGB(122, 188, 108), Enum.Material.Grass, CFrame.new(basePos + Vector3.new(-1.6 * scale, 7.4 * scale, 1.4 * scale)), parent)
	elseif seed < 0.66 then
		block('TreeTrunk', Vector3.new(1.8 * scale, 4.6 * scale, 1.8 * scale), Color3.fromRGB(124, 86, 78), Enum.Material.Wood, CFrame.new(basePos + Vector3.new(0, 2.8 * scale, 0)), parent, true)
		block('TreeLeaves', Vector3.new(6.0 * scale, 3.6 * scale, 6.0 * scale), BLOSSOM, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, 7.2 * scale, 0)), parent).CastShadow = true
		block('TreeLeaves', Vector3.new(3.8 * scale, 2.8 * scale, 3.8 * scale), BLOSSOM_DARK, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(2.2 * scale, 6.4 * scale, 1.2 * scale)), parent)
		block('TreeLeaves', Vector3.new(3.4 * scale, 2.6 * scale, 3.4 * scale), BLOSSOM_LIGHT, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(-2.0 * scale, 6.8 * scale, -1.2 * scale)), parent)
		block('TreeLeaves', Vector3.new(3.2 * scale, 2.4 * scale, 3.2 * scale), BLOSSOM, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0.2 * scale, 9.4 * scale, 0.2 * scale)), parent)
	else
		block('TreeTrunk', Vector3.new(2.0 * scale, 5.0 * scale, 2.0 * scale), trunkColor, Enum.Material.Wood, CFrame.new(basePos + Vector3.new(0, 2.9 * scale, 0)), parent, true)
		block('TreeBranch', Vector3.new(2.6 * scale, 0.8 * scale, 0.8 * scale), trunkColor, Enum.Material.Wood, CFrame.new(basePos + Vector3.new(1.2 * scale, 4.6 * scale, 0.2)) * CFrame.Angles(0, 0.3, math.rad(-22)), parent)
		block('TreeLeaves', Vector3.new(6.4 * scale, 4.4 * scale, 6.4 * scale), LEAF, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, 7.6 * scale, 0)), parent).CastShadow = true
		block('TreeLeaves', Vector3.new(3.8 * scale, 3.2 * scale, 3.8 * scale), LEAF_LIGHT, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(2.3 * scale, 6.8 * scale, 1.5 * scale)), parent)
		block('TreeLeaves', Vector3.new(3.6 * scale, 3.0 * scale, 3.6 * scale), LEAF_DARK, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(-2.2 * scale, 7.0 * scale, -1.4 * scale)), parent)
		block('TreeLeaves', Vector3.new(3.4 * scale, 2.6 * scale, 3.4 * scale), LEAF_LIGHT, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0.2 * scale, 10.0 * scale, 0.2 * scale)), parent)
		if seed > 0.82 then
			for _, off in { Vector3.new(1.4, 7.2, 1.4), Vector3.new(-1.6, 6.9, -0.8), Vector3.new(0.4, 8.4, -1.8) } do
				block('Apple', Vector3.new(0.5, 0.5, 0.5) * scale, Color3.fromRGB(236, 82, 82), Enum.Material.SmoothPlastic, CFrame.new(basePos + off * scale), parent)
			end
		end
	end
end

local function addAncientTree(basePos: Vector3, parent: Instance)
	local trunkColor = Color3.fromRGB(104, 72, 48)
	block('AncientRoot', Vector3.new(4.6, 1.0, 4.6), trunkColor, Enum.Material.Wood, CFrame.new(basePos + Vector3.new(0, 0.5, 0)), parent, true).CastShadow = true
	block('AncientTrunk', Vector3.new(3.0, 7.0, 3.0), trunkColor, Enum.Material.Wood, CFrame.new(basePos + Vector3.new(0, 4.2, 0)), parent, true).CastShadow = true
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.3
		block('AncientBranch', Vector3.new(5.2, 1.2, 1.2), trunkColor, Enum.Material.Wood, CFrame.new(basePos + Vector3.new(math.cos(a) * 3.2, 8.2 + (i % 2), math.sin(a) * 3.2)) * CFrame.Angles(0, -a, math.rad(18)), parent)
		local leafColor = if i % 2 == 0 then LEAF else LEAF_DARK
		block('AncientLeaves', Vector3.new(6.6, 3.0, 6.6), leafColor, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(math.cos(a) * 6.0, 10.0 + (i % 2), math.sin(a) * 6.0)) * CFrame.Angles(0, a, 0), parent).CastShadow = true
	end
	block('AncientLeaves', Vector3.new(8.0, 4.2, 8.0), LEAF, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, 12.4, 0)), parent).CastShadow = true
	block('AncientLeaves', Vector3.new(4.6, 3.0, 4.6), LEAF_LIGHT, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, 15.4, 0)), parent)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.9
		local lpos = basePos + Vector3.new(math.cos(a) * 5.4, 7.0, math.sin(a) * 5.4)
		block('AncientRope', Vector3.new(0.12, 2.6, 0.12), DARKWOOD, Enum.Material.SmoothPlastic, CFrame.new(lpos + Vector3.new(0, 0.8, 0)), parent)
		local lantern = block('AncientLantern', Vector3.new(0.8, 0.9, 0.8), Color3.fromRGB(255, 214, 128), Enum.Material.Neon, CFrame.new(lpos + Vector3.new(0, -0.9, 0)), parent)
		bob(lantern, 0.25, 1.1 + i * 0.15)
	end
end

local function addBush(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local basePos = origin + pos
	block('Bush', Vector3.new(3.2 * scale, 2.0 * scale, 3.2 * scale), LEAF, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, 1.0 * scale, 0)) * CFrame.Angles(0, 0.2, 0), parent, true)
	block('Bush', Vector3.new(2.2 * scale, 1.5 * scale, 2.2 * scale), LEAF_DARK, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(1.4 * scale, 0.75 * scale, 0.6 * scale)) * CFrame.Angles(0, 0.6, 0), parent, true)
	block('Bush', Vector3.new(1.8 * scale, 1.2 * scale, 1.8 * scale), LEAF_LIGHT, Enum.Material.Grass, CFrame.new(basePos + Vector3.new(-1.1 * scale, 0.6 * scale, -0.8 * scale)) * CFrame.Angles(0, 0.9, 0), parent, true)
end

local function addRock(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local basePos = origin + pos
	block('Rock', Vector3.new(3.2 * scale, 2.2 * scale, 2.8 * scale), STONE, Enum.Material.Slate, CFrame.new(basePos + Vector3.new(0, 1.0 * scale, 0)) * CFrame.Angles(0.1, 0.4, 0.08), parent, true).CastShadow = true
	block('RockSmall', Vector3.new(1.6 * scale, 1.2 * scale, 1.5 * scale), DARKSTONE, Enum.Material.Slate, CFrame.new(basePos + Vector3.new(1.7 * scale, 0.5 * scale, 0.9 * scale)) * CFrame.Angles(0, 0.9, 0.15), parent, true)
end

local function addFlower(origin: Vector3, pos: Vector3, color: Color3, parent: Instance)
	local basePos = origin + pos
	block('Stem', Vector3.new(0.18, 1.1, 0.18), Color3.fromRGB(76, 156, 96), Enum.Material.Grass, CFrame.new(basePos + Vector3.new(0, 0.55, 0)), parent)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.4
		block('Petal', Vector3.new(0.42, 0.3, 0.42), color, Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(math.cos(a) * 0.32, 1.25, math.sin(a) * 0.32)), parent)
	end
	block('FlowerCore', Vector3.new(0.28, 0.32, 0.28), Color3.fromRGB(255, 224, 120), Enum.Material.Neon, CFrame.new(basePos + Vector3.new(0, 1.3, 0)), parent)
end

local function addMushroom(origin: Vector3, pos: Vector3, parent: Instance)
	local basePos = origin + pos
	block('MushroomStem', Vector3.new(0.7, 1.1, 0.7), Color3.fromRGB(244, 238, 224), Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, 0.55, 0)), parent, true)
	block('MushroomCap', Vector3.new(2.1, 0.7, 2.1), Color3.fromRGB(236, 82, 90), Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, 1.4, 0)), parent, true)
	block('MushroomCap', Vector3.new(1.2, 0.45, 1.2), Color3.fromRGB(250, 108, 112), Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, 1.95, 0)), parent, true)
	block('MushroomSpot', Vector3.new(0.3, 0.12, 0.3), Color3.fromRGB(255, 246, 236), Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0.6, 1.78, 0.5)), parent)
	block('MushroomSpot', Vector3.new(0.28, 0.12, 0.28), Color3.fromRGB(255, 246, 236), Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(-0.6, 1.78, -0.3)), parent)
end

local function addLamp(origin: Vector3, pos: Vector3, accent: Color3, parent: Instance)
	local basePos = origin + pos
	block('LampBase', Vector3.new(1.8, 0.5, 1.8), METAL, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 0.25, 0)), parent, true)
	block('LampPost', Vector3.new(0.6, 5.0, 0.6), METAL, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 3.0, 0)), parent, true)
	block('LampRing', Vector3.new(0.95, 0.22, 0.95), accent, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 1.2, 0)), parent)
	block('LampRing', Vector3.new(0.95, 0.22, 0.95), accent, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 4.8, 0)), parent)
	block('LampFrame', Vector3.new(1.5, 0.24, 1.5), DARKMETAL, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 5.6, 0)), parent)
	for _, off in { Vector3.new(-0.62, 0, -0.62), Vector3.new(0.62, 0, -0.62), Vector3.new(-0.62, 0, 0.62), Vector3.new(0.62, 0, 0.62) } do
		block('LampFrame', Vector3.new(0.18, 1.15, 0.18), DARKMETAL, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 6.28, 0) + off), parent)
	end
	local bulb = block('LampBulb', Vector3.new(0.86, 0.86, 0.86), accent, Enum.Material.Neon, CFrame.new(basePos + Vector3.new(0, 6.28, 0)), parent)
	block('LampCap', Vector3.new(1.8, 0.3, 1.8), DARKMETAL, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 7.0, 0)), parent)
	block('LampFinial', Vector3.new(0.5, 0.45, 0.5), accent, Enum.Material.Metal, CFrame.new(basePos + Vector3.new(0, 7.35, 0)), parent)
	local light = Instance.new('PointLight')
	light.Name = 'LampLight'
	light.Color = accent
	light.Brightness = 1.0
	light.Range = 16
	light.Parent = bulb
	light:SetAttribute('FlickerBase', 1.0)
	CollectionService:AddTag(light, 'FlickerLight')
end

local function fenceRun(origin: Vector3, a: Vector2, b: Vector2, parent: Instance, posts: number)
	local length = (b - a).Magnitude
	if length < 1 then
		return
	end
	local dir = (b - a).Unit
	for i = 0, posts do
		local p = a + dir * (length * i / posts)
		block('FencePost', Vector3.new(0.7, 2.4, 0.7), WOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(p.X, 1.2, p.Y)), parent, true)
		block('FenceCap', Vector3.new(0.9, 0.22, 0.9), LIGHTWOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(p.X, 2.5, p.Y)), parent)
	end
	for _, y in { 0.95, 1.75 } do
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(origin + Vector3.new(mid.X, y, mid.Y), origin + Vector3.new(b.X, y, b.Y))
		block('FenceRail', Vector3.new(0.3, 0.3, length), LIGHTWOOD, Enum.Material.Wood, cf, parent, true)
	end
end

local function railing(a: Vector3, b: Vector3, parent: Instance, color: Color3, height: number)
	local length = (b - a).Magnitude
	if length < 1 then
		return
	end
	local count = math.max(2, math.floor(length / 4) + 1)
	for i = 0, count - 1 do
		local p = a:Lerp(b, i / (count - 1))
		block('RailPost', Vector3.new(0.45, height, 0.45), color, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, height / 2, 0)), parent, true)
		block('RailCap', Vector3.new(0.65, 0.18, 0.65), color, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, height + 0.09, 0)), parent)
	end
	for _, frac in { 0.55, 1.0 } do
		local mid = (a + b) / 2
		block('RailBar', Vector3.new(0.3, 0.24, length), color, Enum.Material.Wood, CFrame.lookAt(mid + Vector3.new(0, height * frac, 0), b + Vector3.new(0, height * frac, 0)), parent, true)
	end
end

local function crystalCluster(basePos: Vector3, seed: number, parent: Instance, scale: number?)
	local s = scale or 1
	local crystalColors = { Color3.fromRGB(72, 228, 255), Color3.fromRGB(160, 122, 255), Color3.fromRGB(255, 104, 212), Color3.fromRGB(120, 255, 220) }
	for j = 1, 3 do
		local color = crystalColors[(seed + j) % 4 + 1]
		local height = (3.2 + j * 1.1) * s
		local offset = Vector3.new((j - 2) * 1.3 * s, height / 2, (j % 2) * 1.1 * s)
		local crystal = block('Crystal', Vector3.new(1.1 * s, height, 1.1 * s), color, Enum.Material.Neon, CFrame.new(basePos + offset) * CFrame.Angles(math.rad((j - 2) * 12), math.rad(seed * 40 + j * 25), math.rad((j - 2) * -16)), parent, true)
		crystal.Transparency = 0.15
	end
	skinPart(block('CrystalRock', Vector3.new(3.8 * s, 1.2 * s, 3.4 * s), Color3.fromRGB(92, 100, 126), Enum.Material.Slate, CFrame.new(basePos + Vector3.new(0, 0.55 * s, 0)) * CFrame.Angles(0, seed * 0.7, 0), parent, true), 'cliff')
end

local function waterfallInto(top: Vector3, bottom: Vector3, width: number, parent: Instance)
	local height = math.max(1, top.Y - bottom.Y)
	local stream = block('Waterfall', Vector3.new(width, height, 0.7), WATER, Enum.Material.Glass, CFrame.new((top.X + bottom.X) / 2, (top.Y + bottom.Y) / 2, (top.Z + bottom.Z) / 2), parent, false, 0.24)
	stream.CastShadow = false
	for i = 1, 5 do
		local y = bottom.Y + height * (i / 5)
		local foam = block('WaterFoam', Vector3.new(width * 0.42, 0.55, 0.8), Color3.fromRGB(230, 248, 255), Enum.Material.Neon, CFrame.new(top.X, y, top.Z + 0.42), parent, false, 0.45)
		foam.CastShadow = false
		bob(foam, 0.4, 1.4 + i * 0.2)
	end
	local splash = block('WaterSplash', Vector3.new(width * 1.25, 0.4, width * 0.8), Color3.fromRGB(214, 242, 255), Enum.Material.Glass, CFrame.new(bottom.X, bottom.Y + 0.25, bottom.Z + 0.5), parent, false, 0.45)
	splash.CastShadow = false
end

local function bridge(from: Vector3, to: Vector3, parent: Instance)
	local mid = (from + to) / 2
	local length = (to - from).Magnitude
	if length < 4 then
		return
	end
	local cf = CFrame.lookAt(mid, to)
	block('BridgeDeck', Vector3.new(9, 0.8, length), WOOD, Enum.Material.WoodPlanks, cf, parent, true).CastShadow = true
	block('BridgeBeam', Vector3.new(0.6, 0.7, length), DARKWOOD, Enum.Material.Wood, cf * CFrame.new(4.3, -0.1, 0), parent)
	block('BridgeBeam', Vector3.new(0.6, 0.7, length), DARKWOOD, Enum.Material.Wood, cf * CFrame.new(-4.3, -0.1, 0), parent)
	block('BridgeGlow', Vector3.new(0.4, 0.1, length - 2), Color3.fromRGB(110, 226, 255), Enum.Material.Neon, cf * CFrame.new(0, 0.47, 0), parent).Transparency = 0.25
	block('BridgeRail', Vector3.new(0.32, 0.32, length), DARKWOOD, Enum.Material.Wood, cf * CFrame.new(4.3, 2.2, 0), parent, true)
	block('BridgeRail', Vector3.new(0.32, 0.32, length), DARKWOOD, Enum.Material.Wood, cf * CFrame.new(-4.3, 2.2, 0), parent, true)
	local wallA = block('BridgeWall', Vector3.new(0.4, 5.0, length), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, cf * CFrame.new(4.45, 2.0, 0), parent, true, 1)
	wallA.CastShadow = false
	local wallB = block('BridgeWall', Vector3.new(0.4, 5.0, length), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, cf * CFrame.new(-4.45, 2.0, 0), parent, true, 1)
	wallB.CastShadow = false
	local posts = math.max(2, math.floor(length / 8))
	for i = 0, posts do
		local t = i / posts
		local p = from:Lerp(to, t)
		local rel = cf:PointToObjectSpace(p)
		for _, x in { -4.3, 4.3 } do
			local post = cf:PointToWorldSpace(Vector3.new(x, 0, rel.Z))
			block('BridgePost', Vector3.new(0.55, 2.5, 0.55), DARKWOOD, Enum.Material.Wood, CFrame.new(post + Vector3.new(0, 1.15, 0)), parent, true)
			block('BridgeCap', Vector3.new(0.8, 0.2, 0.8), LIGHTWOOD, Enum.Material.Wood, CFrame.new(post + Vector3.new(0, 2.5, 0)), parent)
			if i % 2 == 0 then
				block('BridgeLamp', Vector3.new(0.55, 0.65, 0.55), Color3.fromRGB(255, 214, 128), Enum.Material.Neon, CFrame.new(post + Vector3.new(0, 2.95, 0)), parent)
			end
		end
		if i % 2 == 0 and i > 0 and i < posts then
			local sup = cf:PointToWorldSpace(Vector3.new(0, 0, rel.Z))
			block('BridgeStrut', Vector3.new(0.8, 8, 0.8), METAL, Enum.Material.Metal, CFrame.new(sup + Vector3.new(0, -4.4, 0)), parent)
		end
	end
end

local function cloudCluster(pos: Vector3, size: number, parent: Instance, transparency: number?)
	local cloud = Instance.new('Model')
	cloud.Name = 'Cloud'
	cloud.Parent = parent
	local spread = size * 0.55
	local main = block('CloudPuff', Vector3.new(size, size * 0.5, size * 0.8), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(pos), cloud, false, transparency or 0.35)
	block('CloudPuff', Vector3.new(size * 0.62, size * 0.36, size * 0.6), Color3.fromRGB(240, 246, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(-spread, size * 0.06, 0.4)), cloud, false, transparency or 0.35)
	block('CloudPuff', Vector3.new(size * 0.7, size * 0.4, size * 0.62), Color3.fromRGB(246, 250, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(spread, size * 0.02, -0.5)), cloud, false, transparency or 0.35)
	cloud.PrimaryPart = main
	bob(cloud, 1.6, 0.26)
	return cloud
end

local function pathRun(origin: Vector3, a: Vector2, b: Vector2, width: number, parent: Instance, colorA: Color3, colorB: Color3, material: Enum.Material)
	local delta = b - a
	local length = delta.Magnitude
	if length < 2 then
		return
	end
	local dir = delta.Unit
	local step = 4
	local count = math.floor(length / step)
	local target = origin + Vector3.new(b.X, 0.1, b.Y)
	for i = 0, count - 1 do
		local p = a + dir * (i * step + step / 2)
		local color = if i % 2 == 0 then colorA else colorB
		block('PathTile', Vector3.new(width, 0.24, step - 0.25), color, material, CFrame.lookAt(origin + Vector3.new(p.X, 0.12, p.Y), target), parent, true)
	end
end

local function addPlanter(origin: Vector3, pos: Vector3, rotY: number, parent: Instance, flowerColor: Color3)
	local cf = CFrame.new(origin + pos) * CFrame.Angles(0, rotY, 0)
	block('PlanterRim', Vector3.new(4.6, 0.7, 0.4), WOOD, Enum.Material.WoodPlanks, cf * CFrame.new(0, 0.35, 1.5), parent, true).CastShadow = true
	block('PlanterRim', Vector3.new(4.6, 0.7, 0.4), WOOD, Enum.Material.WoodPlanks, cf * CFrame.new(0, 0.35, -1.5), parent, true)
	block('PlanterRim', Vector3.new(0.4, 0.7, 3.4), DARKWOOD, Enum.Material.WoodPlanks, cf * CFrame.new(2.1, 0.35, 0), parent, true)
	block('PlanterRim', Vector3.new(0.4, 0.7, 3.4), DARKWOOD, Enum.Material.WoodPlanks, cf * CFrame.new(-2.1, 0.35, 0), parent, true)
	block('PlanterSoil', Vector3.new(4.0, 0.55, 2.6), Color3.fromRGB(104, 74, 52), Enum.Material.Ground, cf * CFrame.new(0, 0.32, 0), parent)
	for i = -1, 1 do
		for _, j in { -1, 1 } do
			local spot = cf:PointToWorldSpace(Vector3.new(i * 1.3, 0.56, j * 0.7))
			local tint = if (i + j) % 2 == 0 then flowerColor else Color3.fromRGB(255, 224, 130)
			addFlower(Vector3.new(0, 0, 0), spot, tint, parent)
		end
	end
end

local function addBench(origin: Vector3, pos: Vector3, rotY: number, parent: Instance)
	local cf = CFrame.new(origin + pos) * CFrame.Angles(0, rotY, 0)
	block('BenchSeat', Vector3.new(3.4, 0.35, 1.3), LIGHTWOOD, Enum.Material.WoodPlanks, cf * CFrame.new(0, 1.25, 0), parent, true).CastShadow = true
	block('BenchBack', Vector3.new(3.4, 1.1, 0.3), LIGHTWOOD, Enum.Material.WoodPlanks, cf * CFrame.new(0, 2.0, 0.55), parent, true)
	block('BenchBackPost', Vector3.new(0.3, 1.7, 0.3), WOOD, Enum.Material.Wood, cf * CFrame.new(-1.5, 1.9, 0.55), parent, true)
	block('BenchBackPost', Vector3.new(0.3, 1.7, 0.3), WOOD, Enum.Material.Wood, cf * CFrame.new(1.5, 1.9, 0.55), parent, true)
	block('BenchLeg', Vector3.new(0.35, 1.25, 1.2), METAL, Enum.Material.Metal, cf * CFrame.new(-1.4, 0.62, 0), parent, true)
	block('BenchLeg', Vector3.new(0.35, 1.25, 1.2), METAL, Enum.Material.Metal, cf * CFrame.new(1.4, 0.62, 0), parent, true)
end

local function sway(inst: Instance, amp: number, speed: number): Instance
	inst:SetAttribute('SwayAmp', amp)
	inst:SetAttribute('SwaySpeed', speed)
	CollectionService:AddTag(inst, 'SwayPart')
	return inst
end

local function addBunting(a: Vector3, b: Vector3, parent: Instance, sag: number)
	local count = math.clamp(math.floor((b - a).Magnitude / 3.0), 3, 16)
	local colors = { Color3.fromRGB(255, 108, 128), Color3.fromRGB(255, 208, 96), Color3.fromRGB(116, 214, 255), Color3.fromRGB(150, 232, 150), Color3.fromRGB(206, 150, 255) }
	local prev = a
	for i = 1, count do
		local t = i / count
		local point = a:Lerp(b, t) + Vector3.new(0, -sag * math.sin(t * math.pi), 0)
		local mid = (prev + point) / 2
		local segLen = (point - prev).Magnitude
		if segLen > 0.1 then
			block('BuntingCable', Vector3.new(0.08, 0.08, segLen), Color3.fromRGB(70, 74, 92), Enum.Material.SmoothPlastic, CFrame.lookAt(mid, point), parent)
		end
		if i > 1 and i < count then
			local flag = block('BuntingFlag', Vector3.new(0.16, 0.9, 0.82), colors[(i % #colors) + 1], Enum.Material.SmoothPlastic, CFrame.new(point + Vector3.new(0, -0.45, 0)) * CFrame.Angles(math.rad(12), i * 0.5, 0), parent)
			sway(flag, 0.22, 1.7 + i * 0.1)
		end
		prev = point
	end
end

local function scatterGrass(origin: Vector3, parent: Instance, count: number, seed: number)
	for i = 1, count do
		local a = hash01(seed * 0.13 + i * 1.71) * math.pi * 2
		local r = 26 + hash01(seed * 0.37 + i * 2.93) * 132
		local x = math.cos(a) * r
		local z = math.sin(a) * r
		if openGround(x, z) then
			local h = 0.35 + hash01(seed + i * 4.1) * 0.45
			local color = if i % 3 == 0 then LEAF_LIGHT else LEAF_DARK
			block('GrassTuft', Vector3.new(0.16, h, 0.16), color, Enum.Material.Grass, CFrame.new(origin + Vector3.new(x, h / 2, z)) * CFrame.Angles(0, a, math.rad((hash01(i * 5.7) - 0.5) * 24)), parent)
			if i % 4 == 0 then
				block('GrassTuft', Vector3.new(0.14, h * 0.7, 0.14), LEAF, Enum.Material.Grass, CFrame.new(origin + Vector3.new(x + 0.35, h * 0.35, z + 0.2)) * CFrame.Angles(math.rad(8), a, math.rad(14)), parent)
			end
		end
	end
end

local function addEmitter(parent: Instance, pos: Vector3, color: Color3, texture: string, rate: number, speed: number, size: number, lifetime: number, spread: number, rise: number)
	local host = newPart('Emitter', Enum.PartType.Block, Vector3.new(0.2, 0.2, 0.2), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(pos), parent)
	host.Transparency = 1
	host.CastShadow = false
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(color)
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) })
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	emitter.Lifetime = NumberRange.new(lifetime * 0.6, lifetime)
	emitter.Rate = rate
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.Acceleration = Vector3.new(0, rise, 0)
	emitter.LightEmission = 0.8
	emitter.LightInfluence = 0.2
	emitter.RotSpeed = NumberRange.new(-40, 40)
	emitter.Parent = host
	return host
end

local function buildShelter(origin: Vector3, base: Folder, skin: Skin)
	local center = origin + Vector3.new(40, 0, 88)
	block('ShelterFloor', Vector3.new(11, 0.4, 9), Color3.fromRGB(200, 174, 132), Enum.Material.WoodPlanks, CFrame.new(center + Vector3.new(0, 0.2, 0)), base, true).CastShadow = true
	for _, off in { Vector3.new(-4.2, 0, -3.2), Vector3.new(4.2, 0, -3.2), Vector3.new(-4.2, 0, 3.2), Vector3.new(4.2, 0, 3.2) } do
		block('ShelterPost', Vector3.new(0.7, 4.6, 0.7), WOOD, Enum.Material.Wood, CFrame.new(center + off + Vector3.new(0, 2.7, 0)), base, true).CastShadow = true
		block('ShelterPostTrim', Vector3.new(0.95, 0.35, 0.95), skin.accent, Enum.Material.Metal, CFrame.new(center + off + Vector3.new(0, 4.7, 0)), base)
	end
	block('ShelterBack', Vector3.new(8.4, 4.0, 0.5), Color3.fromRGB(188, 150, 108), Enum.Material.WoodPlanks, CFrame.new(center + Vector3.new(0, 2.4, 3.25)), base, true)
	block('ShelterBackTrim', Vector3.new(8.4, 0.5, 0.6), DARKWOOD, Enum.Material.Wood, CFrame.new(center + Vector3.new(0, 4.25, 3.25)), base)
	for _, side in { -1, 1 } do
		block('ShelterSide', Vector3.new(0.5, 2.0, 6.2), Color3.fromRGB(188, 150, 108), Enum.Material.WoodPlanks, CFrame.new(center + Vector3.new(side * 4.2, 1.4, 0)), base, true)
		block('ShelterSideTrim', Vector3.new(0.6, 0.4, 6.2), DARKWOOD, Enum.Material.Wood, CFrame.new(center + Vector3.new(side * 4.2, 2.35, 0)), base)
	end
	local roofColors = { Color3.fromRGB(182, 78, 70), Color3.fromRGB(158, 64, 58) }
	for i = 0, 4 do
		local rowColor = roofColors[(i % 2) + 1]
		local y = 6.55 - i * 0.42
		local zOff = 0.5 + i * 0.95
		for _, side in { -1, 1 } do
			block('ShelterRoof', Vector3.new(11.9, 0.52, 1.08), rowColor, Enum.Material.Slate, CFrame.new(center + Vector3.new(0, y, side * zOff)), base, true).CastShadow = true
		end
	end
	block('ShelterRidge', Vector3.new(12.1, 0.38, 0.9), Color3.fromRGB(132, 52, 48), Enum.Material.Slate, CFrame.new(center + Vector3.new(0, 6.72, 0)), base)
	for _, side in { -1, 1 } do
		block('ShelterGable', Vector3.new(0.45, 1.1, 7.6), Color3.fromRGB(188, 150, 108), Enum.Material.WoodPlanks, CFrame.new(center + Vector3.new(side * 4.22, 5.0, 0)), base, true)
		block('ShelterGable', Vector3.new(0.45, 1.0, 4.8), Color3.fromRGB(188, 150, 108), Enum.Material.WoodPlanks, CFrame.new(center + Vector3.new(side * 4.22, 5.95, 0)), base, true)
		block('ShelterGable', Vector3.new(0.45, 0.9, 2.2), Color3.fromRGB(188, 150, 108), Enum.Material.WoodPlanks, CFrame.new(center + Vector3.new(side * 4.22, 6.85, 0)), base, true)
	end
	signBoard(base, center + Vector3.new(0, 5.05, -4.45), Vector3.new(6.4, 1.5, 0.35), 0, 'PET SHELTER', 'Rest and snacks inside', Color3.fromRGB(150, 236, 170))
	for _, side in { -1, 1 } do
		block('ShelterSignPost', Vector3.new(0.3, 1.0, 0.3), METAL, Enum.Material.Metal, CFrame.new(center + Vector3.new(side * 2.8, 4.45, -4.45)), base)
	end
	block('ShelterBed', Vector3.new(3.0, 0.35, 2.0), Color3.fromRGB(196, 106, 108), Enum.Material.Fabric, CFrame.new(center + Vector3.new(-2.4, 0.55, 1.6)), base)
	block('ShelterBedPillow', Vector3.new(1.2, 0.3, 1.4), Color3.fromRGB(250, 240, 228), Enum.Material.Fabric, CFrame.new(center + Vector3.new(-3.2, 0.75, 1.6)), base)
	block('ShelterTrough', Vector3.new(2.4, 0.6, 1.3), STEEL, Enum.Material.Metal, CFrame.new(center + Vector3.new(2.6, 0.7, 1.9)), base, true)
	block('ShelterTroughFood', Vector3.new(1.8, 0.22, 0.8), Color3.fromRGB(200, 146, 88), Enum.Material.SmoothPlastic, CFrame.new(center + Vector3.new(2.6, 0.98, 1.9)), base)
	block('ShelterHay', Vector3.new(1.8, 1.3, 1.3), Color3.fromRGB(232, 200, 112), Enum.Material.Fabric, CFrame.new(center + Vector3.new(3.0, 0.85, -1.9)), base, true)
	block('ShelterHayStrap', Vector3.new(1.85, 1.35, 0.2), DARKWOOD, Enum.Material.SmoothPlastic, CFrame.new(center + Vector3.new(3.0, 0.85, -1.9)), base)
	local bulb = block('ShelterLamp', Vector3.new(0.8, 0.9, 0.8), Color3.fromRGB(255, 214, 128), Enum.Material.Neon, CFrame.new(center + Vector3.new(0, 4.9, 0)), base)
	local light = Instance.new('PointLight')
	light.Name = 'ShelterLight'
	light.Color = Color3.fromRGB(255, 214, 128)
	light.Brightness = 1.2
	light.Range = 16
	light.Parent = bulb
	light:SetAttribute('FlickerBase', 1.2)
	CollectionService:AddTag(light, 'FlickerLight')
end

local function addStall(basePos: Vector3, rotY: number, color: Color3, title: string, parent: Instance)
	local cf = CFrame.new(basePos) * CFrame.Angles(0, rotY, 0)
	for _, off in { Vector3.new(-2.4, 0, -2.0), Vector3.new(2.4, 0, -2.0), Vector3.new(-2.4, 0, 2.0), Vector3.new(2.4, 0, 2.0) } do
		block('StallPost', Vector3.new(0.4, 3.6, 0.4), WOOD, Enum.Material.Wood, cf * CFrame.new(off + Vector3.new(0, 1.8, 0)), parent, true)
	end
	block('StallCounter', Vector3.new(5.4, 1.1, 1.4), LIGHTWOOD, Enum.Material.WoodPlanks, cf * CFrame.new(0, 1.05, -1.9), parent, true).CastShadow = true
	block('StallBackShelf', Vector3.new(5.2, 2.4, 0.5), DARKWOOD, Enum.Material.Wood, cf * CFrame.new(0, 1.6, 2.1), parent, true)
	for i = 0, 3 do
		local stripe = if i % 2 == 0 then color else Color3.fromRGB(248, 248, 244)
		block('StallAwning', Vector3.new(1.45, 0.28, 4.9), stripe, Enum.Material.SmoothPlastic, cf * CFrame.new(-2.2 + i * 1.45, 3.75, 0) * CFrame.Angles(math.rad(-12), 0, 0), parent)
		block('StallValance', Vector3.new(1.45, 0.6, 0.16), stripe, Enum.Material.SmoothPlastic, cf * CFrame.new(-2.2 + i * 1.45, 3.42, -2.45), parent)
	end
	for i = 0, 2 do
		block('StallGoods', Vector3.new(0.7, 0.6, 0.7), Color3.fromRGB(255, 214, 110), Enum.Material.SmoothPlastic, cf * CFrame.new(-1.5 + i * 1.5, 1.9, -2.0), parent)
		block('StallGoods', Vector3.new(0.55, 0.5, 0.55), color, Enum.Material.SmoothPlastic, cf * CFrame.new(-1.15 + i * 1.5, 2.45, -1.9), parent)
	end
	signBoard(parent, cf:PointToWorldSpace(Vector3.new(0, 4.35, -2.35)), Vector3.new(4.6, 1.1, 0.3), rotY, title, 'Fresh from the isles', color)
end

local function addGardenArch(origin: Vector3, pos: Vector3, rotY: number, parent: Instance, skin: Skin)
	local cf = CFrame.new(origin + pos) * CFrame.Angles(0, rotY, 0)
	for _, side in { -1, 1 } do
		block('GardenPost', Vector3.new(0.7, 5.2, 0.7), WOOD, Enum.Material.Wood, cf * CFrame.new(side * 2.6, 2.6, 0), parent, true)
		block('GardenPostCap', Vector3.new(1.0, 0.3, 1.0), skin.accent, Enum.Material.Neon, cf * CFrame.new(side * 2.6, 5.3, 0), parent)
		for i = 1, 3 do
			local leaf = block('ArchLeaf', Vector3.new(1.1, 0.8, 1.1), if i % 2 == 0 then LEAF else LEAF_LIGHT, Enum.Material.Grass, cf * CFrame.new(side * 2.6, 1.6 + i * 1.05, 0) * CFrame.Angles(0, i * 0.5, 0), parent)
			leaf.CastShadow = false
		end
	end
	block('GardenTop', Vector3.new(6.2, 0.7, 0.8), WOOD, Enum.Material.WoodPlanks, cf * CFrame.new(0, 5.35, 0), parent)
	for i = -2, 2 do
		local flowerColor = if i % 2 == 0 then Color3.fromRGB(255, 138, 160) else Color3.fromRGB(255, 214, 102)
		block('GardenFlower', Vector3.new(0.5, 0.5, 0.5), flowerColor, Enum.Material.SmoothPlastic, cf * CFrame.new(i * 1.05, 5.8, 0), parent)
	end
end

local function addFlowerBed(origin: Vector3, pos: Vector3, rotY: number, parent: Instance)
	local cf = CFrame.new(origin + pos) * CFrame.Angles(0, rotY, 0)
	block('FlowerBedRim', Vector3.new(6.4, 0.4, 2.8), WOOD, Enum.Material.WoodPlanks, cf * CFrame.new(0, 0.2, 0), parent, true)
	block('FlowerBedSoil', Vector3.new(5.8, 0.3, 2.2), Color3.fromRGB(104, 74, 52), Enum.Material.Ground, cf * CFrame.new(0, 0.36, 0), parent)
	local colors = { Color3.fromRGB(255, 138, 160), Color3.fromRGB(255, 214, 102), Color3.fromRGB(160, 190, 255), Color3.fromRGB(255, 255, 255) }
	for i = -2, 2 do
		for _, j in { -1, 1 } do
			local spot = cf:PointToWorldSpace(Vector3.new(i * 1.15, 0.56, j * 0.55))
			addFlower(Vector3.zero, spot, colors[((i + 3) + (j + 1) * 2) % #colors + 1], parent)
		end
	end
end

local function addBirdhouse(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	block('BirdPole', Vector3.new(0.5, 5.2, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 2.6, 0)), parent, true)
	block('BirdBox', Vector3.new(1.8, 1.7, 1.8), Color3.fromRGB(236, 190, 140), Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 5.4, 0)), parent, true)
	block('BirdRoof', Vector3.new(2.3, 0.4, 2.3), Color3.fromRGB(180, 96, 84), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 6.4, 0)) * CFrame.Angles(0, math.rad(45), 0), parent)
	block('BirdHole', Vector3.new(0.7, 0.7, 0.2), Color3.fromRGB(48, 36, 34), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 5.4, -0.9)), parent)
	block('BirdPerch', Vector3.new(1.2, 0.16, 0.16), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 4.9, -1.1)), parent)
end

local function addWindChime(origin: Vector3, pos: Vector3, parent: Instance, skin: Skin)
	local p = origin + pos
	block('ChimePost', Vector3.new(0.5, 4.4, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 2.2, 0)), parent, true)
	block('ChimeArm', Vector3.new(2.6, 0.25, 0.25), WOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(1.1, 4.3, 0)), parent)
	for i = 0, 3 do
		local tube = skinPart(block('ChimeTube', Vector3.new(0.22, 1.1 + i * 0.2, 0.22), skin.accent, Enum.Material.Metal, CFrame.new(p + Vector3.new(0.3 + i * 0.5, 3.55 - i * 0.08, 0)), parent), 'accent')
		sway(tube, 0.3, 2.1 + i * 0.4)
	end
end

local function addSundial(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	block('SundialBase', Vector3.new(3.4, 0.5, 3.4), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.25, 0)), parent, true)
	block('SundialFace', Vector3.new(2.7, 0.25, 2.7), Color3.fromRGB(228, 206, 150), Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.6, 0)), parent)
	block('SundialGnomon', Vector3.new(0.3, 1.7, 1.3), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 1.5, 0.2)) * CFrame.Angles(math.rad(-22), 0, 0), parent)
	for i = 0, 3 do
		local a = i * math.pi / 2
		block('SundialMark', Vector3.new(0.24, 0.08, 0.5), Color3.fromRGB(120, 96, 60), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(math.cos(a) * 1.05, 0.76, math.sin(a) * 1.05)) * CFrame.Angles(0, -a, 0), parent)
	end
end

local function addMailbox(origin: Vector3, pos: Vector3, parent: Instance, skin: Skin)
	local p = origin + pos
	block('MailPost', Vector3.new(0.45, 3.0, 0.45), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 1.5, 0)), parent, true)
	block('MailBox', Vector3.new(1.5, 1.1, 1.1), skin.accent, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.2, 0)), parent, true)
	block('MailFlag', Vector3.new(0.16, 0.8, 0.16), Color3.fromRGB(255, 92, 110), Enum.Material.Neon, CFrame.new(p + Vector3.new(0.85, 3.5, 0)), parent)
	block('MailSlot', Vector3.new(1.1, 0.18, 0.2), Color3.fromRGB(30, 36, 56), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.35, -0.55)), parent)
end

local function addTelescope(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3
		block('ScopeLeg', Vector3.new(0.3, 3.0, 0.3), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(math.cos(a) * 0.8, 1.4, math.sin(a) * 0.8)) * CFrame.Angles(math.sin(a) * 0.22, 0, -math.cos(a) * 0.22), parent, true)
	end
	block('ScopeTube', Vector3.new(1.0, 1.0, 3.6), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.1, 0)) * CFrame.Angles(math.rad(-32), math.rad(24), 0), parent)
	block('ScopeLens', Vector3.new(1.1, 1.1, 0.3), Color3.fromRGB(120, 220, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0.74, 4.05, -1.45)) * CFrame.Angles(math.rad(-32), math.rad(24), 0), parent)
end

local function addHammock(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	for _, side in { -1, 1 } do
		block('HammockPost', Vector3.new(0.5, 3.2, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(side * 2.2, 1.6, 0)), parent, true)
		block('HammockCap', Vector3.new(0.8, 0.25, 0.8), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(p + Vector3.new(side * 2.2, 3.25, 0)), parent)
	end
	block('HammockCloth', Vector3.new(3.6, 0.25, 1.5), Color3.fromRGB(255, 138, 160), Enum.Material.Fabric, CFrame.new(p + Vector3.new(0, 1.25, 0)), parent)
	block('HammockPillow', Vector3.new(0.8, 0.3, 1.1), Color3.fromRGB(255, 240, 220), Enum.Material.Fabric, CFrame.new(p + Vector3.new(1.2, 1.45, 0)), parent)
end

local function addMushroomRing(origin: Vector3, pos: Vector3, parent: Instance)
	for i = 0, 5 do
		local a = (i / 6) * math.pi * 2
		addMushroom(origin, Vector3.new(pos.X + math.cos(a) * 2.6, pos.Y, pos.Z + math.sin(a) * 2.6), parent)
	end
	local glow = block('RingGlow', Vector3.new(0.7, 0.5, 0.7), Color3.fromRGB(160, 255, 200), Enum.Material.Neon, CFrame.new(origin + pos + Vector3.new(0, 0.3, 0)), parent)
	bob(glow, 0.15, 1.4)
end

local function addLanternString(origin: Vector3, a: Vector3, b: Vector3, parent: Instance, skin: Skin)
	for _, endPos in { a, b } do
		block('LanternStringPost', Vector3.new(0.5, 5.4, 0.5), DARKWOOD, Enum.Material.Wood, CFrame.new(origin + endPos + Vector3.new(0, 2.7, 0)), parent, true)
		block('LanternStringCap', Vector3.new(0.8, 0.25, 0.8), skin.accent, Enum.Material.Neon, CFrame.new(origin + endPos + Vector3.new(0, 5.5, 0)), parent)
	end
	local topA = origin + a + Vector3.new(0, 5.3, 0)
	local topB = origin + b + Vector3.new(0, 5.3, 0)
	local count = 5
	for i = 1, count do
		local t = i / (count + 1)
		local point = topA:Lerp(topB, t) + Vector3.new(0, -math.sin(t * math.pi) * 0.7, 0)
		local lantern = block('StringLantern', Vector3.new(0.55, 0.7, 0.55), Color3.fromRGB(255, 214, 128), Enum.Material.Neon, CFrame.new(point + Vector3.new(0, -0.6, 0)), parent)
		sway(lantern, 0.26, 1.4 + i * 0.12)
	end
	local cable = block('LanternCable', Vector3.new(0.08, 0.08, (topB - topA).Magnitude), Color3.fromRGB(80, 86, 110), Enum.Material.SmoothPlastic, CFrame.lookAt((topA + topB) / 2, topB), parent)
	cable.CastShadow = false
end

local function addRockGarden(origin: Vector3, pos: Vector3, parent: Instance)
	block('RockBed', Vector3.new(5.4, 0.16, 4.4), Color3.fromRGB(196, 188, 168), Enum.Material.Sand, CFrame.new(origin + pos + Vector3.new(0, 0.12, 0)), parent)
	addRock(origin, pos + Vector3.new(-1.2, 0, -0.6), 0.9, parent)
	addRock(origin, pos + Vector3.new(1.3, 0, 0.3), 0.7, parent)
	addRock(origin, pos + Vector3.new(0.2, 0, 1.3), 0.55, parent)
end

local function addWaterPump(origin: Vector3, pos: Vector3, parent: Instance, skin: Skin)
	local p = origin + pos
	block('PumpBase', Vector3.new(2.2, 0.5, 2.2), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.25, 0)), parent, true)
	block('PumpBody', Vector3.new(1.3, 1.8, 1.3), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 1.4, 0)), parent, true)
	block('PumpTop', Vector3.new(1.7, 0.4, 1.7), skin.accent, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 2.5, 0)), parent)
	block('PumpSpout', Vector3.new(0.45, 0.45, 1.3), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 1.6, -1.0)), parent)
	block('PumpHandle', Vector3.new(0.22, 1.6, 0.22), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0.9, 2.0, 0.3)) * CFrame.Angles(0.5, 0, 0.2), parent)
	block('PumpWater', Vector3.new(0.5, 1.1, 0.5), WATER, Enum.Material.Glass, CFrame.new(p + Vector3.new(0, 0.9, -1.6)), parent, false, 0.35)
	block('PumpBucket', Vector3.new(0.9, 0.8, 0.9), WOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 0.45, -1.6)), parent, true)
end

local function addPicnicTable(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	block('PicnicTop', Vector3.new(4.2, 0.3, 1.7), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 1.6, 0)), parent, true)
	for _, side in { -1, 1 } do
		block('PicnicBench', Vector3.new(4.2, 0.25, 0.8), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 0.95, side * 1.5)), parent, true)
		block('PicnicLeg', Vector3.new(0.35, 1.6, 1.4), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(side * 1.5, 0.8, 0)), parent, true)
	end
	block('PicnicCloth', Vector3.new(1.6, 0.08, 1.1), Color3.fromRGB(255, 138, 160), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0.6, 1.79, 0)), parent)
	block('PicnicBasket', Vector3.new(0.9, 0.7, 0.7), WOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(-1.2, 2.1, 0)), parent)
end

local function addFirePit(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		block('FireRing', Vector3.new(0.9, 0.6, 0.9), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(math.cos(a) * 1.8, 0.3, math.sin(a) * 1.8)) * CFrame.Angles(0, a, 0), parent, true)
	end
	block('FireWood', Vector3.new(1.8, 0.35, 0.35), DARKWOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0.5, 0), parent)
	block('FireWood', Vector3.new(1.6, 0.35, 0.35), DARKWOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 0.55, 0)) * CFrame.Angles(0, -0.7, 0), parent)
	local flame = block('FireFlame', Vector3.new(1.1, 1.4, 1.1), Color3.fromRGB(255, 150, 60), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 1.4, 0)), parent)
	flame.Transparency = 0.15
	bob(flame, 0.15, 3.2)
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 170, 90)
	light.Brightness = 1.5
	light.Range = 14
	light.Parent = flame
	light:SetAttribute('FlickerBase', 1.5)
	CollectionService:AddTag(light, 'FlickerLight')
end

local function addTopiary(origin: Vector3, pos: Vector3, parent: Instance, skin: Skin)
	local p = origin + pos
	block('TopiaryPot', Vector3.new(1.8, 1.2, 1.8), Color3.fromRGB(206, 170, 126), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.6, 0)), parent, true)
	block('TopiaryStem', Vector3.new(0.5, 1.2, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 1.8, 0)), parent)
	block('TopiaryHead', Vector3.new(2.2, 2.0, 2.2), LEAF, Enum.Material.Grass, CFrame.new(p + Vector3.new(0, 3.4, 0)), parent, true)
	for _, off in { Vector3.new(-0.8, 0, -1.1), Vector3.new(0.8, 0, -1.1) } do
		block('TopiaryEar', Vector3.new(0.55, 0.8, 0.35), LEAF_DARK, Enum.Material.Grass, CFrame.new(p + off + Vector3.new(0, 4.35, 0)), parent)
	end
	block('TopiaryNose', Vector3.new(0.4, 0.3, 0.2), Color3.fromRGB(255, 150, 176), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.2, -1.15)), parent)
	skinPart(block('TopiaryRibbon', Vector3.new(2.36, 0.3, 2.36), skin.accent, Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 2.55, 0)), parent), 'accent').Transparency = 0.25
end

local function addGoldenBanners(origin: Vector3, parent: Instance)
	for _, side in { -16.2, 0.2 } do
		block('BannerPole', Vector3.new(0.55, 9.2, 0.55), DARKWOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(side, 4.6, 36)), parent, true)
		block('BannerPoleCap', Vector3.new(0.8, 0.4, 0.8), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(origin + Vector3.new(side, 9.3, 36)), parent)
		local cloth = block('GoldenBanner', Vector3.new(1.6, 3.4, 0.12), Color3.fromRGB(255, 208, 92), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(side, 7.2, 36.35)), parent)
		sway(cloth, 0.18, 1.3)
		block('GoldenBannerTrim', Vector3.new(1.7, 0.3, 0.16), Color3.fromRGB(255, 92, 200), Enum.Material.Neon, CFrame.new(origin + Vector3.new(side, 5.7, 36.35)), parent)
	end
end

local function addGoldenSpire(origin: Vector3, pos: Vector3, parent: Instance, skin: Skin)
	local p = origin + pos
	block('SpireBase', Vector3.new(5.2, 1.2, 5.2), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.6, 0)), parent, true)
	block('SpireMid', Vector3.new(3.4, 1.0, 3.4), BRICK, Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 1.7, 0)), parent, true)
	block('SpireColumn', Vector3.new(1.8, 5.4, 1.8), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 4.8, 0)), parent, true)
	block('SpireRing', Vector3.new(2.8, 0.5, 2.8), skin.accent, Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 7.6, 0)), parent)
	block('SpireTop', Vector3.new(2.6, 1.4, 2.6), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 8.5, 0)), parent)
	local orb = block('SpireOrb', Vector3.new(1.6, 1.6, 1.6), Color3.fromRGB(255, 236, 160), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 10.1, 0)), parent)
	bob(orb, 0.3, 1.2)
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 214, 120)
	light.Brightness = 1.8
	light.Range = 22
	light.Parent = orb
end

local function addLuckyCat(origin: Vector3, base: Folder)
	local p = origin + Vector3.new(18, 0.5, -24)
	block('LuckyCatBase', Vector3.new(3.4, 0.6, 3.4), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.3, 0)), base, true)
	block('LuckyCatBody', Vector3.new(1.6, 1.7, 1.4), Color3.fromRGB(248, 248, 244), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 1.45, 0)), base, true)
	block('LuckyCatHead', Vector3.new(1.4, 1.2, 1.2), Color3.fromRGB(248, 248, 244), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 2.8, 0)), base, true)
	for _, side in { -1, 1 } do
		block('LuckyCatEar', Vector3.new(0.4, 0.5, 0.3), Color3.fromRGB(248, 248, 244), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 0.45, 3.55, 0)), base)
		block('LuckyCatEye', Vector3.new(0.18, 0.22, 0.1), Color3.fromRGB(30, 34, 48), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 0.3, 2.9, -0.62)), base)
	end
	block('LuckyCatPaw', Vector3.new(0.55, 0.9, 0.55), Color3.fromRGB(248, 248, 244), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0.85, 2.5, -0.2)), base)
	block('LuckyCatCollar', Vector3.new(1.5, 0.22, 1.3), Color3.fromRGB(255, 92, 118), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 2.2, 0)), base)
	block('LuckyCatBell', Vector3.new(0.42, 0.42, 0.42), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 2.1, -0.72)), base)
	local paw = block('LuckyCatPawButton', Vector3.new(1.4, 0.3, 1.4), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 0.72, 1.65)), base)
	paw.Transparency = 0.15
	makePrompt(paw, 'LuckyCatPrompt', 'Lucky Cat', 'Pet', 0.2, function(player: Player)
		if luckyCatHandler then
			luckyCatHandler(player)
		end
	end)
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 214, 120)
	light.Brightness = 1.0
	light.Range = 12
	light.Parent = paw
end

local function addLandmarkPedestal(parent: Instance, pos: Vector3, title: string, id: string, accent: Color3?)
	local tone = accent or Color3.fromRGB(255, 214, 92)
	block('LandmarkBase', Vector3.new(3.4, 0.5, 3.4), STONE, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 0.25, 0)), parent, true)
	block('LandmarkPost', Vector3.new(1.0, 2.6, 1.0), METAL, Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 1.8, 0)), parent, true)
	local star = block('LandmarkStar', Vector3.new(1.7, 1.7, 0.5), tone, Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 3.9, 0)) * CFrame.Angles(0, 0, math.rad(45)), parent)
	sway(star, 0.15, 1.6)
	local light = Instance.new('PointLight')
	light.Color = tone
	light.Brightness = 1.2
	light.Range = 12
	light.Parent = star
	local plate = block('LandmarkPlate', Vector3.new(3.6, 1.1, 0.3), Color3.fromRGB(36, 46, 92), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 5.2, 0)), parent)
	makePrompt(plate, 'LandmarkPrompt', title, 'Discover', 0.2, function(player: Player)
		if landmarkHandler then
			landmarkHandler(player, id)
		end
	end)
end

local function islandGuard(base: Folder, origin: Vector3)
	local segments = 44
	local radius = WorldCfg.islandSize / 2 - 10
	for i = 0, segments - 1 do
		local a = (i / segments) * math.pi * 2
		local pos = origin + Vector3.new(math.cos(a) * radius, 7, math.sin(a) * radius)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local wall = block('IslandGuard', Vector3.new(1.0, 16, radius * 2 * math.pi / segments + 1.2), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.lookAt(pos, pos + tangent), base, true, 1)
		wall.CastShadow = false
	end
end

local function buildBaseTiers(base: Folder, origin: Vector3, skin: Skin, level: number)
	local model = Instance.new('Model')
	model.Name = 'BaseTier_1'
	model.Parent = base
	if level >= 2 then
		addGardenArch(origin, Vector3.new(-24, 0, 24), 0, model, skin)
		addFlowerBed(origin, Vector3.new(-38, 0, 22), 0, model)
		addFlowerBed(origin, Vector3.new(12, 0, -26), 0, model)
		addFlowerBed(origin, Vector3.new(80, 0, 18), 0, model)
	end
	if level >= 3 then
		addSundial(origin, Vector3.new(-22, 0, -58), model)
		addMushroomRing(origin, Vector3.new(28, 0, -64), model)
	end
	if level >= 4 then
		addBirdhouse(origin, Vector3.new(-16, 0, -74), model)
		addWindChime(origin, Vector3.new(-72, 0, -14), model, skin)
		addMailbox(origin, Vector3.new(-12, 0, 56), model, skin)
	end
	if level >= 5 then
		addTelescope(origin, Vector3.new(92, 0, 30), model)
		addHammock(origin, Vector3.new(-56, 0, 62), model)
	end
	if level >= 6 then
		addLanternString(origin, Vector3.new(-26, 0.5, -20), Vector3.new(4, 0.5, -20), model, skin)
		addRockGarden(origin, Vector3.new(-62, 0, 46), model)
	end
	if level >= 7 then
		addWaterPump(origin, Vector3.new(-70, 0, -22), model, skin)
		addPicnicTable(origin, Vector3.new(20, 0, 58), model)
	end
	if level >= 8 then
		addFirePit(origin, Vector3.new(-6, 0, -64), model)
		addTopiary(origin, Vector3.new(86, 0, 6), model, skin)
	end
	if level >= 9 then
		addGoldenBanners(origin, model)
	end
	if level >= 10 then
		addGoldenSpire(origin, Vector3.new(10, 0.5, 14), model, skin)
	end
	return model
end

local function buildRainbow(center: Vector3, radius: number, parent: Instance)
	local colors = {
		Color3.fromRGB(255, 112, 160),
		Color3.fromRGB(255, 176, 92),
		Color3.fromRGB(255, 232, 112),
		Color3.fromRGB(120, 232, 150),
		Color3.fromRGB(112, 198, 255),
	}
	for band, color in colors do
		local r = radius - (band - 1) * 2.4
		for seg = 0, 11 do
			local a = (seg / 11) * math.pi
			local pos = center + Vector3.new(math.cos(a) * r, math.sin(a) * r, 0)
			local part = block('RainbowBand', Vector3.new(3.4, 3.4, 2.6), color, Enum.Material.Neon, CFrame.new(pos) * CFrame.Angles(0, 0, a - math.pi / 2), parent, false, 0.12)
			part.CastShadow = false
		end
	end
	cloudCluster(center + Vector3.new(radius, 2, 0), 16, parent, 0.1)
	cloudCluster(center + Vector3.new(-radius, 2, 0), 16, parent, 0.1)
end

local function addBaseMountain(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	local layers: { any } = {
		{ 46, 14, 40, 7, Color3.fromRGB(170, 176, 232) },
		{ 34, 12, 30, 19, Color3.fromRGB(156, 162, 224) },
		{ 22, 12, 20, 30, Color3.fromRGB(174, 180, 238) },
		{ 12, 10, 12, 40, Color3.fromRGB(186, 192, 246) },
	}
	for _, layer in layers do
		block('MountainLayer', Vector3.new(layer[1], layer[2], layer[3]), layer[5], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, layer[4], 0)) * CFrame.Angles(0, math.rad(12), 0), parent, true)
	end
	block('MountainSnow', Vector3.new(15, 4.5, 15), Color3.fromRGB(250, 252, 255), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 47, 0)) * CFrame.Angles(0, math.rad(12), 0), parent, true)
	block('MountainSnow', Vector3.new(8, 3.5, 8), Color3.fromRGB(236, 246, 255), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 51, 0)) * CFrame.Angles(0, math.rad(12), 0), parent)
	block('MountainFlagPole', Vector3.new(0.5, 8, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 56, 0)), parent)
	local flag = block('MountainFlag', Vector3.new(4.2, 2.4, 0.2), Color3.fromRGB(255, 112, 212), Enum.Material.Neon, CFrame.new(p + Vector3.new(2.3, 58.6, 0)), parent)
	sway(flag, 0.2, 1.6)
	local fall = block('MountainFall', Vector3.new(7, 38, 1.6), Color3.fromRGB(96, 214, 255), Enum.Material.Glass, CFrame.new(p + Vector3.new(4, 24, 20.2)), parent, false, 0.2)
	fall.CastShadow = false
	block('MountainPool', Vector3.new(14, 0.5, 8), Color3.fromRGB(96, 214, 255), Enum.Material.Glass, CFrame.new(p + Vector3.new(4, 0.3, 25)), parent, false, 0.25)
	addEmitter(parent, p + Vector3.new(4, 2, 25), Color3.fromRGB(214, 244, 255), TEXTURE_SMOKE, 4, 2.0, 2.0, 1.6, 60, 0.9)
	for _, side in { -1, 1 } do
		addTree(p, Vector3.new(side * 26, 0, 8), 1.3, parent)
		addRock(p, Vector3.new(side * 22, 0, -14), 1.4, parent)
		crystalCluster(p + Vector3.new(side * 18, 0, 16), 2 + (side + 1), parent, 1.1)
	end
	for i = 1, 6 do
		block('MountainStep', Vector3.new(5, 0.5, 2), BRICK, Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-12 + i * 0.2, 0.25 + i * 1.15, 22 - i * 1.9)), parent, true)
	end
	addLandmarkPedestal(parent, p + Vector3.new(14, 0.4, 26), 'CANDY MOUNTAIN', 'base_mountain', Color3.fromRGB(255, 168, 220))
	cloudCluster(p + Vector3.new(0, 54, 0), 12, parent, 0.25)
end

local function addBaseTreehouse(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	block('BigTreeRoot', Vector3.new(12, 3, 12), Color3.fromRGB(120, 84, 58), Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 1.5, 0)), parent, true)
	for i = 0, 5 do
		local w = 9.5 - i * 0.6
		block('BigTreeTrunk', Vector3.new(w, 6, w), if i % 2 == 0 then Color3.fromRGB(128, 88, 60) else Color3.fromRGB(148, 104, 70), Enum.Material.Wood, CFrame.new(p + Vector3.new(math.sin(i * 1.1) * 0.8, 6 + i * 6, 0)), parent, true)
	end
	for i = 0, 5 do
		local a = (i / 6) * math.pi * 2
		local leafColor = if i % 2 == 0 then LEAF else LEAF_LIGHT
		block('BigTreeCanopy', Vector3.new(16, 8, 16), leafColor, Enum.Material.Grass, CFrame.new(p + Vector3.new(math.cos(a) * 9, 42 + (i % 2) * 4, math.sin(a) * 9)) * CFrame.Angles(0, a, 0), parent)
	end
	block('BigTreeCanopy', Vector3.new(18, 9, 18), LEAF, Enum.Material.Grass, CFrame.new(p + Vector3.new(0, 47, 0)) * CFrame.Angles(0, 0.5, 0), parent)
	block('TreehouseDeck', Vector3.new(18, 1, 18), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(-4, 24, 0)), parent, true)
	for _, off in { Vector3.new(-12.2, 0, -8.2), Vector3.new(-12.2, 0, 8.2), Vector3.new(4.2, 0, -8.2), Vector3.new(4.2, 0, 8.2) } do
		block('TreehouseRail', Vector3.new(0.5, 2.2, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-4, 25.6, 0) + off), parent, true)
	end
	block('TreehouseRail', Vector3.new(17, 0.5, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-4, 26.6, -8.4)), parent)
	block('TreehouseRail', Vector3.new(17, 0.5, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-4, 26.6, 8.4)), parent)
	block('TreehouseHut', Vector3.new(9, 7, 9), Color3.fromRGB(255, 196, 132), Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(-4, 28, 0)), parent, true)
	block('TreehouseRoof', Vector3.new(12, 1.2, 12), Color3.fromRGB(255, 112, 160), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-4, 32.4, 0)) * CFrame.Angles(0, math.rad(45), 0), parent)
	block('TreehouseRoof', Vector3.new(8, 1.2, 8), Color3.fromRGB(255, 138, 180), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-4, 33.8, 0)) * CFrame.Angles(0, math.rad(45), 0), parent)
	block('TreehouseDoor', Vector3.new(2.2, 3.6, 0.4), Color3.fromRGB(120, 80, 52), Enum.Material.Wood, CFrame.new(p + Vector3.new(-4, 26.6, -4.8)), parent)
	block('TreehouseWindow', Vector3.new(2.2, 2.2, 0.4), Color3.fromRGB(255, 232, 130), Enum.Material.Neon, CFrame.new(p + Vector3.new(-8, 29, 0)), parent)
	local slideA = p + Vector3.new(-12, 24.6, 6)
	local slideB = p + Vector3.new(-26, 1.2, 10)
	block('TreehouseSlide', Vector3.new(3, 0.6, (slideA - slideB).Magnitude), Color3.fromRGB(112, 212, 255), Enum.Material.SmoothPlastic, CFrame.lookAt((slideA + slideB) / 2, slideB), parent)
	for i = 1, 9 do
		block('TreehouseLadder', Vector3.new(0.5, 0.4, 2.6), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-13.6, 3 + i * 2.4, 0)), parent)
	end
	block('TreehouseLadderRail', Vector3.new(0.4, 24, 0.4), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-14.4, 12, -1.2)), parent)
	block('TreehouseLadderRail', Vector3.new(0.4, 24, 0.4), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-14.4, 12, 1.2)), parent)
	for i = 1, 3 do
		local a = i * 2.1
		block('TreehouseLantern', Vector3.new(1.2, 1.4, 1.2), Color3.fromRGB(255, 220, 120), Enum.Material.Neon, CFrame.new(p + Vector3.new(math.cos(a) * 13 - 4, 20 + i, math.sin(a) * 13)), parent)
	end
	addLandmarkPedestal(parent, p + Vector3.new(-19, 0.4, 0), 'GRAND TREEHOUSE', 'base_treehouse', Color3.fromRGB(255, 214, 92))
	cloudCluster(p + Vector3.new(0, 57, 0), 14, parent, 0.2)
end

local function addSecretGarden(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	block('GardenFloor', Vector3.new(26, 0.5, 26), Color3.fromRGB(255, 240, 246), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 0.25, 0)), parent, true)
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		if i ~= 8 and i ~= 9 then
			block('GardenHedge', Vector3.new(4.4, 2.6, 3.2), if i % 2 == 0 then LEAF_DARK else LEAF, Enum.Material.Grass, CFrame.new(p + Vector3.new(math.cos(a) * 13, 1.5, math.sin(a) * 13)) * CFrame.Angles(0, -a, 0), parent, true)
			addFlower(p, Vector3.new(math.cos(a) * 15.2, 0.3, math.sin(a) * 15.2), Color3.fromRGB(255, 128, 180), parent)
		end
	end
	block('GardenFountainBase', Vector3.new(7, 0.8, 7), Color3.fromRGB(240, 244, 255), Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.65, 0)), parent, true)
	block('GardenFountainWater', Vector3.new(5.4, 0.4, 5.4), Color3.fromRGB(96, 214, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 1.1, 0)), parent, false, 0.15)
	block('GardenFountainPillar', Vector3.new(1.6, 3.4, 1.6), Color3.fromRGB(236, 240, 255), Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 2.6, 0)), parent, true)
	local orb = block('GardenFountainOrb', Vector3.new(1.8, 1.8, 1.8), Color3.fromRGB(255, 138, 220), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 4.9, 0)), parent)
	bob(orb, 0.3, 1.5)
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 170, 230)
	light.Brightness = 1.4
	light.Range = 16
	light.Parent = orb
	addBench(p, Vector3.new(-8, 0.3, 0), math.rad(90), parent)
	addBench(p, Vector3.new(8, 0.3, 0), math.rad(-90), parent)
	for i = 1, 6 do
		local a = i * math.pi / 3 + 0.3
		addFlower(p, Vector3.new(math.cos(a) * 7.5, 0.4, math.sin(a) * 7.5), if i % 2 == 0 then Color3.fromRGB(255, 214, 92) else Color3.fromRGB(160, 190, 255), parent)
	end
	addEmitter(parent, p + Vector3.new(0, 5.8, 0), Color3.fromRGB(255, 220, 245), TEXTURE_SPARKLE, 4, 1.2, 0.5, 4.0, 75, 0.15)
	addLandmarkPedestal(parent, p + Vector3.new(0, 0.4, -10.5), 'SECRET GARDEN', 'base_garden', Color3.fromRGB(255, 128, 190))
end

local function buildVoxelIsland(parent: Instance, center: Vector3, radius: number, cell: number, topColor: Color3, topMat: Enum.Material, cliffColor: Color3, seed: number): Model
	if topMat == Enum.Material.Grass then
		topMat = Enum.Material.SmoothPlastic
	end
	local model = Instance.new('Model')
	model.Name = 'Terrain'
	model.Parent = parent
	local n = math.ceil(radius / cell)
	local inside: { [string]: boolean } = {}
	local cells: { { number } } = {}
	for gx = -n, n do
		for gz = -n, n do
			local x = gx * cell
			local z = gz * cell
			local d = math.sqrt(x * x + z * z)
			local jitter = (hash01(gx * 31.7 + gz * 17.3 + seed * 13.1) - 0.5) * cell * 0.7
			if d <= radius + cell * 0.45 + jitter then
				inside[tostring(gx) .. ':' .. tostring(gz)] = true
				table.insert(cells, { gx, gz })
			end
		end
	end
	for _, c in cells do
		local gx = c[1]
		local gz = c[2]
		local pos = center + Vector3.new(gx * cell, 0, gz * cell)
		local tile = skinPart(block('Ground', Vector3.new(cell, 4, cell), topColor, topMat, CFrame.new(pos + Vector3.new(0, -2, 0)), model, true), 'grass')
		stud(tile)
		local edge = not inside[tostring(gx + 1) .. ':' .. tostring(gz)]
			or not inside[tostring(gx - 1) .. ':' .. tostring(gz)]
			or not inside[tostring(gx) .. ':' .. tostring(gz + 1)]
			or not inside[tostring(gx) .. ':' .. tostring(gz - 1)]
		if edge then
			skinPart(block('Cliff', Vector3.new(cell + 0.24, 5.4, cell + 0.24), cliffColor, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, -6.6, 0)), model), 'cliff').CastShadow = true
			if hash01(gx * 7.1 + gz * 5.3 + seed) > 0.3 then
				local twist = math.rad((hash01(gx * 2.3 + gz * 9.7 + seed) - 0.5) * 20)
				skinPart(block('CliffDeep', Vector3.new(cell * 0.86, 4.2, cell * 0.86), cliffColor, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, -11.2, 0)) * CFrame.Angles(0, twist, 0), model), 'cliff').CastShadow = true
			end
		end
	end
	local diameter = radius * 2
	local layers = {
		{ 0.86, -8.5, 6.0, 0.16 },
		{ 0.68, -14.5, 6.0, -0.24 },
		{ 0.48, -20.5, 6.5, 0.3 },
		{ 0.28, -27, 7.5, -0.12 },
	}
	for _, layer in layers do
		local w = diameter * layer[1]
		skinPart(block('IslandCore', Vector3.new(w, layer[3], w), cliffColor, Enum.Material.Slate, CFrame.new(center + Vector3.new(0, layer[2], 0)) * CFrame.Angles(0, layer[4], 0), model), 'cliff').CastShadow = true
	end
	return model
end

local function getBase(userId: number): Folder?
	local bases = Workspace:FindFirstChild('Bases')
	if not bases then
		return nil
	end
	return bases:FindFirstChild('Base_' .. tostring(userId)) :: Folder?
end

local function originOf(base: Folder): Vector3
	local origin = base:FindFirstChild('Origin')
	if origin and origin:IsA('BasePart') then
		return origin.Position
	end
	return Vector3.new(0, WorldCfg.baseHeight, 0)
end

local function baseSpawnPosition(userId: number): Vector3
	local base = getBase(userId)
	if base then
		return originOf(base) + WorldCfg.spawnPos
	end
	return Vector3.new(0, 60, 0)
end

local function buildFerryDock(parent: Instance, pos: Vector3, accent: Color3, title: string, subtitle: string, actionText: string, onTrigger: (Player) -> ())
	block('FerryDock', Vector3.new(12, 0.6, 12), BRICK, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 0.1, 0)), parent, true).CastShadow = true
	block('FerryInlay', Vector3.new(9.6, 0.16, 9.6), DARKSTONE, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 0.45, 0)), parent)
	for _, off in { Vector3.new(-5.4, 0, -5.4), Vector3.new(5.4, 0, -5.4), Vector3.new(-5.4, 0, 5.4), Vector3.new(5.4, 0, 5.4) } do
		block('DockPillar', Vector3.new(1.0, 1.4, 1.0), WOOD, Enum.Material.Wood, CFrame.new(pos + off + Vector3.new(0, 1.1, 0)), parent, true)
		block('DockPillarCap', Vector3.new(1.3, 0.22, 1.3), LIGHTWOOD, Enum.Material.Wood, CFrame.new(pos + off + Vector3.new(0, 1.9, 0)), parent)
	end
	for _, side in { -1, 1 } do
		block('FerryPost', Vector3.new(1.1, 8.4, 1.1), DARKWOOD, Enum.Material.Wood, CFrame.new(pos + Vector3.new(side * 4.2, 4.4, -4.8)), parent, true)
		block('FerryPostBand', Vector3.new(1.4, 0.5, 1.4), accent, Enum.Material.Neon, CFrame.new(pos + Vector3.new(side * 4.2, 6.2, -4.8)), parent).Transparency = 0.2
	end
	block('FerryBeam', Vector3.new(10.4, 1.1, 1.1), LIGHTWOOD, Enum.Material.Wood, CFrame.new(pos + Vector3.new(0, 8.9, -4.8)), parent)
	block('FerryBeamGlow', Vector3.new(8.4, 0.22, 0.3), accent, Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 8.2, -4.3)), parent).Transparency = 0.2
	signBoard(parent, pos + Vector3.new(0, 10.6, -4.8), Vector3.new(8.6, 2.4, 0.5), 0, title, subtitle, accent)
	local pad = block('FerryPad', Vector3.new(5.4, 0.24, 5.4), accent, Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 0.55, 0)), parent)
	pad.Transparency = 0.25
	for _, off in { Vector3.new(-2.9, 0, 0), Vector3.new(2.9, 0, 0), Vector3.new(0, 0, -2.9), Vector3.new(0, 0, 2.9) } do
		block('FerryPadEdge', Vector3.new(0.4, 0.3, 0.4), accent, Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 0.72, 0) + off), parent)
	end
	makePrompt(pad, 'FerryPrompt', 'Sky Ferry', actionText, 0.3, onTrigger)
	return pad
end

local function addCandyCane(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local p = origin + pos
	local red = Color3.fromRGB(255, 66, 96)
	local white = Color3.fromRGB(255, 250, 246)
	local count = 6
	for i = 0, count - 1 do
		local y = 1.2 + i * 1.9 * scale
		block('CandyCanePole', Vector3.new(1.5 * scale, 1.9 * scale, 1.5 * scale), if i % 2 == 0 then red else white, Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, y, 0)), parent, true)
	end
	local top = 1.2 + count * 1.9 * scale
	for i = 0, 2 do
		local a = (i / 2) * (math.pi * 0.62)
		local px = math.sin(a) * 3.0 * scale
		local py = top + math.cos(a) * 2.4 * scale
		block('CandyCaneHook', Vector3.new(1.5 * scale, 1.5 * scale, 1.5 * scale), if i % 2 == 0 then white else red, Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(px, py, 0)), parent, false)
	end
	local spr = 0.8 * scale
	block('CandyCaneSprinkle', Vector3.new(spr, spr, spr), Color3.fromRGB(255, 224, 92), Enum.Material.Neon, CFrame.new(p + Vector3.new(-1.1 * scale, 2.2 * scale, 0.7 * scale)), parent)
	block('CandyCaneSprinkle', Vector3.new(spr, spr, spr), Color3.fromRGB(120, 226, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(1.1 * scale, 4.4 * scale, -0.7 * scale)), parent)
end

local function addGumdrop(origin: Vector3, pos: Vector3, color: Color3, parent: Instance)
	local p = origin + pos
	block('GumdropBase', Vector3.new(3.2, 1.6, 3.2), color, Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 0.8, 0)), parent, true)
	block('GumdropTop', Vector3.new(2.2, 1.4, 2.2), color:Lerp(Color3.new(1, 1, 1), 0.2), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 2.1, 0)), parent)
	block('GumdropSugar', Vector3.new(1.2, 0.5, 1.2), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 2.95, 0)), parent)
	toonModel(parent)
end

local function addLollipop(origin: Vector3, pos: Vector3, scale: number, color: Color3, parent: Instance)
	local p = origin + pos
	local stick = block('LolliStick', Vector3.new(0.5 * scale, 6.4 * scale, 0.5 * scale), Color3.fromRGB(255, 250, 244), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.2 * scale, 0)), parent, true)
	stick.Name = 'LolliStick'
	local head = block('LolliHead', Vector3.new(5.0 * scale, 0.9 * scale, 5.0 * scale), color, Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 7.0 * scale, 0)), parent)
	head.Shape = Enum.PartType.Cylinder
	head.CFrame = CFrame.new(p + Vector3.new(0, 7.0 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90))
	head.Size = Vector3.new(0.9 * scale, 5.0 * scale, 5.0 * scale)
	local swirl = block('LolliSwirl', Vector3.new(1.1 * scale, 2.4 * scale, 2.4 * scale), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 7.0 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90)), parent)
	swirl.Transparency = 0.2
	spin(head, 0.6, 'x')
	toonModel(parent)
end

local function addGiantMushroom(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local p = origin + pos
	block('BigMushroomStem', Vector3.new(2.6 * scale, 6.4 * scale, 2.6 * scale), Color3.fromRGB(255, 246, 232), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.2 * scale, 0)), parent, true)
	local cap = block('BigMushroomCap', Vector3.new(11 * scale, 3.0 * scale, 11 * scale), Color3.fromRGB(255, 96, 120), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 7.0 * scale, 0)), parent, true)
	cap.Shape = Enum.PartType.Ball
	cap.Size = Vector3.new(11 * scale, 4.6 * scale, 11 * scale)
	block('BigMushroomCapTop', Vector3.new(6.0 * scale, 2.2 * scale, 6.0 * scale), Color3.fromRGB(255, 132, 150), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 9.2 * scale, 0)), parent)
	for i = 0, 5 do
		local a = (i / 6) * math.pi * 2
		block('BigMushroomSpot', Vector3.new(1.5 * scale, 0.5 * scale, 1.5 * scale), Color3.fromRGB(255, 248, 240), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(math.cos(a) * 3.4 * scale, 8.0 * scale, math.sin(a) * 3.4 * scale)), parent)
	end
	local pad = block('BigMushroomPad', Vector3.new(9 * scale, 0.5 * scale, 9 * scale), Color3.fromRGB(120, 235, 150), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 0.25 * scale, 0)), parent)
	pad.Shape = Enum.PartType.Cylinder
	pad.Size = Vector3.new(0.5 * scale, 9 * scale, 9 * scale)
	pad.CFrame = CFrame.new(p + Vector3.new(0, 0.25 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90))
	toonModel(parent)
end

local function addBouncyCastle(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	local colors = { Color3.fromRGB(255, 108, 168), Color3.fromRGB(120, 210, 255), Color3.fromRGB(255, 220, 108) }
	block('CastleFloor', Vector3.new(16, 0.7, 14), colors[3], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 0.35, 0)), parent, true)
	for i, side in { -1, 1 } do
		local walls = block('CastleWall', Vector3.new(1.1, 7.0, 13), colors[(i % 2) + 1], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 7.2, 3.9, 0)), parent, true)
		walls.CastShadow = true
		block('CastleTower', Vector3.new(3.4, 9.4, 3.4), colors[((i + 1) % 2) + 1], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 7.2, 5.4, -6.4)), parent, true)
		local roof = block('CastleRoof', Vector3.new(4.6, 3.0, 4.6), colors[3], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 7.2, 11.4, -6.4)), parent)
		roof.Shape = Enum.PartType.Ball
		roof.Size = Vector3.new(4.6, 4.6, 4.6)
		local flag = block('CastleFlag', Vector3.new(1.5, 1.0, 0.12), colors[2], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 7.2 + 0.9, 14.2, -6.4)), parent)
		sway(flag, 0.25, 2.2)
	end
	block('CastleBack', Vector3.new(15, 7.0, 1.1), Color3.fromRGB(255, 246, 160), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.9, -6.4)), parent, true)
	block('CastleBounce', Vector3.new(12.4, 0.5, 10.4), Color3.fromRGB(118, 230, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 0.9, 0)), parent)
	block('CastleBounceGlow', Vector3.new(9.0, 0.2, 7.4), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 1.2, 0)), parent).Transparency = 0.35
	for i = 0, 4 do
		block('CastleBalloonPole', Vector3.new(0.28, 3.2, 0.28), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-6 + i * 3, 8.6, 6.4)), parent)
		local ball = block('CastleBalloon', Vector3.new(1.8, 2.0, 1.8), colors[(i % 3) + 1], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-6 + i * 3, 10.9, 6.4)), parent)
		bob(ball, 0.28, 1.2 + i * 0.1)
	end
	toonModel(parent)
end

local function addPetStatue(origin: Vector3, pos: Vector3, parent: Instance)
	local p = origin + pos
	local colors = { Color3.fromRGB(255, 216, 90), Color3.fromRGB(255, 130, 190), Color3.fromRGB(120, 220, 255) }
	block('StatueBaseBig', Vector3.new(9.0, 1.2, 9.0), Color3.fromRGB(255, 236, 190), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 0.6, 0)), parent, true)
	block('StatueBaseMid', Vector3.new(6.6, 1.0, 6.6), colors[3], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 1.7, 0)), parent, true)
	local body = block('StatueBodyBig', Vector3.new(5.2, 5.0, 4.4), colors[1], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 4.8, 0)), parent, true)
	body.CastShadow = true
	local headBig = block('StatueHeadBig', Vector3.new(4.6, 4.2, 4.0), colors[1], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 9.0, -0.4)), parent, true)
	headBig.CastShadow = true
	for _, side in { -1, 1 } do
		block('StatueEyeBig', Vector3.new(0.9, 1.2, 0.35), Color3.fromRGB(32, 22, 48), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 1.2, 9.4, -2.4)), parent)
		block('StatueShineBig', Vector3.new(0.36, 0.42, 0.2), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(side * 1.35, 9.65, -2.52)), parent)
		block('StatueCheekBig', Vector3.new(0.9, 0.5, 0.3), Color3.fromRGB(255, 150, 176), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 2.0, 8.6, -2.35)), parent)
		block('StatueEarBig', Vector3.new(1.3, 2.0, 0.9), colors[1], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 1.6, 11.4, -0.4)), parent)
		block('StatuePawBig', Vector3.new(1.5, 2.4, 1.5), colors[1], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(side * 2.6, 3.6, -1.0)), parent)
	end
	block('StatueTailBig', Vector3.new(1.3, 1.3, 3.0), colors[2], Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 4.6, 2.6)), parent)
	local heart = block('StatueHeart', Vector3.new(1.4, 1.4, 0.5), Color3.fromRGB(255, 96, 148), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 13.2, -0.4)) * CFrame.Angles(0, 0, math.rad(45)), parent)
	bob(heart, 0.35, 1.4)
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 214, 120)
	light.Brightness = 1.4
	light.Range = 26
	light.Parent = heart
	toonModel(parent)
end

local function addBalloonCluster(origin: Vector3, pos: Vector3, count: number, parent: Instance)
	local palette = { Color3.fromRGB(255, 118, 168), Color3.fromRGB(120, 214, 255), Color3.fromRGB(255, 220, 108), Color3.fromRGB(150, 240, 150), Color3.fromRGB(196, 150, 255) }
	local p = origin + pos
	block('BalloonAnchor', Vector3.new(1.4, 0.6, 1.4), Color3.fromRGB(255, 250, 244), Enum.Material.SmoothPlastic, CFrame.new(p), parent, true)
	for i = 1, count do
		local a = (i / count) * math.pi * 2
		local off = Vector3.new(math.cos(a) * (1.6 + (i % 3) * 0.5), 8.4 + (i % 4) * 1.6, math.sin(a) * (1.6 + (i % 2) * 0.5))
		block('BalloonLine', Vector3.new(0.1, off.Y, 0.1), Color3.fromRGB(160, 166, 190), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(off.X * 0.45, off.Y / 2, off.Z * 0.45)), parent).Transparency = 0.25
		local balloon = Instance.new('Model')
		balloon.Name = 'PartyBalloon'
		balloon.Parent = parent
		local color = palette[(i % #palette) + 1]
		local body = block('BalloonBody', Vector3.new(2.6, 3.0, 2.6), color, Enum.Material.SmoothPlastic, CFrame.new(p + off), balloon)
		body.Shape = Enum.PartType.Ball
		body.Size = Vector3.new(2.8, 3.4, 2.8)
		block('BalloonShine', Vector3.new(0.7, 1.1, 0.35), Color3.fromRGB(255, 255, 255), Enum.Material.Neon, CFrame.new(p + off + Vector3.new(-0.7, 0.8, -1.1)), balloon).Transparency = 0.25
		balloon.PrimaryPart = body
		bob(balloon, 0.5, 1.1 + i * 0.12)
	end
end

local function buildHub()
	local existing = Workspace:FindFirstChild('Hub')
	if existing then
		existing:Destroy()
	end
	local folder = Instance.new('Folder')
	folder.Name = 'Hub'
	folder.Parent = Workspace
	local origin = HUB_POS
	local main = buildVoxelIsland(folder, origin, 105, 12, Color3.fromRGB(86, 224, 94), Enum.Material.Grass, Color3.fromRGB(168, 122, 90), 7)
	main.Name = 'Harbor'

	block('HarborPlaza', Vector3.new(44, 0.5, 44), BRICK, Enum.Material.Slate, CFrame.new(origin + Vector3.new(0, 0.25, 0)), main, true).CastShadow = true
	block('HarborPlazaTurn', Vector3.new(32, 0.56, 32), DARKSTONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, math.rad(45), 0), main)
	block('HarborPlazaCore', Vector3.new(16, 0.62, 16), Color3.fromRGB(232, 238, 250), Enum.Material.Marble, CFrame.new(origin + Vector3.new(0, 0.26, 0)), main)
	for _, off in { Vector3.new(-14, 0, 0), Vector3.new(14, 0, 0), Vector3.new(0, 0, -14), Vector3.new(0, 0, 14) } do
		block('HarborInlay', Vector3.new(5.5, 0.14, 0.5), Color3.fromRGB(110, 226, 255), Enum.Material.Neon, CFrame.new(origin + Vector3.new(0, 0.58, 0) + off), main).Transparency = 0.2
	end

	local monBase = block('MonumentBase', Vector3.new(10, 1.4, 10), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(0, 0.7, 0)), main, true)
	monBase.CastShadow = true
	block('MonumentStep', Vector3.new(7.4, 1.2, 7.4), BRICK, Enum.Material.Marble, CFrame.new(origin + Vector3.new(0, 1.9, 0)), main)
	block('MonumentPillar', Vector3.new(3.4, 8.4, 3.4), Color3.fromRGB(72, 86, 126), Enum.Material.Metal, CFrame.new(origin + Vector3.new(0, 6.6, 0)), main).CastShadow = true
	block('MonumentTrim', Vector3.new(4.4, 0.5, 4.4), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(origin + Vector3.new(0, 10.7, 0)), main)
	block('MonumentTop', Vector3.new(4.6, 1.1, 4.6), Color3.fromRGB(186, 140, 96), Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(0, 11.5, 0)), main)
	local beacon = block('MonumentBeacon', Vector3.new(2.2, 2.2, 2.2), Color3.fromRGB(110, 226, 255), Enum.Material.Neon, CFrame.new(origin + Vector3.new(0, 13.4, 0)), main)
	bob(beacon, 0.35, 1.3)
	local beaconLight = Instance.new('PointLight')
	beaconLight.Color = Color3.fromRGB(120, 226, 255)
	beaconLight.Brightness = 1.6
	beaconLight.Range = 30
	beaconLight.Parent = beacon
	beaconLight:SetAttribute('FlickerBase', 1.6)
	CollectionService:AddTag(beaconLight, 'FlickerLight')
	addGear(main, origin + Vector3.new(0, 6.6, 2.2), 3.4, 0.7, Color3.fromRGB(255, 200, 96), Color3.fromRGB(255, 224, 140), 'z', 0.9)
	addGear(main, origin + Vector3.new(0, 6.6, -2.2), 3.4, 0.7, Color3.fromRGB(255, 200, 96), Color3.fromRGB(255, 224, 140), 'z', -0.9)
	for _, off in { Vector3.new(-8, 0, -8), Vector3.new(8, 0, -8), Vector3.new(-8, 0, 8), Vector3.new(8, 0, 8) } do
		block('HarborPylon', Vector3.new(2.4, 4.6, 2.4), BRICK, Enum.Material.Marble, CFrame.new(origin + off + Vector3.new(0, 2.3, 0)), main, true)
		local gem = block('HarborGem', Vector3.new(1.1, 1.1, 1.1), Color3.fromRGB(255, 208, 92), Enum.Material.Neon, CFrame.new(origin + off + Vector3.new(0, 5.3, 0)), main)
		bob(gem, 0.22, 1.6)
	end

	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2 + 0.39
		addLamp(origin, Vector3.new(math.cos(a) * 25, 0, math.sin(a) * 25), Color3.fromRGB(120, 232, 255), main)
	end
	for i = 1, 6 do
		local a = i * 1.05 + 0.74
		addTree(origin, Vector3.new(math.cos(a) * 58, 0, math.sin(a) * 58), 1.2 + (i % 3) * 0.2, main)
	end
	for i = 1, 8 do
		local a = i * 0.79
		addBush(origin, Vector3.new(math.cos(a) * 46, 0, math.sin(a) * 46), 1.0 + (i % 2) * 0.2, main)
		addRock(origin, Vector3.new(math.cos(a + 0.4) * 66, 0, math.sin(a + 0.4) * 66), 1.2 + (i % 3) * 0.25, main)
	end
	for i = 1, 14 do
		local a = i * 0.56 + 0.2
		local r = 76 + (i % 3) * 7
		addTree(origin, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), 1.2 + (i % 2) * 0.3, main)
	end
	for i = 1, 10 do
		local a = i * 0.66 + 0.4
		addBush(origin, Vector3.new(math.cos(a) * 72, 0, math.sin(a) * 72), 1.0, main)
		addRock(origin, Vector3.new(math.cos(a + 0.3) * 90, 0, math.sin(a + 0.3) * 90), 1.4, main)
	end
	for i = 1, 6 do
		local a = i * 1.05 + 0.5
		addLamp(origin, Vector3.new(math.cos(a) * 66, 0, math.sin(a) * 66), Color3.fromRGB(255, 214, 128), main)
	end
	local hubFlowerColors = { Color3.fromRGB(255, 138, 160), Color3.fromRGB(255, 214, 102), Color3.fromRGB(160, 190, 255), Color3.fromRGB(255, 255, 255) }
	for i = 1, 16 do
		local a = i * 0.95 + 0.2
		local r = 34 + (i % 3) * 6
		local fx = math.cos(a) * r
		local fz = math.sin(a) * r
		if math.abs(fx) > 8 or fz < 20 then
			addFlower(origin, Vector3.new(fx, 0, fz), hubFlowerColors[(i % 4) + 1], main)
		end
	end
	local plazaFlowers = { Color3.fromRGB(255, 138, 160), Color3.fromRGB(255, 214, 102), Color3.fromRGB(160, 190, 255) }
	for i = 1, 4 do
		local a = i * math.pi / 2 + 0.5
		addPlanter(origin, Vector3.new(math.cos(a) * 17.5, 0.5, math.sin(a) * 17.5), a, main, plazaFlowers[(i % 3) + 1])
	end
	for i = 1, 4 do
		local a = math.pi / 4 + (i - 1) * math.pi / 2
		addBench(origin, Vector3.new(math.cos(a) * 18.5, 0.5, math.sin(a) * 18.5), math.pi / 2 - a, main)
	end
	addStall(origin + Vector3.new(-12, 0, 34), -math.pi / 2, Color3.fromRGB(255, 150, 70), 'HARBOR GOODS', main)
	addStall(origin + Vector3.new(-12, 0, 41), -math.pi / 2, Color3.fromRGB(255, 112, 170), 'SNACK STAND', main)
	addStall(origin + Vector3.new(12, 0, 37.5), math.pi / 2, Color3.fromRGB(110, 190, 255), 'PET TOYS', main)
	for _, z in { 33, 43 } do
		addLamp(origin, Vector3.new(-5.4, 0, z), Color3.fromRGB(120, 232, 255), main)
		addLamp(origin, Vector3.new(5.4, 0, z), Color3.fromRGB(120, 232, 255), main)
	end
	addTree(origin, Vector3.new(-19, 0, 30), 1.1, main)
	addTree(origin, Vector3.new(19, 0, 31), 1.15, main)
	addTree(origin, Vector3.new(-19, 0, 46), 1.05, main)
	addTree(origin, Vector3.new(19, 0, 47), 1.2, main)
	addBush(origin, Vector3.new(-16, 0, 38), 1.0, main)
	addBush(origin, Vector3.new(16, 0, 43), 1.1, main)

	block('HarborArchPost', Vector3.new(1.5, 8.2, 1.5), DARKWOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(-5.6, 4.1, 28)), main, true)
	block('HarborArchPost', Vector3.new(1.5, 8.2, 1.5), DARKWOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(5.6, 4.1, 28)), main, true)
	block('HarborArch', Vector3.new(14, 1.4, 1.5), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(0, 8.6, 28)), main)
	block('HarborArchGlow', Vector3.new(10, 0.26, 0.4), Color3.fromRGB(110, 226, 255), Enum.Material.Neon, CFrame.new(origin + Vector3.new(0, 7.8, 28.5)), main).Transparency = 0.2
	for _, side in { -1, 1 } do
		block('HarborSignPost', Vector3.new(0.6, 1.4, 0.6), DARKWOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(side * 4.6, 10.1, 28)), main)
	end
	signBoard(main, origin + Vector3.new(0, 11.4, 28), Vector3.new(12, 3.2, 0.6), 0, 'SKY HARBOR', 'Ten islands above the clouds', Color3.fromRGB(120, 232, 255))
	pathRun(origin, Vector2.new(0, 22), Vector2.new(0, 50), 5, main, BRICK, DARKSTONE, Enum.Material.Slate)
	addBunting(origin + Vector3.new(-5.0, 7.6, 28), origin + Vector3.new(5.0, 7.6, 28), main, 1.1)
	addBunting(origin + Vector3.new(-4.0, 7.6, 51.2), origin + Vector3.new(4.0, 7.6, 51.2), main, 1.0)
	addBunting(origin + Vector3.new(-8.0, 4.9, -8), origin + Vector3.new(8.0, 4.9, -8), main, 1.0)
	addEmitter(main, origin + Vector3.new(0, 2.4, 0), Color3.fromRGB(170, 240, 255), TEXTURE_SPARKLE, 5, 1.4, 0.55, 4.5, 75, 0.12)
	addEmitter(main, origin + Vector3.new(0, 1.8, 44), Color3.fromRGB(255, 226, 150), TEXTURE_SPARKLE, 3, 1.2, 0.5, 4.2, 70, 0.1)
	addPetStatue(origin, Vector3.new(0, 0, 34), main)
	addLollipop(origin, Vector3.new(-16, 0, 24), 1.3, Color3.fromRGB(255, 108, 168), main)
	addLollipop(origin, Vector3.new(16, 0, 24), 1.3, Color3.fromRGB(120, 210, 255), main)
	addGiantMushroom(origin, Vector3.new(-34, 0, 14), 1.2, main)
	addGiantMushroom(origin, Vector3.new(34, 0, 14), 1.0, main)
	addBouncyCastle(origin, Vector3.new(-40, 0, -34), main)
	addBalloonCluster(origin, Vector3.new(-10, 0, 52), 6, main)
	addBalloonCluster(origin, Vector3.new(10, 0, 52), 6, main)
	addBalloonCluster(origin, Vector3.new(46, 0, 30), 5, main)
	addGumdrop(origin, Vector3.new(-8, 0, 30), Color3.fromRGB(255, 122, 196), main)
	addGumdrop(origin, Vector3.new(8, 0, 30), Color3.fromRGB(120, 226, 255), main)
	addCandyCane(origin, Vector3.new(-24, 0, 40), 1.4, main)
	addCandyCane(origin, Vector3.new(24, 0, 40), 1.4, main)

	buildFerryDock(main, origin + Vector3.new(0, 0, 56), Color3.fromRGB(110, 226, 255), 'SKY FERRY', 'Return to your base', 'Return to base', function(player: Player)
		if not getBase(player.UserId) then
			return
		end
		teleportCharacter(player, baseSpawnPosition(player.UserId))
	end)
	block('FerryConnector', Vector3.new(9, 0.4, 6), WOOD, Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(0, 0.2, 47)), main, true)

	local spec: { any } = {
		{ name = 'WaterfallIsle', title = 'Waterfall Isle', y = 6, radius = 52, top = Color3.fromRGB(86, 226, 196) },
		{ name = 'FrostPeak', title = 'Frost Peak', y = 12, radius = 52, top = Color3.fromRGB(200, 236, 255) },
		{ name = 'CrystalCavern', title = 'Crystal Cavern', y = 14, radius = 52, top = Color3.fromRGB(128, 114, 232) },
		{ name = 'CandyKingdom', title = 'Candy Kingdom', y = 10, radius = 52, top = Color3.fromRGB(255, 166, 226) },
		{ name = 'Greenhouse', title = 'Greenhouse', y = 10, radius = 52, top = Color3.fromRGB(104, 226, 106) },
		{ name = 'VolcanoForge', title = 'Volcano Forge', y = 8, radius = 52, top = Color3.fromRGB(204, 152, 128) },
		{ name = 'ClockworkTower', title = 'Clockwork Tower', y = 16, radius = 52, top = Color3.fromRGB(200, 164, 128) },
		{ name = 'BeanstalkIsle', title = 'Giant Beanstalk', y = 12, radius = 52, top = Color3.fromRGB(102, 230, 98) },
		{ name = 'WindmillRidge', title = 'Windmill Ridge', y = 4, radius = 52, top = Color3.fromRGB(114, 224, 98) },
		{ name = 'PetSanctuary', title = 'Pet Sanctuary', y = 12, radius = 52, top = Color3.fromRGB(116, 236, 116) },
	}
	local islandDist = 176
	for index, def in spec do
		local angle = (index - 1) * (math.pi * 2 / #spec) + 0.1
		local pos = origin + Vector3.new(math.cos(angle) * islandDist, def.y, math.sin(angle) * islandDist)
		local isle = buildVoxelIsland(folder, pos, def.radius, 10, def.top, Enum.Material.Grass, Color3.fromRGB(132, 108, 94), islandDist + def.y)
		isle.Name = def.name
		local edge = origin + Vector3.new(math.cos(angle) * 103, 0, math.sin(angle) * 103)
		local landEdge = pos + Vector3.new(-math.cos(angle) * (def.radius - 10), 0, -math.sin(angle) * (def.radius - 10))
		bridge(edge, landEdge, folder)
		if def.name == 'WaterfallIsle' then
			for i = 0, 2 do
				for j = 0, 2 do
					local h = 22 - j * 7 + (i % 2) * 2
					block('FallCliff', Vector3.new(8, h, 8), i % 2 == 0 and STONE or DARKSTONE, Enum.Material.Slate, CFrame.new(pos + Vector3.new((i - 1) * 7.6, h / 2, -10 - j * 2.2)), isle, true).CastShadow = true
				end
			end
			block('FallCliffTop', Vector3.new(26, 1.2, 10), Color3.fromRGB(120, 214, 190), Enum.Material.Grass, CFrame.new(pos + Vector3.new(0, 23.4, -12.2)), isle)
			block('FallPoolRim', Vector3.new(30, 0.7, 22), STONE, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 0.35, 9)), isle, true)
			block('FallPool', Vector3.new(26, 0.3, 18), WATER, Enum.Material.Glass, CFrame.new(pos + Vector3.new(0, 0.7, 9)), isle, false, 0.24)
			waterfallInto(pos + Vector3.new(0, 22.4, -6.5), pos + Vector3.new(0, 0.9, 2.5), 7, isle)
			addEmitter(isle, pos + Vector3.new(0, 2.0, 3.2), Color3.fromRGB(230, 246, 255), TEXTURE_SMOKE, 5, 2.0, 2.2, 1.8, 45, 1.0)
			for i = 1, 4 do
				local a = i * 1.4
				addTree(pos, Vector3.new(math.cos(a) * 26, 0, math.sin(a) * 26), 1.2, isle)
			end
		elseif def.name == 'CrystalCavern' then
			for i = 0, 5 do
				local a = (i / 6) * math.pi * 2
				local p = pos + Vector3.new(math.cos(a) * 18, 0, math.sin(a) * 18)
				block('CavernPillar', Vector3.new(5, 14, 5), Color3.fromRGB(88, 84, 140), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 7, 0)) * CFrame.Angles(0, a, 0), isle, true).CastShadow = true
				block('CavernPillarCap', Vector3.new(6.2, 1.6, 6.2), Color3.fromRGB(112, 106, 170), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 14.6, 0)) * CFrame.Angles(0, a + 0.4, 0), isle)
			end
			for i = 1, 5 do
				local a = i * 1.25
				crystalCluster(pos + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10), i, isle, 1.6)
			end
			local glow = block('CavernGlow', Vector3.new(4, 4, 4), Color3.fromRGB(150, 112, 255), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 20, 0)), isle, false, 0.3)
			bob(glow, 0.6, 0.8)
			addEmitter(isle, pos + Vector3.new(0, 4, 0), Color3.fromRGB(190, 160, 255), TEXTURE_SPARKLE, 5, 1.4, 0.6, 4.0, 70, 0.15)
		elseif def.name == 'Greenhouse' then
			block('GreenBase', Vector3.new(28, 1.0, 22), STONE, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 0.5, 0)), isle, true)
			for _, off in { Vector3.new(-12, 0, -9), Vector3.new(12, 0, -9), Vector3.new(-12, 0, 9), Vector3.new(12, 0, 9) } do
				block('GreenFrame', Vector3.new(0.8, 11, 0.8), Color3.fromRGB(220, 238, 240), Enum.Material.Metal, CFrame.new(pos + off + Vector3.new(0, 6, 0)), isle)
				block('GreenFrame', Vector3.new(0.8, 11, 0.8), Color3.fromRGB(220, 238, 240), Enum.Material.Metal, CFrame.new(pos + Vector3.new(-off.X, 6, off.Z)), isle)
			end
			block('GreenWall', Vector3.new(7.6, 9.6, 0.4), GLASS, Enum.Material.Glass, CFrame.new(pos + Vector3.new(-7.8, 6, -9)), isle, true, 0.55)
			block('GreenWall', Vector3.new(7.6, 9.6, 0.4), GLASS, Enum.Material.Glass, CFrame.new(pos + Vector3.new(7.8, 6, -9)), isle, true, 0.55)
			block('GreenWall', Vector3.new(23.2, 9.6, 0.4), GLASS, Enum.Material.Glass, CFrame.new(pos + Vector3.new(0, 6, 9)), isle, true, 0.55)
			block('GreenWall', Vector3.new(0.4, 9.6, 17.2), GLASS, Enum.Material.Glass, CFrame.new(pos + Vector3.new(-12, 6, 0)), isle, true, 0.55)
			block('GreenWall', Vector3.new(0.4, 9.6, 17.2), GLASS, Enum.Material.Glass, CFrame.new(pos + Vector3.new(12, 6, 0)), isle, true, 0.55)
			block('GreenLintel', Vector3.new(8.4, 1.4, 0.5), Color3.fromRGB(220, 238, 240), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 10.7, -9)), isle, true)
			block('GreenRoof', Vector3.new(13.4, 0.5, 20.4), GLASS, Enum.Material.Glass, CFrame.new(pos + Vector3.new(-6, 13.4, 0)) * CFrame.Angles(0, 0, math.rad(32)), isle, false, 0.5)
			block('GreenRoof', Vector3.new(13.4, 0.5, 20.4), GLASS, Enum.Material.Glass, CFrame.new(pos + Vector3.new(6, 13.4, 0)) * CFrame.Angles(0, 0, math.rad(-32)), isle, false, 0.5)
			block('GreenRidge', Vector3.new(1.0, 0.6, 21), Color3.fromRGB(220, 238, 240), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 17, 0)), isle)
			for i = 1, 6 do
				local a = i * 1.1
				local px = math.cos(a) * 6
				local pz = math.sin(a) * 6
				addFlower(pos, Vector3.new(px, 1.0, pz), Color3.fromRGB(255, 150, 200), isle)
				addBush(pos, Vector3.new(math.cos(a + 0.5) * 8, 1.0, math.sin(a + 0.5) * 8), 0.8, isle)
			end
		elseif def.name == 'ClockworkTower' then
			block('TowerBase', Vector3.new(20, 4, 20), STONE, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 2, 0)), isle, true).CastShadow = true
			local heights = { 12, 12, 10, 8, 8, 6 }
			local y = 4
			for i, h in heights do
				local w = 13 - i * 0.9
				local bodyColor = if i % 2 == 0 then Color3.fromRGB(176, 140, 104) else Color3.fromRGB(206, 170, 126)
				block('TowerBody', Vector3.new(w, h, w), bodyColor, Enum.Material.WoodPlanks, CFrame.new(pos + Vector3.new(0, y + h / 2, 0)), isle, true).CastShadow = true
				block('TowerBand', Vector3.new(w + 0.6, 0.6, w + 0.6), METAL, Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, y + h, 0)), isle)
				y += h
			end
			block('TowerDeck', Vector3.new(14, 1.2, 14), Color3.fromRGB(206, 170, 126), Enum.Material.WoodPlanks, CFrame.new(pos + Vector3.new(0, y + 0.6, 0)), isle)
			block('TowerRoof', Vector3.new(12, 2.2, 12), Color3.fromRGB(186, 92, 80), Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, y + 3.2, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
			block('TowerRoof', Vector3.new(8, 2.0, 8), Color3.fromRGB(170, 78, 70), Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, y + 5.2, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
			block('TowerRoof', Vector3.new(4, 2.0, 4), Color3.fromRGB(154, 68, 62), Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, y + 7, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
			block('TowerCap', Vector3.new(2.0, 2.0, 2.0), Color3.fromRGB(255, 208, 92), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, y + 9.4, 0)), isle)
			for _, gy in { 12, 22, 30 } do
				local z = pos.Z - 6.6
				addGear(isle, Vector3.new(pos.X, pos.Y + gy, z), 4.6, 1.4, Color3.fromRGB(255, 200, 96), METAL, 'z', 0.9 + gy * 0.02)
				addGear(isle, Vector3.new(pos.X + 3.6, pos.Y + gy + 2.4, z - 0.3), 2.6, 1.4, Color3.fromRGB(110, 226, 255), METAL, 'z', -1.4)
			end
			block('TowerClock', Vector3.new(9, 9, 0.8), Color3.fromRGB(240, 246, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, y + 1.2, -7.4)), isle)
			block('TowerHand', Vector3.new(0.7, 4.4, 0.5), Color3.fromRGB(30, 40, 70), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, y + 2.8, -8.0)), isle)
			block('TowerHand', Vector3.new(3.2, 0.7, 0.5), Color3.fromRGB(30, 40, 70), Enum.Material.Metal, CFrame.new(pos + Vector3.new(1.2, y + 1.2, -8.0)), isle)
		elseif def.name == 'WindmillRidge' then
			local sections = { { 15, 9 }, { 12.6, 8 }, { 10.2, 8 }, { 8, 8 } }
			local y = 0
			for i, s in sections do
				local color = if i % 2 == 0 then Color3.fromRGB(238, 232, 220) else Color3.fromRGB(224, 218, 206)
				block('MillTower', Vector3.new(s[1], s[2], s[1]), color, Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, y + s[2] / 2, 0)), isle, true).CastShadow = true
				y += s[2]
			end
			block('MillCap', Vector3.new(9.4, 1.8, 9.4), Color3.fromRGB(180, 96, 84), Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, y + 0.9, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
			block('MillCap', Vector3.new(5.4, 1.8, 5.4), Color3.fromRGB(160, 80, 72), Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, y + 2.6, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
			local hubPos = pos + Vector3.new(0, 27, -6.2)
			local rotor = Instance.new('Model')
			rotor.Name = 'MillRotor'
			rotor.Parent = isle
			local hubPart = block('MillHub', Vector3.new(2.4, 2.4, 1.6), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(0, 0, 0), rotor)
			for i = 0, 3 do
				local a = i * math.pi / 2
				block('MillBlade', Vector3.new(2.4, 15, 0.5), Color3.fromRGB(255, 246, 230), Enum.Material.SmoothPlastic, CFrame.new(math.cos(a) * 7.5, math.sin(a) * 7.5, 0) * CFrame.Angles(0, 0, a - math.pi / 2), rotor)
				block('MillBladeEdge', Vector3.new(2.8, 1.0, 0.7), Color3.fromRGB(180, 96, 84), Enum.Material.WoodPlanks, CFrame.new(math.cos(a) * 13.5, math.sin(a) * 13.5, 0) * CFrame.Angles(0, 0, a - math.pi / 2), rotor)
			end
			rotor.PrimaryPart = hubPart
			rotor:PivotTo(CFrame.new(hubPos))
			spin(rotor, 0.7, 'z')
			block('MillDoor', Vector3.new(3.2, 4.4, 0.5), Color3.fromRGB(150, 104, 68), Enum.Material.WoodPlanks, CFrame.new(pos + Vector3.new(0, 4.6, -7.8)), isle)
			for i = 1, 5 do
				local a = i * 1.3
				addTree(pos, Vector3.new(math.cos(a) * 26, 0, math.sin(a) * 26), 1.1, isle)
			end
		elseif def.name == 'PetSanctuary' then
			fenceRun(pos, Vector2.new(-24, -24), Vector2.new(24, -24), isle, 8)
			fenceRun(pos, Vector2.new(-12, 24), Vector2.new(24, 24), isle, 6)
			fenceRun(pos, Vector2.new(-24, -24), Vector2.new(-24, 24), isle, 8)
			fenceRun(pos, Vector2.new(24, -24), Vector2.new(24, 24), isle, 8)
			block('SanctuaryStage', Vector3.new(18, 0.5, 18), Color3.fromRGB(236, 244, 252), Enum.Material.Marble, CFrame.new(pos + Vector3.new(0, 0.25, 0)), isle, true)
			block('PawPad', Vector3.new(5, 1.2, 4.6), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 1.2, 0.4)), isle, true)
			for _, off in { Vector3.new(-1.8, 0, -2.6), Vector3.new(1.8, 0, -2.6), Vector3.new(-3.1, 0, -1.9), Vector3.new(3.1, 0, -1.9) } do
				block('PawToe', Vector3.new(1.2, 1.0, 1.2), Color3.fromRGB(255, 224, 140), Enum.Material.Metal, CFrame.new(pos + off + Vector3.new(0, 3.4, 0)), isle)
			end
			block('PawHeel', Vector3.new(4.4, 1.2, 1.6), Color3.fromRGB(255, 224, 140), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 3.2, -0.6)), isle)
			for i = 1, 4 do
				local a = i * math.pi / 2 + 0.4
				local p = pos + Vector3.new(math.cos(a) * 12, 0, math.sin(a) * 12)
				block('PetHouse', Vector3.new(4.6, 3.4, 4.6), Color3.fromRGB(236, 190, 140), Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 1.7, 0)), isle, true).CastShadow = true
				block('PetHouseTrim', Vector3.new(4.9, 0.4, 4.9), DARKWOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 0.4, 0)), isle)
				local roofTones = { Color3.fromRGB(184, 86, 76), Color3.fromRGB(162, 72, 64) }
				for layer = 0, 3 do
					local width = 5.6 - layer * 0.95
					block('PetHouseRoof', Vector3.new(width, 0.5, width), roofTones[(layer % 2) + 1], Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 3.85 + layer * 0.5, 0)), isle, true).CastShadow = true
				end
				block('PetHouseDoor', Vector3.new(1.9, 1.9, 0.3), Color3.fromRGB(60, 46, 40), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 1.15, -2.35)), isle)
				block('PetHouseWindow', Vector3.new(1.0, 1.0, 0.2), Color3.fromRGB(255, 214, 128), Enum.Material.Neon, CFrame.new(p + Vector3.new(1.5, 2.2, -2.35)), isle)
				block('PetHouseBowl', Vector3.new(1.1, 0.35, 0.8), STEEL, Enum.Material.Metal, CFrame.new(p + Vector3.new(-1.6, 0.2, -2.9)), isle)
			end
		elseif def.name == 'FrostPeak' then
			block('FrostDeck', Vector3.new(34, 1, 34), Color3.fromRGB(226, 242, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 0.5, 0)), isle, true)
			block('FrostKeep', Vector3.new(18, 22, 18), Color3.fromRGB(196, 228, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 12, 0)), isle, true)
			block('FrostKeepTrim', Vector3.new(20, 1, 20), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 22.6, 0)), isle)
			for i = 0, 3 do
				local a = i * math.pi / 2 + math.pi / 4
				local tp = pos + Vector3.new(math.cos(a) * 15, 0, math.sin(a) * 15)
				block('FrostTower', Vector3.new(7, 26, 7), Color3.fromRGB(214, 236, 255), Enum.Material.SmoothPlastic, CFrame.new(tp + Vector3.new(0, 13.5, 0)), isle, true)
				block('FrostTowerBand', Vector3.new(8, 1, 8), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(tp + Vector3.new(0, 20, 0)), isle)
				for layer = 0, 3 do
					block('FrostRoof', Vector3.new(8.4 - layer * 1.8, 1.2, 8.4 - layer * 1.8), Color3.fromRGB(112, 190, 255), Enum.Material.SmoothPlastic, CFrame.new(tp + Vector3.new(0, 27.6 + layer * 1.1, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
				end
				block('FrostSpire', Vector3.new(1.4, 3.4, 1.4), Color3.fromRGB(140, 236, 255), Enum.Material.Neon, CFrame.new(tp + Vector3.new(0, 33.6, 0)), isle)
			end
			block('FrostDoor', Vector3.new(5, 8, 1), Color3.fromRGB(86, 150, 236), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 4.6, -9.4)), isle)
			block('FrostMoat', Vector3.new(40, 0.4, 40), Color3.fromRGB(140, 214, 255), Enum.Material.Glass, CFrame.new(pos + Vector3.new(0, 0.3, 0)), isle, false, 0.35)
			for i = 1, 5 do
				local a = i * 1.3
				crystalCluster(pos + Vector3.new(math.cos(a) * 25, 0, math.sin(a) * 25), i + 4, isle, 1.5)
			end
			addEmitter(isle, pos + Vector3.new(0, 6, 0), Color3.fromRGB(230, 246, 255), TEXTURE_SPARKLE, 5, 1.2, 0.6, 4.0, 70, 0.1)
		elseif def.name == 'CandyKingdom' then
			block('CandyFloor', Vector3.new(40, 1, 40), Color3.fromRGB(255, 214, 236), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 0.5, 0)), isle, true)
			block('CandyCakeBase', Vector3.new(28, 5, 28), Color3.fromRGB(255, 190, 220), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 3.5, 0)), isle, true)
			block('CandyCakeMid', Vector3.new(20, 5, 20), Color3.fromRGB(255, 240, 200), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 8.5, 0)), isle, true)
			block('CandyCakeTop', Vector3.new(12, 4, 12), Color3.fromRGB(255, 190, 220), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 13, 0)), isle, true)
			block('CandyCakeCream', Vector3.new(30, 1.2, 30), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 6.1, 0)), isle)
			block('CandyCherry', Vector3.new(4, 4, 4), Color3.fromRGB(255, 92, 118), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 17, 0)), isle)
			for i = 0, 3 do
				local a = i * math.pi / 2 + 0.6
				local tp = pos + Vector3.new(math.cos(a) * 17, 0, math.sin(a) * 17)
				for layer = 0, 5 do
					block('CandyTower', Vector3.new(6.4 - layer * 0.3, 4, 6.4 - layer * 0.3), if layer % 2 == 0 then Color3.fromRGB(255, 122, 190) else Color3.fromRGB(255, 250, 255), Enum.Material.SmoothPlastic, CFrame.new(tp + Vector3.new(0, 5 + layer * 4, 0)), isle, true)
				end
				for layer = 0, 3 do
					block('CandyRoof', Vector3.new(8 - layer * 1.8, 1.4, 8 - layer * 1.8), Color3.fromRGB(124, 226, 255), Enum.Material.SmoothPlastic, CFrame.new(tp + Vector3.new(0, 30 + layer * 1.2, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
				end
				block('CandyBall', Vector3.new(1.6, 1.6, 1.6), Color3.fromRGB(255, 224, 92), Enum.Material.Neon, CFrame.new(tp + Vector3.new(0, 35.4, 0)), isle)
			end
			for i = 1, 5 do
				local lp = pos + Vector3.new(math.cos(i * 1.3 + 0.2) * 26, 0, math.sin(i * 1.3 + 0.2) * 26)
				block('LollipopStick', Vector3.new(0.7, 13, 0.7), Color3.fromRGB(255, 250, 235), Enum.Material.SmoothPlastic, CFrame.new(lp + Vector3.new(0, 6.5, 0)), isle)
				block('LollipopDisc', Vector3.new(7, 7, 1.2), if i % 2 == 0 then Color3.fromRGB(255, 122, 190) else Color3.fromRGB(124, 226, 255), Enum.Material.SmoothPlastic, CFrame.new(lp + Vector3.new(0, 14.5, 0)), isle)
				block('LollipopSwirl', Vector3.new(3.6, 3.6, 1.5), Color3.fromRGB(255, 250, 255), Enum.Material.SmoothPlastic, CFrame.new(lp + Vector3.new(0, 14.5, 0)) * CFrame.Angles(0, 0, math.rad(45)), isle)
			end
			for i = 1, 4 do
				local ga = i * 1.45
				block('Gumdrop', Vector3.new(6, 4.5, 6), Color3.fromRGB(150, 238, 200), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(math.cos(ga) * 27, 2.4, math.sin(ga) * 27)), isle, true)
			end
			addEmitter(isle, pos + Vector3.new(0, 3, 0), Color3.fromRGB(255, 200, 236), TEXTURE_SPARKLE, 5, 1.3, 0.55, 4.0, 75, 0.14)
		elseif def.name == 'VolcanoForge' then
			for layer = 0, 5 do
				local w = 46 - layer * 7
				block('VolcanoLayer', Vector3.new(w, 7, w), if layer % 2 == 0 then Color3.fromRGB(96, 86, 104) else Color3.fromRGB(118, 102, 118), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 3.5 + layer * 6.4, 0)), isle, true)
			end
			block('VolcanoCrater', Vector3.new(16, 2, 16), Color3.fromRGB(255, 134, 60), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 40, 0)), isle)
			block('VolcanoCraterGlow', Vector3.new(9, 2.6, 9), Color3.fromRGB(255, 208, 92), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 41, 0)), isle)
			for i = 0, 3 do
				local a = i * math.pi / 2 + 0.4
				block('LavaStream', Vector3.new(3.6, 1, 17), Color3.fromRGB(255, 122, 48), Enum.Material.Neon, CFrame.new(pos + Vector3.new(math.cos(a) * 21, 8 - i * 0.6, math.sin(a) * 21)) * CFrame.Angles(0, -a, math.rad(34)), isle)
				block('LavaPool', Vector3.new(9, 0.5, 6), Color3.fromRGB(255, 140, 54), Enum.Material.Neon, CFrame.new(pos + Vector3.new(math.cos(a) * 30, 0.5, math.sin(a) * 30)), isle, false, 0.15)
			end
			block('ForgeAnvilBase', Vector3.new(5, 2, 5), Color3.fromRGB(74, 66, 92), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(-26, 1.5, -8)), isle, true)
			block('ForgeAnvil', Vector3.new(6, 1.6, 3.4), Color3.fromRGB(54, 50, 72), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(-26, 3.2, -8)), isle, true)
			block('ForgeHammerHead', Vector3.new(3.2, 2.2, 2.2), Color3.fromRGB(255, 134, 60), Enum.Material.Neon, CFrame.new(pos + Vector3.new(-26, 7.6, -8)) * CFrame.Angles(0, 0, 0.5), isle)
			block('ForgeHammerHandle', Vector3.new(0.7, 5, 0.7), WOOD, Enum.Material.Wood, CFrame.new(pos + Vector3.new(-24.4, 5.6, -8)) * CFrame.Angles(0, 0, 0.5), isle)
			addEmitter(isle, pos + Vector3.new(0, 43, 0), Color3.fromRGB(255, 160, 90), TEXTURE_SMOKE, 7, 2.6, 2.8, 2.2, 40, 1.6)
			addEmitter(isle, pos + Vector3.new(0, 42, 0), Color3.fromRGB(255, 208, 110), TEXTURE_SPARKLE, 6, 2.0, 0.6, 2.4, 80, 0.6)
		elseif def.name == 'BeanstalkIsle' then
			for i = 0, 13 do
				local y = 2 + i * 5.6
				local x = math.sin(i * 0.9) * 4
				local z = math.cos(i * 0.7) * 4
				block('BeanStalk', Vector3.new(6.4 - i * 0.18, 6, 6.4 - i * 0.18), if i % 2 == 0 then Color3.fromRGB(98, 200, 112) else Color3.fromRGB(132, 226, 132), Enum.Material.Grass, CFrame.new(pos + Vector3.new(x, y, z)), isle, i < 4)
				if i % 2 == 1 then
					local side = if i % 4 == 1 then 1 else -1
					block('BeanLeaf', Vector3.new(11, 1.2, 6), LEAF_LIGHT, Enum.Material.Grass, CFrame.new(pos + Vector3.new(x + side * 6, y + 1, z)) * CFrame.Angles(0, i * 0.6, side * 0.4), isle)
				end
			end
			block('BeanCloud', Vector3.new(22, 2, 22), Color3.fromRGB(250, 252, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 80, 0)), isle)
			block('BeanGoldenEgg', Vector3.new(6, 7.5, 6), Color3.fromRGB(255, 214, 72), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 85, 0)), isle)
			block('BeanFlower', Vector3.new(4, 4, 4), Color3.fromRGB(255, 128, 200), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 92, 0)), isle)
			cloudCluster(pos + Vector3.new(0, 82, 0), 26, isle, 0.15)
			for i = 1, 4 do
				local a = i * 1.4
				addFlower(pos, Vector3.new(math.cos(a) * 20, 0, math.sin(a) * 20), Color3.fromRGB(255, 214, 92), isle)
				addBush(pos, Vector3.new(math.cos(a + 0.5) * 28, 0, math.sin(a + 0.5) * 28), 1.0, isle)
			end
		end
		local inward = Vector3.new(-math.cos(angle), 0, -math.sin(angle))
		addLandmarkPedestal(isle, pos + inward * (def.radius - 18) + Vector3.new(0, 0.4, 0), def.title, 'isle_' .. def.name, Color3.fromRGB(255, 214, 92))
	end

	buildRainbow(origin + Vector3.new(0, 0.6, -84), 60, folder)
	for _, cp in { Vector3.new(-8, 0, 33), Vector3.new(6, 0, 33), Vector3.new(-8, 0, 46), Vector3.new(6, 0, 46) } do
		addCandyCane(origin, cp, 1.3, folder)
	end
	addGumdrop(origin, Vector3.new(-10, 0, 28), Color3.fromRGB(255, 122, 196), folder)
	addGumdrop(origin, Vector3.new(10, 0, 28), Color3.fromRGB(120, 226, 255), folder)
	addGumdrop(origin, Vector3.new(-5, 0, 44), Color3.fromRGB(150, 240, 150), folder)
	for i = 1, 8 do
		local a = i * 0.8 + 0.3
		local r = 170 + (i % 3) * 40
		cloudCluster(origin + Vector3.new(math.cos(a) * r, 34 + (i % 4) * 16, math.sin(a) * r), 18 + (i % 2) * 6, folder, 0.32)
	end

	for i = 1, 12 do
		local a = i * 0.52
		local r = 260 + (i % 4) * 70
		local y = 40 + (i % 5) * 34
		cloudCluster(origin + Vector3.new(math.cos(a) * r, y, math.sin(a) * r), 34 + (i % 3) * 14, folder, 0.4)
	end
	for i = 1, 8 do
		local a = i * 0.85
		local r = 190 + (i % 3) * 60
		local y = 60 + (i % 4) * 40
		local fpos = origin + Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
		local isle = buildVoxelIsland(folder, fpos, 26 + (i % 3) * 8, 12, Color3.fromRGB(90, 222, 94), Enum.Material.Grass, Color3.fromRGB(140, 112, 92), i * 3.7)
		isle.Name = 'HubIsleFar'
		addTree(fpos, Vector3.new(0, 0, 0), 2.0, isle)
		bob(isle, 1.4, 0.3)
	end
	local moonCF = CFrame.new(origin + Vector3.new(-140, 280, -240)) * CFrame.Angles(0, 0.5, math.rad(-18))
	local moon = block('SkyMoon', Vector3.new(28, 28, 8), Color3.fromRGB(238, 240, 255), Enum.Material.Neon, moonCF, folder)
	moon.Transparency = 0.25
	moon.CastShadow = false
	local craterA = block('MoonCrater', Vector3.new(6.2, 6.2, 0.9), Color3.fromRGB(212, 216, 240), Enum.Material.SmoothPlastic, moonCF * CFrame.new(-5.0, 4.6, 4.2), folder)
	craterA.CastShadow = false
	local craterB = block('MoonCrater', Vector3.new(4.0, 4.0, 0.9), Color3.fromRGB(212, 216, 240), Enum.Material.SmoothPlastic, moonCF * CFrame.new(6.0, -3.8, 4.2), folder)
	craterB.CastShadow = false
end


local function buildBoat(parent: Instance, pos: Vector3, skin: Skin)
	local boat = Instance.new('Model')
	boat.Name = 'SkyBoat'
	boat.Parent = parent
	local hull = block('Hull', Vector3.new(7.0, 1.2, 2.8), DARKWOOD, Enum.Material.WoodPlanks, CFrame.new(pos), boat, true)
	block('HullStripe', Vector3.new(7.4, 0.3, 3.0), skin.rail, Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 0.5, 0)), boat)
	block('HullBow', Vector3.new(1.6, 1.2, 2.8), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(pos + Vector3.new(3.9, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(20)), boat, true)
	block('HullStern', Vector3.new(1.3, 1.2, 2.8), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(pos + Vector3.new(-3.9, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(-18)), boat, true)
	block('Deck', Vector3.new(5.6, 0.25, 2.2), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(pos + Vector3.new(0, 0.7, 0)), boat)
	block('Cabin', Vector3.new(2.2, 1.4, 2.0), BRICK, Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(-1.4, 1.5, 0)), boat)
	block('CabinRoof', Vector3.new(2.6, 0.25, 2.4), skin.rail, Enum.Material.Metal, CFrame.new(pos + Vector3.new(-1.4, 2.3, 0)), boat)
	block('CabinWindow', Vector3.new(0.2, 0.6, 1.0), skin.accent, Enum.Material.Neon, CFrame.new(pos + Vector3.new(-0.25, 1.6, 0)), boat)
	block('Mast', Vector3.new(0.4, 5.0, 0.4), DARKWOOD, Enum.Material.Wood, CFrame.new(pos + Vector3.new(1.4, 3.0, 0)), boat)
	block('Sail', Vector3.new(0.18, 3.0, 3.0), Color3.fromRGB(248, 250, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(1.2, 3.6, 0)), boat)
	block('SailStripe', Vector3.new(0.22, 0.7, 3.04), skin.accent, Enum.Material.Neon, CFrame.new(pos + Vector3.new(1.2, 3.6, 0)), boat)
	block('Flag', Vector3.new(1.0, 0.7, 0.15), skin.accent, Enum.Material.Neon, CFrame.new(pos + Vector3.new(2.0, 5.6, 0)), boat)
	boat.PrimaryPart = hull
	bob(boat, 0.35, 0.9)
	return boat
end

local function buildLauncher(base: Folder, origin: Vector3, lx: number, tierDef: any): Model
	local launcher = Instance.new('Model')
	launcher.Name = 'Launcher'
	launcher.Parent = base
	local cx = origin.X + lx
	local cy = origin.Y
	local cz = origin.Z
	local function at(x: number, y: number, z: number): Vector3
		return Vector3.new(cx + x, cy + y, cz + z)
	end
	block('Plinth', Vector3.new(14, 1.4, 14), STONE, Enum.Material.Slate, CFrame.new(at(0, 0.7, 0)), launcher, true).CastShadow = true
	block('PlinthTrim', Vector3.new(14.6, 0.3, 14.6), BRICK, Enum.Material.Slate, CFrame.new(at(0, 0.15, 0)), launcher)
	block('PlinthStep', Vector3.new(7, 0.5, 2.6), BRICK, Enum.Material.Slate, CFrame.new(at(0, 0.25, 8.2)), launcher, true)
	for _, off in { Vector3.new(-6.5, 0, -6.5), Vector3.new(6.5, 0, -6.5), Vector3.new(-6.5, 0, 6.5), Vector3.new(6.5, 0, 6.5) } do
		block('PlinthRivet', Vector3.new(0.6, 0.6, 0.6), STEEL, Enum.Material.Metal, CFrame.new(at(off.X, 1.5, off.Z)), launcher)
	end
	block('BodyFrame', Vector3.new(9.6, 5.4, 9.6), DARKMETAL, Enum.Material.Metal, CFrame.new(at(0, 4.1, 0)), launcher, true).CastShadow = true
	for _, side in { -1, 1 } do
		local panelX = block('BodyPanelX', Vector3.new(0.55, 4.2, 7.8), tierDef.color, Enum.Material.Metal, CFrame.new(at(side * 4.9, 4.1, 0)), launcher)
		panelX:SetAttribute('TierPart', 'base')
		local panelZ = block('BodyPanelZ', Vector3.new(7.8, 4.2, 0.55), tierDef.color, Enum.Material.Metal, CFrame.new(at(0, 4.1, side * 4.9)), launcher)
		panelZ:SetAttribute('TierPart', 'base')
		block('BodyPillar', Vector3.new(1.0, 5.6, 1.0), METAL, Enum.Material.Metal, CFrame.new(at(side * 4.7, 4.1, side * 4.7)), launcher)
		block('BodyPillar', Vector3.new(1.0, 5.6, 1.0), METAL, Enum.Material.Metal, CFrame.new(at(side * 4.7, 4.1, -side * 4.7)), launcher)
	end
	for _, y in { 1.7, 6.5 } do
		block('BodyBand', Vector3.new(10.1, 0.5, 10.1), METAL, Enum.Material.Metal, CFrame.new(at(0, y, 0)), launcher)
	end
	for _, off in { Vector3.new(-4.9, 2.3, -3.4), Vector3.new(-4.9, 5.9, -3.4), Vector3.new(-4.9, 2.3, 3.4), Vector3.new(-4.9, 5.9, 3.4) } do
		local rivet = block('Rivet', Vector3.new(0.35, 0.35, 0.35), STEEL, Enum.Material.Metal, CFrame.new(at(off.X, off.Y, off.Z)), launcher)
		rivet:SetAttribute('TierPart', 'core')
	end
	block('Deck', Vector3.new(10.8, 0.7, 10.8), METAL, Enum.Material.Metal, CFrame.new(at(0, 7.15, 0)), launcher).CastShadow = true
	local deckGlow = block('DeckGlow', Vector3.new(11.0, 0.2, 11.0), tierDef.accent, Enum.Material.Neon, CFrame.new(at(0, 7.55, 0)), launcher)
	deckGlow:SetAttribute('TierPart', 'core')
	deckGlow.Transparency = 0.25
	local dome = block('Dome', Vector3.new(7.2, 5.0, 7.2), tierDef.color:Lerp(Color3.new(1, 1, 1), 0.65), Enum.Material.Glass, CFrame.new(at(0, 10.2, 0)), launcher, false, 0.55)
	dome:SetAttribute('TierPart', 'dome')
	for _, off in { Vector3.new(-3.7, 0, -3.7), Vector3.new(3.7, 0, -3.7), Vector3.new(-3.7, 0, 3.7), Vector3.new(3.7, 0, 3.7) } do
		block('ChamberPost', Vector3.new(0.7, 5.4, 0.7), METAL, Enum.Material.Metal, CFrame.new(at(off.X, 10.2, off.Z)), launcher)
	end
	for _, y in { 7.85, 12.55 } do
		for _, side in { -1, 1 } do
			block('ChamberRail', Vector3.new(7.9, 0.4, 0.7), METAL, Enum.Material.Metal, CFrame.new(at(0, y, side * 3.7)), launcher)
			block('ChamberRail', Vector3.new(0.7, 0.4, 7.9), METAL, Enum.Material.Metal, CFrame.new(at(side * 3.7, y, 0)), launcher)
		end
	end
	local core = block('Core', Vector3.new(3.6, 3.6, 3.6), tierDef.accent, Enum.Material.Neon, CFrame.new(at(0, 10.2, 0)), launcher)
	core:SetAttribute('TierPart', 'core')
	local crown = block('Crown', Vector3.new(8.6, 0.6, 8.6), tierDef.accent, Enum.Material.Neon, CFrame.new(at(0, 13.1, 0)), launcher)
	crown:SetAttribute('TierPart', 'crown')
	crown.Transparency = 1
	for _, off in { Vector3.new(-3.7, 0, -3.7), Vector3.new(3.7, 0, -3.7), Vector3.new(-3.7, 0, 3.7), Vector3.new(3.7, 0, 3.7) } do
		block('CrownFinial', Vector3.new(0.7, 0.7, 0.7), METAL, Enum.Material.Metal, CFrame.new(at(off.X, 13.6, off.Z)), launcher)
	end
	local barrel = cyl('Barrel', 3.4, 3.8, METAL, Enum.Material.Metal, CFrame.new(at(5.4, 10.2, 0)), launcher)
	barrel.CanCollide = false
	for _, bx in { 4.1, 6.2 } do
		for _, side in { -1, 1 } do
			local ringH = block('BarrelCollar', Vector3.new(0.5, 0.5, 4.4), tierDef.accent, Enum.Material.Metal, CFrame.new(at(bx, 10.2 + side * 2.0, 0)), launcher)
			ringH:SetAttribute('TierPart', 'core')
			local ringV = block('BarrelCollar', Vector3.new(0.5, 3.6, 0.5), tierDef.accent, Enum.Material.Metal, CFrame.new(at(bx, 10.2, side * 2.0)), launcher)
			ringV:SetAttribute('TierPart', 'core')
		end
	end
	for _, side in { -1, 1 } do
		block('Muzzle', Vector3.new(0.4, 0.5, 0.5), tierDef.accent, Enum.Material.Neon, CFrame.new(at(7.35, 10.2 + side * 1.5, 1.5)), launcher):SetAttribute('TierPart', 'core')
		block('Muzzle', Vector3.new(0.4, 0.5, 0.5), tierDef.accent, Enum.Material.Neon, CFrame.new(at(7.35, 10.2 + side * 1.5, -1.5)), launcher):SetAttribute('TierPart', 'core')
	end
	local door = block('Door', Vector3.new(0.35, 4.2, 4.4), tierDef.accent, Enum.Material.Metal, CFrame.new(at(7.3, 10.2, 0)), launcher)
	door:SetAttribute('TierPart', 'door')
	block('Chimney', Vector3.new(2.0, 5.6, 2.0), METAL, Enum.Material.Metal, CFrame.new(at(-3.0, 15.2, -3.0)), launcher).CastShadow = true
	local chimneyCap = block('ChimneyCap', Vector3.new(2.8, 0.6, 2.8), tierDef.accent, Enum.Material.Metal, CFrame.new(at(-3.0, 18.3, -3.0)), launcher)
	chimneyCap:SetAttribute('TierPart', 'core')
	block('ChimneyRing', Vector3.new(2.3, 0.3, 2.3), METAL, Enum.Material.Metal, CFrame.new(at(-3.0, 16.6, -3.0)), launcher)
	local smokeA = block('Smoke', Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(at(-3.0, 20.0, -3.0)), launcher, false, 0.55)
	local smokeB = block('Smoke', Vector3.new(1.0, 1.0, 1.0), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(at(-2.4, 22.0, -3.4)), launcher, false, 0.7)
	bob(smokeA, 0.5, 0.9)
	bob(smokeB, 0.7, 0.7)
	addGear(launcher, at(-2.2, 4.2, -5.2), 2.8, 0.9, tierDef.accent, METAL, 'z', 1.1)
	addGear(launcher, at(1.9, 4.2, -5.2), 2.0, 0.9, tierDef.accent, DARKMETAL, 'z', -1.5)
	for _, side in { -1, 1 } do
		block('Tank', Vector3.new(1.8, 4.2, 1.8), METAL, Enum.Material.Metal, CFrame.new(at(-5.7, 4.1, side * 2.9)), launcher, true).CastShadow = true
		block('TankBand', Vector3.new(2.1, 0.35, 2.1), tierDef.accent, Enum.Material.Metal, CFrame.new(at(-5.7, 2.5, side * 2.9)), launcher):SetAttribute('TierPart', 'core')
		block('TankBand', Vector3.new(2.1, 0.35, 2.1), tierDef.accent, Enum.Material.Metal, CFrame.new(at(-5.7, 5.4, side * 2.9)), launcher):SetAttribute('TierPart', 'core')
		block('TankCap', Vector3.new(1.3, 0.5, 1.3), STEEL, Enum.Material.Metal, CFrame.new(at(-5.7, 6.45, side * 2.9)), launcher)
		block('TankPipe', Vector3.new(0.8, 0.8, 1.8), METAL, Enum.Material.Metal, CFrame.new(at(-4.7, 5.0, side * 2.9)), launcher)
	end
	block('ConsoleBase', Vector3.new(2.6, 2.4, 1.4), METAL, Enum.Material.Metal, CFrame.new(at(3.6, 1.2, 8.6)), launcher, true)
	block('ConsolePanel', Vector3.new(2.8, 0.35, 2.0), DARKMETAL, Enum.Material.Metal, CFrame.new(at(3.6, 2.6, 8.35)) * CFrame.Angles(math.rad(-26), 0, 0), launcher)
	block('ConsoleButton', Vector3.new(0.4, 0.2, 0.4), Color3.fromRGB(120, 255, 140), Enum.Material.Neon, CFrame.new(at(2.8, 2.82, 8.15)), launcher)
	block('ConsoleButton', Vector3.new(0.4, 0.2, 0.4), Color3.fromRGB(255, 110, 110), Enum.Material.Neon, CFrame.new(at(4.4, 2.82, 8.15)), launcher)
	block('ConsoleButton', Vector3.new(0.4, 0.2, 0.4), Color3.fromRGB(255, 220, 120), Enum.Material.Neon, CFrame.new(at(3.6, 2.88, 8.0)), launcher)
	block('ConsoleMeter', Vector3.new(1.0, 0.5, 0.16), STEEL, Enum.Material.Metal, CFrame.new(at(3.6, 2.46, 8.9)) * CFrame.Angles(math.rad(-26), 0, 0), launcher)
	block('SignPost', Vector3.new(0.4, 1.1, 0.4), METAL, Enum.Material.Metal, CFrame.new(at(-2.0, 8.0, 4.9)), launcher)
	block('SignPost', Vector3.new(0.4, 1.1, 0.4), METAL, Enum.Material.Metal, CFrame.new(at(2.0, 8.0, 4.9)), launcher)
	signBoard(launcher, at(0, 9.2, 4.9), Vector3.new(5.4, 1.7, 0.4), 0, 'LAUNCHER', 'Send the ball up', Color3.fromRGB(255, 214, 150))
	local launcherLight = Instance.new('PointLight')
	launcherLight.Name = 'Light'
	launcherLight.Color = tierDef.accent
	launcherLight.Brightness = 1.5
	launcherLight.Range = 24
	launcherLight.Parent = dome
	local launcherMouth = newPart('Mouth', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + WorldCfg.launcherMouth), launcher)
	launcherMouth.Transparency = 1
	launcher.PrimaryPart = dome
	toonModel(launcher, 3)
	return launcher
end

local function buildCatcher(base: Folder, origin: Vector3, cx: number): Model
	local catcher = Instance.new('Model')
	catcher.Name = 'Catcher'
	catcher.Parent = base
	local bx = origin.X + cx
	local by = origin.Y
	local bz = origin.Z
	local function at(x: number, y: number, z: number): Vector3
		return Vector3.new(bx + x, by + y, bz + z)
	end
	block('Plinth', Vector3.new(14, 1.4, 14), STONE, Enum.Material.Slate, CFrame.new(at(0, 0.7, 0)), catcher, true).CastShadow = true
	block('PlinthTrim', Vector3.new(14.6, 0.3, 14.6), BRICK, Enum.Material.Slate, CFrame.new(at(0, 0.15, 0)), catcher)
	for _, side in { -1, 1 } do
		for i = -3, 3 do
			local color = if i % 2 == 0 then Color3.fromRGB(255, 197, 61) else Color3.fromRGB(42, 48, 66)
			block('HazardStripe', Vector3.new(1.7, 0.5, 0.22), color, Enum.Material.SmoothPlastic, CFrame.new(at(i * 1.75, 1.15, side * 7.06)), catcher)
		end
	end
	block('Body', Vector3.new(9.2, 5.2, 9.2), Color3.fromRGB(156, 196, 236), Enum.Material.Concrete, CFrame.new(at(0, 4.0, 0)), catcher, true).CastShadow = true
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block('BodyPillar', Vector3.new(1.0, 5.4, 1.0), METAL, Enum.Material.Metal, CFrame.new(at(sx * 4.4, 4.0, sz * 4.4)), catcher)
		end
	end
	for _, y in { 1.8, 6.2 } do
		block('BodyBand', Vector3.new(9.7, 0.5, 9.7), METAL, Enum.Material.Metal, CFrame.new(at(0, y, 0)), catcher)
	end
	for _, side in { -1, 1 } do
		for i = 0, 2 do
			block('Vent', Vector3.new(4.6, 0.32, 0.2), DARKMETAL, Enum.Material.Metal, CFrame.new(at(0, 3.0 + i * 0.62, side * 4.62)), catcher)
		end
		block('Gauge', Vector3.new(0.9, 0.5, 0.16), Color3.fromRGB(120, 240, 170), Enum.Material.Neon, CFrame.new(at(2.8, 5.0, side * 4.68)), catcher)
		block('Gauge', Vector3.new(0.9, 0.5, 0.16), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(at(-2.8, 5.0, side * 4.68)), catcher)
	end
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			block('SupportPost', Vector3.new(1.1, 4.4, 1.1), STEEL, Enum.Material.Metal, CFrame.new(at(sx * 3.8, 8.8, sz * 3.8)), catcher, true)
		end
	end
	block('BasinFloor', Vector3.new(10.4, 0.6, 10.4), STEEL, Enum.Material.Metal, CFrame.new(at(0, 9.4, 0)), catcher).CastShadow = true
	for _, side in { -1, 1 } do
		block('BasinWall', Vector3.new(10.8, 1.3, 0.8), STEEL, Enum.Material.Metal, CFrame.new(at(0, 10.3, side * 5.0)), catcher)
		block('BasinWall', Vector3.new(0.8, 1.3, 10.0), STEEL, Enum.Material.Metal, CFrame.new(at(side * 5.0, 10.3, 0)), catcher)
	end
	block('BasinPad', Vector3.new(8.6, 0.25, 8.6), Color3.fromRGB(48, 60, 88), Enum.Material.SmoothPlastic, CFrame.new(at(0, 9.82, 0)), catcher)
	for _, off in { Vector3.new(-4.9, 0, -4.9), Vector3.new(4.9, 0, -4.9), Vector3.new(-4.9, 0, 4.9), Vector3.new(4.9, 0, 4.9) } do
		block('BasinCorner', Vector3.new(1.1, 1.5, 1.1), Color3.fromRGB(255, 197, 61), Enum.Material.Metal, CFrame.new(at(off.X, 10.4, off.Z)), catcher)
	end
	local lid = block('Lid', Vector3.new(9.8, 0.7, 9.8), Color3.fromRGB(255, 197, 61), Enum.Material.Metal, CFrame.new(at(0, 11.5, 0)), catcher)
	lid.CastShadow = true
	local catcherLight = Instance.new('PointLight')
	catcherLight.Name = 'Light'
	catcherLight.Color = Color3.fromRGB(255, 197, 61)
	catcherLight.Brightness = 1.3
	catcherLight.Range = 20
	catcherLight.Parent = lid
	block('LidHinge', Vector3.new(2.4, 0.5, 0.7), DARKMETAL, Enum.Material.Metal, CFrame.new(at(0, 11.1, 5.0)), catcher)
	block('LidHandle', Vector3.new(2.6, 0.35, 0.5), DARKMETAL, Enum.Material.Metal, CFrame.new(at(0, 12.0, -3.6)), catcher)
	block('ChuteTop', Vector3.new(3.8, 0.5, 3.8), METAL, Enum.Material.Metal, CFrame.new(at(-5.4, 10.95, 0)), catcher)
	block('ChuteBottom', Vector3.new(3.8, 0.5, 3.8), METAL, Enum.Material.Metal, CFrame.new(at(-5.4, 8.05, 0)), catcher)
	for _, side in { -1, 1 } do
		block('ChuteSide', Vector3.new(3.8, 2.4, 0.5), METAL, Enum.Material.Metal, CFrame.new(at(-5.4, 9.5, side * 1.9)), catcher)
	end
	for _, side in { -1, 1 } do
		block('ChuteCollar', Vector3.new(0.4, 0.4, 4.2), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(at(-7.15, 9.5 + side * 2.0, 0)), catcher).Transparency = 0.15
		block('ChuteCollar', Vector3.new(0.4, 3.6, 0.4), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(at(-7.15, 9.5, side * 2.0)), catcher).Transparency = 0.15
	end
	block('SignalPost', Vector3.new(0.5, 2.2, 0.5), METAL, Enum.Material.Metal, CFrame.new(at(0, 12.4, 4.4)), catcher)
	block('SignalLamp', Vector3.new(0.9, 0.9, 0.9), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(at(0, 13.9, 4.4)), catcher)
	for _, off in { Vector3.new(-2.0, 0, 0), Vector3.new(2.0, 0, 0), Vector3.new(0, 0, -2.0), Vector3.new(0, 0, 2.0) } do
		block('SignalGuard', Vector3.new(0.3, 1.1, 0.3), DARKMETAL, Enum.Material.Metal, CFrame.new(at(0, 13.9, 4.4) + off), catcher)
	end
	for _, side in { -1, 1 } do
		block('ConveyorRail', Vector3.new(0.5, 0.5, 4.8), DARKMETAL, Enum.Material.Metal, CFrame.new(at(side * 1.5, 5.0, 7.1)), catcher)
		block('ConveyorLeg', Vector3.new(0.5, 4.6, 0.5), METAL, Enum.Material.Metal, CFrame.new(at(side * 1.5, 2.6, 8.6)), catcher, true)
	end
	block('ConveyorBelt', Vector3.new(2.6, 0.25, 4.6), Color3.fromRGB(52, 58, 76), Enum.Material.SmoothPlastic, CFrame.new(at(0, 5.15, 7.1)), catcher)
	block('ConveyorRoller', Vector3.new(3.4, 0.6, 0.6), STEEL, Enum.Material.Metal, CFrame.new(at(0, 5.15, 9.5)), catcher)
	block('SignPost', Vector3.new(0.4, 1.2, 0.4), METAL, Enum.Material.Metal, CFrame.new(at(-2.0, 7.2, 4.9)), catcher)
	block('SignPost', Vector3.new(0.4, 1.2, 0.4), METAL, Enum.Material.Metal, CFrame.new(at(2.0, 7.2, 4.9)), catcher)
	signBoard(catcher, at(0, 8.5, 4.9), Vector3.new(5.4, 1.7, 0.4), 0, 'CATCHER', 'Prizes land here', Color3.fromRGB(255, 214, 120))
	local catcherMouth = newPart('Mouth', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + WorldCfg.catcherMouth), catcher)
	catcherMouth.Transparency = 1
	catcher.PrimaryPart = lid
	toonModel(catcher, 3)
	return catcher
end

local function buildPen(origin: Vector3, pen: Folder, skin: Skin, pc: Vector3, half: number)
	block('Floor', Vector3.new(WorldCfg.penSize, 0.4, WorldCfg.penSize), Color3.fromRGB(186, 214, 136), Enum.Material.Grass, CFrame.new(origin + Vector3.new(pc.X, 0.2, pc.Z)), pen, true).CastShadow = true
	for _, side in { -1, 1 } do
		block('Collider', Vector3.new(0.5, 4, WorldCfg.penSize), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X - half * side, 2, pc.Z)), pen, true, 1)
		block('Collider', Vector3.new(WorldCfg.penSize, 4, 0.5), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X, 2, pc.Z + half * side)), pen, true, 1)
	end
	block('PenBorder', Vector3.new(WorldCfg.penSize + 1.2, 0.3, 1.0), skin.accent, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X, 0.15, pc.Z + half + 0.4)), pen).Transparency = 0.45
	block('PenBorder', Vector3.new(WorldCfg.penSize + 1.2, 0.3, 1.0), skin.accent, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X, 0.15, pc.Z - half - 0.4)), pen).Transparency = 0.45
	block('PenBorder', Vector3.new(1.0, 0.3, WorldCfg.penSize + 1.2), skin.accent, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X + half + 0.4, 0.15, pc.Z)), pen).Transparency = 0.45
	block('PenBorder', Vector3.new(1.0, 0.3, WorldCfg.penSize + 1.2), skin.accent, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X - half - 0.4, 0.15, pc.Z)), pen).Transparency = 0.45
	local gateHalf = 2.6
	local northLen = half - gateHalf
	block('Collider', Vector3.new(northLen, 4, 0.5), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X - gateHalf - northLen / 2, 2, pc.Z - half)), pen, true, 1)
	block('Collider', Vector3.new(northLen, 4, 0.5), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X + gateHalf + northLen / 2, 2, pc.Z - half)), pen, true, 1)
	fenceRun(origin, Vector2.new(pc.X - half, pc.Z - half), Vector2.new(pc.X - gateHalf, pc.Z - half), pen, 3)
	fenceRun(origin, Vector2.new(pc.X + gateHalf, pc.Z - half), Vector2.new(pc.X + half, pc.Z - half), pen, 3)
	fenceRun(origin, Vector2.new(pc.X - half, pc.Z + half), Vector2.new(pc.X - half, pc.Z - half), pen, 4)
	fenceRun(origin, Vector2.new(pc.X + half, pc.Z + half), Vector2.new(pc.X + half, pc.Z - half), pen, 4)
	fenceRun(origin, Vector2.new(pc.X - half, pc.Z + half), Vector2.new(pc.X + half, pc.Z + half), pen, 6)
	for _, side in { -1, 1 } do
		block('GatePost', Vector3.new(1.0, 3.4, 1.0), WOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(pc.X + side * gateHalf, 1.7, pc.Z - half)), pen, true)
		block('GatePostCap', Vector3.new(1.4, 0.3, 1.4), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(pc.X + side * gateHalf, 3.55, pc.Z - half)), pen)
	end
	block('Bowl', Vector3.new(2.8, 0.7, 2.2), STEEL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(pc.X - 7, 0.75, pc.Z + half - 2.5)), pen, true)
	block('BowlFood', Vector3.new(2.2, 0.24, 1.6), Color3.fromRGB(200, 146, 88), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X - 7, 1.06, pc.Z + half - 2.5)), pen)
	block('BowlLeg', Vector3.new(0.5, 0.6, 0.5), METAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(pc.X - 7.9, 0.5, pc.Z + half - 2.5)), pen, true)
	block('BowlLeg', Vector3.new(0.5, 0.6, 0.5), METAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(pc.X - 6.1, 0.5, pc.Z + half - 2.5)), pen, true)
	block('SignPost', Vector3.new(0.5, 3.0, 0.5), METAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(pc.X + 8.5, 1.5, pc.Z - half - 1.6)), pen, true)
	signBoard(pen, origin + Vector3.new(pc.X + 8.5, 3.6, pc.Z - half - 1.6), Vector3.new(6.0, 2.0, 0.4), 0, 'PET PEN', 'New pets rest here', Color3.fromRGB(120, 236, 160))
end

local function buildFeeders(origin: Vector3, parent: Instance)
	local spots = { Vector3.new(-74, 0.5, 8.6), Vector3.new(-76, 0.5, 6.2) }
	for _, bp in spots do
		local p = origin + bp
		block('Barrel', Vector3.new(1.6, 2.0, 1.6), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 1.2, 0)), parent, true)
		block('BarrelBand', Vector3.new(1.75, 0.22, 1.75), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.55, 0)), parent)
		block('BarrelBand', Vector3.new(1.75, 0.22, 1.75), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 1.75, 0)), parent)
		block('BarrelLid', Vector3.new(1.4, 0.16, 1.4), LIGHTWOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 2.24, 0)), parent)
	end
	for _, cp in { Vector3.new(-80, 0.5, 9), Vector3.new(-82, 0.5, 6.4) } do
		local p = origin + cp
		block('Crate', Vector3.new(1.7, 1.7, 1.7), WOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 0.85, 0)), parent, true)
		block('CrateTop', Vector3.new(1.84, 0.18, 1.84), LIGHTWOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 1.74, 0)), parent)
		block('CrateStrap', Vector3.new(1.8, 0.2, 1.8), DARKWOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 0.9, 0)), parent)
	end
	block('HayBale', Vector3.new(1.9, 1.4, 1.3), Color3.fromRGB(232, 200, 112), Enum.Material.Fabric, CFrame.new(origin + Vector3.new(66, 1.2, 9.2)), parent, true)
	block('HayStrap', Vector3.new(1.95, 1.45, 0.2), DARKWOOD, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(66, 1.2, 9.2)), parent)
	block('HayStrap', Vector3.new(0.2, 1.45, 1.35), DARKWOOD, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(66, 1.2, 9.2)), parent)
	block('SignPost', Vector3.new(0.5, 2.6, 0.5), WOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(-79, 1.8, 4.8)), parent, true)
	signBoard(parent, origin + Vector3.new(-79, 3.6, 4.8), Vector3.new(4.4, 1.4, 0.35), 0, 'WORKSHOP', 'Parts and supplies', Color3.fromRGB(255, 214, 150))
	skinPart(block('ToolRack', Vector3.new(4.2, 2.6, 0.5), DARKWOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(-86, 2.9, 4.8)), parent, true), 'rail')
	for i = 1, 3 do
		block('Tool', Vector3.new(0.3, 1.5, 0.25), STEEL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(-87.4 + i * 0.95, 3.0, 5.1)), parent)
	end
end

local function buildBaseScenery(base: Folder, origin: Vector3, skin: Skin)
	local pondPos = origin + Vector3.new(-60, 0, -74)
	block('PondRim', Vector3.new(19, 0.45, 14), STONE, Enum.Material.Slate, CFrame.new(pondPos + Vector3.new(0, 0.12, 0)), base, true)
	block('PondWater', Vector3.new(16, 0.3, 11), Color3.fromRGB(74, 178, 240), Enum.Material.Glass, CFrame.new(pondPos + Vector3.new(0, 0.3, 0)), base, false, 0.24)
	block('PondDeep', Vector3.new(11, 0.16, 7), Color3.fromRGB(48, 132, 200), Enum.Material.SmoothPlastic, CFrame.new(pondPos + Vector3.new(0, 0.2, 0)), base, false, 0.35)
	for i, off in { Vector3.new(-3.0, 0, 1.6), Vector3.new(3.4, 0, -2.0), Vector3.new(0.8, 0, 3.4) } do
		block('LilyPad', Vector3.new(1.9, 0.1, 1.9), Color3.fromRGB(74, 172, 100), Enum.Material.SmoothPlastic, CFrame.new(pondPos + off + Vector3.new(0, 0.48, 0)) * CFrame.Angles(0, i * 0.5, 0), base)
		if i == 1 then
			block('Lily', Vector3.new(0.5, 0.4, 0.5), Color3.fromRGB(255, 150, 200), Enum.Material.SmoothPlastic, CFrame.new(pondPos + off + Vector3.new(0, 0.72, 0)), base)
		end
	end
	for i = 1, 4 do
		local angle = i * 1.6
		local rp = pondPos + Vector3.new(math.cos(angle) * 8.2, 0, math.sin(angle) * 6.2)
		block('Reed', Vector3.new(0.18, 2.2 + (i % 2) * 0.6, 0.18), Color3.fromRGB(88, 160, 100), Enum.Material.Grass, CFrame.new(rp + Vector3.new(0, 1.2, 0)), base)
		block('ReedTop', Vector3.new(0.3, 0.5, 0.3), Color3.fromRGB(126, 96, 64), Enum.Material.Wood, CFrame.new(rp + Vector3.new(0, 2.5 + (i % 2) * 0.3, 0)), base)
	end
	block('Dock', Vector3.new(2.4, 0.3, 5.4), WOOD, Enum.Material.WoodPlanks, CFrame.new(pondPos + Vector3.new(0, 0.55, 9.4)), base, true)
	for _, side in { -1, 1 } do
		block('DockPost', Vector3.new(0.45, 1.7, 0.45), WOOD, Enum.Material.Wood, CFrame.new(pondPos + Vector3.new(side * 1.1, 0.5, 11.8)), base, true)
	end
	for i = 0, 2 do
		for j = 0, 2 do
			local h = 8.4 - j * 2.6 + (i % 2) * 1.0
			skinPart(block('FallCliff', Vector3.new(5.6, h, 2.8), if (i + j) % 2 == 0 then STONE else DARKSTONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(-65.6 + i * 5.6, h / 2, -87.5 + j * 1.4)), base, true), 'cliff').CastShadow = true
		end
	end
	block('FallCliffTop', Vector3.new(15, 0.6, 6.4), skin.grass, Enum.Material.Grass, CFrame.new(origin + Vector3.new(-60, 8.9, -85.6)), base)
	waterfallInto(origin + Vector3.new(-60, 8.8, -82.0), origin + Vector3.new(-60, 0.7, -81.4), 6, base)
	block('FallStream', Vector3.new(5, 0.3, 6.4), WATER, Enum.Material.Glass, CFrame.new(origin + Vector3.new(-60, 0.5, -78.5)), base, false, 0.3)

	addEmitter(base, pondPos + Vector3.new(0, 1.6, 0), Color3.fromRGB(200, 255, 150), TEXTURE_SPARKLE, 4, 1.2, 0.5, 4.0, 70, 0.15)
	addEmitter(base, origin + Vector3.new(-60, 1.2, -80.2), Color3.fromRGB(235, 248, 255), TEXTURE_SMOKE, 6, 2.4, 2.4, 1.8, 45, 1.2)

	for _, side in { -1, 1 } do
		block('ArchPost', Vector3.new(1.0, 7.2, 1.0), WOOD, Enum.Material.Wood, CFrame.new(origin + Vector3.new(-8 + side * 5.0, 3.6, 36)), base, true)
		block('ArchPostCap', Vector3.new(1.4, 0.3, 1.4), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-8 + side * 5.0, 7.35, 36)), base)
	end
	block('ArchBeam', Vector3.new(12.4, 1.1, 1.1), Color3.fromRGB(182, 138, 96), Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(-8, 7.4, 36)), base)
	skinPart(block('ArchGlow', Vector3.new(9.6, 0.22, 0.3), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-8, 6.75, 36)), base), 'accent')

	for _, mp in { Vector3.new(-86, 0, -22), Vector3.new(84, 0, -14), Vector3.new(-16, 0, -88), Vector3.new(84, 0, 92) } do
		addMushroom(origin, mp, base)
	end
	local balloonColors = { Color3.fromRGB(255, 138, 160), Color3.fromRGB(255, 214, 102), Color3.fromRGB(160, 190, 255), Color3.fromRGB(255, 255, 255) }
	for i, bp in { Vector3.new(-46, 0, -30), Vector3.new(24, 0, -48), Vector3.new(-88, 0, 48), Vector3.new(12, 0, 88) } do
		local basePos = origin + bp
		block('BalloonString', Vector3.new(0.12, 7.4, 0.12), Color3.fromRGB(90, 98, 116), Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, 3.7, 0)), base)
		local balloon = Instance.new('Model')
		balloon.Name = 'Balloon'
		balloon.Parent = base
		local color = balloonColors[(i % #balloonColors) + 1]
		local body = block('BalloonBody', Vector3.new(2.2, 2.4, 2.2), color, Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, 8.4, 0)), balloon)
		block('BalloonTop', Vector3.new(1.3, 0.6, 1.3), color, Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, 9.8, 0)), balloon)
		block('BalloonKnot', Vector3.new(0.5, 0.4, 0.5), color, Enum.Material.SmoothPlastic, CFrame.new(basePos + Vector3.new(0, 7.1, 0)), balloon)
		balloon.PrimaryPart = body
		bob(balloon, 0.4, 1.1)
	end
	for i = 1, 9 do
		local a = i * 0.9 + 0.3
		local r = 96 + (i % 3) * 12
		local lpos = origin + Vector3.new(math.cos(a) * r, 16 + (i % 3) * 6, math.sin(a) * r)
		local lantern = block('Lantern', Vector3.new(1.1, 1.3, 1.1), Color3.fromRGB(255, 214, 128), Enum.Material.Neon, CFrame.new(lpos), base)
		lantern.Transparency = 0.1
		block('LanternCap', Vector3.new(1.5, 0.25, 1.5), DARKMETAL, Enum.Material.Metal, CFrame.new(lpos + Vector3.new(0, 0.8, 0)), base)
		block('LanternBase', Vector3.new(1.5, 0.25, 1.5), DARKMETAL, Enum.Material.Metal, CFrame.new(lpos + Vector3.new(0, -0.8, 0)), base)
		block('LanternRibbon', Vector3.new(0.1, 6, 0.1), Color3.fromRGB(255, 240, 200), Enum.Material.SmoothPlastic, CFrame.new(lpos + Vector3.new(0, 4.2, 0)), base).Transparency = 0.5
		bob(lantern, 1.4, 0.7 + (i % 2) * 0.2)
	end
	for i = 1, 26 do
		local a = i * 0.72
		local r = 250 + (i % 6) * 50
		local star = block('Star', Vector3.new(1.3, 1.3, 1.3), Color3.fromRGB(255, 250, 230), Enum.Material.Neon, CFrame.new(origin + Vector3.new(math.cos(a) * r, 240 + (i % 5) * 20, math.sin(a) * r)), base)
		star.Transparency = 0.2
	end
	local farSpots = { Vector3.new(-350, -26, -320), Vector3.new(360, 6, -280), Vector3.new(-240, 36, 370), Vector3.new(310, 64, 340), Vector3.new(0, 96, -440), Vector3.new(-430, 44, 60), Vector3.new(430, 20, 90) }
	for i, fp in farSpots do
		local size = 30 + (i % 3) * 10
		local sky = buildVoxelIsland(base, origin + fp, size, 12, skin.grass, Enum.Material.Grass, skin.cliff, i * 2.9)
		sky.Name = 'SkyIsland'
		addTree(origin + fp, Vector3.new(0, 0, 0), 2.2 + (i % 2) * 0.6, sky)
		if i == 2 then
			block('SkyFall', Vector3.new(3.6, 30, 1.2), WATER, Enum.Material.Glass, CFrame.new(origin + fp + Vector3.new(0, -12, -size * 0.36)), sky, false, 0.3)
		end
		bob(sky, 1.8, 0.4)
	end
	for i = 1, 7 do
		local angle = i * 1.15 + 0.4
		cloudCluster(origin + Vector3.new(math.cos(angle) * 270, 52 + i * 14, math.sin(angle) * 270), 30 + (i % 2) * 12, base, 0.35)
	end
	for i = 1, 4 do
		local angle = i * math.pi / 2 + 0.6
		cloudCluster(origin + Vector3.new(math.cos(angle) * 155, -12 + (i % 2) * 8, math.sin(angle) * 155), 22, base, 0.45)
	end
	for i, cp in { Vector3.new(-44, 0, -78), Vector3.new(74, 0, -48), Vector3.new(92, 0, 8), Vector3.new(-84, 0, -28), Vector3.new(2, 0, 86) } do
		crystalCluster(origin + cp, i, base, 1)
	end
end

local function addCartoonSun(parent: Instance, pos: Vector3)
	local face = CFrame.new(pos)
	local disc = block('ToonSun', Vector3.new(190, 190, 16), Color3.fromRGB(255, 220, 84), Enum.Material.Neon, face, parent)
	disc.CastShadow = false
	for i = 0, 11 do
		local a = (i / 12) * math.pi * 2
		local ray = block('ToonSunRay', Vector3.new(24, 56, 12), Color3.fromRGB(255, 232, 120), Enum.Material.Neon, face * CFrame.new(math.cos(a) * 128, math.sin(a) * 128, 0) * CFrame.Angles(0, 0, a - math.pi / 2), parent)
		ray.CastShadow = false
	end
	for _, side in { -1, 1 } do
		block('ToonSunEye', Vector3.new(18, 30, 4), Color3.fromRGB(44, 36, 68), Enum.Material.SmoothPlastic, face * CFrame.new(-34, 20, side * 10), parent)
		block('ToonSunEye', Vector3.new(18, 30, 4), Color3.fromRGB(44, 36, 68), Enum.Material.SmoothPlastic, face * CFrame.new(34, 20, side * 10), parent)
		block('ToonSunCheek', Vector3.new(22, 12, 4), Color3.fromRGB(255, 150, 172), Enum.Material.SmoothPlastic, face * CFrame.new(-52, -12, side * 10), parent)
		block('ToonSunCheek', Vector3.new(22, 12, 4), Color3.fromRGB(255, 150, 172), Enum.Material.SmoothPlastic, face * CFrame.new(52, -12, side * 10), parent)
		block('ToonSunSmile', Vector3.new(44, 10, 4), Color3.fromRGB(44, 36, 68), Enum.Material.SmoothPlastic, face * CFrame.new(0, -34, side * 10), parent)
		block('ToonSunSmile', Vector3.new(20, 10, 4), Color3.fromRGB(44, 36, 68), Enum.Material.SmoothPlastic, face * CFrame.new(-28, -26, side * 10) * CFrame.Angles(0, 0, math.rad(38)), parent)
		block('ToonSunSmile', Vector3.new(20, 10, 4), Color3.fromRGB(44, 36, 68), Enum.Material.SmoothPlastic, face * CFrame.new(28, -26, side * 10) * CFrame.Angles(0, 0, math.rad(-38)), parent)
	end
	local core = block('ToonSunCore', Vector3.new(10, 10, 10), Color3.fromRGB(255, 228, 140), Enum.Material.Neon, face, parent)
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 228, 150)
	light.Brightness = 2
	light.Range = 60
	light.Parent = core
end

function World.setup()
	local bases = Workspace:FindFirstChild('Bases')
	if not bases then
		bases = Instance.new('Folder')
		bases.Name = 'Bases'
		bases.Parent = Workspace
	end
	local effects = Workspace:FindFirstChild('SkyEffects')
	if not effects then
		effects = Instance.new('Folder')
		effects.Name = 'SkyEffects'
		effects.Parent = Workspace
	end

	Lighting.ClockTime = 13.2
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(150, 162, 214)
	Lighting.OutdoorAmbient = Color3.fromRGB(196, 208, 244)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.55
	Lighting.EnvironmentSpecularScale = 0.12
	Lighting.ExposureCompensation = 0.12
	Lighting.GeographicLatitude = 15

	local atmosphere: any = Lighting:FindFirstChildOfClass('Atmosphere')
	if not atmosphere then
		atmosphere = Instance.new('Atmosphere')
	end
	atmosphere.Density = 0.16
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(176, 226, 255)
	atmosphere.Decay = Color3.fromRGB(255, 218, 236)
	atmosphere.Glare = 0
	atmosphere.Haze = 0
	atmosphere.Parent = Lighting

	local bloom: any = Lighting:FindFirstChildOfClass('BloomEffect')
	if not bloom then
		bloom = Instance.new('BloomEffect')
	end
	bloom.Intensity = 0.12
	bloom.Size = 20
	bloom.Threshold = 1.6
	bloom.Parent = Lighting

	local rays: any = Lighting:FindFirstChildOfClass('SunRaysEffect')
	if not rays then
		rays = Instance.new('SunRaysEffect')
	end
	rays.Intensity = 0.05
	rays.Spread = 0.5
	rays.Parent = Lighting

	local cc: any = Lighting:FindFirstChild('SkyTint')
	if not cc or not cc:IsA('ColorCorrectionEffect') then
		cc = Instance.new('ColorCorrectionEffect')
		cc.Name = 'SkyTint'
		cc.Parent = Lighting
	end
	cc.Brightness = 0.02
	cc.Contrast = 0.16
	cc.Saturation = 0.42
	cc.TintColor = Color3.fromRGB(255, 252, 246)

	local oldToon = Workspace:FindFirstChild('ToonSky')
	if oldToon then
		oldToon:Destroy()
	end
	local toon = Instance.new('Folder')
	toon.Name = 'ToonSky'
	toon.Parent = Workspace
	addCartoonSun(toon, Vector3.new(0, 800, -320))
	for i = 1, 6 do
		local a = i * 1.05
		local r = 360 + (i % 3) * 90
		cloudCluster(Vector3.new(math.cos(a) * r, 600 + (i % 3) * 50, math.sin(a) * r - 160), 44 + (i % 2) * 16, toon, 0.35)
	end

	buildHub()
end

function World.getBase(userId: number): Folder?
	return getBase(userId)
end

function World.createBase(slot: number, userId: number): Folder
	local ownerName = 'YOUR BASE'
	local ownerPlayer = Players:GetPlayerByUserId(userId)
	if ownerPlayer then
		ownerName = string.upper(string.sub(ownerPlayer.DisplayName, 1, 14))
	end
	local origin = WorldCfg.baseOrigin(slot)
	local bases = Workspace:WaitForChild('Bases')
	local skin = skins.Day
	local tierDef = Launchers.tiers[1]
	local pc = WorldCfg.penCenter
	local half = WorldCfg.penSize / 2

	local base = Instance.new('Folder')
	base.Name = 'Base_' .. tostring(userId)
	base:SetAttribute('Owner', userId)
	base:SetAttribute('Slot', slot)

	local originPart = newPart('Origin', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin), base)
	originPart.Transparency = 1

	local terrain = buildVoxelIsland(base, origin, WorldCfg.islandSize / 2, 12, skin.grass, Enum.Material.Grass, skin.cliff, slot * 3.3 + 1)
	terrain.Name = 'IslandTerrain'
	islandGuard(base, origin)
	for i = 1, 6 do
		local a = i * 1.05 + slot
		block('FloatingRock', Vector3.new(5 + (i % 3) * 2, 4 + (i % 2) * 2, 4.5), skin.cliff, Enum.Material.Slate, CFrame.new(origin + Vector3.new(math.cos(a) * 158, -18 - (i % 3) * 7, math.sin(a) * 158) ) * CFrame.Angles(0.2, a, 0.15), base).CastShadow = true
	end

	local plaza = skinPart(block('Plaza', Vector3.new(150, 0.5, 34), skin.deck, Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(-3, 0.25, 0)), base, true), 'deck')
	plaza.CastShadow = true
	for x = -70, 70, 10 do
		skinPart(block('PlazaSeam', Vector3.new(0.32, 0.12, 33.4), skin.rail, Enum.Material.Wood, CFrame.new(origin + Vector3.new(x - 3, 0.51, 0)), base), 'rail')
	end
	for _, z in { -17, 17 } do
		skinPart(block('PlazaTrim', Vector3.new(150, 0.2, 0.5), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-3, 0.56, z)), base), 'accent').Transparency = 0.3
	end
	for _, x in { -78, 72 } do
		skinPart(block('PlazaTrim', Vector3.new(0.5, 0.2, 34), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(x, 0.56, 0)), base), 'accent').Transparency = 0.3
	end
	skinPart(block('TrackLane', Vector3.new(96, 0.1, 20), Color3.fromRGB(206, 214, 232), Enum.Material.Metal, CFrame.new(origin + Vector3.new(-4, 0.52, 0)), base), 'deck').Transparency = 0.35
	for _, z in { -10.4, 10.4 } do
		skinPart(block('TrackEdge', Vector3.new(96, 0.12, 0.45), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-4, 0.58, z)), base), 'accent').Transparency = 0.25
	end
	for _, seg in { { -76, -68 }, { -48, -12 }, { 12, 46 }, { 60, 70 } } do
		railing(origin + Vector3.new(seg[1], 0.5, -16.6), origin + Vector3.new(seg[2], 0.5, -16.6), base, skin.rail, 2.4)
	end
	for _, seg in { { -76, -58 }, { -20, -16 }, { 0, 26 }, { 40, 70 } } do
		railing(origin + Vector3.new(seg[1], 0.5, 16.6), origin + Vector3.new(seg[2], 0.5, 16.6), base, skin.rail, 2.4)
	end
	block('Boardwalk', Vector3.new(12, 0.3, 30), skin.deck, Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(-8, 0.15, 30)), base, true).CastShadow = true
	for z = 19, 43, 5 do
		skinPart(block('BoardwalkSeam', Vector3.new(11.6, 0.1, 0.3), skin.rail, Enum.Material.Wood, CFrame.new(origin + Vector3.new(-8, 0.32, z)), base), 'rail')
	end
	railing(origin + Vector3.new(-14.4, 0.3, 17.4), origin + Vector3.new(-14.4, 0.3, 43.4), base, skin.rail, 2.2)
	railing(origin + Vector3.new(-1.6, 0.3, 17.4), origin + Vector3.new(-1.6, 0.3, 43.4), base, skin.rail, 2.2)

	local terraces = Instance.new('Folder')
	terraces.Name = 'Terraces'
	terraces.Parent = base
	local leftTerrace = skinPart(block('TerraceLeft', Vector3.new(24, 3, 20), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(-92, 1.5, -38)), terraces, true), 'cliff')
	leftTerrace.CastShadow = true
	skinPart(block('TerraceLeftTop', Vector3.new(24.6, 0.4, 20.6), skin.grass, Enum.Material.Grass, CFrame.new(origin + Vector3.new(-92, 3.2, -38)), terraces, true), 'grass')
	skinPart(block('TerraceLeftBand', Vector3.new(25.0, 0.35, 21.0), BRICK, Enum.Material.Slate, CFrame.new(origin + Vector3.new(-92, 1.1, -38)), terraces, true), 'deck')
	for step = 1, 3 do
		block('TerraceStep', Vector3.new(6, 0.75 * step, 1.1), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(-92, 0.375 * step, -28.6 + step * 1.1)), terraces, true)
	end
	addAncientTree(origin + Vector3.new(-94, 3.4, -41), terraces)
	addLamp(origin, Vector3.new(-84, 3.4, -34), skin.accent, terraces)
	addRock(origin, Vector3.new(-100, 3.4, -34), 1.2, terraces)
	local rightTerrace = skinPart(block('TerraceRight', Vector3.new(22, 2.2, 18), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(94, 1.1, -46)), terraces, true), 'cliff')
	rightTerrace.CastShadow = true
	skinPart(block('TerraceRightTop', Vector3.new(22.6, 0.4, 18.6), skin.grass, Enum.Material.Grass, CFrame.new(origin + Vector3.new(94, 2.4, -46)), terraces, true), 'grass')
	for step = 1, 2 do
		block('TerraceStep', Vector3.new(6, 0.7 * step, 1.1), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(94, 0.35 * step, -37.4 + step * 1.1)), terraces, true)
	end
	crystalCluster(origin + Vector3.new(96, 2.6, -50), 3, terraces, 1.3)
	addLamp(origin, Vector3.new(86, 2.6, -40), skin.accent, terraces)

	buildLauncher(base, origin, -64, tierDef)

	local railFolder = Instance.new('Folder')
	railFolder.Name = 'Rail'
	railFolder.Parent = base
	local laneStart = WorldCfg.padPos(1).X - 2.4
	local laneEnd = WorldCfg.padPos(WorldCfg.padCount).X + 2.4
	local laneLength = laneEnd - laneStart
	local laneCenter = (laneStart + laneEnd) / 2
	block('LaneBed', Vector3.new(laneLength + 1.6, 0.16, 8.4), Color3.fromRGB(42, 48, 72), Enum.Material.Metal, CFrame.new(origin + Vector3.new(laneCenter, 0.58, 0)), railFolder)
	skinPart(block('LaneEdge', Vector3.new(laneLength + 1.6, 0.2, 0.4), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(laneCenter, 0.66, 4.2)), railFolder), 'accent').Transparency = 0.25
	skinPart(block('LaneEdge', Vector3.new(laneLength + 1.6, 0.2, 0.4), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(laneCenter, 0.66, -4.2)), railFolder), 'accent').Transparency = 0.25
	for i = 0, 6 do
		local x = laneStart + 3 + i * ((laneLength - 6) / 6)
		skinPart(block('LaneChevron', Vector3.new(0.5, 0.08, 1.6), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(x, 0.68, 0)) * CFrame.Angles(0, math.rad(45), 0), railFolder), 'accent').Transparency = 0.4
		skinPart(block('LaneChevron', Vector3.new(0.5, 0.08, 1.6), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(x - 0.9, 0.68, 0)) * CFrame.Angles(0, math.rad(-45), 0), railFolder), 'accent').Transparency = 0.4
	end
	for _, z in { -2.7, 2.7 } do
		skinPart(block('LaneRail', Vector3.new(laneLength, 0.22, 0.4), skin.rail, Enum.Material.Metal, CFrame.new(origin + Vector3.new(laneCenter, 3.3, z)), railFolder), 'rail')
		skinPart(block('LaneRailGlow', Vector3.new(laneLength - 1, 0.1, 0.16), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(laneCenter, 3.46, z)), railFolder), 'accent').Transparency = 0.2
	end
	skinPart(block('LaneSpine', Vector3.new(laneLength, 0.3, 0.8), skin.rail, Enum.Material.Metal, CFrame.new(origin + Vector3.new(laneCenter, 2.85, 0)), railFolder), 'rail')
	local pad1 = origin + WorldCfg.padPos(1)
	local padLast = origin + WorldCfg.padPos(WorldCfg.padCount)
	for _, side in { -1, 1 } do
		local chuteA = Vector3.new(-56.4, 10.1, side * 1.2)
		local chuteB = Vector3.new(pad1.X - 2.6, 7.3, side * 1.2)
		local chuteMid = origin + (chuteA + chuteB) / 2
		skinPart(block('LaunchChute', Vector3.new(0.35, 0.25, (chuteA - chuteB).Magnitude), skin.rail, Enum.Material.Metal, CFrame.lookAt(chuteMid, origin + chuteB), railFolder), 'rail')
		skinPart(block('LaunchChuteGlow', Vector3.new(0.12, 0.12, (chuteA - chuteB).Magnitude - 0.6), skin.accent, Enum.Material.Neon, CFrame.lookAt(chuteMid + Vector3.new(0, 0.2, 0), origin + chuteB + Vector3.new(0, 0.2, 0)), railFolder), 'accent').Transparency = 0.2
		local funnelA = Vector3.new(padLast.X + 2.4, 7.3, side * 2.4)
		local funnelB = Vector3.new(48.4, 9.3, side * 1.5)
		local funnelMid = origin + (funnelA + funnelB) / 2
		skinPart(block('CatchFunnel', Vector3.new(0.35, 0.3, (funnelA - funnelB).Magnitude), skin.rail, Enum.Material.Metal, CFrame.lookAt(funnelMid, origin + funnelB), railFolder), 'rail')
		skinPart(block('CatchFunnelGlow', Vector3.new(0.12, 0.12, (funnelA - funnelB).Magnitude - 0.5), skin.accent, Enum.Material.Neon, CFrame.lookAt(funnelMid + Vector3.new(0, 0.2, 0), origin + funnelB + Vector3.new(0, 0.2, 0)), railFolder), 'accent').Transparency = 0.2
	end
	local gantryZ = 4.9
	for _, side in { -1, 1 } do
		block('GantryPost', Vector3.new(0.6, 9.6, 0.6), DARKMETAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(0, 5.3, side * gantryZ)), railFolder, true)
		block('GantryFoot', Vector3.new(1.4, 0.5, 1.4), DARKMETAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(0, 0.75, side * gantryZ)), railFolder, true)
	end
	block('GantryBeam', Vector3.new(0.8, 0.8, gantryZ * 2 + 1.0), DARKMETAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(0, 10.3, 0)), railFolder)
	skinPart(block('GantryGlow', Vector3.new(0.3, 0.2, gantryZ * 2 - 0.6), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(0, 9.8, 0)), railFolder), 'accent').Transparency = 0.15
	signBoard(railFolder, origin + Vector3.new(0, 11.7, 0), Vector3.new(8.4, 1.8, 0.4), math.rad(90), 'LAUNCH LANE', 'Keep the pads filled', skin.accent)
	for i = 0, 2 do
		local lampColor = if i == 0 then Color3.fromRGB(120, 255, 140) elseif i == 1 then Color3.fromRGB(255, 214, 110) else Color3.fromRGB(255, 110, 120)
		local lamp = block('SignalLamp', Vector3.new(0.45, 0.45, 0.45), lampColor, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-0.55 + i * 0.55, 9.2, -gantryZ - 0.36)), railFolder)
		lamp.CastShadow = false
	end

	local padsFolder = Instance.new('Folder')
	padsFolder.Name = 'Pads'
	padsFolder.Parent = base
	for pad = 1, WorldCfg.padCount do
		local pos = origin + WorldCfg.padPos(pad)
		local padPart = block('Pad' .. pad, Vector3.new(6, 0.4, 6), Color3.fromRGB(54, 176, 255), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, -0.2, 0)), padsFolder, true)
		padPart:SetAttribute('Pad', pad)
		padPart.Transparency = 0.55
		block('PadRim', Vector3.new(6.8, 0.34, 6.8), METAL, Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, -0.46, 0)), padsFolder, true)
		for _, off in { Vector3.new(-2.9, 0, -2.9), Vector3.new(2.9, 0, -2.9), Vector3.new(-2.9, 0, 2.9), Vector3.new(2.9, 0, 2.9) } do
			block('PadClamp', Vector3.new(0.6, 0.55, 0.6), DARKMETAL, Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, -0.22, 0) + off), padsFolder, true)
		end
		block('PadPost', Vector3.new(2.6, 2.6, 2.6), METAL, Enum.Material.Metal, CFrame.new(Vector3.new(pos.X, origin.Y + 1.8, pos.Z)), padsFolder, true)
		block('PadFoot', Vector3.new(3.8, 0.35, 3.8), DARKMETAL, Enum.Material.Metal, CFrame.new(Vector3.new(pos.X, origin.Y + 0.65, pos.Z)), padsFolder, true)
		local plate = block('PadNumberPlate', Vector3.new(2.4, 0.12, 1.0), Color3.fromRGB(26, 34, 60), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pos.X - origin.X, 0.74, 4.55)), padsFolder)
		local surface = Instance.new('SurfaceGui')
		surface.Face = Enum.NormalId.Top
		surface.CanvasSize = Vector2.new(200, 90)
		surface.LightInfluence = 0
		surface.Parent = plate
		local numberLabel = Instance.new('TextLabel')
		numberLabel.BackgroundTransparency = 1
		numberLabel.Size = UDim2.fromScale(1, 1)
		numberLabel.Text = 'PAD ' .. tostring(pad)
		numberLabel.TextColor3 = Color3.fromRGB(255, 224, 140)
		numberLabel.Font = Enum.Font.GothamBlack
		numberLabel.TextScaled = true
		numberLabel.Parent = surface
	end

	buildCatcher(base, origin, 56)

	local pen = Instance.new('Folder')
	pen.Name = 'Pen'
	pen.Parent = base
	buildPen(origin, pen, skin, pc, half)
	local penPets = Instance.new('Folder')
	penPets.Name = 'PenPets'
	penPets.Parent = pen

	local pedestals = Instance.new('Folder')
	pedestals.Name = 'Pedestals'
	pedestals.Parent = base
	for i, offset in WorldCfg.pedestalPositions do
		local ped = Instance.new('Model')
		ped.Name = 'Pedestal' .. i
		ped.Parent = pedestals
		local p = origin + offset
		skinPart(block('Base', Vector3.new(7, 0.7, 7), Color3.fromRGB(240, 244, 252), Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.35, 0)), ped, true), 'deck')
		skinPart(block('BaseTrim', Vector3.new(7.6, 0.25, 7.6), Color3.fromRGB(196, 206, 228), Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.14, 0)), ped), 'deck')
		skinPart(block('Stem', Vector3.new(4.6, 0.85, 4.6), Color3.fromRGB(226, 232, 244), Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 1.12, 0)), ped, true), 'deck')
		skinPart(block('Top', Vector3.new(4.2, 0.32, 4.2), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 1.66, 0)), ped, true), 'accent').Transparency = 0.08
	end

	local boardBase = origin + Vector3.new(WorldCfg.skyBoardPos.X, 0, WorldCfg.skyBoardPos.Z)
	block('SkyBoardLeg', Vector3.new(0.8, 4.6, 0.8), METAL, Enum.Material.Metal, CFrame.new(boardBase + Vector3.new(-3.2, 2.3, 0)), base, true)
	block('SkyBoardLeg', Vector3.new(0.8, 4.6, 0.8), METAL, Enum.Material.Metal, CFrame.new(boardBase + Vector3.new(3.2, 2.3, 0)), base, true)
	block('SkyBoardFoot', Vector3.new(8.6, 0.4, 1.6), DARKMETAL, Enum.Material.Metal, CFrame.new(boardBase + Vector3.new(0, 0.2, 0)), base)
	local skyBoard = signBoard(base, boardBase + Vector3.new(0, 6.6, 0), Vector3.new(8.6, 4.6, 0.6), 0, 'SKY BOARD', 'Visit other bases', Color3.fromRGB(90, 200, 255))
	skyBoard.Name = 'SkyBoard'
	skyBoard:SetAttribute('SkyBoard', true)
	block('SkyBoardCap', Vector3.new(9.4, 0.5, 1.2), DARKMETAL, Enum.Material.Metal, CFrame.new(boardBase + Vector3.new(0, 9.1, 0)), base)
	skinPart(block('SkyBoardGlow', Vector3.new(7.6, 0.22, 0.3), skin.accent, Enum.Material.Neon, CFrame.new(boardBase + Vector3.new(0, 8.5, 0.45)), base), 'accent').Transparency = 0.2
	makePrompt(skyBoard, 'VisitPrompt', 'Sky Board', 'Open', 0, function(_player: Player) end)

	block('SpawnPad', Vector3.new(9, 0.35, 9), Color3.fromRGB(240, 244, 252), Enum.Material.Marble, CFrame.new(origin + Vector3.new(WorldCfg.spawnPos.X, 0.17, WorldCfg.spawnPos.Z)), base, true)
	skinPart(block('SpawnInlay', Vector3.new(6.4, 0.1, 0.6), skin.deck, Enum.Material.Marble, CFrame.new(origin + Vector3.new(WorldCfg.spawnPos.X, 0.38, WorldCfg.spawnPos.Z)), base), 'deck')
	skinPart(block('SpawnInlay', Vector3.new(0.6, 0.1, 6.4), skin.deck, Enum.Material.Marble, CFrame.new(origin + Vector3.new(WorldCfg.spawnPos.X, 0.38, WorldCfg.spawnPos.Z)), base), 'deck')
	skinPart(block('SpawnGlow', Vector3.new(3.0, 0.12, 3.0), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(WorldCfg.spawnPos.X, 0.4, WorldCfg.spawnPos.Z)), base), 'accent').Transparency = 0.35
	local spawn = Instance.new('SpawnLocation')
	spawn.Name = 'Spawn'
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Transparency = 1
	spawn.Anchored = true
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.CFrame = CFrame.new(origin + WorldCfg.spawnPos)
	spawn.Parent = base

	buildFerryDock(base, origin + Vector3.new(20, 0, 90), skin.accent, 'SKY HARBOR', 'Ferry to the sky hub', 'Travel to Sky Harbor', function(player: Player)
		teleportCharacter(player, HUB_ARRIVAL)
	end)
	buildBoat(base, origin + Vector3.new(20, 1.5, 99), skin)

	local decor = Instance.new('Folder')
	decor.Name = 'Decor'
	decor.Parent = base
	for _, t in { { -80, -52, 1.0 }, { -122, 52, 0.95 }, { -74, -86, 1.1 }, { -40, -104, 0.95 }, { 14, -112, 1.05 }, { 64, -88, 0.9 }, { 92, -40, 1.0 }, { 96, 22, 0.85 }, { 86, 58, 1.0 }, { 6, 96, 1.1 }, { -22, 104, 0.9 }, { -58, 84, 0.95 }, { 30, -70, 0.9 }, { -110, -44, 1.0 }, { 112, -18, 0.9 }, { -104, 74, 1.0 } } do
		addTree(origin, Vector3.new(t[1], 0, t[2]), t[3], decor)
	end
	for _, b in { { -68, -50, 1.0 }, { 42, -82, 1.1 }, { 84, 72, 0.9 }, { -24, 84, 1.0 }, { 12, -58, 0.85 }, { -100, 44, 0.9 }, { 90, -18, 0.85 } } do
		addBush(origin, Vector3.new(b[1], 0, b[2]), b[3], decor)
	end
	for _, r in { { -48, -44, 1.2 }, { 48, -62, 0.9 }, { 92, 4, 1.0 }, { -84, 38, 0.8 }, { 70, -58, 1.0 } } do
		addRock(origin, Vector3.new(r[1], 0, r[2]), r[3], decor)
	end
	local flowerColors = { Color3.fromRGB(255, 138, 160), Color3.fromRGB(255, 214, 102), Color3.fromRGB(160, 190, 255), Color3.fromRGB(255, 255, 255) }
	for i = 1, 22 do
		local angle = i * 2.35
		local radius = 64 + (i % 4) * 8
		local fx = math.cos(angle) * radius
		local fz = math.sin(angle) * radius * 0.85 - 4
		if openGround(fx, fz) then
			addFlower(origin, Vector3.new(fx, 0, fz), flowerColors[(i % 4) + 1], decor)
		end
	end
	for i = 1, 12 do
		local a = i * 2.1 + 0.6
		local r = 54 + (i % 4) * 10
		local fx = math.cos(a) * r
		local fz = math.sin(a) * r * 0.9
		if openGround(fx, fz) then
			for j = 0, 2 do
				addFlower(origin, Vector3.new(fx + (j - 1) * 1.3, 0, fz + ((j * 2) % 3 - 1) * 1.0), flowerColors[(i + j) % 4 + 1], decor)
			end
		end
	end
	scatterGrass(origin, decor, 240, slot * 1.7 + 3)
	for i = 1, 20 do
		local a = i * 0.52 + 1.1
		local r = 112 + (i % 3) * 10
		local tx = math.cos(a) * r
		local tz = math.sin(a) * r
		if openGround(tx, tz) then
			addTree(origin, Vector3.new(tx, 0, tz), 1.0 + (i % 3) * 0.15, decor)
			addBush(origin, Vector3.new(tx + 3, 0, tz - 2), 0.9, decor)
		end
	end
	addLamp(origin, Vector3.new(-16, 0, -20), skin.accent, decor)
	addLamp(origin, Vector3.new(18, 0, 22), skin.accent, decor)
	addLamp(origin, Vector3.new(-4, 0, 54), skin.accent, decor)
	addLamp(origin, Vector3.new(30, 0, 10), skin.accent, decor)
	addLamp(origin, Vector3.new(-16.4, 0, 26), skin.accent, decor)
	addLamp(origin, Vector3.new(0.4, 0, 26), skin.accent, decor)
	addLamp(origin, Vector3.new(-24, 0, 54), skin.accent, decor)
	addLamp(origin, Vector3.new(20, 0, 62), skin.accent, decor)
	addLamp(origin, Vector3.new(-70, 0, -20), skin.accent, decor)
	addLamp(origin, Vector3.new(74, 0, 22), skin.accent, decor)
	addPlanter(origin, Vector3.new(-16, 0, 60), 0, decor, flowerColors[1])
	addPlanter(origin, Vector3.new(6, 0, 46), math.rad(90), decor, flowerColors[2])
	addPlanter(origin, Vector3.new(-32, 0, 20), 0, decor, flowerColors[3])
	addPlanter(origin, Vector3.new(12, 0, 20), 0, decor, flowerColors[1])
	addPlanter(origin, Vector3.new(48, 0, 78), math.rad(90), decor, flowerColors[2])
	addPlanter(origin, Vector3.new(-34, 0, -22), 0, decor, flowerColors[4])
	addBench(origin, Vector3.new(-36, 0, -38), 0.9, decor)
	addBench(origin, Vector3.new(-44, 0, 54), 0, decor)
	addBunting(origin + Vector3.new(-14.2, 6.9, 26), origin + Vector3.new(-1.8, 6.9, 26), decor, 1.5)
	addBunting(origin + Vector3.new(-12.2, 6.9, 42), origin + Vector3.new(-3.8, 6.9, 42), decor, 0.8)
	addBunting(origin + Vector3.new(-16, 6.8, -19), origin + Vector3.new(16, 6.8, 21), decor, 3.2)
	addEmitter(decor, origin + Vector3.new(0, 2.2, 0), Color3.fromRGB(255, 232, 160), TEXTURE_SPARKLE, 3, 1.1, 0.45, 4.5, 80, 0.1)
	addMushroom(origin, Vector3.new(60, 0, 84), decor)
	addMushroom(origin, Vector3.new(-2, 0, -72), decor)

	pathRun(origin, Vector2.new(-8, 45.5), Vector2.new(-8, 52), 4, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(-8, 52), Vector2.new(18, 52), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(18, 52), Vector2.new(44, 44), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(44, 44), Vector2.new(62, 24), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(-38, 17.5), Vector2.new(-38, 32), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(-68, 17.5), Vector2.new(-68, 36), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(-30, -17.5), Vector2.new(-30, -28), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(0, -17.5), Vector2.new(0, -31), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(30, -17.5), Vector2.new(30, -28), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)
	pathRun(origin, Vector2.new(-60, -17.5), Vector2.new(-60, -27), 3, base, BRICK, DARKSTONE, Enum.Material.Slate)

	buildFeeders(origin, base)
	buildBaseScenery(base, origin, skin)
	buildShelter(origin, base, skin)
	addLuckyCat(origin, base)
	buildRainbow(origin + Vector3.new(0, 0.6, -122), 62, base)
	addBaseMountain(origin, Vector3.new(-114, 0, 16), base)
	addBaseTreehouse(origin, Vector3.new(-104, 0, -70), base)
	addSecretGarden(origin, Vector3.new(22, 0, 128), base)
	for i = 1, 4 do
		local a = i * 1.25 + 0.4
		local r = 200 + (i % 2) * 22
		cloudCluster(origin + Vector3.new(math.cos(a) * r, 56 + (i % 3) * 16, math.sin(a) * r), 18 + (i % 2) * 7, base, 0.34)
	end
	for _, cp in { Vector3.new(-24, 0, 32), Vector3.new(8, 0, 32), Vector3.new(-70, 0, 8), Vector3.new(72, 0, 14) } do
		addCandyCane(origin, cp, 1.15, base)
	end
	addGumdrop(origin, Vector3.new(-22, 0, 38), Color3.fromRGB(255, 122, 196), base)
	addGumdrop(origin, Vector3.new(6, 0, 38), Color3.fromRGB(120, 226, 255), base)
	addGumdrop(origin, Vector3.new(40, 0, -14), Color3.fromRGB(150, 240, 150), base)
	addLollipop(origin, Vector3.new(-32, 0, 64), 1.1, Color3.fromRGB(255, 108, 168), base)
	addLollipop(origin, Vector3.new(16, 0, 68), 1.0, Color3.fromRGB(120, 210, 255), base)
	addLollipop(origin, Vector3.new(74, 0, -22), 1.2, Color3.fromRGB(255, 220, 108), base)
	addLollipop(origin, Vector3.new(-74, 0, 32), 1.0, Color3.fromRGB(196, 150, 255), base)
	addGiantMushroom(origin, Vector3.new(-78, 0, 68), 1.0, base)
	addGiantMushroom(origin, Vector3.new(90, 0, 52), 0.8, base)
	addBouncyCastle(origin, Vector3.new(-34, 0, -62), base)
	addPetStatue(origin, Vector3.new(0, 0, 76), base)
	addBalloonCluster(origin, Vector3.new(-30, 0, 72), 6, base)
	addBalloonCluster(origin, Vector3.new(10, 0, 70), 5, base)
	addBalloonCluster(origin, Vector3.new(70, 0, -42), 5, base)
	signBoard(base, origin + Vector3.new(-8, 8.95, 36), Vector3.new(9.2, 1.9, 0.4), 0, ownerName, 'Welcome to the workshop', skin.accent)

	base.Parent = bases
	return base
end

function World.removeBase(userId: number)
	local base = getBase(userId)
	if base then
		base:Destroy()
	end
end

function World.baseSpawnPosition(userId: number): Vector3
	return baseSpawnPosition(userId)
end

function World.teleport(player: Player, userId: number)
	local character = player.Character
	if not character then
		return
	end
	local pos = baseSpawnPosition(userId)
	character:PivotTo(CFrame.new(pos + Vector3.new(0, 3, 0)))
end

local function clearChildren(parent: Instance, prefix: string)
	for _, child in parent:GetChildren() do
		if string.sub(child.Name, 1, #prefix) == prefix then
			child:Destroy()
		end
	end
end

local function petSortKey(entry: any): number
	local def = Rarities.defs[entry.rarity]
	return (def and def.index or 0) * 10 + (if entry.mutation then 5 else 0)
end

local function buildBuildings(base: Folder, origin: Vector3, state: any)
	local positions: any = {
		feeder = Vector3.new(-30, 0, -36),
		mint = Vector3.new(0, 0, -38),
		shrine = Vector3.new(30, 0, -36),
		well = Vector3.new(-60, 0, -34),
	}
	for _, id in Extras.buildingsOrder do
		local level = Formula.buildingLevel(state, id)
		local offset = positions[id]
		if level > 0 and offset then
			local model = Instance.new('Model')
			model.Name = 'Building_' .. id
			model.Parent = base
			local p: Vector3 = origin + offset
			if id == 'feeder' then
				block('FeederBase', Vector3.new(5.6, 0.7, 5.6), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.35, 0)), model).CastShadow = true
				block('FeederTank', Vector3.new(2.8, 3.0 + level * 0.35, 2.8), Color3.fromRGB(255, 170, 80), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 2.2 + level * 0.17, 0)), model, true)
				block('FeederLid', Vector3.new(3.3, 0.55, 3.3), Color3.fromRGB(255, 196, 104), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.95 + level * 0.35, 0)), model, true)
				block('FeederBand', Vector3.new(3.0, 0.3, 3.0), DARKMETAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 1.5, 0)), model)
				block('FeederSpout', Vector3.new(0.9, 0.9, 1.6), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 1.7, 2.0)), model)
				block('FeederBowl', Vector3.new(4.2, 0.55, 2.4), STEEL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.82, 3.3)), model, true)
				block('FeederFood', Vector3.new(3.4, 0.22, 1.8), Color3.fromRGB(200, 146, 88), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 1.14, 3.3)), model)
			elseif id == 'mint' then
				block('MintBase', Vector3.new(5.8, 1.0, 5.8), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.5, 0)), model).CastShadow = true
				for _, side in { -1, 1 } do
					block('MintColumn', Vector3.new(1.0, 3.6 + level * 0.2, 1.2), Color3.fromRGB(76, 90, 126), Enum.Material.Metal, CFrame.new(p + Vector3.new(side * 1.9, 2.8 + level * 0.1, 0)), model, true)
				end
				block('MintPress', Vector3.new(4.8, 1.2 + level * 0.2, 2.4), Color3.fromRGB(86, 100, 138), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 4.8 + level * 0.2, 0)), model, true)
				block('MintPiston', Vector3.new(1.6, 1.3, 1.6), STEEL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.6, 0)), model)
				block('MintSlot', Vector3.new(1.6, 0.9, 2.8), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 2.0, 1.5)), model)
				local coin = block('MintCoin', Vector3.new(2.2, 0.4, 2.2), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 6.4 + level * 0.2, 0)), model)
				spin(coin, 1.8, 'y')
			elseif id == 'shrine' then
				skinPart(block('ShrineBase', Vector3.new(7.6, 0.8, 7.6), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.4, 0)), model, true), 'deck')
				block('ShrinePedestal', Vector3.new(4.2, 0.8, 4.2), BRICK, Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 1.2, 0)), model, true)
				block('ShrinePillar', Vector3.new(1.8, 3.0, 1.8), Color3.fromRGB(124, 114, 166), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.1, 0)), model, true)
				local orb = block('ShrineOrb', Vector3.new(1.9 + level * 0.12, 1.9 + level * 0.12, 1.9 + level * 0.12), Color3.fromRGB(150, 112, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 5.6, 0)), model)
				bob(orb, 0.3, 1.1)
				local light = Instance.new('PointLight')
				light.Color = Color3.fromRGB(150, 112, 255)
				light.Brightness = 1.3 + level * 0.1
				light.Range = 16
				light.Parent = orb
				for i = 0, 3 do
					local a = i * math.pi / 2 + 0.4
					block('ShrineStone', Vector3.new(0.8, 1.8, 0.8), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(math.cos(a) * 3.6, 1.3, math.sin(a) * 3.6)), model)
				end
			elseif id == 'well' then
				for i = 0, 7 do
					local a = (i / 8) * math.pi * 2
					block('WellStone', Vector3.new(1.3, 1.2, 1.0), if i % 2 == 0 then STONE else BRICK, Enum.Material.Slate, CFrame.new(p + Vector3.new(math.cos(a) * 2.0, 0.6, math.sin(a) * 2.0)) * CFrame.Angles(0, -a, 0), model, true)
				end
				block('WellWater', Vector3.new(2.8, 0.25, 2.8), Color3.fromRGB(80, 180, 255), Enum.Material.Glass, CFrame.new(p + Vector3.new(0, 1.05, 0)), model, false, 0.3)
				for _, side in { -1, 1 } do
					block('WellPost', Vector3.new(0.5, 4.2, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(side * 2.0, 3.2, 0)), model, true)
				end
				block('WellRoof', Vector3.new(5.4, 0.6, 3.4), Color3.fromRGB(180, 96, 84), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 5.6, 0)) * CFrame.Angles(0.18, 0, 0), model)
				block('WellBeam', Vector3.new(4.4, 0.35, 0.35), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 4.4, 0)), model)
				block('WellRope', Vector3.new(0.14, 1.8, 0.14), Color3.fromRGB(206, 190, 150), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.4, 0)), model)
				block('WellBucket', Vector3.new(0.9, 0.8, 0.9), WOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 2.3, 0)), model)
				local orb = block('WellGlow', Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(120, 220, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 6.5 + level * 0.05, 0)), model)
				bob(orb, 0.25, 1.3)
				local light = Instance.new('PointLight')
				light.Color = Color3.fromRGB(120, 220, 255)
				light.Brightness = 1.1 + level * 0.08
				light.Range = 14
				light.Parent = orb
			end
		end
	end
end

local function buildDecor(base: Folder, origin: Vector3, state: any)
	local slots = if state.decor then state.decor.slots else nil
	if not slots then
		return
	end
	for slot = 1, (ExtrasAny.decor.maxSlots or ExtrasAny.decor.slots) do
		local itemId = slots[slot]
		if type(itemId) == 'string' and itemId ~= '' then
			local offset: Vector3? = ExtrasAny.decor.slotPositions[slot]
			if offset then
				local model = Instance.new('Model')
				model.Name = 'Decor_' .. tostring(slot)
				model.Parent = base
				local saved = if state.decor and state.decor.pos then state.decor.pos[slot] else nil
				local moveX = if saved then tonumber(saved.x) or 0 else 0
				local moveZ = if saved then tonumber(saved.z) or 0 else 0
				local p = origin + offset + Vector3.new(moveX, 0, moveZ)
				if itemId == 'banner' then
					block('BannerPole', Vector3.new(0.5, 6.0, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-2.8, 3.0, 0)), model, true)
					block('BannerPole', Vector3.new(0.5, 6.0, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(2.8, 3.0, 0)), model, true)
					block('BannerBeam', Vector3.new(6.2, 0.4, 0.4), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 5.7, 0)), model)
					block('BannerCloth', Vector3.new(2.4, 1.6, 0.14), Color3.fromRGB(255, 150, 70), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-1.4, 4.5, 0)), model)
					block('BannerCloth', Vector3.new(2.4, 1.6, 0.14), Color3.fromRGB(255, 92, 200), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(1.4, 4.5, 0)), model)
				elseif itemId == 'fountain' then
					block('FountainBase', Vector3.new(8.8, 0.5, 8.8), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.25, 0)), model, true)
					block('FountainRim', Vector3.new(8.0, 1.0, 0.9), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.9, 3.6)), model, true)
					block('FountainRim', Vector3.new(8.0, 1.0, 0.9), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.9, -3.6)), model, true)
					block('FountainRim', Vector3.new(0.9, 1.0, 6.4), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(3.6, 0.9, 0)), model, true)
					block('FountainRim', Vector3.new(0.9, 1.0, 6.4), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(-3.6, 0.9, 0)), model, true)
					block('FountainWater', Vector3.new(6.4, 0.3, 6.4), Color3.fromRGB(64, 200, 255), Enum.Material.Glass, CFrame.new(p + Vector3.new(0, 0.95, 0)), model, false, 0.25)
					block('FountainSpire', Vector3.new(1.4, 3.0, 1.4), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 2.4, 0)), model, true)
					block('FountainBowl', Vector3.new(4.0, 0.5, 4.0), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 4.0, 0)), model)
					block('FountainBowlWater', Vector3.new(3.0, 0.24, 3.0), Color3.fromRGB(64, 224, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 4.32, 0)), model, false, 0.3)
					local orb = block('FountainOrb', Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(64, 224, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 5.2, 0)), model)
					bob(orb, 0.25, 1.4)
				elseif itemId == 'statue' then
					block('StatueBase', Vector3.new(4.8, 0.7, 4.8), STONE, Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.35, 0)), model, true)
					block('StatueBase', Vector3.new(3.8, 0.7, 3.8), STONE, Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 1.05, 0)), model, true)
					block('StatueBase', Vector3.new(2.8, 1.0, 2.8), STONE, Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 1.9, 0)), model, true)
					block('StatueBody', Vector3.new(1.8, 2.6, 1.4), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.7, 0)), model, true)
					block('StatueHead', Vector3.new(1.4, 1.4, 1.4), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 5.7, 0)), model, true)
					block('StatueArm', Vector3.new(0.6, 2.0, 0.6), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(-1.4, 3.9, 0)), model)
					block('StatueArm', Vector3.new(0.6, 2.0, 0.6), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(1.4, 3.9, 0)), model)
				elseif itemId == 'playground' then
					block('PlayDeck', Vector3.new(4.4, 0.4, 4.4), Color3.fromRGB(255, 150, 70), Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 2.8, 0)), model, true)
					for _, off in { Vector3.new(-1.8, 0, -1.8), Vector3.new(1.8, 0, -1.8), Vector3.new(-1.8, 0, 1.8), Vector3.new(1.8, 0, 1.8) } do
						block('PlayLeg', Vector3.new(0.45, 2.8, 0.45), WOOD, Enum.Material.Wood, CFrame.new(p + off + Vector3.new(0, 1.4, 0)), model, true)
					end
					block('PlaySlide', Vector3.new(1.6, 0.3, 6.0), Color3.fromRGB(255, 92, 200), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 1.4, 5.0)) * CFrame.Angles(math.rad(26), 0, 0), model)
					block('PlayLadder', Vector3.new(0.4, 2.6, 0.4), Color3.fromRGB(255, 208, 70), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-2.2, 1.4, -2.2)) * CFrame.Angles(math.rad(-18), 0, 0), model)
					block('PlayRoof', Vector3.new(4.8, 0.3, 4.8), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 5.0, 0)), model)
				elseif itemId == 'arch' then
					block('ArchNeonPost', Vector3.new(0.9, 7.0, 0.9), Color3.fromRGB(255, 92, 200), Enum.Material.Neon, CFrame.new(p + Vector3.new(-3.2, 3.5, 0)), model, true)
					block('ArchNeonPost', Vector3.new(0.9, 7.0, 0.9), Color3.fromRGB(64, 224, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(3.2, 3.5, 0)), model, true)
					block('ArchNeonBeam', Vector3.new(8.0, 0.8, 0.8), Color3.fromRGB(150, 112, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 7.2, 0)), model)
					block('ArchStar', Vector3.new(1.3, 1.3, 1.3), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 8.2, 0)), model)
				elseif itemId == 'carousel' then
					block('CarouselBase', Vector3.new(7.2, 0.7, 7.2), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.35, 0)) * CFrame.Angles(0, math.rad(45), 0), model, true)
					block('CarouselDeck', Vector3.new(6.4, 0.4, 6.4), BRICK, Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.9, 0)), model, true)
					block('CarouselPole', Vector3.new(1.2, 5.4, 1.2), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.6, 0)), model, true)
					block('CarouselTop', Vector3.new(8.4, 0.5, 8.4), Color3.fromRGB(255, 92, 200), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 6.4, 0)) * CFrame.Angles(0, math.rad(45), 0), model)
					block('CarouselTop', Vector3.new(5.8, 0.45, 5.8), Color3.fromRGB(150, 112, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 6.85, 0)) * CFrame.Angles(0, math.rad(45), 0), model)
					for i = 0, 3 do
						local a = (i / 4) * math.pi * 2
						block('CarouselSeat', Vector3.new(1.5, 1.2, 1.2), Color3.fromRGB(64, 224, 255), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(math.cos(a) * 2.7, 2.2, math.sin(a) * 2.7)) * CFrame.Angles(0, a, 0), model).CastShadow = true
						block('CarouselRod', Vector3.new(0.24, 2.6, 0.24), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(math.cos(a) * 2.7, 4.0, math.sin(a) * 2.7)), model)
					end
				elseif itemId == 'windmill' then
					block('WindmillBase', Vector3.new(4.4, 0.6, 4.4), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.3, 0)), model, true)
					block('WindmillTower', Vector3.new(2.8, 5.6, 2.8), Color3.fromRGB(236, 230, 216), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.4, 0)), model, true)
					block('WindmillBand', Vector3.new(3.1, 0.4, 3.1), Color3.fromRGB(180, 96, 84), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 5.2, 0)), model)
					local rotor = Instance.new('Model')
					rotor.Name = 'DecorWindmillRotor'
					rotor.Parent = model
					local hubPart = block('MillHub', Vector3.new(1.2, 1.2, 1.0), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(0, 0, 0), rotor)
					for i = 0, 3 do
						local a = i * math.pi / 2
						block('WindmillBlade', Vector3.new(1.1, 4.6, 0.3), Color3.fromRGB(255, 246, 230), Enum.Material.SmoothPlastic, CFrame.new(math.cos(a) * 2.2, math.sin(a) * 2.2, 0) * CFrame.Angles(0, 0, a - math.pi / 2), rotor)
					end
					rotor.PrimaryPart = hubPart
					rotor:PivotTo(CFrame.new(p + Vector3.new(0, 5.4, -1.85)))
					spin(rotor, 1.4, 'z')
				elseif itemId == 'beacon' then
					block('BeaconBase', Vector3.new(2.6, 0.8, 2.6), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.4, 0)), model, true)
					block('BeaconTower', Vector3.new(1.2, 5.4, 1.2), Color3.fromRGB(180, 190, 220), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.4, 0)), model, true)
					local beaconTop = block('BeaconLamp', Vector3.new(1.6, 1.6, 1.6), Color3.fromRGB(120, 226, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 6.9, 0)), model)
					beaconTop.Transparency = 0.15
					bob(beaconTop, 0.25, 1.5)
					local light = Instance.new('PointLight')
					light.Color = Color3.fromRGB(120, 226, 255)
					light.Brightness = 1.6
					light.Range = 22
					light.Parent = beaconTop
				elseif itemId == 'gazebo' then
					block('GazeboDeck', Vector3.new(7.4, 0.6, 7.4), Color3.fromRGB(240, 244, 252), Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.6, 0)), model, true)
					for _, off in { Vector3.new(-3.1, 0, -3.1), Vector3.new(3.1, 0, -3.1), Vector3.new(-3.1, 0, 3.1), Vector3.new(3.1, 0, 3.1) } do
						block('GazeboPost', Vector3.new(0.6, 4.8, 0.6), Color3.fromRGB(226, 214, 196), Enum.Material.Marble, CFrame.new(p + off + Vector3.new(0, 3.2, 0)), model, true)
					end
					block('GazeboRoof', Vector3.new(8.6, 0.6, 8.6), Color3.fromRGB(255, 92, 200), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 6.0, 0)) * CFrame.Angles(0, math.rad(45), 0), model)
					block('GazeboRoof', Vector3.new(5.4, 0.55, 5.4), Color3.fromRGB(255, 208, 92), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 6.6, 0)) * CFrame.Angles(0, math.rad(45), 0), model)
					block('GazeboSeat', Vector3.new(4.4, 0.4, 1.2), LIGHTWOOD, Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 1.5, 2.4)), model, true)
					local glow = block('GazeboGlow', Vector3.new(1.0, 1.0, 1.0), Color3.fromRGB(255, 214, 128), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 5.2, 0)), model)
					bob(glow, 0.2, 1.3)
				elseif itemId == 'topiary' then
					block('TopiaryPot', Vector3.new(2.0, 1.2, 2.0), Color3.fromRGB(206, 170, 126), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.6, 0)), model, true)
					block('TopiaryStem', Vector3.new(0.5, 1.2, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 1.8, 0)), model)
					block('TopiaryHead', Vector3.new(2.4, 2.2, 2.4), LEAF, Enum.Material.Grass, CFrame.new(p + Vector3.new(0, 3.5, 0)), model, true)
					for _, off in { Vector3.new(-0.85, 0, -1.2), Vector3.new(0.85, 0, -1.2) } do
						block('TopiaryEar', Vector3.new(0.6, 0.85, 0.4), LEAF_DARK, Enum.Material.Grass, CFrame.new(p + off + Vector3.new(0, 4.5, 0)), model)
					end
					block('TopiaryNose', Vector3.new(0.45, 0.32, 0.2), Color3.fromRGB(255, 150, 176), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 3.3, -1.25)), model)
				elseif itemId == 'kite' then
					local kite = Instance.new('Model')
					kite.Name = 'DecorKite'
					kite.Parent = model
					local body = block('KiteBody', Vector3.new(2.1, 2.1, 0.25), Color3.fromRGB(255, 92, 200), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 7.6, 0)) * CFrame.Angles(0, 0, math.rad(45)), kite)
					block('KiteStripe', Vector3.new(1.3, 1.3, 0.3), Color3.fromRGB(64, 224, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 7.6, 0)) * CFrame.Angles(0, 0, math.rad(45)), kite)
					block('KiteTail', Vector3.new(0.14, 2.6, 0.14), Color3.fromRGB(255, 208, 92), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 5.6, 0)), kite)
					block('KiteString', Vector3.new(0.08, 6.4, 0.08), Color3.fromRGB(90, 98, 116), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 2.8, 0)), kite)
					kite.PrimaryPart = body
					bob(kite, 0.45, 1.2)
					block('KitePost', Vector3.new(0.4, 1.4, 0.4), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 0.7, 0)), model, true)
				end
				local rot = if saved then tonumber(saved.rot) or 0 else 0
				if rot ~= 0 then
					local old = model:GetPivot()
					model:PivotTo(CFrame.new(p) * CFrame.Angles(0, rot, 0) * CFrame.new(-p) * old)
				end
			end
		end
	end
end

local function buildDeck(base: Folder, origin: Vector3, skin: Skin)
	local model = Instance.new('Model')
	model.Name = 'Deck_1'
	model.Parent = base
	local p = origin + Vector3.new(56, 8, -24)
	local platform = skinPart(block('DeckFloor', Vector3.new(22, 0.8, 18), WOOD, Enum.Material.WoodPlanks, CFrame.new(p), model, true), 'deck')
	platform.CastShadow = true
	skinPart(block('DeckEdge', Vector3.new(22.4, 0.2, 18.4), skin.accent, Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 0.45, 0)), model), 'accent').Transparency = 0.35
	for _, ox in { -10, 10 } do
		block('DeckPost', Vector3.new(0.7, 8, 0.7), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(ox, -4.4, 0)), model, true)
	end
	for _, oz in { -8, 8 } do
		block('DeckPost', Vector3.new(0.7, 8, 0.7), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, -4.4, oz)), model, true)
	end
	railing(p + Vector3.new(-10.4, 0.4, -8.4), p + Vector3.new(10.4, 0.4, -8.4), model, DARKWOOD, 2.2)
	railing(p + Vector3.new(-10.4, 0.4, 8.4), p + Vector3.new(10.4, 0.4, 8.4), model, DARKWOOD, 2.2)
	railing(p + Vector3.new(10.4, 0.4, -8.4), p + Vector3.new(10.4, 0.4, 8.4), model, DARKWOOD, 2.2)
	railing(p + Vector3.new(-10.4, 0.4, -8.4), p + Vector3.new(-10.4, 0.4, 8.4), model, DARKWOOD, 2.2)
	addLamp(p, Vector3.new(-8, 0.4, -6), skin.accent, model)
	block('DeckBeacon', Vector3.new(1.6, 1.6, 1.6), skin.accent, Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 2.6, 0)), model)
end

local function normaliseImageId(image: string): string
	if image == '' then
		return ''
	end
	if string.sub(image, 1, 13) == 'rbxassetid://' or string.sub(image, 1, 9) == 'rbxasset://' then
		return image
	end
	return 'rbxassetid://' .. image
end

local function buildCoverPhoto(base: Folder, origin: Vector3, state: any)
	clearChildren(base, 'CoverPhoto_')
	local cover = state.flags and state.flags.cover
	if type(cover) ~= 'table' then
		return
	end
	local model = Instance.new('Model')
	model.Name = 'CoverPhoto_1'
	model.Parent = base
	local pos = origin + Vector3.new(8, 8.6, 36)
	block('CoverPhotoPole', Vector3.new(0.5, 6.4, 0.5), METAL, Enum.Material.Metal, CFrame.new(pos + Vector3.new(-3.4, -3.4, 0)), model, true)
	block('CoverPhotoPole', Vector3.new(0.5, 6.4, 0.5), METAL, Enum.Material.Metal, CFrame.new(pos + Vector3.new(3.4, -3.4, 0)), model, true)
	local frame = block('CoverPhotoFrame', Vector3.new(7.4, 4.6, 0.5), Color3.fromRGB(255, 246, 240), Enum.Material.SmoothPlastic, CFrame.new(pos), model, false)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local surface = Instance.new('SurfaceGui')
		surface.Face = face
		surface.CanvasSize = Vector2.new(360, 220)
		surface.LightInfluence = 0
		surface.Parent = frame
		local imageId = normaliseImageId(tostring(cover.image or ''))
		if imageId ~= '' then
			local img = Instance.new('ImageLabel')
			img.Size = UDim2.fromScale(1, 0.86)
			img.Position = UDim2.fromScale(0, 0)
			img.Image = imageId
			img.ScaleType = Enum.ScaleType.Crop
			img.BackgroundColor3 = Color3.fromRGB(40, 48, 100)
			img.BorderSizePixel = 0
			img.Parent = surface
		else
			local placeholder = Instance.new('TextLabel')
			placeholder.Size = UDim2.fromScale(1, 0.86)
			placeholder.BackgroundColor3 = Color3.fromRGB(44, 58, 132)
			placeholder.BorderSizePixel = 0
			placeholder.Text = 'PHOTO\n' .. string.upper(tostring(cover.filter or 'None')) .. ' FILTER'
			placeholder.TextColor3 = Color3.fromRGB(255, 240, 250)
			placeholder.Font = Enum.Font.FredokaOne
			placeholder.TextScaled = true
			placeholder.Parent = surface
		end
		local caption = Instance.new('TextLabel')
		caption.Size = UDim2.fromScale(1, 0.14)
		caption.Position = UDim2.fromScale(0, 0.86)
		caption.BackgroundColor3 = Color3.fromRGB(255, 112, 196)
		caption.BorderSizePixel = 0
		caption.Text = 'COVER PHOTO - ' .. string.upper(tostring(cover.filter or 'None'))
		caption.TextColor3 = Color3.fromRGB(255, 255, 255)
		caption.Font = Enum.Font.FredokaOne
		caption.TextScaled = true
		caption.Parent = surface
	end
end

function World.updateBase(userId: number, state: any, skipPets: boolean?)
	local base = getBase(userId)
	if not base then
		return
	end
	local origin = originOf(base)
	local skinName = Formula.skin(state)
	local skin = skins[skinName] or skins.Day

	for _, desc in base:GetDescendants() do
		if desc:IsA('BasePart') then
			local role = desc:GetAttribute('Skin')
			if role == 'grass' then
				desc.Color = skin.grass
			elseif role == 'cliff' then
				desc.Color = skin.cliff
			elseif role == 'deck' then
				desc.Color = skin.deck
			elseif role == 'rail' then
				desc.Color = skin.rail
			elseif role == 'accent' then
				desc.Color = skin.accent
			end
		end
	end

	local launcher = base:FindFirstChild('Launcher')
	local tier = Launchers.tiers[state.launcher.tier] or Launchers.tiers[1]
	if launcher then
		for _, desc in launcher:GetDescendants() do
			if desc:IsA('BasePart') then
				local role = desc:GetAttribute('TierPart')
				if role == 'base' then
					desc.Color = tier.color
				elseif role == 'dome' then
					desc.Color = tier.color:Lerp(Color3.new(1, 1, 1), 0.65)
				elseif role == 'core' or role == 'door' or role == 'crown' then
					desc.Color = tier.accent
				end
			end
		end
		local dome = launcher:FindFirstChild('Dome')
		local light = dome and dome:FindFirstChild('Light')
		if light and light:IsA('PointLight') then
			light.Color = tier.accent
		end
		local crown = launcher:FindFirstChild('Crown')
		if crown and crown:IsA('BasePart') then
			local stage = math.floor(Formula.launcherLevel(state.launcher) / 5)
			crown.Transparency = if stage >= 1 then 0.15 else 1
		end
		launcher:SetAttribute('Tier', state.launcher.tier)
		launcher:SetAttribute('Stage', math.floor(Formula.launcherLevel(state.launcher) / 5))
	end

	local padsFolder = base:FindFirstChild('Pads')
	local padParts: { [number]: any } = {}
	for _, part in state.parts do
		padParts[part.pad] = part
	end
	if padsFolder then
		for pad = 1, WorldCfg.padCount do
			local padPart = padsFolder:FindFirstChild('Pad' .. pad)
			if padPart and padPart:IsA('BasePart') then
				local placed = padParts[pad]
				local def = placed and Parts.byId[placed.id]
				padPart.Color = if def then def.color else skin.accent
				padPart.Transparency = if placed then 0.05 else 0.55
			end
		end
	end

	local sigParts: { string } = {}
	for pad = 1, WorldCfg.padCount do
		local placed = padParts[pad]
		if placed then
			sigParts[#sigParts + 1] = tostring(pad) .. ':' .. tostring(placed.id) .. ':' .. tostring(placed.level) .. ':' .. tostring(placed.buildX or '') .. ':' .. tostring(placed.buildZ or '') .. ':' .. tostring(placed.buildRot or '')
		end
	end
	local partsSig = table.concat(sigParts, '|')
	if base:GetAttribute('PartsSig') ~= partsSig then
		base:SetAttribute('PartsSig', partsSig)
		clearChildren(base, 'PadPart_')
		for pad, placed in padParts do
			if Parts.byId[placed.id] then
				local model = PartFactory.build(placed.id)
				model.Name = 'PadPart_' .. pad
				model:SetAttribute('Pad', pad)
				model:SetAttribute('Level', placed.level)
				if type(placed.buildX) == 'number' and type(placed.buildZ) == 'number' then
					model:PivotTo(CFrame.new(origin + Vector3.new(placed.buildX, 0.06, placed.buildZ)) * CFrame.Angles(0, tonumber(placed.buildRot) or 0, 0))
				else
					model:PivotTo(CFrame.new(origin + WorldCfg.padPos(pad)))
				end
				model.Parent = base
				CollectionService:AddTag(model, 'IdlePart')
			end
		end
	end

	local extrasSigParts: { string } = {}
	for _, id in Extras.buildingsOrder do
		extrasSigParts[#extrasSigParts + 1] = id .. ':' .. tostring(Formula.buildingLevel(state, id))
	end
	for slot = 1, (ExtrasAny.decor.maxSlots or ExtrasAny.decor.slots) do
		local slots = if state.decor then state.decor.slots else nil
		local posTable = if state.decor and state.decor.pos then state.decor.pos[slot] else nil
		local posText = if posTable then tostring(posTable.x) .. ',' .. tostring(posTable.z) .. ',' .. tostring(posTable.rot) else ''
		extrasSigParts[#extrasSigParts + 1] = 's' .. tostring(slot) .. ':' .. tostring(if slots then slots[slot] or '' else '') .. '@' .. posText
	end
	local extrasSig = table.concat(extrasSigParts, '|') .. '|deck:' .. tostring(state.deck or 0) .. '|base:' .. tostring(Formula.baseLevel(state))
	if base:GetAttribute('ExtrasSig') ~= extrasSig then
		base:SetAttribute('ExtrasSig', extrasSig)
		clearChildren(base, 'Building_')
		clearChildren(base, 'Decor_')
		clearChildren(base, 'Deck_')
		buildBuildings(base, origin, state)
		buildDecor(base, origin, state)
		if (state.deck or 0) > 0 then
			buildDeck(base, origin, skin)
		end
	end
	local tierLevel = Formula.baseLevel(state)
	local tierSig = tostring(tierLevel)
	if base:GetAttribute('BaseLevelSig') ~= tierSig then
		base:SetAttribute('BaseLevelSig', tierSig)
		clearChildren(base, 'BaseTier_')
		clearChildren(base, 'BaseLevelSign_')
		buildBaseTiers(base, origin, skin, tierLevel)
		local badge = Instance.new('Model')
		badge.Name = 'BaseLevelSign_1'
		badge.Parent = base
		signBoard(badge, origin + Vector3.new(-8, 10.85, 36), Vector3.new(5.6, 1.3, 0.35), 0, 'BASE LV ' .. tostring(tierLevel), Formula.baseTitle(state), skin.accent)
	end
	local cover = if state.flags then state.flags.cover else nil
	local coverSig = if type(cover) == 'table' then tostring(cover.at or 0) .. ':' .. tostring(cover.image or '') .. ':' .. tostring(cover.filter or '') else ''
	if base:GetAttribute('CoverSig') ~= coverSig then
		base:SetAttribute('CoverSig', coverSig)
		buildCoverPhoto(base, origin, state)
	end

	if skipPets then
		return
	end

	local sorted = table.clone(state.pets)
	table.sort(sorted, function(a, b)
		return petSortKey(a) > petSortKey(b)
	end)

	local pen = base:FindFirstChild('Pen')
	local penPets = pen and pen:FindFirstChild('PenPets')
	local shown = math.min(#sorted, 30)
	local penSigParts: { string } = {}
	for i = 1, shown do
		local entry = sorted[i]
		penSigParts[i] = tostring(entry.petId) .. ':' .. tostring(entry.mutation) .. ':' .. tostring(entry.grow or 0) .. ':' .. tostring(entry.hat or '') .. ':' .. tostring(entry.trait or '') .. ':' .. tostring(entry.evo or 0)
	end
	local penSig = table.concat(penSigParts, ',')
	if penPets and base:GetAttribute('PenSig') ~= penSig then
		base:SetAttribute('PenSig', penSig)
		for _, child in penPets:GetChildren() do
			child:Destroy()
		end
		for i = 1, shown do
			local entry = sorted[i]
			local scale = 1 + Extras.grow.sizePerLevel * (entry.grow or 0)
			local ok, model = pcall(PetFactory.build, entry.petId, entry.mutation, scale, entry.hat, entry.evo or 0)
			if ok and model then
				local col = (i - 1) % 10
				local row = math.floor((i - 1) / 10)
				local pos = origin + Vector3.new(WorldCfg.penCenter.X - 14.4 + col * 3.2, 0.45, WorldCfg.penCenter.Z - 3.6 + row * 3.6)
				model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, (i * 0.7) % (math.pi * 2), 0))
				model:SetAttribute('BaseUserId', userId)
				model:SetAttribute('Phase', i * 0.37)
				model:SetAttribute('PenCenterX', origin.X + WorldCfg.penCenter.X)
				model:SetAttribute('PenCenterZ', origin.Z + WorldCfg.penCenter.Z)
				model:SetAttribute('PenRadius', WorldCfg.penSize / 2 - 2.8)
				model.Parent = penPets
				CollectionService:AddTag(model, 'PenPet')
			end
		end
	end

	local showSigParts: { string } = {}
	local showCount = math.min(3, #sorted)
	for i = 1, showCount do
		local entry = sorted[i]
		showSigParts[i] = tostring(entry.petId) .. ':' .. tostring(entry.mutation) .. ':' .. tostring(entry.grow or 0) .. ':' .. tostring(entry.hat or '') .. ':' .. tostring(entry.trait or '') .. ':' .. tostring(entry.evo or 0)
	end
	local showSig = table.concat(showSigParts, ',')
	if base:GetAttribute('ShowSig') ~= showSig then
		base:SetAttribute('ShowSig', showSig)
		clearChildren(base, 'ShowPet_')
		for i = 1, showCount do
			local entry = sorted[i]
			local scale = 1 + Extras.grow.sizePerLevel * (entry.grow or 0)
			local ok, model = pcall(PetFactory.build, entry.petId, entry.mutation, scale, entry.hat, entry.evo or 0)
			if ok and model then
				local offset = WorldCfg.pedestalPositions[i]
				model.Name = 'ShowPet_' .. i
				model:PivotTo(CFrame.new(origin + offset + Vector3.new(0, 1.82, 0)))
				model:SetAttribute('BaseUserId', userId)
				model:SetAttribute('Phase', i * 1.1)
				model.Parent = base
				CollectionService:AddTag(model, 'ShowPet')
			end
		end
	end
end

function World.updateGuild(userId: number, guild: any?)
	local base = getBase(userId)
	if not base then
		return
	end
	local origin = originOf(base)
	local sig = if guild then tostring(guild.name or '') .. ':' .. tostring(guild.bank or 0) else ''
	if base:GetAttribute('GuildSig') == sig then
		return
	end
	base:SetAttribute('GuildSig', sig)
	clearChildren(base, 'GuildStone_')
	if not guild then
		return
	end
	local model = Instance.new('Model')
	model.Name = 'GuildStone_1'
	model.Parent = base
	local p = origin + Vector3.new(-30, 0, 24)
	skinPart(block('GuildBase', Vector3.new(8.0, 0.7, 8.0), STONE, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 0.35, 0)), model, true), 'deck')
	block('GuildStep', Vector3.new(6.2, 0.7, 6.2), BRICK, Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 1.05, 0)), model, true)
	block('GuildPillar', Vector3.new(1.8, 4.0, 1.8), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.4, 0)), model, true)
	local board = block('GuildBoard', Vector3.new(7.0, 2.8, 0.4), Color3.fromRGB(30, 40, 68), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 7.0, 0)), model)
	local bank = tonumber(guild.bank) or 0
	local level = math.clamp(math.floor(bank / Extras.guild.bankPerLevel), 0, Extras.guild.maxLevel)
	label3D(board, string.upper(string.sub(tostring(guild.name or 'GUILD'), 1, 16)), 'Lv ' .. tostring(level) .. '  |  +' .. tostring(math.floor(level * Extras.guild.luckPerLevel * 100 + 0.5)) .. '% luck', Color3.fromRGB(150, 112, 255), Enum.NormalId.Front)
	label3D(board, string.upper(string.sub(tostring(guild.name or 'GUILD'), 1, 16)), 'Lv ' .. tostring(level) .. '  |  +' .. tostring(math.floor(level * Extras.guild.luckPerLevel * 100 + 0.5)) .. '% luck', Color3.fromRGB(150, 112, 255), Enum.NormalId.Back)
	local orb = block('GuildOrb', Vector3.new(1.6, 1.6, 1.6), Color3.fromRGB(150, 112, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 9.2, 0)), model)
	bob(orb, 0.3, 1.2)
end

return World
