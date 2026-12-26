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
		grass = Color3.fromRGB(122, 206, 138),
		cliff = Color3.fromRGB(156, 122, 98),
		deck = Color3.fromRGB(236, 242, 252),
		rail = Color3.fromRGB(70, 92, 130),
		accent = Color3.fromRGB(64, 196, 255),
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
local METAL = Color3.fromRGB(62, 74, 100)
local STONE = Color3.fromRGB(152, 162, 182)
local WATER = Color3.fromRGB(78, 186, 244)
local GLASS = Color3.fromRGB(176, 230, 255)
local HUB_POS = Vector3.new(200, 440, -700)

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

local function bob(inst: Instance, amp: number, speed: number): Instance
	inst:SetAttribute('BobAmp', amp)
	inst:SetAttribute('BobSpeed', speed)
	CollectionService:AddTag(inst, 'BobPart')
	return inst
end

local function spin(part: BasePart, speed: number, axis: string?): BasePart
	part:SetAttribute('SpinSpeed', speed)
	part:SetAttribute('SpinAxis', axis or 'y')
	CollectionService:AddTag(part, 'SpinPart')
	return part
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
	uprightCyl('Trunk', 2.0 * scale, 6.4 * scale, Color3.fromRGB(126, 90, 62), Enum.Material.Wood, basePos + Vector3.new(0, 3.2 * scale, 0), parent)
	sphere('Leaves', 9 * scale, Color3.fromRGB(76, 174, 100), Enum.Material.Grass, basePos + Vector3.new(0, 8.6 * scale, 0), parent)
	sphere('Leaves', 6.4 * scale, Color3.fromRGB(98, 196, 114), Enum.Material.Grass, basePos + Vector3.new(2.2 * scale, 6.8 * scale, 1.4 * scale), parent)
	sphere('Leaves', 5.8 * scale, Color3.fromRGB(60, 150, 92), Enum.Material.Grass, basePos + Vector3.new(-2.4 * scale, 7.2 * scale, -1.2 * scale), parent)
end

