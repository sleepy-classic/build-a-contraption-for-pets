--!strict

local Config = script.Parent.Config
local Parts = require(Config.Parts)

local PartFactory = {}

local function part(
	name: string,
	shape: Enum.PartType,
	color: Color3,
	material: Enum.Material,
	size: Vector3,
	cf: CFrame,
	parent: Instance
): Part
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
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function plate(name: string, color: Color3, size: Vector3, cf: CFrame, parent: Instance, material: Enum.Material?): Part
	return part(name, Enum.PartType.Block, color, material or Enum.Material.SmoothPlastic, size, cf, parent)
end

local function box(name: string, color: Color3, material: Enum.Material, size: Vector3, pos: Vector3, parent: Instance): Part
	return plate(name, color, size, CFrame.new(pos), parent, material)
end

local function bolt(color: Color3, pos: Vector3, parent: Instance): Part
	return plate('Bolt', color, Vector3.new(0.28, 0.28, 0.28), CFrame.new(pos), parent, Enum.Material.Metal)
end

local builders: { [string]: (any, Model, Model?) -> () } = {}

builders.domino = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(6.8, 0.4, 2.6), Vector3.new(0, 0.2, 0), model)
	box('BaseInset', Color3.fromRGB(70, 78, 102), Enum.Material.Metal, Vector3.new(6.2, 0.16, 1.8), Vector3.new(0, 0.46, 0), model)
	box('Rail', def.color2, Enum.Material.Metal, Vector3.new(6.4, 0.42, 0.3), Vector3.new(0, 0.68, 1.05), model)
	box('Rail', def.color2, Enum.Material.Metal, Vector3.new(6.4, 0.42, 0.3), Vector3.new(0, 0.68, -1.05), model)
	for i = 1, 8 do
		local x = -2.95 + (i - 1) * 0.84
		box('Domino' .. i, def.color, Enum.Material.SmoothPlastic, Vector3.new(0.6, 1.5, 1.0), Vector3.new(x, 1.22, 0), model)
	end
	box('Glow', def.color, Enum.Material.Neon, Vector3.new(6.2, 0.1, 0.2), Vector3.new(0, 0.5, 1.18), model).Transparency = 0.2
	bolt(def.color2, Vector3.new(-3.1, 0.5, -1.05), model)
	bolt(def.color2, Vector3.new(3.1, 0.5, -1.05), model)
end

builders.fan = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(3.4, 0.4, 3.0), Vector3.new(0, 0.2, 0), model)
	box('BaseTrim', def.color, Enum.Material.Metal, Vector3.new(3.0, 0.22, 2.6), Vector3.new(0, 0.48, 0), model)
	box('Column', def.color, Enum.Material.Metal, Vector3.new(0.8, 0.7, 0.8), Vector3.new(0, 0.85, 0), model)
	box('HousingTop', def.color2, Enum.Material.Metal, Vector3.new(4.2, 0.32, 0.6), Vector3.new(0, 4.25, 0), model)
	box('HousingBottom', def.color2, Enum.Material.Metal, Vector3.new(4.2, 0.32, 0.6), Vector3.new(0, 1.2, 0), model)
	box('HousingSide', def.color2, Enum.Material.Metal, Vector3.new(0.32, 3.1, 0.6), Vector3.new(-1.95, 2.72, 0), model)
	box('HousingSide', def.color2, Enum.Material.Metal, Vector3.new(0.32, 3.1, 0.6), Vector3.new(1.95, 2.72, 0), model)
	box('BackPanel', Color3.fromRGB(58, 66, 90), Enum.Material.Metal, Vector3.new(3.6, 2.9, 0.24), Vector3.new(0, 2.72, 0.85), model)
	box('CageBar', def.color2, Enum.Material.Metal, Vector3.new(3.7, 0.14, 0.14), Vector3.new(0, 1.75, -0.95), model)
	box('CageBar', def.color2, Enum.Material.Metal, Vector3.new(3.7, 0.14, 0.14), Vector3.new(0, 2.72, -0.95), model)
	box('CageBar', def.color2, Enum.Material.Metal, Vector3.new(3.7, 0.14, 0.14), Vector3.new(0, 3.7, -0.95), model)
	box('CageBar', def.color2, Enum.Material.Metal, Vector3.new(0.14, 3.1, 0.14), Vector3.new(0, 2.72, -0.95), model)
	box('Button', def.color, Enum.Material.Neon, Vector3.new(0.4, 0.18, 0.4), Vector3.new(1.1, 0.62, 1.1), model)
	box('Button', def.color2, Enum.Material.Metal, Vector3.new(0.4, 0.18, 0.4), Vector3.new(-1.1, 0.62, 1.1), model)
	local spinner = Instance.new('Model')
	spinner.Name = 'Spinner'
	spinner.Parent = model
	local hub = plate('Hub', def.color2, Vector3.new(0.9, 0.9, 0.5), CFrame.new(0, 2.72, 0), spinner, Enum.Material.Metal)
	for i = 0, 3 do
		plate('Blade', def.color, Vector3.new(0.95, 2.3, 0.16), CFrame.new(0, 2.72, 0) * CFrame.Angles(0, 0, i * math.pi / 4), spinner, Enum.Material.SmoothPlastic)
	end
	spinner.PrimaryPart = hub
	spinner.WorldPivot = CFrame.new(0, 2.72, 0)
