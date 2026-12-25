--!strict

local Lighting = game:GetService('Lighting')
local Workspace = game:GetService('Workspace')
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
		grass = Color3.fromRGB(118, 200, 132),
		cliff = Color3.fromRGB(150, 118, 92),
		deck = Color3.fromRGB(232, 238, 248),
		rail = Color3.fromRGB(66, 86, 120),
		accent = Color3.fromRGB(54, 176, 255),
	},
	Sunset = {
		grass = Color3.fromRGB(255, 176, 140),
		cliff = Color3.fromRGB(176, 110, 104),
		deck = Color3.fromRGB(255, 238, 224),
		rail = Color3.fromRGB(140, 84, 96),
		accent = Color3.fromRGB(255, 138, 61),
	},
	Neon = {
		grass = Color3.fromRGB(58, 44, 120),
		cliff = Color3.fromRGB(44, 34, 92),
		deck = Color3.fromRGB(88, 80, 150),
		rail = Color3.fromRGB(110, 84, 180),
		accent = Color3.fromRGB(255, 79, 216),
	},
	Aurora = {
		grass = Color3.fromRGB(92, 204, 190),
		cliff = Color3.fromRGB(96, 140, 150),
		deck = Color3.fromRGB(224, 255, 244),
		rail = Color3.fromRGB(70, 150, 148),
		accent = Color3.fromRGB(140, 255, 220),
	},
	Gold = {
		grass = Color3.fromRGB(214, 188, 112),
		cliff = Color3.fromRGB(150, 116, 64),
		deck = Color3.fromRGB(255, 246, 218),
		rail = Color3.fromRGB(196, 158, 84),
		accent = Color3.fromRGB(255, 215, 120),
	},
}

local WOOD = Color3.fromRGB(152, 110, 74)
local METAL = Color3.fromRGB(60, 72, 96)
local STONE = Color3.fromRGB(148, 158, 176)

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
	local p = newPart(name, Enum.PartType.Block, size, color, material, cf, parent)
	if collide then
		p.CanCollide = true
	end
	if transparency then
		p.Transparency = transparency
	end
	if not collide then
		p.CastShadow = false
	end
	return p
end

local function flatDisc(name: string, diameter: number, thickness: number, color: Color3, material: Enum.Material, pos: Vector3, parent: Instance, collide: boolean?): Part
	local p = newPart(name, Enum.PartType.Cylinder, Vector3.new(thickness, diameter, diameter), color, material, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), parent)
	if collide then
		p.CanCollide = true
	else
		p.CastShadow = false
	end
	return p
end

local function sphere(name: string, diameter: number, color: Color3, material: Enum.Material, pos: Vector3, parent: Instance, transparency: number?): Part
	local p = newPart(name, Enum.PartType.Ball, Vector3.new(diameter, diameter, diameter), color, material, CFrame.new(pos), parent)
	p.CastShadow = false
	if transparency then
		p.Transparency = transparency
	end
	return p
end

local function uprightCyl(name: string, diameter: number, height: number, color: Color3, material: Enum.Material, pos: Vector3, parent: Instance, collide: boolean?): Part
	local p = newPart(name, Enum.PartType.Cylinder, Vector3.new(height, diameter, diameter), color, material, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)), parent)
	if collide then
		p.CanCollide = true
	else
		p.CastShadow = false
	end
	return p
end

local function faceDisc(name: string, diameter: number, thickness: number, color: Color3, material: Enum.Material, pos: Vector3, parent: Instance): Part
	local p = newPart(name, Enum.PartType.Cylinder, Vector3.new(thickness, diameter, diameter), color, material, CFrame.new(pos) * CFrame.Angles(0, math.rad(90), 0), parent)
	p.CastShadow = false
	return p
end

local function skinPart(p: Part, role: string): Part
	p:SetAttribute('Skin', role)
	return p
end

local function label3D(board: BasePart, title: string, subtitle: string, accent: Color3)
	local surface = Instance.new('SurfaceGui')
	surface.Name = 'Sign'
	surface.Face = Enum.NormalId.Front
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