local function addBush(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	local basePos = origin + pos
	sphere('Bush', 3.4 * scale, Color3.fromRGB(68, 162, 96), Enum.Material.Grass, basePos + Vector3.new(0, 1.2 * scale, 0), parent)
	sphere('Bush', 2.4 * scale, Color3.fromRGB(88, 182, 108), Enum.Material.Grass, basePos + Vector3.new(1.4 * scale, 0.9 * scale, 0.6 * scale), parent)
end

local function addRock(origin: Vector3, pos: Vector3, scale: number, parent: Instance)
	sphere('Rock', 3.0 * scale, STONE, Enum.Material.Slate, origin + pos + Vector3.new(0, 1.0 * scale, 0), parent)
end

local function addFlower(origin: Vector3, pos: Vector3, color: Color3, parent: Instance)
	local basePos = origin + pos
	uprightCyl('Stem', 0.22, 1.2, Color3.fromRGB(76, 156, 96), Enum.Material.Grass, basePos + Vector3.new(0, 0.6, 0), parent)
	sphere('Petal', 0.9, color, Enum.Material.SmoothPlastic, basePos + Vector3.new(0, 1.35, 0), parent)
end

local function addLamp(origin: Vector3, pos: Vector3, accent: Color3, parent: Instance)
	local basePos = origin + pos
	uprightCyl('LampPost', 0.5, 6, METAL, Enum.Material.Metal, basePos + Vector3.new(0, 3, 0), parent)
	local bulb = sphere('LampBulb', 1.5, accent, Enum.Material.Neon, basePos + Vector3.new(0, 6.3, 0), parent)
	local light = Instance.new('PointLight')
	light.Name = 'LampLight'
	light.Color = accent
	light.Brightness = 1.0
	light.Range = 16
	light.Parent = bulb
	light:SetAttribute('FlickerBase', 1.0)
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

local function railing(a: Vector3, b: Vector3, parent: Instance, color: Color3, height: number)
	local length = (b - a).Magnitude
	if length < 1 then
		return
	end
	local count = math.max(2, math.floor(length / 4) + 1)
	for i = 0, count - 1 do
		local p = a:Lerp(b, i / (count - 1))
		uprightCyl('RailPost', 0.36, height, color, Enum.Material.Wood, p + Vector3.new(0, height / 2, 0), parent)
	end
	local mid = (a + b) / 2
	block('RailTop', Vector3.new(0.24, 0.24, length), color, Enum.Material.Wood, CFrame.lookAt(mid + Vector3.new(0, height, 0), b + Vector3.new(0, height, 0)), parent)
end

local function crystalCluster(basePos: Vector3, seed: number, parent: Instance, scale: number?)
	local s = scale or 1
	local crystalColors = { Color3.fromRGB(72, 228, 255), Color3.fromRGB(160, 122, 255), Color3.fromRGB(255, 104, 212), Color3.fromRGB(120, 255, 220) }
	for j = 1, 3 do
		local color = crystalColors[(seed + j) % 4 + 1]
		local height = (3.2 + j * 1.1) * s
		local offset = Vector3.new((j - 2) * 1.3 * s, height / 2, (j % 2) * 1.1 * s)
		local crystal = newPart('Crystal', Enum.PartType.Block, Vector3.new(1.1 * s, height, 1.1 * s), color, Enum.Material.Neon, CFrame.new(basePos + offset) * CFrame.Angles(math.rad((j - 2) * 12), math.rad(seed * 40 + j * 25), math.rad((j - 2) * -16)), parent)
		crystal.Transparency = 0.15
	end
	skinPart(sphere('CrystalRock', 3.4 * s, Color3.fromRGB(92, 100, 126), Enum.Material.Slate, basePos + Vector3.new(0, 0.5 * s, 0), parent), 'cliff')
end

local function waterfallInto(top: Vector3, bottom: Vector3, width: number, parent: Instance)
	local height = math.max(1, top.Y - bottom.Y)
	local stream = block('Waterfall', Vector3.new(width, height, 0.8), WATER, Enum.Material.Glass, CFrame.new((top.X + bottom.X) / 2, (top.Y + bottom.Y) / 2, (top.Z + bottom.Z) / 2), parent, false, 0.22)
	stream.CastShadow = false
	for i = 1, 5 do
		local y = bottom.Y + height * (i / 5)
		local foam = sphere('WaterFoam', width * (0.34 + 0.05 * i), Color3.fromRGB(230, 248, 255), Enum.Material.Neon, Vector3.new(top.X, y, top.Z + 0.4), parent, 0.55)
		foam.CastShadow = false
	end
	sphere('WaterSplash', width * 1.4, Color3.fromRGB(214, 242, 255), Enum.Material.Glass, bottom + Vector3.new(0, 0.6, 0), parent, 0.45)
end

local function bridge(from: Vector3, to: Vector3, parent: Instance)
	local mid = (from + to) / 2
	local length = (to - from).Magnitude
	if length < 4 then
		return
	end
	local cf = CFrame.lookAt(mid, to)
	block('BridgeDeck', Vector3.new(9, 0.9, length), WOOD, Enum.Material.WoodPlanks, cf, parent, true)
	block('BridgeGlow', Vector3.new(0.5, 0.14, length - 2), Color3.fromRGB(110, 226, 255), Enum.Material.Neon, cf * CFrame.new(0, 0.55, 0), parent).Transparency = 0.25
	block('BridgeRail', Vector3.new(0.3, 0.3, length), DARKWOOD, Enum.Material.Wood, cf * CFrame.new(4.4, 2.2, 0), parent)
	block('BridgeRail', Vector3.new(0.3, 0.3, length), DARKWOOD, Enum.Material.Wood, cf * CFrame.new(-4.4, 2.2, 0), parent)
	local posts = math.max(2, math.floor(length / 10))
	for i = 0, posts do
		local p = from:Lerp(to, i / posts)
		for _, x in { -4.4, 4.4 } do
			local wp = cf:PointToWorldSpace(Vector3.new(x, 0, cf:PointToObjectSpace(p).Z))
			uprightCyl('BridgePost', 0.5, 2.6, DARKWOOD, Enum.Material.Wood, wp + Vector3.new(0, 1.3, 0), parent)
		end
		if i % 2 == 0 then
			local sup = cf:PointToWorldSpace(Vector3.new(0, 0, cf:PointToObjectSpace(p).Z))
			uprightCyl('BridgeStrut', 0.7, 9, METAL, Enum.Material.Metal, sup + Vector3.new(0, -5, 0), parent)
		end
	end
end

local function hubIsland(name: string, pos: Vector3, radius: number, parent: Instance, topColor: Color3?): Model
	local model = Instance.new('Model')
	model.Name = name
	model.Parent = parent
	flatDisc('Top', radius * 2, 4, topColor or Color3.fromRGB(124, 208, 140), Enum.Material.Grass, pos + Vector3.new(0, -2, 0), model, true).CastShadow = true
	flatDisc('Rim', radius * 2 - 3, 6, Color3.fromRGB(156, 122, 98), Enum.Material.Slate, pos + Vector3.new(0, -6.4, 0), model).CastShadow = true
	sphere('Rock', radius * 1.3, Color3.fromRGB(140, 108, 88), Enum.Material.Slate, pos + Vector3.new(0, -radius * 0.6, 0), model)
	sphere('Rock', radius * 0.6, Color3.fromRGB(120, 92, 78), Enum.Material.Slate, pos + Vector3.new(radius * 0.4, -radius * 0.8, -radius * 0.2), model)
	return model
end

local function buildHub()
	local hub = Workspace:FindFirstChild('Hub')
	if hub then
		hub:Destroy()
	end
	local folder = Instance.new('Folder')
	folder.Name = 'Hub'
	folder.Parent = Workspace
	local origin = HUB_POS
	local main = hubIsland('Harbor', origin, 84, folder)
	flatDisc('HarborStage', 40, 0.5, Color3.fromRGB(238, 244, 255), Enum.Material.Marble, origin + Vector3.new(0, 0.25, 0), main, true)
	flatDisc('HarborRing', 44, 0.24, Color3.fromRGB(110, 226, 255), Enum.Material.Neon, origin + Vector3.new(0, 0.4, 0), main).Transparency = 0.3
	flatDisc('HarborCore', 16, 0.3, Color3.fromRGB(255, 208, 92), Enum.Material.Neon, origin + Vector3.new(0, 0.5, 0), main).Transparency = 0.3
	for _, side in { -1, 1 } do
		uprightCyl('HarborArchPost', 1.2, 10, WOOD, Enum.Material.Wood, origin + Vector3.new(side * 7, 5, -12), main)
	end
	block('HarborArch', Vector3.new(18, 1.4, 1.4), Color3.fromRGB(186, 140, 96), Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(0, 10.4, -12)), main)
	block('HarborGlow', Vector3.new(14, 0.3, 0.4), Color3.fromRGB(110, 226, 255), Enum.Material.Neon, CFrame.new(origin + Vector3.new(0, 9.6, -12)), main)
	local signBoard = block('HarborSign', Vector3.new(12, 4, 0.6), Color3.fromRGB(30, 40, 72), Enum.Material.Metal, CFrame.new(origin + Vector3.new(0, 15, -12)), main)
	label3D(signBoard, 'SKY HARBOR', 'Seven islands, one workshop', Color3.fromRGB(120, 232, 255))
	for i = 1, 8 do
		local a = (i / 8) * math.pi * 2
		addLamp(origin, Vector3.new(math.cos(a) * 46, 0, math.sin(a) * 46), Color3.fromRGB(120, 232, 255), main)
	end
	for i = 1, 6 do
		local a = i * 1.05 + 0.4
		addTree(origin, Vector3.new(math.cos(a) * 58, 0, math.sin(a) * 58), 1.2 + (i % 3) * 0.2, main)
	end

	local spec = {
		{ name = 'WaterfallIsle', angle = 0.1, dist = 128, y = 6, radius = 42, top = Color3.fromRGB(120, 214, 190) },
		{ name = 'CrystalCavern', angle = 1.15, dist = 130, y = 14, radius = 40, top = Color3.fromRGB(110, 106, 176) },
		{ name = 'Greenhouse', angle = 2.2, dist = 128, y = 10, radius = 40, top = Color3.fromRGB(132, 214, 132) },
		{ name = 'ClockworkTower', angle = 3.25, dist = 132, y = 16, radius = 42, top = Color3.fromRGB(170, 150, 130) },
		{ name = 'WindmillRidge', angle = 4.3, dist = 130, y = 4, radius = 44, top = Color3.fromRGB(146, 210, 136) },
		{ name = 'PetSanctuary', angle = 5.35, dist = 128, y = 12, radius = 42, top = Color3.fromRGB(150, 226, 150) },
	}
	for _, def in spec do
		local pos = origin + Vector3.new(math.cos(def.angle) * def.dist, def.y, math.sin(def.angle) * def.dist)
		local isle = hubIsland(def.name, pos, def.radius, folder, def.top)
		local edge = origin + Vector3.new(math.cos(def.angle) * 82, 0, math.sin(def.angle) * 82)
		local landEdge = pos + Vector3.new(-math.cos(def.angle) * (def.radius - 6), 0, -math.sin(def.angle) * (def.radius - 6))
		bridge(edge, landEdge, folder)
		if def.name == 'WaterfallIsle' then
			local cliff = block('FallCliff', Vector3.new(22, 26, 14), STONE, Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 13, -8)), isle, true)
			cliff.CastShadow = true
			flatDisc('FallPool', 26, 0.4, WATER, Enum.Material.Glass, pos + Vector3.new(0, 0.3, 8), isle).Transparency = 0.2
			flatDisc('FallPoolRim', 30, 0.6, STONE, Enum.Material.Slate, pos + Vector3.new(0, 0.1, 8), isle)
			waterfallInto(pos + Vector3.new(0, 25.5, -1), pos + Vector3.new(0, 0.6, 7), 7, isle)
			for i = 1, 4 do
				local a = i * 1.4
				addTree(pos, Vector3.new(math.cos(a) * 24, 0, math.sin(a) * 24), 1.3, isle)
			end
		elseif def.name == 'CrystalCavern' then
			for i = 0, 5 do
				local a = (i / 6) * math.pi * 2
				local p = pos + Vector3.new(math.cos(a) * 18, 0, math.sin(a) * 18)
				block('CavernPillar', Vector3.new(5, 18, 5), Color3.fromRGB(88, 84, 140), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 9, 0)) * CFrame.Angles(math.rad((i % 3 - 1) * 6), a, math.rad((i % 2) * 5)), isle, true).CastShadow = true
			end
			for i = 1, 5 do
				local a = i * 1.25
				crystalCluster(pos + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 10), i, isle, 1.6)
			end
			sphere('CavernGlow', 6, Color3.fromRGB(150, 112, 255), Enum.Material.Neon, pos + Vector3.new(0, 22, 0), isle, 0.35)
		elseif def.name == 'Greenhouse' then
			uprightCyl('GreenBase', 26, 1.2, STONE, Enum.Material.Slate, pos + Vector3.new(0, 0.6, 0), isle, true)
			local dome = sphere('GreenDome', 24, GLASS, Enum.Material.Glass, pos + Vector3.new(0, 1.2, 0), isle, 0.55)
			dome.CastShadow = false
			for i = 0, 7 do
				local a = (i / 8) * math.pi * 2
				uprightCyl('GreenFrame', 0.5, 12, Color3.fromRGB(220, 238, 240), Enum.Material.Metal, pos + Vector3.new(math.cos(a) * 11.6, 7.2, math.sin(a) * 11.6), isle)
			end
			for i = 1, 6 do
				local a = i * 1.1
				addFlower(pos, Vector3.new(math.cos(a) * 6, 1.3, math.sin(a) * 6), Color3.fromRGB(255, 150, 200), isle)
				addBush(pos, Vector3.new(math.cos(a + 0.5) * 8, 1.2, math.sin(a + 0.5) * 8), 1.0, isle)
			end
		elseif def.name == 'ClockworkTower' then
			uprightCyl('TowerBase', 18, 4, STONE, Enum.Material.Slate, pos + Vector3.new(0, 2, 0), isle, true)
			uprightCyl('TowerBody', 12, 34, Color3.fromRGB(176, 140, 104), Enum.Material.WoodPlanks, pos + Vector3.new(0, 19, 0), isle, true)
			flatDisc('TowerDeck', 20, 1.4, Color3.fromRGB(206, 170, 126), Enum.Material.WoodPlanks, pos + Vector3.new(0, 37, 0), isle)
			block('TowerRoof', Vector3.new(16, 2, 16), Color3.fromRGB(186, 92, 80), Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 44, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
			sphere('TowerCap', 6, Color3.fromRGB(255, 208, 92), Enum.Material.Neon, pos + Vector3.new(0, 46.4, 0), isle)
			for _, y in { 12, 22, 30 } do
				spin(faceDisc('TowerGear', 11, 1.4, Color3.fromRGB(255, 200, 96), Enum.Material.Metal, pos + Vector3.new(0, y, -6.6), isle), 0.9 + y * 0.02, 'x')
				spin(faceDisc('TowerGear', 6, 1.4, Color3.fromRGB(110, 226, 255), Enum.Material.Neon, pos + Vector3.new(4.4, y + 2.4, -6.9), isle), -1.4, 'x')
			end
			block('TowerClock', Vector3.new(8, 8, 0.8), Color3.fromRGB(240, 246, 255), Enum.Material.SmoothPlastic, CFrame.new(pos + Vector3.new(0, 40.6, -7.2)), isle)
			block('TowerHand', Vector3.new(0.6, 4, 0.4), Color3.fromRGB(30, 40, 70), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 42, -7.8)), isle)
		elseif def.name == 'WindmillRidge' then
			uprightCyl('MillTower', 12, 28, Color3.fromRGB(238, 232, 220), Enum.Material.SmoothPlastic, pos + Vector3.new(0, 14, 0), isle, true)
			block('MillCap', Vector3.new(12, 2, 12), Color3.fromRGB(180, 96, 84), Enum.Material.Slate, CFrame.new(pos + Vector3.new(0, 29, 0)) * CFrame.Angles(0, math.rad(45), 0), isle)
			local hubPos = pos + Vector3.new(0, 24, -7.4)
			sphere('MillHub', 3.2, Color3.fromRGB(255, 208, 92), Enum.Material.Metal, hubPos, isle)
			for i = 0, 3 do
				block('MillBlade', Vector3.new(2.4, 18, 0.5), Color3.fromRGB(255, 246, 230), Enum.Material.SmoothPlastic, CFrame.new(hubPos) * CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(0, 9, -0.4), isle)
			end
			spin(faceDisc('MillSpin', 3.0, 0.6, Color3.fromRGB(255, 208, 92), Enum.Material.Metal, hubPos + Vector3.new(0, 0, -1.2), isle), 0.7, 'x')
			for i = 1, 5 do
				local a = i * 1.3
				addTree(pos, Vector3.new(math.cos(a) * 26, 0, math.sin(a) * 26), 1.1, isle)
			end
		elseif def.name == 'PetSanctuary' then
			fenceRun(pos, Vector2.new(-24, -24), Vector2.new(24, -24), isle, 8)
			fenceRun(pos, Vector2.new(-24, 24), Vector2.new(24, 24), isle, 8)
			fenceRun(pos, Vector2.new(-24, -24), Vector2.new(-24, 24), isle, 8)
			fenceRun(pos, Vector2.new(24, -24), Vector2.new(24, 24), isle, 8)
			flatDisc('SanctuaryStage', 18, 0.4, Color3.fromRGB(236, 244, 252), Enum.Material.Marble, pos + Vector3.new(0, 0.25, 0), isle)
			block('PawStatue', Vector3.new(4, 4, 4), Color3.fromRGB(255, 208, 92), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 2.6, 0)), isle)
			sphere('PawToe', 2.2, Color3.fromRGB(255, 224, 140), Enum.Material.Metal, pos + Vector3.new(0, 5.4, 0), isle)
			for i = 1, 4 do
				local a = i * math.pi / 2 + 0.4
				local p = pos + Vector3.new(math.cos(a) * 12, 0, math.sin(a) * 12)
				block('PetHouse', Vector3.new(4.4, 3.4, 4.4), Color3.fromRGB(236, 190, 140), Enum.Material.WoodPlanks, CFrame.new(p + Vector3.new(0, 1.7, 0)), isle)
				block('PetHouseRoof', Vector3.new(5.2, 0.8, 5.2), Color3.fromRGB(180, 96, 84), Enum.Material.Slate, CFrame.new(p + Vector3.new(0, 3.8, 0)), isle)
				block('PetHouseDoor', Vector3.new(1.8, 1.8, 0.3), Color3.fromRGB(60, 46, 40), Enum.Material.SmoothPlastic, CFrame.new(p + Vector3.new(0, 1.1, -2.2)), isle)
			end
		end
	end

	for i = 1, 12 do
		local a = i * 0.52
		local r = 260 + (i % 4) * 70
		local y = 40 + (i % 5) * 34
		local cloud = sphere('HubCloud', 40 + (i % 3) * 16, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, origin + Vector3.new(math.cos(a) * r, y, math.sin(a) * r), folder, 0.4)
		bob(cloud, 3.0, 0.24)
	end
	for i = 1, 8 do
		local a = i * 0.85
		local r = 190 + (i % 3) * 60
		local y = 60 + (i % 4) * 40
		local isle = hubIsland('HubIsleFar', origin + Vector3.new(math.cos(a) * r, y, math.sin(a) * r), 26 + (i % 3) * 8, folder)
		addTree(origin + Vector3.new(math.cos(a) * r, y, math.sin(a) * r), Vector3.new(0, 0, 0), 2.0, isle)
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

	Lighting.ClockTime = 16.7
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(98, 92, 132)
	Lighting.OutdoorAmbient = Color3.fromRGB(178, 162, 194)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ExposureCompensation = 0.2
	Lighting.GeographicLatitude = 20

	local atmosphere: any = Lighting:FindFirstChildOfClass('Atmosphere')
	if not atmosphere then
		atmosphere = Instance.new('Atmosphere')
	end
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.32
	atmosphere.Color = Color3.fromRGB(255, 216, 200)
	atmosphere.Decay = Color3.fromRGB(255, 148, 132)
	atmosphere.Glare = 0.5
	atmosphere.Haze = 0.45
	atmosphere.Parent = Lighting

	local bloom: any = Lighting:FindFirstChildOfClass('BloomEffect')
	if not bloom then
		bloom = Instance.new('BloomEffect')
	end
	bloom.Intensity = 0.46
	bloom.Size = 24
	bloom.Threshold = 1.0
	bloom.Parent = Lighting

	local rays: any = Lighting:FindFirstChildOfClass('SunRaysEffect')
	if not rays then
		rays = Instance.new('SunRaysEffect')
	end
	rays.Intensity = 0.14
	rays.Spread = 0.72
	rays.Parent = Lighting

	local cc: any = Lighting:FindFirstChild('SkyTint')
	if not cc or not cc:IsA('ColorCorrectionEffect') then
		cc = Instance.new('ColorCorrectionEffect')
		cc.Name = 'SkyTint'
		cc.Parent = Lighting
	end
	cc.Brightness = 0.04
	cc.Contrast = 0.1
	cc.Saturation = 0.2
	cc.TintColor = Color3.fromRGB(255, 246, 240)

	buildHub()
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

	local lobes = {
		{ -44, 34, 64 },
		{ 46, 44, 58 },
		{ 0, -54, 66 },
		{ -52, -22, 52 },
		{ 52, -24, 52 },
		{ -14, 60, 48 },
		{ 26, 64, 44 },
	}
	for _, lobe in lobes do
		local part = skinPart(flatDisc('IslandLobe', lobe[3], 4, skin.grass, Enum.Material.Grass, origin + Vector3.new(lobe[1], -2.06, lobe[2]), base, true), 'grass')
		part.CastShadow = true
		skinPart(flatDisc('IslandLobeRim', lobe[3] - 2, 4.6, skin.cliff, Enum.Material.Slate, origin + Vector3.new(lobe[1], -5.4, lobe[2]), base), 'cliff')
	end

	for i = 1, 4 do
		local angle = (i / 4) * math.pi * 2 + 0.6
		local cloud = sphere('Cloud', 26, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, origin + Vector3.new(math.cos(angle) * 102, -14 + (i % 2) * 7, math.sin(angle) * 102), base, 0.45)
		bob(cloud, 1.2, 0.3)
	end

	local plaza = skinPart(block('Plaza', Vector3.new(104, 0.5, 28), skin.deck, Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(-1, 0.25, 0)), base, true), 'deck')
	plaza.CastShadow = true
	for _, z in { -14, 14 } do
		local trim = skinPart(block('PlazaTrim', Vector3.new(104, 0.2, 0.5), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-1, 0.56, z)), base), 'accent')
		trim.Transparency = 0.3
	end
	for _, x in { -53, 51 } do
		local trim = skinPart(block('PlazaTrim', Vector3.new(0.5, 0.2, 28), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(x, 0.56, 0)), base), 'accent')
		trim.Transparency = 0.3
	end
	for _, z in { -13.6, 13.6 } do
		railing(origin + Vector3.new(-50, 0.5, z), origin + Vector3.new(46, 0.5, z), base, skin.rail, 2.4)
	end
	local boardwalk = skinPart(block('Boardwalk', Vector3.new(9, 0.3, 30), skin.deck, Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(-6, 0.15, 29)), base, true), 'deck')
	boardwalk.CastShadow = true
	railing(origin + Vector3.new(-10.4, 0.3, 16), origin + Vector3.new(-10.4, 0.3, 42), base, skin.rail, 2.2)
	railing(origin + Vector3.new(-1.6, 0.3, 16), origin + Vector3.new(-1.6, 0.3, 42), base, skin.rail, 2.2)

	local terraces = Instance.new('Folder')
	terraces.Name = 'Terraces'
	terraces.Parent = base
	local leftTerrace = skinPart(block('TerraceLeft', Vector3.new(24, 3, 20), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(-58, 1.5, -24)), terraces, true), 'cliff')
	leftTerrace.CastShadow = true
	skinPart(block('TerraceLeftTop', Vector3.new(23.4, 0.3, 19.4), skin.grass, Enum.Material.Grass, CFrame.new(origin + Vector3.new(-58, 3.1, -24)), terraces), 'grass')
	for step = 1, 3 do
		block('TerraceStep', Vector3.new(6, 0.75 * step, 1.1), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(-58, 0.375 * step, -14.6 + step * 1.1)), terraces, true)
	end
	addTree(origin + Vector3.new(-62, 3.2, -28), Vector3.new(0, 0, 0), 1.4, terraces)
	addLamp(origin, Vector3.new(-50, 3.2, -20), skin.accent, terraces)
	local rightTerrace = skinPart(block('TerraceRight', Vector3.new(22, 2.2, 18), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(58, 1.1, -30)), terraces, true), 'cliff')
	rightTerrace.CastShadow = true
	skinPart(block('TerraceRightTop', Vector3.new(21.4, 0.3, 17.4), skin.grass, Enum.Material.Grass, CFrame.new(origin + Vector3.new(58, 2.3, -30)), terraces), 'grass')
	for step = 1, 2 do
		block('TerraceStep', Vector3.new(6, 0.7 * step, 1.1), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(58, 0.35 * step, -21.4 + step * 1.1)), terraces, true)
	end
	crystalCluster(origin + Vector3.new(60, 2.4, -34), 3, terraces, 1.3)
	addLamp(origin, Vector3.new(50, 2.4, -24), skin.accent, terraces)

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
		spin(gear, if i == 1 then 1.1 else -1.5, 'x')
		sphere('GearHub', 1.0, METAL, Enum.Material.Metal, origin + Vector3.new(lx - 1.6 + i * 2.6, 4.4, -4.5), launcher)
	end
	uprightCyl('Chimney', 1.5, 4.4, METAL, Enum.Material.Metal, origin + Vector3.new(lx - 2.6, 15.6, -2.6), launcher)
	flatDisc('ChimneyCap', 2.4, 0.5, tierDef.accent, Enum.Material.Metal, origin + Vector3.new(lx - 2.6, 18.0, -2.6), launcher)
	local launcherLight = Instance.new('PointLight')
	launcherLight.Name = 'Light'
	launcherLight.Color = tierDef.accent
	launcherLight.Brightness = 1.5
	launcherLight.Range = 22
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
	local cBase = block('Base', Vector3.new(8.4, 6, 8.4), Color3.fromRGB(156, 196, 236), Enum.Material.Concrete, CFrame.new(origin + Vector3.new(cx, 4.4, 0)), catcher, true)
	cBase.CastShadow = true
	for _, off in { Vector3.new(-3.2, 0, -3.2), Vector3.new(3.2, 0, -3.2), Vector3.new(-3.2, 0, 3.2), Vector3.new(3.2, 0, 3.2) } do
		uprightCyl('Post', 1.0, 4.2, Color3.fromRGB(210, 218, 230), Enum.Material.Metal, origin + Vector3.new(cx, 7.6, 0) + off, catcher)
	end
	flatDisc('Basin', 10.4, 1.4, Color3.fromRGB(210, 218, 230), Enum.Material.Metal, origin + Vector3.new(cx, 10.0, 0), catcher)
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
	catcherLight.Brightness = 1.3
	catcherLight.Range = 20
	catcherLight.Parent = lid
	catcher.PrimaryPart = lid

	local pen = Instance.new('Folder')
	pen.Name = 'Pen'
	pen.Parent = base
	local pc = WorldCfg.penCenter
	local half = WorldCfg.penSize / 2
	block('Floor', Vector3.new(WorldCfg.penSize, 0.4, WorldCfg.penSize), Color3.fromRGB(200, 218, 144), Enum.Material.Grass, CFrame.new(origin + Vector3.new(pc.X, 0.2, pc.Z)), pen, true).CastShadow = true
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
	flatDisc('Bowl', 2.6, 0.5, Color3.fromRGB(210, 218, 230), Enum.Material.Metal, origin + Vector3.new(pc.X - 7, 0.6, pc.Z + half - 2.5), pen)
	flatDisc('BowlFood', 1.8, 0.55, Color3.fromRGB(200, 146, 88), Enum.Material.SmoothPlastic, origin + Vector3.new(pc.X - 7, 0.62, pc.Z + half - 2.5), pen)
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
	for _, t in { { -64, -24, 1.0 }, { -66, 8, 0.9 }, { -52, -46, 1.1 }, { -28, -62, 0.95 }, { 10, -68, 1.05 }, { 44, -52, 0.9 }, { 64, -26, 1.0 }, { 66, 14, 0.85 }, { 58, 38, 1.0 }, { 28, 62, 1.1 }, { -12, 64, 0.9 }, { -40, 52, 0.95 }, { 20, -48, 0.9 } } do
		addTree(origin, Vector3.new(t[1], 0, t[2]), t[3], decor)
	end
	for _, b in { { -48, -34, 1.0 }, { 30, -56, 1.1 }, { 56, 44, 0.9 }, { -16, 56, 1.0 }, { 8, -40, 0.85 } } do
		addBush(origin, Vector3.new(b[1], 0, b[2]), b[3], decor)
	end
	for _, r in { { -34, -30, 1.2 }, { 34, -44, 0.9 }, { 62, 2, 1.0 }, { -58, 26, 0.8 } } do
		addRock(origin, Vector3.new(r[1], 0, r[2]), r[3], decor)
	end
	local flowerColors = { Color3.fromRGB(255, 138, 160), Color3.fromRGB(255, 214, 102), Color3.fromRGB(160, 190, 255), Color3.fromRGB(255, 255, 255) }
	for i = 1, 22 do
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

	skinPart(flatDisc('Stage', 27, 0.22, Color3.fromRGB(236, 242, 254), Enum.Material.Marble, origin + Vector3.new(0, 0.63, 0), base), 'deck')
	skinPart(flatDisc('StageRing', 30, 0.18, skin.accent, Enum.Material.Neon, origin + Vector3.new(0, 0.58, 0), base), 'accent').Transparency = 0.35
	flatDisc('StageCore', 11, 0.26, Color3.fromRGB(255, 197, 61), Enum.Material.Neon, origin + Vector3.new(0, 0.66, 0), base).Transparency = 0.35

	local pondPos = origin + Vector3.new(-38, 0, -42)
	flatDisc('PondRim', 18, 0.5, STONE, Enum.Material.Slate, pondPos + Vector3.new(0, 0.1, 0), base)
	flatDisc('PondWater', 15, 0.2, Color3.fromRGB(74, 178, 240), Enum.Material.Glass, pondPos + Vector3.new(0, 0.3, 0), base).Transparency = 0.25
	for i, off in { Vector3.new(-2.5, 0, 1.5), Vector3.new(2.8, 0, -2.2), Vector3.new(0.6, 0, 3.6) } do
		flatDisc('LilyPad', 2.0, 0.08, Color3.fromRGB(74, 172, 100), Enum.Material.SmoothPlastic, pondPos + off + Vector3.new(0, 0.42, 0), base)
		if i == 1 then
			sphere('Lily', 0.7, Color3.fromRGB(255, 150, 200), Enum.Material.SmoothPlastic, pondPos + off + Vector3.new(0, 0.75, 0), base)
		end
	end
	for i = 1, 4 do
		local angle = i * 1.6
		uprightCyl('Reed', 0.16, 2.2 + (i % 2) * 0.6, Color3.fromRGB(88, 160, 100), Enum.Material.Grass, pondPos + Vector3.new(math.cos(angle) * 8.4, 1.1, math.sin(angle) * 8.4), base)
	end
	block('Dock', Vector3.new(2.2, 0.3, 5), WOOD, Enum.Material.WoodPlanks, CFrame.new(pondPos + Vector3.new(0, 0.55, 9.2)), base)
	for _, side in { -1, 1 } do
		uprightCyl('DockPost', 0.4, 1.6, WOOD, Enum.Material.Wood, pondPos + Vector3.new(side * 1.0, 0.5, 11.4), base)
	end

	local fallCliff = skinPart(block('FallCliff', Vector3.new(16, 9, 8), STONE, Enum.Material.Slate, CFrame.new(origin + Vector3.new(-38, 4.5, -54)), base, true), 'cliff')
	fallCliff.CastShadow = true
	skinPart(block('FallCliffTop', Vector3.new(15, 0.4, 7), skin.grass, Enum.Material.Grass, CFrame.new(origin + Vector3.new(-38, 9.1, -54)), base), 'grass')
	waterfallInto(origin + Vector3.new(-38, 9, -50.2), origin + Vector3.new(-38, 0.7, -49.4), 6, base)
	block('FallStream', Vector3.new(5, 0.3, 6), WATER, Enum.Material.Glass, CFrame.new(origin + Vector3.new(-38, 0.5, -46.5)), base, false, 0.3)

	for _, bp in { Vector3.new(-37, 0.5, 8.6), Vector3.new(-38.6, 0.5, 7.2) } do
		uprightCyl('Barrel', 1.7, 2.0, WOOD, Enum.Material.Wood, origin + bp + Vector3.new(0, 1.0, 0), base)
		flatDisc('BarrelBand', 1.8, 0.16, METAL, Enum.Material.Metal, origin + bp + Vector3.new(0, 0.5, 0), base)
		flatDisc('BarrelBand', 1.8, 0.16, METAL, Enum.Material.Metal, origin + bp + Vector3.new(0, 1.5, 0), base)
	end
	for _, cp in { Vector3.new(-42, 0.5, 9), Vector3.new(-43.8, 0.5, 6.4) } do
		block('Crate', Vector3.new(1.7, 1.7, 1.7), WOOD, Enum.Material.WoodPlanks, CFrame.new(origin + cp + Vector3.new(0, 0.85, 0)), base)
		block('CrateTop', Vector3.new(1.8, 0.16, 1.8), Color3.fromRGB(200, 158, 110), Enum.Material.Wood, CFrame.new(origin + cp + Vector3.new(0, 1.74, 0)), base)
	end
	uprightCyl('HayBale', 1.5, 1.4, Color3.fromRGB(232, 200, 112), Enum.Material.Fabric, origin + Vector3.new(43, 1.2, 9.2), base)

	local barnPos = origin + Vector3.new(32, 0, 55)
	block('BarnFloor', Vector3.new(9, 0.4, 7), Color3.fromRGB(200, 174, 132), Enum.Material.WoodPlanks, CFrame.new(barnPos + Vector3.new(0, 0.2, 0)), base, true)
	for _, off in { Vector3.new(-4, 0, -3), Vector3.new(4, 0, -3), Vector3.new(-4, 0, 3), Vector3.new(4, 0, 3) } do
		block('BarnPost', Vector3.new(0.5, 4.6, 0.5), Color3.fromRGB(172, 130, 90), Enum.Material.Wood, CFrame.new(barnPos + off + Vector3.new(0, 2.5, 0)), base)
	end
	block('BarnBack', Vector3.new(9, 4.4, 0.4), Color3.fromRGB(182, 80, 70), Enum.Material.WoodPlanks, CFrame.new(barnPos + Vector3.new(0, 2.4, 3.3)), base)
	for _, side in { -1, 1 } do
		block('BarnSide', Vector3.new(0.4, 4.4, 7), Color3.fromRGB(182, 80, 70), Enum.Material.WoodPlanks, CFrame.new(barnPos + Vector3.new(side * 4.3, 2.4, 0)), base)
		block('BarnRoof', Vector3.new(5.6, 0.4, 7.8), Color3.fromRGB(154, 62, 56), Enum.Material.Slate, CFrame.new(barnPos + Vector3.new(side * 2.3, 5.9, 0)) * CFrame.Angles(0, 0, math.rad(side * 34)), base)
	end
	block('BarnRidge', Vector3.new(1.0, 0.5, 7.9), Color3.fromRGB(124, 50, 48), Enum.Material.Slate, CFrame.new(barnPos + Vector3.new(0, 7.5, 0)), base)
	uprightCyl('HayBale', 1.4, 1.3, Color3.fromRGB(232, 200, 112), Enum.Material.Fabric, barnPos + Vector3.new(-2.6, 0.95, -1.4), base)

	for _, side in { -1, 1 } do
		uprightCyl('ArchPost', 1.0, 7.2, WOOD, Enum.Material.Wood, origin + Vector3.new(-6 + side * 5.0, 3.6, 36), base)
	end
	block('ArchBeam', Vector3.new(12.4, 1.1, 1.1), Color3.fromRGB(182, 138, 96), Enum.Material.WoodPlanks, CFrame.new(origin + Vector3.new(-6, 7.4, 36)), base)
	skinPart(block('ArchGlow', Vector3.new(9.6, 0.22, 0.3), skin.accent, Enum.Material.Neon, CFrame.new(origin + Vector3.new(-6, 6.75, 36)), base), 'accent')
	for i, sp in { Vector3.new(-6, 0.12, 34.4), Vector3.new(-7.4, 0.12, 30.2), Vector3.new(-5.6, 0.12, 26), Vector3.new(-6.8, 0.12, 21.8), Vector3.new(-5.4, 0.12, 17.6) } do
		flatDisc('Stone', 2.6 + (i % 2) * 0.5, 0.22, STONE, Enum.Material.Slate, origin + sp, base)
	end

	for _, mp in { Vector3.new(-60, 0, -12), Vector3.new(62, 0, -6), Vector3.new(-12, 0, -62), Vector3.new(58, 0, 32) } do
		uprightCyl('MushroomStem', 0.7, 1.2, Color3.fromRGB(244, 238, 224), Enum.Material.SmoothPlastic, origin + mp + Vector3.new(0, 0.6, 0), base)
		sphere('MushroomCap', 2.0, Color3.fromRGB(236, 82, 90), Enum.Material.SmoothPlastic, origin + mp + Vector3.new(0, 1.5, 0), base)
	end

	for i, bp in { Vector3.new(-28, 0, -24), Vector3.new(16, 0, -30), Vector3.new(-48, 0, 30), Vector3.new(8, 0, 52) } do
		local basePos = origin + bp
		uprightCyl('BalloonString', 0.08, 7.4, Color3.fromRGB(90, 98, 116), Enum.Material.SmoothPlastic, basePos + Vector3.new(0, 3.7, 0), base)
		local balloon = sphere('Balloon', 2.4, flowerColors[(i % #flowerColors) + 1], Enum.Material.SmoothPlastic, basePos + Vector3.new(0, 8.3, 0), base)
		bob(balloon, 0.35, 1.1)
	end

	for i = 1, 7 do
		local a = i * 0.9 + 0.3
		local r = 64 + (i % 3) * 8
		local lantern = sphere('Lantern', 1.2, Color3.fromRGB(255, 214, 128), Enum.Material.Neon, origin + Vector3.new(math.cos(a) * r, 14 + (i % 3) * 5, math.sin(a) * r), base)
		lantern.Transparency = 0.1
		bob(lantern, 1.4, 0.7 + (i % 2) * 0.2)
		block('LanternRibbon', Vector3.new(0.1, 6, 0.1), Color3.fromRGB(255, 240, 200), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(math.cos(a) * r, 19 + (i % 3) * 5, math.sin(a) * r)), base).Transparency = 0.5
	end

	for i = 1, 26 do
		local a = i * 0.72
		local r = 180 + (i % 6) * 40
		local star = sphere('Star', 0.9 + (i % 3) * 0.4, Color3.fromRGB(255, 250, 230), Enum.Material.Neon, origin + Vector3.new(math.cos(a) * r, 220 + (i % 5) * 18, math.sin(a) * r), base)
		star.Transparency = 0.2
	end

	for i, fp in { Vector3.new(-260, -26, -240), Vector3.new(270, 6, -200), Vector3.new(-170, 36, 280), Vector3.new(230, 64, 250), Vector3.new(0, 96, -330), Vector3.new(-320, 44, 40), Vector3.new(320, 20, 70) } do
		local sky = Instance.new('Model')
		sky.Name = 'SkyIsland'
		sky.Parent = base
		local pos = origin + fp
		local size = 54 + (i % 3) * 18
		local rock = skinPart(flatDisc('Rock', size, 12, skin.cliff, Enum.Material.Slate, pos, sky), 'cliff')
		skinPart(sphere('RockLow', size * 0.86, skin.cliff, Enum.Material.Slate, pos + Vector3.new(0, -16, 0), sky), 'cliff')
		skinPart(flatDisc('Top', size - 2, 2.6, skin.grass, Enum.Material.Grass, pos + Vector3.new(0, 7, 0), sky), 'grass')
		addTree(pos + Vector3.new(0, 8.4, 0), Vector3.new(0, 0, 0), 2.2 + (i % 2) * 0.6, sky)
		if i == 2 then
			block('SkyFall', Vector3.new(4, 34, 1), WATER, Enum.Material.Glass, CFrame.new(pos + Vector3.new(0, -10, -size * 0.42)), sky, false, 0.3)
		end
		sky.PrimaryPart = rock
		bob(sky, 1.8, 0.4)
	end
	for i = 1, 7 do
		local angle = i * 1.15 + 0.4
		local cloud = sphere('CloudHigh', 34 + (i % 2) * 14, Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, origin + Vector3.new(math.cos(angle) * 190, 46 + i * 12, math.sin(angle) * 190), base, 0.35)
		bob(cloud, 2.6, 0.28)
	end

	for i, cp in { Vector3.new(-32, 0, -58), Vector3.new(52, 0, -32), Vector3.new(64, 0, 6), Vector3.new(-58, 0, -18), Vector3.new(2, 0, 60) } do
		crystalCluster(origin + cp, i, base, 1)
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
				flatDisc('FeederBowl', 4.0, 0.45, Color3.fromRGB(210, 218, 230), Enum.Material.Metal, p + Vector3.new(0, 0.85, 3.1), model)
				flatDisc('FeederFood', 2.8, 0.5, Color3.fromRGB(200, 146, 88), Enum.Material.SmoothPlastic, p + Vector3.new(0, 0.9, 3.1), model)
			elseif id == 'mint' then
				block('MintBase', Vector3.new(5.6, 1.0, 5.6), METAL, Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 0.5, 0)), model).CastShadow = true
				block('MintPress', Vector3.new(4.4, 4.0 + level * 0.2, 2.4), Color3.fromRGB(76, 90, 126), Enum.Material.Metal, CFrame.new(p + Vector3.new(0, 3.0, 0)), model)
				block('MintSlot', Vector3.new(1.6, 0.9, 2.8), Color3.fromRGB(255, 208, 70), Enum.Material.Neon, CFrame.new(p + Vector3.new(0, 2.1, 1.4)), model)
				local coin = faceDisc('MintCoin', 2.8, 0.4, Color3.fromRGB(255, 208, 70), Enum.Material.Neon, p + Vector3.new(0, 5.4, 0), model)
				spin(coin, 1.8, 'y')
			elseif id == 'shrine' then
				skinPart(flatDisc('ShrineBase', 7.0, 0.8, STONE, Enum.Material.Slate, p + Vector3.new(0, 0.4, 0), model), 'deck')
				uprightCyl('ShrinePillar', 1.8, 2.8, Color3.fromRGB(124, 114, 166), Enum.Material.Metal, p + Vector3.new(0, 2.0, 0), model, true)
				local orb = sphere('ShrineOrb', 2.0 + level * 0.14, Color3.fromRGB(150, 112, 255), Enum.Material.Neon, p + Vector3.new(0, 5.2, 0), model)
				local light = Instance.new('PointLight')
				light.Color = Color3.fromRGB(150, 112, 255)
				light.Brightness = 1.3 + level * 0.1
				light.Range = 16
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
		uprightCyl('DeckPost', 0.7, 8, METAL, Enum.Material.Metal, p + Vector3.new(ox, -4.4, 0), model)
	end
	for _, oz in { -8, 8 } do
		uprightCyl('DeckPost', 0.7, 8, METAL, Enum.Material.Metal, p + Vector3.new(0, -4.4, oz), model)
	end
	railing(p + Vector3.new(-10.4, 0.4, -8.4), p + Vector3.new(10.4, 0.4, -8.4), model, DARKWOOD, 2.2)
	railing(p + Vector3.new(-10.4, 0.4, 8.4), p + Vector3.new(10.4, 0.4, 8.4), model, DARKWOOD, 2.2)
	railing(p + Vector3.new(10.4, 0.4, -8.4), p + Vector3.new(10.4, 0.4, 8.4), model, DARKWOOD, 2.2)
	railing(p + Vector3.new(-10.4, 0.4, -8.4), p + Vector3.new(-10.4, 0.4, 8.4), model, DARKWOOD, 2.2)
	addLamp(p + Vector3.new(-8, 0.4, -6), skin.accent, model)
	sphere('DeckOrb', 1.6, skin.accent, Enum.Material.Neon, p + Vector3.new(0, 2.6, 0), model)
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
		local posTable = if state.decor and state.decor.pos then state.decor.pos[slot] else nil
		local posText = if posTable then tostring(posTable.x) .. ',' .. tostring(posTable.z) .. ',' .. tostring(posTable.rot) else ''
		extrasSigParts[#extrasSigParts + 1] = 's' .. tostring(slot) .. ':' .. tostring(if slots then slots[slot] or '' else '') .. '@' .. posText
	end
	local extrasSig = table.concat(extrasSigParts, '|') .. '|deck:' .. tostring(state.deck or 0)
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