end

builders.trampoline = function(def, model)
	for _, offset in { Vector3.new(-2.5, 0, -2.5), Vector3.new(2.5, 0, -2.5), Vector3.new(-2.5, 0, 2.5), Vector3.new(2.5, 0, 2.5) } do
		box('Leg', def.color2, Enum.Material.Metal, Vector3.new(0.6, 0.8, 0.6), Vector3.new(offset.X, 0.4, offset.Z), model)
		box('CornerPad', def.color2, Enum.Material.SmoothPlastic, Vector3.new(0.9, 0.35, 0.9), Vector3.new(offset.X, 0.95, offset.Z), model)
	end
	box('Frame', def.color, Enum.Material.Metal, Vector3.new(6.2, 0.45, 0.65), Vector3.new(0, 0.82, 2.75), model)
	box('Frame', def.color, Enum.Material.Metal, Vector3.new(6.2, 0.45, 0.65), Vector3.new(0, 0.82, -2.75), model)
	box('Frame', def.color, Enum.Material.Metal, Vector3.new(0.65, 0.45, 4.9), Vector3.new(2.75, 0.82, 0), model)
	box('Frame', def.color, Enum.Material.Metal, Vector3.new(0.65, 0.45, 4.9), Vector3.new(-2.75, 0.82, 0), model)
	for _, offset in { Vector3.new(0, 0, 2.2), Vector3.new(0, 0, -2.2), Vector3.new(2.2, 0, 0), Vector3.new(-2.2, 0, 0) } do
		box('Spring', def.color2, Enum.Material.Metal, Vector3.new(0.5, 0.3, 0.5), Vector3.new(offset.X, 0.76, offset.Z), model)
	end
	local mat = plate('Mat', def.color2, Vector3.new(5.0, 0.25, 5.0), CFrame.new(0, 1.0, 0), model, Enum.Material.Neon)
	mat.Transparency = 0.15
	box('MatStripe', def.color, Enum.Material.Neon, Vector3.new(4.4, 0.12, 0.4), Vector3.new(0, 1.16, 0), model)
end