local function addTree(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local basePos = origin + pos
	uprightCyl('Trunk', 2.0 * scale, 6.4 * scale, Color3.fromRGB(122, 86, 58), Enum.Material.Wood, basePos + Vector3.new(0, 3.2 * scale, 0), parent)
	sphere('Leaves', 9 * scale, Color3.fromRGB(72, 168, 96), Enum.Material.Grass, basePos + Vector3.new(0, 8.6 * scale, 0), parent)
	sphere('Leaves', 6.4 * scale, Color3.fromRGB(94, 190, 108), Enum.Material.Grass, basePos + Vector3.new(2.2 * scale, 6.8 * scale, 1.4 * scale), parent)
	sphere('Leaves', 5.8 * scale, Color3.fromRGB(58, 146, 88), Enum.Material.Grass, basePos + Vector3.new(-2.4 * scale, 7.2 * scale, -1.2 * scale), parent)
end

local function addBush(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local basePos = origin + pos
	sphere('Bush', 3.4 * scale, Color3.fromRGB(64, 156, 92), Enum.Material.Grass, basePos + Vector3.new(0, 1.2 * scale, 0), parent)
	sphere('Bush', 2.4 * scale, Color3.fromRGB(84, 176, 104), Enum.Material.Grass, basePos + Vector3.new(1.4 * scale, 0.9 * scale, 0.6 * scale), parent)
end

local function addRock(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	sphere('Rock', 3.0 * scale, STONE, Enum.Material.Slate, origin + pos + Vector3.new(0, 1.0 * scale, 0), parent)
end

local function addFlower(origin: Vector3, pos: Vector3, color: Color3, parent: Instance)
	local basePos = origin + pos
	uprightCyl('Stem', 0.22, 1.2, Color3.fromRGB(72, 150, 92), Enum.Material.Grass, basePos + Vector3.new(0, 0.6, 0), parent)
	sphere('Petal', 0.9, color, Enum.Material.SmoothPlastic, basePos + Vector3.new(0, 1.35, 0), parent)
end

local function addLamp(origin: Vector3, pos: Vector3, accent: Color3, parent: Instance)
	local basePos = origin + pos
	uprightCyl('LampPost', 0.5, 6, METAL, Enum.Material.Metal, basePos + Vector3.new(0, 3, 0), parent)
	local bulb = sphere('LampBulb', 1.5, accent, Enum.Material.Neon, basePos + Vector3.new(0, 6.3, 0), parent)
	local light = Instance.new('PointLight')
	light.Name = 'LampLight'
	light.Color = accent
	light.Brightness = 1.1
	light.Range = 18
	light.Parent = bulb
	light:SetAttribute('FlickerBase', 1.1)
	CollectionService:AddTag(light, 'FlickerLight')
	flatDisc('LampCap', 2.6, 0.4, METAL, Enum.Material.Metal, basePos + Vector3.new(0, 7.2, 0), parent)
end

local function fenceRun(origin: Vector3, a: Vector2, b: Vector2, parent: Instance, posts: number)
	local length = (b - a).Magnitude
	if length < 1 then
		return
	end
	local dir = (b - a).Unit
	for i = 0, posts do
		local p = a + dir * (length * i / posts)
		uprightCyl('FencePost', 0.55, 2.3, WOOD, Enum.Material.Wood, origin + Vector3.new(p.X, 1.15, p.Y), parent)
	end
	for _, y in { 0.95, 1.7 } do
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(origin + Vector3.new(mid.X, y, mid.Y), origin + Vector3.new(b.X, y, b.Y))
		block('FenceRail', Vector3.new(0.28, 0.28, length), WOOD, Enum.Material.Wood, cf, parent)
	end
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

	Lighting.ClockTime = 17.3
	Lighting.Brightness = 2.5
	Lighting.Ambient = Color3.fromRGB(92, 88, 116)
	Lighting.OutdoorAmbient = Color3.fromRGB(164, 148, 170)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ExposureCompensation = 0.18
	Lighting.GeographicLatitude = 24

	local atmosphere: any = Lighting:FindFirstChildOfClass('Atmosphere')
	if not atmosphere then
		atmosphere = Instance.new('Atmosphere')
	end
	atmosphere.Density = 0.24
	atmosphere.Offset = 0.3
	atmosphere.Color = Color3.fromRGB(255, 216, 190)
	atmosphere.Decay = Color3.fromRGB(255, 152, 122)
	atmosphere.Glare = 0.55
	atmosphere.Haze = 0.5
	atmosphere.Parent = Lighting

	local bloom: any = Lighting:FindFirstChildOfClass('BloomEffect')
	if not bloom then
		bloom = Instance.new('BloomEffect')
	end
	bloom.Intensity = 0.42
	bloom.Size = 22
	bloom.Threshold = 1.05
	bloom.Parent = Lighting

	local rays: any = Lighting:FindFirstChildOfClass('SunRaysEffect')
	if not rays then
		rays = Instance.new('SunRaysEffect')
	end
	rays.Intensity = 0.12
	rays.Spread = 0.7
	rays.Parent = Lighting

	local cc: any = Lighting:FindFirstChild('SkyTint')
	if not cc or not cc:IsA('ColorCorrectionEffect') then
		cc = Instance.new('ColorCorrectionEffect')
		cc.Name = 'SkyTint'
		cc.Parent = Lighting
	end
	cc.Brightness = 0.03
	cc.Contrast = 0.09
	cc.Saturation = 0.18
	cc.TintColor = Color3.fromRGB(255, 244, 236)
end

function World.getBase(userId: number): Folder?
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

function World.createBase(slot: number, userId: number): Folder
	local origin = WorldCfg.baseOrigin(slot)
	local bases = Workspace:WaitForChild('Bases')
	local skin = skins.Day
	local tierDef = Launchers.tiers[1]

	local base = Instance.new('Folder')
	base.Name = 'Base_' .. tostring(userId)
	base:SetAttribute('Owner', userId)
	base:SetAttribute('Slot', slot)

	local originPart = newPart('Origin', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin), base)
	originPart.Transparency = 1

	local island = skinPart(flatDisc('Island', WorldCfg.islandSize, 4, skin.grass, Enum.Material.Grass, origin + Vector3.new(0, -2, 0), base, true), 'grass')
	island.CastShadow = true
	skinPart(flatDisc('IslandRim', WorldCfg.islandSize - 2, 5, skin.cliff, Enum.Material.Slate, origin + Vector3.new(0, -5.8, 0), base), 'cliff').CastShadow = true
	skinPart(sphere('IslandRock', 96, skin.cliff, Enum.Material.Slate, origin + Vector3.new(0, -42, 0), base), 'cliff')
	skinPart(sphere('IslandRock', 38, skin.cliff, Enum.Material.Slate, origin + Vector3.new(36, -54, -20), base), 'cliff')
	skinPart(sphere('IslandRock', 30, skin.cliff, Enum.Material.Slate, origin + Vector3.new(-40, -50, 22), base), 'cliff')

	for i = 1, 4 do
		local angle = (i / 4) * math.pi * 2 + 0.6
		sphere('Cloud', 26, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, origin + Vector3.new(math.cos(angle) * 102, -14 + (i % 2) * 7, math.sin(angle) * 102), base, 0.45)
	end

	local plaza = skinPart(block('Plaza', Vector3.new(104, 0.5, 28), skin.deck, Enum.Material.Concrete, CFrame.new(origin + Vector3.new(-1, 0.25, 0)), base, true), 'deck')
	plaza.CastShadow = true
	for _, z in { -14, 14 } do
		local trim = skinPart(block('PlazaTrim', Vector3.new(104, 0.2, 0.5), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-1, 0.56, z)), base), 'accent')
		trim.Transparency = 0.3
	end
	for _, x in { -53, 51 } do
		local trim = skinPart(block('PlazaTrim', Vector3.new(0.5, 0.2, 28), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(x, 0.56, 0)), base), 'accent')
		trim.Transparency = 0.3
	end

	local launcher = Instance.new('Model')
	launcher.Name = 'Launcher'
	launcher.Parent = base

	local lx = -40
	flatDisc('Step', 15, 1.2, STONE, Enum.Material.Concrete, origin + Vector3.new(lx, 1.2, 0), launcher, true).CastShadow = true
	local lBase = block('Base', Vector3.new(8, 6, 8), tierDef.color, Enum.Material.Metal, CFrame.new(origin + Vector3.new(lx, 4.4, 0)), launcher, true)
	lBase.CastShadow = true
	lBase:SetAttribute('TierPart', 'base')
	block('Belt', Vector3.new(8.5, 0.8, 8.5), METAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(lx, 1.7, 0)), launcher)
	flatDisc('Collar', 10.6, 0.9, METAL, Enum.Material.Metal, origin + Vector3.new(lx, 7.6, 0), launcher)
	local dome = sphere('Dome', 8.6, tierDef.color:Lerp(Color3.new(1, 1, 1), 0.65), Enum.Material.Glass, origin + Vector3.new(lx, 11.2, 0), launcher, 0.3)
	dome:SetAttribute('TierPart', 'dome')
	local core = sphere('Core', 3.6, tierDef.accent, Enum.Material.Neon, origin + Vector3.new(lx, 11.2, 0), launcher)
	core:SetAttribute('TierPart', 'core')
	local crown = flatDisc('Crown', 11.4, 0.5, tierDef.accent, Enum.Material.Neon, origin + Vector3.new(lx, 15.4, 0), launcher)
	crown.Transparency = 1
	crown:SetAttribute('TierPart', 'crown')
	newPart('Barrel', Enum.PartType.Cylinder, Vector3.new(4.2, 3.8, 3.8), METAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(lx + 5.4, 10.5, 0)), launcher)
	flatDisc('BarrelRing', 4.8, 0.5, tierDef.accent, Enum.Material.Neon, origin + Vector3.new(lx + 3.6, 10.5, 0), launcher).Transparency = 0.2
	local door = block('Door', Vector3.new(0.4, 3.8, 4.0), tierDef.accent, Enum.Material.Metal, CFrame.new(origin + Vector3.new(lx + 7.8, 10.5, 0)), launcher)
	door:SetAttribute('TierPart', 'door')
	for i = 1, 2 do
		local gear = faceDisc('Gear', 2.8, 0.5, tierDef.accent, Enum.Material.Metal, origin + Vector3.new(lx - 1.6 + i * 2.6, 4.4, -4.25), launcher)
		gear:SetAttribute('TierPart', 'core')
		gear:SetAttribute('SpinSpeed', if i == 1 then 1.1 else -1.5)
		gear:SetAttribute('SpinAxis', 'x')
		CollectionService:AddTag(gear, 'SpinPart')
		sphere('GearHub', 1.0, METAL, Enum.Material.Metal, origin + Vector3.new(lx - 1.6 + i * 2.6, 4.4, -4.5), launcher)
	end
	uprightCyl('Chimney', 1.5, 4.4, METAL, Enum.Material.Metal, origin + Vector3.new(lx - 2.6, 15.6, -2.6), launcher)
	flatDisc('ChimneyCap', 2.4, 0.5, tierDef.accent, Enum.Material.Metal, origin + Vector3.new(lx - 2.6, 18.0, -2.6), launcher)
	local launcherLight = Instance.new('PointLight')
	launcherLight.Name = 'Light'
	launcherLight.Color = tierDef.accent
	launcherLight.Brightness = 1.6
	launcherLight.Range = 24
	launcherLight.Parent = dome
	local launcherMouth = newPart('Mouth', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + WorldCfg.launcherMouth), launcher)
	launcherMouth.Transparency = 1
	launcher.PrimaryPart = dome

	local railFolder = Instance.new('Folder')
	railFolder.Name = 'Rail'
	railFolder.Parent = base
	local waypoints: { Vector3 } = { WorldCfg.launcherMouth }
	for pad = 1, WorldCfg.padCount do
		table.insert(waypoints, WorldCfg.padPos(pad))
	end
	table.insert(waypoints, WorldCfg.catcherMouth)
	for i = 1, #waypoints - 1 do
		local a = origin + waypoints[i]
		local b = origin + waypoints[i + 1]
		local mid = (a + b) / 2
		local length = (b - a).Magnitude
		if length > 0.5 then
			skinPart(block('Beam', Vector3.new(0.45, 0.45, length), skin.rail, Enum.Material.Metal, CFrame.lookAt(mid, b), railFolder), 'rail')
			local strip = skinPart(block('Strip', Vector3.new(0.22, 0.1, math.max(0.5, length - 1.2)), skin.accent, Enum.Material.Neon, CFrame.lookAt(mid - Vector3.new(0, 0.32, 0), b - Vector3.new(0, 0.32, 0)), railFolder), 'accent')
			strip.Transparency = 0.2
		end
	end

	local padsFolder = Instance.new('Folder')
	padsFolder.Name = 'Pads'
	padsFolder.Parent = base
	for pad = 1, WorldCfg.padCount do
		local pos = origin + WorldCfg.padPos(pad)
		local padPart = newPart('Pad' .. pad, Enum.PartType.Cylinder, Vector3.new(0.4, 6.2, 6.2), Color3.fromRGB(54, 176, 255), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, -0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), padsFolder)
		padPart:SetAttribute('Pad', pad)
		flatDisc('PadRim' .. pad, 8.4, 0.4, METAL, Enum.Material.Metal, pos + Vector3.new(0, -0.62, 0), padsFolder)
		uprightCyl('PadPost', 2.2, 2.3, METAL, Enum.Material.Metal, pos + Vector3.new(0, -1.85, 0), padsFolder)
	end

	local catcher = Instance.new('Model')
	catcher.Name = 'Catcher'
	catcher.Parent = base
	local cx = 38
	flatDisc('Step', 15, 1.2, STONE, Enum.Material.Concrete, origin + Vector3.new(cx, 1.2, 0), catcher, true).CastShadow = true
	local cBase = block('Base', Vector3.new(8.4, 6, 8.4), Color3.fromRGB(150, 190, 230), Enum.Material.Concrete, CFrame.new(origin + Vector3.new(cx, 4.4, 0)), catcher, true)
	cBase.CastShadow = true
	for _, off in { Vector3.new(-3.2, 0, -3.2), Vector3.new(3.2, 0, -3.2), Vector3.new(-3.2, 0, 3.2), Vector3.new(3.2, 0, 3.2) } do
		uprightCyl('Post', 1.0, 4.2, Color3.fromRGB(206, 214, 226), Enum.Material.Metal, origin + Vector3.new(cx, 7.6, 0) + off, catcher)
	end
	flatDisc('Basin', 10.4, 1.4, Color3.fromRGB(206, 214, 226), Enum.Material.Metal, origin + Vector3.new(cx, 10.0, 0), catcher)
	flatDisc('BasinInner', 7.4, 1.5, Color3.fromRGB(40, 52, 78), Enum.Material.Metal, origin + Vector3.new(cx, 10.05, 0), catcher)
	local lid = block('Lid', Vector3.new(8, 0.7, 8), Color3.fromRGB(255, 197, 61), Enum.Material.Metal, CFrame.new(origin + Vector3.new(cx, 11.2, 0)), catcher)
	newPart('Chute', Enum.PartType.Cylinder, Vector3.new(3.4, 3.2, 3.2), METAL, Enum.Material.Metal, CFrame.new(origin + Vector3.new(cx - 4.6, 9.5, 0)), catcher)
	newPart('ChuteRing', Enum.PartType.Cylinder, Vector3.new(0.45, 4.2, 4.2), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(origin + Vector3.new(cx - 6.35, 9.5, 0)), catcher).Transparency = 0.15
	local catcherMouth = newPart('Mouth', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + WorldCfg.catcherMouth), catcher)
	catcherMouth.Transparency = 1
	uprightCyl('Signal', 0.6, 3.2, Color3.fromRGB(255, 197, 61), Enum.Material.Neon, origin + Vector3.new(cx, 13.2, 3.4), catcher)
	local catcherLight = Instance.new('PointLight')
	catcherLight.Name = 'Light'
	catcherLight.Color = Color3.fromRGB(255, 197, 61)
	catcherLight.Brightness = 1.4
	catcherLight.Range = 22
	catcherLight.Parent = lid
	catcher.PrimaryPart = lid

	local pen = Instance.new('Folder')
	pen.Name = 'Pen'
	pen.Parent = base
	local pc = WorldCfg.penCenter
	local half = WorldCfg.penSize / 2
	block('Floor', Vector3.new(WorldCfg.penSize, 0.4, WorldCfg.penSize), Color3.fromRGB(196, 214, 140), Enum.Material.Grass, CFrame.new(origin + Vector3.new(pc.X, 0.2, pc.Z)), pen, true).CastShadow = true
	block('Collider', Vector3.new(0.5, 4, WorldCfg.penSize), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X - half, 2, pc.Z)), pen, true, 1)
	block('Collider', Vector3.new(0.5, 4, WorldCfg.penSize), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X + half, 2, pc.Z)), pen, true, 1)
	block('Collider', Vector3.new(WorldCfg.penSize, 4, 0.5), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(pc.X, 2, pc.Z + half)), pen, true, 1)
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
		uprightCyl('GatePost', 0.9, 3.2, WOOD, Enum.Material.Wood, origin + Vector3.new(pc.X + side * gateHalf, 1.6, pc.Z - half), pen)
	end
	flatDisc('Bowl', 2.6, 0.5, Color3.fromRGB(206, 214, 226), Enum.Material.Metal, origin + Vector3.new(pc.X - 7, 0.6, pc.Z + half - 2.5), pen)
	flatDisc('BowlFood', 1.8, 0.55, Color3.fromRGB(196, 142, 84), Enum.Material.SmoothPlastic, origin + Vector3.new(pc.X - 7, 0.62, pc.Z + half - 2.5), pen)
	local penBoard = block('Sign', Vector3.new(6, 2.2, 0.4), Color3.fromRGB(30, 40, 68), Enum.Material.Metal, CFrame.new(origin + Vector3.new(pc.X + 8.5, 3.6, pc.Z - half - 1.6)), pen)
	label3D(penBoard, 'PET PEN', 'New pets rest here', Color3.fromRGB(120, 236, 160))
	uprightCyl('SignPost', 0.5, 2.8, METAL, Enum.Material.Metal, origin + Vector3.new(pc.X + 8.5, 1.4, pc.Z - half - 1.6), pen)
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
		skinPart(flatDisc('Base', 5.4, 0.7, Color3.fromRGB(240, 244, 252), Enum.Material.Marble, p + Vector3.new(0, 0.35, 0), ped), 'deck')
		skinPart(uprightCyl('Stem', 3.0, 1.0, Color3.fromRGB(226, 232, 244), Enum.Material.Marble, p + Vector3.new(0, 1.1, 0), ped), 'deck')
		flatDisc('Top', 4.6, 0.35, Color3.fromRGB(255, 197, 61), Enum.Material.Neon, p + Vector3.new(0, 1.62, 0), ped).Transparency = 0.1
	end

	local boardBase = origin + Vector3.new(WorldCfg.skyBoardPos.X, 0, WorldCfg.skyBoardPos.Z)
	local skyBoard = block('SkyBoard', Vector3.new(8, 4.4, 0.5), Color3.fromRGB(30, 40, 68), Enum.Material.Metal, CFrame.new(boardBase + Vector3.new(0, 6.4, 0)), base)
	skyBoard:SetAttribute('SkyBoard', true)
	label3D(skyBoard, 'SKY BOARD', 'Visit other players', Color3.fromRGB(90, 200, 255))
	for _, side in { -1, 1 } do
		uprightCyl('SkyBoardLeg', 0.5, 4.4, METAL, Enum.Material.Metal, boardBase + Vector3.new(side * 3.1, 2.2, 0), base)
	end
	local prompt = Instance.new('ProximityPrompt')
	prompt.Name = 'VisitPrompt'
	prompt.ActionText = 'Open'
	prompt.ObjectText = 'Sky Board'
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = skyBoard

	flatDisc('SpawnPad', 8.4, 0.35, Color3.fromRGB(240, 244, 252), Enum.Material.Marble, origin + Vector3.new(WorldCfg.spawnPos.X, 0.2, WorldCfg.spawnPos.Z), base, true)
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

	local decor = Instance.new('Folder')
	decor.Name = 'Decor'
	decor.Parent = base
	for _, t in { { -64, -24, 1.0 }, { -66, 8, 0.9 }, { -52, -46, 1.1 }, { -28, -62, 0.95 }, { 10, -68, 1.05 }, { 44, -52, 0.9 }, { 64, -26, 1.0 }, { 66, 14, 0.85 }, { 58, 38, 1.0 }, { 28, 62, 1.1 }, { -12, 64, 0.9 }, { -40, 52, 0.95 } } do
		addTree(origin, Vector3.new(t[1], 0, t[2]), t[3], decor)
	end
	for _, b in { { -48, -34, 1.0 }, { 30, -56, 1.1 }, { 56, 44, 0.9 }, { -16, 56, 1.0 }, { 8, -40, 0.85 } } do
		addBush(origin, Vector3.new(b[1], 0, b[2]), b[3], decor)
	end
	for _, r in { { -34, -30, 1.2 }, { 34, -44, 0.9 }, { 62, 2, 1.0 }, { -58, 26, 0.8 } } do
		addRock(origin, Vector3.new(r[1], 0, r[2]), r[3], decor)
	end
	local flowerColors = { Color3.fromRGB(255, 138, 160), Color3.fromRGB(255, 214, 102), Color3.fromRGB(160, 190, 255), Color3.fromRGB(255, 255, 255) }
	for i = 1, 18 do
		local angle = i * 2.35
		local radius = 44 + (i % 4) * 6
		local pos = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius * 0.85 - 4)
		local inPlaza = math.abs(pos.Z) < 15 and pos.X > -54 and pos.X < 52
		local inPen = pos.X > 14 and pos.X < 50 and pos.Z > 12 and pos.Z < 48
		if not inPlaza and not inPen then
			addFlower(origin, pos, flowerColors[(i % 4) + 1], decor)
		end
	end
	addLamp(origin, Vector3.new(-14, 0, -17), skin.accent, decor)
	addLamp(origin, Vector3.new(13, 0, 20), skin.accent, decor)

	skinPart(flatDisc('Stage', 27, 0.22, Color3.fromRGB(232, 238, 250), Enum.Material.Marble, origin + Vector3.new(0, 0.63, 0), base), 'deck')
	skinPart(flatDisc('StageRing', 30, 0.18, skin.accent, Enum.Material.Neon, origin + Vector3.new(0, 0.58, 0), base), 'accent').Transparency = 0.35
	flatDisc('StageCore', 11, 0.26, Color3.fromRGB(255, 197, 61), Enum.Material.Neon, origin + Vector3.new(0, 0.66, 0), base).Transparency = 0.35

	local pondPos = origin + Vector3.new(-38, 0, -42)
	flatDisc('PondRim', 18, 0.5, STONE, Enum.Material.Slate, pondPos + Vector3.new(0, 0.1, 0), base)
	flatDisc('PondWater', 15, 0.2, Color3.fromRGB(70, 172, 236), Enum.Material.Glass, pondPos + Vector3.new(0, 0.3, 0), base).Transparency = 0.25
	for i, off in { Vector3.new(-2.5, 0, 1.5), Vector3.new(2.8, 0, -2.2), Vector3.new(0.6, 0, 3.6) } do
		flatDisc('LilyPad', 2.0, 0.08, Color3.fromRGB(70, 168, 98), Enum.Material.SmoothPlastic, pondPos + off + Vector3.new(0, 0.42, 0), base)
		if i == 1 then
			sphere('Lily', 0.7, Color3.fromRGB(255, 150, 200), Enum.Material.SmoothPlastic, pondPos + off + Vector3.new(0, 0.75, 0), base)
		end
	end
	for i = 1, 4 do
		local angle = i * 1.6
		uprightCyl('Reed', 0.16, 2.2 + (i % 2) * 0.6, Color3.fromRGB(84, 156, 96), Enum.Material.Grass, pondPos + Vector3.new(math.cos(angle) * 8.4, 1.1, math.sin(angle) * 8.4), base)
	end
	block('Dock', Vector3.new(2.2, 0.3, 5), WOOD, Enum.Material.WoodPlanks, CFrame.new(pondPos + Vector3.new(0, 0.55, 9.2)), base)
	for _, side in { -1, 1 } do
		uprightCyl('DockPost', 0.4, 1.6, WOOD, Enum.Material.Wood, pondPos + Vector3.new(side * 1.0, 0.5, 11.4), base)
	end

	for _, bp in { Vector3.new(-37, 0.5, 8.6), Vector3.new(-38.6, 0.5, 7.2) } do
		uprightCyl('Barrel', 1.7, 2.0, WOOD, Enum.Material.Wood, origin + bp + Vector3.new(0, 1.0, 0), base)
		flatDisc('BarrelBand', 1.8, 0.16, METAL, Enum.Material.Metal, origin + bp + Vector3.new(0, 0.5, 0), base)
		flatDisc('BarrelBand', 1.8, 0.16, METAL, Enum.Material.Metal, origin + bp + Vector3.new(0, 1.5, 0), base)
	end
	for _, cp in { Vector3.new(-42, 0.5, 9), Vector3.new(-43.8, 0.5, 6.4) } do
		block('Crate', Vector3.new(1.7, 1.7, 1.7), WOOD, Enum.Material.WoodPlanks, CFrame.new(origin + cp + Vector3.new(0, 0.85, 0)), base)
		block('CrateTop', Vector3.new(1.8, 0.16, 1.8), Color3.fromRGB(196, 154, 106), Enum.Material.Wood, CFrame.new(origin + cp + Vector3.new(0, 1.74, 0)), base)
	end
	uprightCyl('HayBale', 1.5, 1.4, Color3.fromRGB(228, 196, 108), Enum.Material.Fabric, origin + Vector3.new(43, 1.2, 9.2), base)

	local barnPos = origin + Vector3.new(32, 0, 55)
	block('BarnFloor', Vector3.new(9, 0.4, 7), Color3.fromRGB(196, 170, 128), Enum.Material.WoodPlanks, CFrame.new(barnPos + Vector3.new(0, 0.2, 0)), base, true)
	for _, off in { Vector3.new(-4, 0, -3), Vector3.new(4, 0, -3), Vector3.new(-4, 0, 3), Vector3.new(4, 0, 3) } do
		block('BarnPost', Vector3.new(0.5, 4.6, 0.5), Color3.fromRGB(168, 126, 86), Enum.Material.Wood, CFrame.new(barnPos + off + Vector3.new(0, 2.5, 0)), base)
	end
	block('BarnBack', Vector3.new(9, 4.4, 0.4), Color3.fromRGB(178, 76, 66), Enum.Material.WoodPlanks, CFrame.new(barnPos + Vector3.new(0, 2.4, 3.3)), base)
	for _, side in { -1, 1 } do
		block('BarnSide', Vector3.new(0.4, 4.4, 7), Color3.fromRGB(178, 76, 66), Enum.Material.WoodPlanks, CFrame.new(barnPos + Vector3.new(side * 4.3, 2.4, 0)), base)
		block('BarnRoof', Vector3.new(5.6, 0.4, 7.8), Color3.fromRGB(150, 58, 52), Enum.Material.Slate, CFrame.new(barnPos + Vector3.new(side * 2.3, 5.9, 0)) * CFrame.Angles(0, 0, math.rad(side * 34)), base)
	end
	block('BarnRidge', Vector3.new(1.0, 0.5, 7.9), Color3.fromRGB(120, 46, 44), Enum.Material.Slate, CFrame.new(barnPos + Vector3.new(0, 7.5, 0)), base)
	uprightCyl('HayBale', 1.4, 1.3, Color3.fromRGB(228, 196, 108), Enum.Material.Fabric, barnPos + Vector3.new(-2.6, 0.95, -1.4), base)

	for _, side in { -1, 1 } do
		uprightCyl('ArchPost', 1.0, 7.2, WOOD, Enum.Material.Wood, origin + Vector3.new(-6 + side * 5.0, 3.6, 36), base)
	end
	block('ArchBeam', Vector3.new(12.4, 1.1, 1.1), Color3.fromRGB(178, 134, 92), Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(-6, 7.4, 36)), base)
	skinPart(block('ArchGlow', Vector3.new(9.6, 0.22, 0.3), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-6, 6.75, 36)), base), 'accent')
	for i, sp in { Vector3.new(-6, 0.12, 34.4), Vector3.new(-7.4, 0.12, 30.2), Vector3.new(-5.6, 0.12, 26), Vector3.new(-6.8, 0.12, 21.8), Vector3.new(-5.4, 0.12, 17.6) } do
		flatDisc('Stone', 2.6 + (i % 2) * 0.5, 0.22, STONE, Enum.Material.Slate, origin + sp, base)
	end

	for _, mp in { Vector3.new(-58, 0, -14), Vector3.new(56, 0, -12), Vector3.new(-12, 0, -58), Vector3.new(58, 0, 32) } do
		uprightCyl('MushroomStem', 0.7, 1.2, Color3.fromRGB(240, 234, 220), Enum.Material.SmoothPlastic, origin + mp + Vector3.new(0, 0.6, 0), base)
		sphere('MushroomCap', 2.0, Color3.fromRGB(232, 78, 86), Enum.Material.SmoothPlastic, origin + mp + Vector3.new(0, 1.5, 0), base)
	end

	for i, bp in { Vector3.new(-28, 0, -24), Vector3.new(16, 0, -30), Vector3.new(-48, 0, 30), Vector3.new(8, 0, 52) } do
		local basePos = origin + bp
		uprightCyl('BalloonString', 0.08, 7.4, Color3.fromRGB(90, 98, 116), Enum.Material.SmoothPlastic, basePos + Vector3.new(0, 3.7, 0), base)
		local balloon = sphere('Balloon', 2.4, flowerColors[(i % #flowerColors) + 1], Enum.Material.SmoothPlastic, basePos + Vector3.new(0, 8.3, 0), base)
		balloon:SetAttribute('BobAmp', 0.35)
		balloon:SetAttribute('BobSpeed', 1.1)
		CollectionService:AddTag(balloon, 'BobPart')
	end

	for i, fp in { Vector3.new(-250, -30, -220), Vector3.new(255, 10, -180), Vector3.new(-155, 40, 270), Vector3.new(220, 70, 235) } do
		local sky = Instance.new('Model')
		sky.Name = 'SkyIsland'
		sky.Parent = base
		local pos = origin + fp
		local rock = skinPart(flatDisc('Rock', 46 + (i % 2) * 16, 10, skin.cliff, Enum.Material.Slate, pos, sky), 'cliff')
		skinPart(sphere('RockLow', 40 + (i % 2) * 12, skin.cliff, Enum.Material.Slate, pos + Vector3.new(0, -15, 0), sky), 'cliff')
		skinPart(flatDisc('Top', 44 + (i % 2) * 16, 2.2, skin.grass, Enum.Material.Grass, pos + Vector3.new(0, 6, 0), sky), 'grass')
		addTree(pos + Vector3.new(0, 7.2, 0), Vector3.new(0, 0, 0), 2.2 + (i % 2) * 0.6, sky)
		sky.PrimaryPart = rock
		sky:SetAttribute('BobAmp', 1.6)
		sky:SetAttribute('BobSpeed', 0.45)
		CollectionService:AddTag(sky, 'BobPart')
	end
	for i = 1, 4 do
		local angle = i * 1.35 + 0.4
		local cloud = sphere('CloudHigh', 30 + (i % 2) * 12, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, origin + Vector3.new(math.cos(angle) * 190, 50 + i * 10, math.sin(angle) * 190), base, 0.35)
		cloud:SetAttribute('BobAmp', 2.5)
		cloud:SetAttribute('BobSpeed', 0.3)
		CollectionService:AddTag(cloud, 'BobPart')
	end

	for i, cp in { Vector3.new(-32, 0, -58), Vector3.new(52, 0, -32), Vector3.new(64, 0, 6), Vector3.new(-58, 0, -18), Vector3.new(2, 0, 60) } do
		local basePos = origin + cp
		local crystalColors = { Color3.fromRGB(64, 224, 255), Color3.fromRGB(150, 112, 255), Color3.fromRGB(255, 92, 200) }
		for j = 1, 3 do
			local color = crystalColors[(i + j) % 3 + 1]
			local height = 3.2 + j * 1.1
			local offset = Vector3.new((j - 2) * 1.3, height / 2, (j % 2) * 1.1)
			local crystal = newPart('Crystal', Enum.PartType.Block, Vector3.new(1.1, height, 1.1), color, Enum.Material.Neon, CFrame.new(basePos + offset) * CFrame.Angles(math.rad((j - 2) * 12), math.rad(i * 40 + j * 25), math.rad((j - 2) * -16)), base)
			crystal.Transparency = 0.15
		end
		skinPart(sphere('CrystalRock', 3.4, Color3.fromRGB(88, 96, 120), Enum.Material.Slate, basePos + Vector3.new(0, 0.5, 0), base), 'cliff')
	end

	base.Parent = bases
	return base
end

function World.removeBase(userId: number)
	local base = World.getBase(userId)
	if base then
		base:Destroy()
	end
end

function World.baseSpawnPosition(userId: number): Vector3
	local base = World.getBase(userId)
	if base then
		return originOf(base) + WorldCfg.spawnPos
	end
	return Vector3.new(0, 60, 0)
end

function World.teleport(player: Player, userId: number)
	local character = player.Character
	if not character then
		return
	end
	local pos = World.baseSpawnPosition(userId)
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
		feeder = Vector3.new(-18, 0, -30),
		mint = Vector3.new(2, 0, -32),
		shrine = Vector3.new(22, 0, -27),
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
				block('FeederBase', Vector3.new(5.2, 0.7, 5.2), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.35, 0)), model).CastShadow = true
				uprightCyl('FeederTank', 3.0, 3.0 + level * 0.35, Color3.fromRGB(255, 170, 80), Enum.Material.Metal, p + Vector3.new(0, 2.2 + level * 0.15, 0), model)
				sphere('FeederLid', 3.4, Color3.fromRGB(255, 196, 104), Enum.Material.SmoothPlastic, p + Vector3.new(0, 4.0 + level * 0.35, 0), model)
				flatDisc('FeederBowl', 4.0, 0.45, Color3.fromRGB(206, 214, 226), Enum.Material.Metal, p + Vector3.new(0, 0.85, 3.1), model)
				flatDisc('FeederFood', 2.8, 0.5, Color3.fromRGB(196, 142, 84), Enum.Material.SmoothPlastic, p + Vector3.new(0, 0.9, 3.1), model)
			elseif id == 'mint' then
				block('MintBase', Vector3.new(5.6, 1.0, 5.6), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.5, 0)), model).CastShadow = true
				block('MintPress', Vector3.new(4.4, 4.0 + level * 0.2, 2.4), Color3.fromRGB(72, 86, 120), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.0, 0)), model)
				block('MintSlot', Vector3.new(1.6, 0.9, 2.8), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 2.1, 1.4)), model)
				local coin = faceDisc('MintCoin', 2.8, 0.4, Color3.fromRGB(255, 208, 70), Enum.Material.Neon, p + Vector3.new(0, 5.4, 0), model)
				coin:SetAttribute('SpinSpeed', 1.8)
				coin:SetAttribute('SpinAxis', 'y')
				CollectionService:AddTag(coin, 'SpinPart')
			elseif id == 'shrine' then
				skinPart(flatDisc('ShrineBase', 7.0, 0.8, STONE, Enum.Material.Slate, p + Vector3.new(0, 0.4, 0), model), 'deck')
				uprightCyl('ShrinePillar', 1.8, 2.8, Color3.fromRGB(120, 110, 160), Enum.Material.Metal, p + Vector3.new(0, 2.0, 0), model, true)
				local orb = sphere('ShrineOrb', 2.0 + level * 0.14, Color3.fromRGB(150, 112, 255), Enum.Material.Neon, p + Vector3.new(0, 5.2, 0), model)
				local light = Instance.new('PointLight')
				light.Color = Color3.fromRGB(150, 112, 255)
				light.Brightness = 1.4 + level * 0.1
				light.Range = 18
				light.Parent = orb
				for i = 0, 3 do
					local a = i * math.pi / 2 + 0.4
					uprightCyl('ShrineStone', 0.7, 1.8, STONE, Enum.Material.Slate, p + Vector3.new(math.cos(a) * 3.6, 1.3, math.sin(a) * 3.6), model)
				end
			end
		end
	end