builders.clover = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(3.2, 0.4, 3.2), Vector3.new(0, 0.2, 0), model)
	box('BaseTrim', def.color, Enum.Material.Metal, Vector3.new(2.5, 0.28, 2.5), Vector3.new(0, 0.54, 0), model)
	box('Pole', def.color, Enum.Material.Metal, Vector3.new(0.45, 1.9, 0.45), Vector3.new(0, 1.6, 0), model)
	box('PoleCollar', def.color2, Enum.Material.Neon, Vector3.new(0.75, 0.2, 0.75), Vector3.new(0, 2.48, 0), model).Transparency = 0.2
	for i = 0, 3 do
		local a = i * math.pi / 2
		local px = math.cos(a) * 0.7
		local pz = math.sin(a) * 0.7
		box('Petal', def.color, Enum.Material.SmoothPlastic, Vector3.new(0.9, 0.2, 0.9), Vector3.new(px, 0.66, pz), model)
	end
	local spinner = Instance.new('Model')
	spinner.Name = 'Spinner'
	spinner.Parent = model
	local hub = plate('Hub', def.color, Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 2.8, 0), spinner, Enum.Material.SmoothPlastic)
	for i = 0, 3 do
		local a = i * math.pi / 2
		local lx = math.cos(a) * 1.25
		local lz = math.sin(a) * 1.25
		plate('Stem', def.color, Vector3.new(0.5, 0.24, 0.24), CFrame.new(lx * 0.6, 2.8, lz * 0.6) * CFrame.Angles(0, -a, 0), spinner, Enum.Material.SmoothPlastic)
		plate('Leaf', def.color2, Vector3.new(1.35, 0.3, 1.35), CFrame.new(lx, 2.8, lz) * CFrame.Angles(0, math.rad(45), 0), spinner, Enum.Material.Neon)
	end
	spinner.PrimaryPart = hub
	spinner.WorldPivot = CFrame.new(0, 2.8, 0)
end

builders.magnet = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(3.8, 0.4, 2.4), Vector3.new(0, 0.2, 0), model)
	box('BaseTrim', def.color, Enum.Material.Metal, Vector3.new(3.2, 0.22, 1.9), Vector3.new(0, 0.48, 0), model)
	box('North', Color3.fromRGB(255, 90, 110), Enum.Material.SmoothPlastic, Vector3.new(1.0, 2.4, 1.1), Vector3.new(-1.15, 1.65, 0), model)
	box('South', Color3.fromRGB(74, 107, 255), Enum.Material.SmoothPlastic, Vector3.new(1.0, 2.4, 1.1), Vector3.new(1.15, 1.65, 0), model)
	for _, side in { -1, 1 } do
		box('Coil', def.color2, Enum.Material.Metal, Vector3.new(1.25, 0.22, 1.3), Vector3.new(side * 1.15, 1.15, 0), model)
		box('Coil', def.color2, Enum.Material.Metal, Vector3.new(1.25, 0.22, 1.3), Vector3.new(side * 1.15, 2.05, 0), model)
		box('Coil', def.color2, Enum.Material.Metal, Vector3.new(1.25, 0.22, 1.3), Vector3.new(side * 1.15, 2.85, 0), model)
	end
	box('Bridge', Color3.fromRGB(200, 208, 220), Enum.Material.Metal, Vector3.new(3.7, 0.75, 1.15), Vector3.new(0, 3.25, 0), model)
	box('BridgeCap', def.color2, Enum.Material.Metal, Vector3.new(1.2, 0.3, 1.3), Vector3.new(-1.15, 3.75, 0), model)
	box('BridgeCap', def.color2, Enum.Material.Metal, Vector3.new(1.2, 0.3, 1.3), Vector3.new(1.15, 3.75, 0), model)
	box('Lead', Color3.fromRGB(255, 200, 90), Enum.Material.Metal, Vector3.new(0.22, 1.1, 0.22), Vector3.new(0, 0.95, 1.15), model)
	bolt(def.color2, Vector3.new(-1.65, 0.5, 1.0), model)
	bolt(def.color2, Vector3.new(1.65, 0.5, 1.0), model)
	local pulse = plate('Pulse', def.color, Vector3.new(3.4, 3.4, 3.4), CFrame.new(0, 1.7, 0), model, Enum.Material.Neon)
	pulse.Transparency = 1
end

builders.spring = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(3.2, 0.35, 3.2), Vector3.new(0, 0.18, 0), model)
	plate('BaseGlow', def.color, Vector3.new(3.5, 0.1, 3.5), CFrame.new(0, 0.4, 0), model, Enum.Material.Neon).Transparency = 0.25
	for _, off in { Vector3.new(-1.25, 0, -1.25), Vector3.new(1.25, 0, -1.25), Vector3.new(-1.25, 0, 1.25), Vector3.new(1.25, 0, 1.25) } do
		box('GuideRod', Color3.fromRGB(196, 206, 224), Enum.Material.Metal, Vector3.new(0.22, 2.6, 0.22), Vector3.new(off.X, 1.6, off.Z), model)
	end
	for i = 1, 5 do
		plate('Coil' .. i, def.color, Vector3.new(2.4, 0.28, 2.4), CFrame.new(0, 0.62 + (i - 1) * 0.42, 0) * CFrame.Angles(0, i * 0.16, 0), model, Enum.Material.Metal)
	end
	local top = plate('Top', def.color2, Vector3.new(2.9, 0.4, 2.9), CFrame.new(0, 2.95, 0), model, Enum.Material.Metal)
	top.CastShadow = false
	box('TopStripe', def.color, Enum.Material.Neon, Vector3.new(1.9, 0.1, 0.3), Vector3.new(0, 3.2, 0), model)
end

builders.rocket = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(3.8, 0.35, 3.8), Vector3.new(0, 0.18, 0), model)
	box('Pad', Color3.fromRGB(88, 98, 126), Enum.Material.Metal, Vector3.new(2.9, 0.24, 2.9), Vector3.new(0, 0.48, 0), model)
	for _, off in { Vector3.new(-1.3, 0, -1.3), Vector3.new(1.3, 0, -1.3), Vector3.new(-1.3, 0, 1.3), Vector3.new(1.3, 0, 1.3) } do
		plate('Clamp', def.color, Vector3.new(0.4, 0.8, 0.4), CFrame.new(off.X, 0.85, off.Z) * CFrame.Angles(0, 0, math.rad(off.X * 14)), model, Enum.Material.Metal)
	end
	local rocket = Instance.new('Model')
	rocket.Name = 'Rocket'
	rocket.Parent = model
	local body = plate('Body', Color3.fromRGB(244, 248, 255), Vector3.new(1.4, 2.6, 1.4), CFrame.new(0, 2.3, 0), rocket, Enum.Material.Metal)
	box('Band', def.color, Enum.Material.SmoothPlastic, Vector3.new(1.56, 0.4, 1.56), Vector3.new(0, 1.5, 0), rocket)
	box('Band', def.color, Enum.Material.SmoothPlastic, Vector3.new(1.56, 0.22, 1.56), Vector3.new(0, 2.9, 0), rocket)
	box('Window', def.color2, Enum.Material.Neon, Vector3.new(0.55, 0.55, 0.2), Vector3.new(0, 2.3, -0.75), rocket)
	box('Nose', def.color, Enum.Material.SmoothPlastic, Vector3.new(1.0, 0.6, 1.0), Vector3.new(0, 3.85, 0), rocket)
	box('NoseTip', def.color2, Enum.Material.Neon, Vector3.new(0.5, 0.4, 0.5), Vector3.new(0, 4.3, 0), rocket)
	for _, side in { -1, 1 } do
		box('Fin', def.color, Enum.Material.SmoothPlastic, Vector3.new(0.16, 1.3, 1.0), Vector3.new(side * 0.8, 1.35, 0), rocket)
		box('Fin', def.color, Enum.Material.SmoothPlastic, Vector3.new(1.0, 1.3, 0.16), Vector3.new(0, 1.35, side * 0.8), rocket)
	end
	box('Engine', Color3.fromRGB(88, 98, 126), Enum.Material.Metal, Vector3.new(0.95, 0.45, 0.95), Vector3.new(0, 0.85, 0), rocket)
	rocket.PrimaryPart = body
	rocket.WorldPivot = CFrame.new(0, 2.3, 0)
	local flame = plate('Flame', Color3.fromRGB(255, 170, 60), Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 0.5, 0), model, Enum.Material.Neon)
	flame.Transparency = 0.25
end