end

local function buildDecor(base: Folder, origin: Vector3, state: any)
	local slots = if state.decor then state.decor.slots else nil
	if not slots then
		return
	end
	for slot = 1, ExtrasAny.decor.slots do
		local itemId = slots[slot]
		if type(itemId) == 'string' and itemId ~= '' then
			local offset: Vector3? = ExtrasAny.decor.slotPositions[slot]
			if offset then
				local model = Instance.new('Model')
				model.Name = 'Decor_' .. tostring(slot)
				model.Parent = base
				local p = origin + offset
				if itemId == 'banner' then
					block('BannerPole', Vector3.new(0.5, 6.0, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(-2.8, 3.0, 0)), model, true)
					block('BannerPole', Vector3.new(0.5, 6.0, 0.5), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(2.8, 3.0, 0)), model, true)
					block('BannerBeam', Vector3.new(6.2, 0.4, 0.4), WOOD, Enum.Material.Wood, CFrame.new(p + Vector3.new(0, 5.7, 0)), model)
					block('BannerCloth', Vector3.new(2.4, 1.6, 0.14), Color3.fromRGB(255, 150, 70), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(-1.4, 4.5, 0)), model)
					block('BannerCloth', Vector3.new(2.4, 1.6, 0.14), Color3.fromRGB(255, 92, 200), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(1.4, 4.5, 0)), model)
				elseif itemId == 'fountain' then
					flatDisc('FountainRim', 7.6, 0.8, STONE, Enum.Material.Slate, p + Vector3.new(0, 0.4, 0), model)
					flatDisc('FountainWater', 6.2, 0.3, Color3.fromRGB(64, 200, 255), Enum.Material.Glass, p + Vector3.new(0, 0.8, 0), model).Transparency = 0.25
					uprightCyl('FountainSpire', 1.4, 3.0, STONE, Enum.Material.Slate, p + Vector3.new(0, 2.2, 0), model)
					flatDisc('FountainBowl', 4.2, 0.5, STONE, Enum.Material.Slate, p + Vector3.new(0, 3.8, 0), model)
					sphere('FountainOrb', 1.4, Color3.fromRGB(64, 224, 255), Enum.Material.Neon, p + Vector3.new(0, 4.9, 0), model)
				elseif itemId == 'statue' then
					block('StatueBase', Vector3.new(4.0, 1.8, 4.0), STONE, Enum.Material.Marble, CFrame.new(p + Vector3.new(0, 0.9, 0)), model, true)
					block('StatueBody', Vector3.new(2.0, 2.6, 1.4), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.1, 0)), model)
					sphere('StatueHead', 1.6, Color3.fromRGB(255, 208, 70), Enum.Material.Metal, p + Vector3.new(0, 5.2, 0), model)
					block('StatueArm', Vector3.new(0.6, 2.2, 0.6), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(-1.4, 3.2, 0)), model)
					block('StatueArm', Vector3.new(0.6, 2.2, 0.6), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(p + Vector3.new(1.4, 3.2, 0)), model)
				elseif itemId == 'playground' then
					block('PlayDeck', Vector3.new(4.4, 0.4, 4.4), Color3.fromRGB(255, 150, 70), Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 2.8, 0)), model, true)
					for _, off in { Vector3.new(-1.8, 0, -1.8), Vector3.new(1.8, 0, -1.8), Vector3.new(-1.8, 0, 1.8), Vector3.new(1.8, 0, 1.8) } do
						uprightCyl('PlayLeg', 0.4, 2.8, WOOD, Enum.Material.Wood, p + off + Vector3.new(0, 1.4, 0), model)
					end
					block('PlaySlide', Vector3.new(1.6, 0.3, 6.0), Color3.fromRGB(255, 92, 200), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 1.4, 5.0)) * CFrame.Angles(math.rad(26), 0, 0), model)
					block('PlayRoof', Vector3.new(4.8, 0.3, 4.8), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 5.0, 0)), model)
				elseif itemId == 'arch' then
					uprightCyl('ArchNeonPost', 0.9, 7.0, Color3.fromRGB(255, 92, 200), Enum.Material.Neon, p + Vector3.new(-3.2, 3.5, 0), model)
					uprightCyl('ArchNeonPost', 0.9, 7.0, Color3.fromRGB(64, 224, 255), Enum.Material.Neon, p + Vector3.new(3.2, 3.5, 0), model)
					block('ArchNeonBeam', Vector3.new(8.0, 0.8, 0.8), Color3.fromRGB(150, 112, 255), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 7.2, 0)), model)
					sphere('ArchStar', 1.3, Color3.fromRGB(255, 208, 70), Enum.Material.Neon, p + Vector3.new(0, 8.2, 0), model)
				elseif itemId == 'carousel' then
					flatDisc('CarouselBase', 8.0, 0.7, STONE, Enum.Material.Slate, p + Vector3.new(0, 0.35, 0), model)
					uprightCyl('CarouselPole', 1.2, 5.0, Color3.fromRGB(255, 208, 70), Enum.Material.Metal, p + Vector3.new(0, 2.9, 0), model)
					flatDisc('CarouselTop', 8.4, 0.5, Color3.fromRGB(255, 92, 200), Enum.Material.Neon, p + Vector3.new(0, 5.4, 0), model)
					for i = 0, 3 do
						local a = (i / 4) * math.pi * 2
						local seat = sphere('CarouselSeat', 1.6, Color3.fromRGB(64, 224, 255), Enum.Material.SmoothPlastic, p + Vector3.new(math.cos(a) * 2.7, 2.2, math.sin(a) * 2.7), model)
						seat.CastShadow = true
						uprightCyl('CarouselRod', 0.22, 2.6, Color3.fromRGB(255, 208, 70), Enum.Material.Metal, p + Vector3.new(math.cos(a) * 2.7, 3.9, math.sin(a) * 2.7), model)
					end
				end
			end
		end
	end