builders.gong = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(4.8, 0.42, 2.0), Vector3.new(0, 0.21, 0), model)
	box('BaseTrim', def.color, Enum.Material.Metal, Vector3.new(4.2, 0.22, 1.5), Vector3.new(0, 0.5, 0), model)
	for _, side in { -1, 1 } do
		box('Post', def.color, Enum.Material.Metal, Vector3.new(0.55, 3.7, 0.55), Vector3.new(side * 2.05, 2.4, 0), model)
		box('PostFoot', def.color2, Enum.Material.Metal, Vector3.new(0.95, 0.4, 0.95), Vector3.new(side * 2.05, 0.65, 0), model)
		box('PostCap', def.color2, Enum.Material.Neon, Vector3.new(0.75, 0.35, 0.75), Vector3.new(side * 2.05, 4.4, 0), model)
		box('Rope', def.color2, Enum.Material.SmoothPlastic, Vector3.new(0.14, 0.8, 0.14), Vector3.new(side * 0.85, 3.75, 0), model)
		plate('Brace', def.color, Vector3.new(0.35, 1.4, 0.4), CFrame.new(side * 1.55, 3.7, 0) * CFrame.Angles(0, 0, math.rad(side * 38)), model, Enum.Material.Metal)
	end
	box('Beam', def.color, Enum.Material.Metal, Vector3.new(4.9, 0.5, 0.65), Vector3.new(0, 4.2, 0), model)
	plate('Disc', def.color, Vector3.new(2.6, 2.6, 0.45), CFrame.new(0, 2.1, 0), model, Enum.Material.Neon)
	plate('DiscCenter', def.color2, Vector3.new(0.9, 0.9, 0.5), CFrame.new(0, 2.1, 0), model, Enum.Material.Metal)
	bolt(def.color, Vector3.new(-2.05, 0.5, 0.72), model)
	bolt(def.color, Vector3.new(2.05, 0.5, 0.72), model)
end

builders.slingshot = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(2.6, 0.35, 2.6), Vector3.new(0, 0.18, 0), model)
	box('BasePlate', def.color, Enum.Material.Wood, Vector3.new(2.0, 0.2, 2.0), Vector3.new(0, 0.45, 0), model)
	box('Handle', def.color, Enum.Material.Wood, Vector3.new(0.55, 1.61, 0.55), Vector3.new(0, 1.24, 0), model)
	plate('Arm', def.color, Vector3.new(0.4, 1.5, 0.4), CFrame.new(-0.5, 2.5, 0) * CFrame.Angles(0, 0, math.rad(22)), model, Enum.Material.Wood)
	plate('Arm', def.color, Vector3.new(0.4, 1.5, 0.4), CFrame.new(0.5, 2.5, 0) * CFrame.Angles(0, 0, math.rad(-22)), model, Enum.Material.Wood)
	box('Tip', def.color2, Enum.Material.Metal, Vector3.new(0.32, 0.42, 0.32), Vector3.new(-0.83, 3.16, 0), model)
	box('Tip', def.color2, Enum.Material.Metal, Vector3.new(0.32, 0.42, 0.32), Vector3.new(0.83, 3.16, 0), model)
	plate('Band', Color3.fromRGB(255, 110, 110), Vector3.new(1.72, 0.16, 0.18), CFrame.new(0, 3.12, 0), model, Enum.Material.SmoothPlastic)
	plate('Pouch', def.color2, Vector3.new(0.68, 0.68, 0.32), CFrame.new(0, 3.12, 0), model, Enum.Material.SmoothPlastic)
	box('AmmoCrate', Color3.fromRGB(150, 108, 74), Enum.Material.WoodPlanks, Vector3.new(0.95, 0.7, 0.95), Vector3.new(1.55, 0.55, 0.8), model)
	box('Ammo', def.color2, Enum.Material.Neon, Vector3.new(0.2, 0.2, 0.2), Vector3.new(1.4, 1.0, 0.95), model)
	box('Ammo', def.color, Enum.Material.Neon, Vector3.new(0.2, 0.2, 0.2), Vector3.new(1.72, 1.0, 0.68), model)
end

builders.pendulum = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(4.4, 0.4, 3.2), Vector3.new(0, 0.2, 0), model)
	box('BaseTrim', def.color, Enum.Material.Metal, Vector3.new(3.8, 0.22, 2.6), Vector3.new(0, 0.48, 0), model)
	for _, side in { -1, 1 } do
		box('Post', def.color, Enum.Material.Metal, Vector3.new(0.5, 4.3, 0.5), Vector3.new(side * 2.25, 2.55, 0), model)
		box('PostFoot', def.color2, Enum.Material.Metal, Vector3.new(0.9, 0.4, 0.9), Vector3.new(side * 2.25, 0.65, 0), model)
		plate('Brace', def.color, Vector3.new(0.32, 1.3, 0.36), CFrame.new(side * 1.72, 4.1, 0) * CFrame.Angles(0, 0, math.rad(side * 38)), model, Enum.Material.Metal)
		box('Bracket', def.color2, Enum.Material.Metal, Vector3.new(0.5, 0.4, 0.7), Vector3.new(side * 0.55, 4.62, 0), model)
	end
	box('Beam', def.color, Enum.Material.Metal, Vector3.new(5.1, 0.5, 0.62), Vector3.new(0, 4.68, 0), model)
	box('BeamCap', def.color2, Enum.Material.Neon, Vector3.new(0.7, 0.55, 0.7), Vector3.new(-2.25, 4.68, 0), model)
	box('BeamCap', def.color2, Enum.Material.Neon, Vector3.new(0.7, 0.55, 0.7), Vector3.new(2.25, 4.68, 0), model)
	local swing = Instance.new('Model')
	swing.Name = 'Swing'
	swing.Parent = model
	local arm = plate('Arm', def.color, Vector3.new(0.3, 2.4, 0.3), CFrame.new(0, 3.35, 0), swing, Enum.Material.Metal)
	plate('Bob', def.color2, Vector3.new(1.15, 1.15, 1.15), CFrame.new(0, 1.55, 0), swing, Enum.Material.Neon)
	plate('BobCap', def.color, Vector3.new(1.4, 0.25, 1.4), CFrame.new(0, 2.2, 0), swing, Enum.Material.Metal)
	swing.PrimaryPart = arm
	swing.WorldPivot = CFrame.new(0, 4.5, 0)
end

builders.tesla = function(def, model)
	box('Base', def.color2, Enum.Material.Metal, Vector3.new(3.8, 0.4, 3.8), Vector3.new(0, 0.2, 0), model)
	plate('BaseGlow', def.color2, Vector3.new(4.0, 0.12, 4.0), CFrame.new(0, 0.44, 0), model, Enum.Material.Neon).Transparency = 0.35
	for _, off in { Vector3.new(-1.5, 0, -1.5), Vector3.new(1.5, 0, -1.5), Vector3.new(-1.5, 0, 1.5), Vector3.new(1.5, 0, 1.5) } do
		box('Insulator', def.color, Enum.Material.Metal, Vector3.new(0.32, 0.95, 0.32), Vector3.new(off.X, 0.85, off.Z), model)
		box('InsulatorTip', def.color2, Enum.Material.Neon, Vector3.new(0.34, 0.3, 0.34), Vector3.new(off.X, 1.45, off.Z), model)
	end
	for i = 1, 4 do
		local width = 1.95 - i * 0.2
		plate('Coil' .. i, def.color, Vector3.new(width, 0.32, width), CFrame.new(0, 0.72 + (i - 1) * 0.5, 0), model, Enum.Material.Metal)
	end
	box('Rod', Color3.fromRGB(196, 206, 224), Enum.Material.Metal, Vector3.new(0.28, 0.7, 0.28), Vector3.new(0, 2.72, 0), model)
	local orb = plate('Orb', def.color2, Vector3.new(1.6, 1.6, 1.6), CFrame.new(0, 3.5, 0), model, Enum.Material.Neon)
	orb.Transparency = 0.1
	bolt(def.color, Vector3.new(-1.75, 0.45, 1.75), model)
	bolt(def.color, Vector3.new(1.75, 0.45, 1.75), model)
end

function PartFactory.build(partId: string): Model
	local def = Parts.byId[partId]
	assert(def, 'unknown part ' .. tostring(partId))
	local model = Instance.new('Model')
	model.Name = 'Part_' .. partId
	model:SetAttribute('PartId', partId)
	local builder = builders[partId]
	if builder then
		builder(def, model, nil)
	end
	local collider = plate('Collider', Color3.new(1, 1, 1), Vector3.new(5.0, 2.4, 5.0), CFrame.new(0, 1.2, 0), model)
	collider.Transparency = 1
	collider.CanCollide = true
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return PartFactory