end

function World.updateBase(userId: number, state: any, skipPets: boolean?)
	local base = World.getBase(userId)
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
			sigParts[#sigParts + 1] = tostring(pad) .. ':' .. tostring(placed.id) .. ':' .. tostring(placed.level)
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
				model:PivotTo(CFrame.new(origin + WorldCfg.padPos(pad)))
				model.Parent = base
				CollectionService:AddTag(model, 'IdlePart')
			end
		end
	end

	local extrasSigParts: { string } = {}
	for _, id in Extras.buildingsOrder do
		extrasSigParts[#extrasSigParts + 1] = id .. ':' .. tostring(Formula.buildingLevel(state, id))
	end
	for slot = 1, ExtrasAny.decor.slots do
		local slots = if state.decor then state.decor.slots else nil
		extrasSigParts[#extrasSigParts + 1] = 's' .. tostring(slot) .. ':' .. tostring(if slots then slots[slot] or '' else '')
	end
	local extrasSig = table.concat(extrasSigParts, '|')
	if base:GetAttribute('ExtrasSig') ~= extrasSig then
		base:SetAttribute('ExtrasSig', extrasSig)
		clearChildren(base, 'Building_')
		clearChildren(base, 'Decor_')
		buildBuildings(base, origin, state)
		buildDecor(base, origin, state)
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
		penSigParts[i] = tostring(entry.petId) .. ':' .. tostring(entry.mutation) .. ':' .. tostring(entry.grow or 0) .. ':' .. tostring(entry.hat or '') .. ':' .. tostring(entry.trait or '')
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
			local ok, model = pcall(PetFactory.build, entry.petId, entry.mutation, scale, entry.hat)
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
		showSigParts[i] = tostring(entry.petId) .. ':' .. tostring(entry.mutation) .. ':' .. tostring(entry.grow or 0) .. ':' .. tostring(entry.hat or '') .. ':' .. tostring(entry.trait or '')
	end
	local showSig = table.concat(showSigParts, ',')
	if base:GetAttribute('ShowSig') ~= showSig then
		base:SetAttribute('ShowSig', showSig)
		clearChildren(base, 'ShowPet_')
		for i = 1, showCount do
			local entry = sorted[i]
			local scale = 1 + Extras.grow.sizePerLevel * (entry.grow or 0)
			local ok, model = pcall(PetFactory.build, entry.petId, entry.mutation, scale, entry.hat)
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
	local base = World.getBase(userId)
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
	skinPart(flatDisc('GuildBase', 7.2, 0.7, STONE, Enum.Material.Slate, p + Vector3.new(0, 0.35, 0), model), 'deck')
	uprightCyl('GuildPillar', 1.6, 4.2, METAL, Enum.Material.Metal, p + Vector3.new(0, 2.6, 0), model, true)
	local board = block('GuildBoard', Vector3.new(7.0, 2.8, 0.4), Color3.fromRGB(30, 40, 68), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 6.2, 0)), model)
	local bank = tonumber(guild.bank) or 0
	local level = math.clamp(math.floor(bank / Extras.guild.bankPerLevel), 0, Extras.guild.maxLevel)
	label3D(board, string.upper(string.sub(tostring(guild.name or 'GUILD'), 1, 16)), 'Lv ' .. tostring(level) .. '  |  +' .. tostring(math.floor(level * Extras.guild.luckPerLevel * 100 + 0.5)) .. '% luck', Color3.fromRGB(150, 112, 255))
	sphere('GuildOrb', 1.6, Color3.fromRGB(150, 112, 255), Enum.Material.Neon, p + Vector3.new(0, 8.4, 0), model)
end

return World
