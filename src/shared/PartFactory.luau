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

local builders: { [string]: (any, Model, Model?) -> () } = {}

builders.domino = function(def, model)
	plate('Base', def.color2, Vector3.new(7.4, 0.35, 1.8), CFrame.new(0, 0.18, 0), model, Enum.Material.Metal)
	for i = 1, 8 do
		part('Domino' .. i, Enum.PartType.Block, def.color, Enum.Material.SmoothPlastic, Vector3.new(0.3, 1.35, 0.85), CFrame.new(-2.8 + (i - 1) * 0.8, 0.85, 0), model)
	end
	plate('Glow', def.color, Vector3.new(7.0, 0.08, 0.2), CFrame.new(0, 0.4, -0.8), model, Enum.Material.Neon).Transparency = 0.2
end

builders.fan = function(def, model)
	plate('Base', def.color2, Vector3.new(3, 0.35, 3), CFrame.new(0, 0.18, 0), model, Enum.Material.Metal)
	plate('Pole', def.color, Vector3.new(0.35, 1.3, 0.35), CFrame.new(0, 0.95, 0), model, Enum.Material.Metal)
	local spinner = Instance.new('Model')
	spinner.Name = 'Spinner'
	spinner.Parent = model
	local hub = part('Hub', Enum.PartType.Ball, def.color, Enum.Material.Neon, Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 2.0, 0), spinner)
	part('Blade', Enum.PartType.Block, def.color, Enum.Material.SmoothPlastic, Vector3.new(2.2, 0.22, 0.12), CFrame.new(0, 2.0, 0), spinner)
	part('Blade', Enum.PartType.Block, def.color2, Enum.Material.SmoothPlastic, Vector3.new(2.2, 0.22, 0.12), CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0, math.rad(60)), spinner)
	part('Blade', Enum.PartType.Block, def.color, Enum.Material.SmoothPlastic, Vector3.new(2.2, 0.22, 0.12), CFrame.new(0, 2.0, 0) * CFrame.Angles(0, 0, math.rad(120)), spinner)
	spinner.PrimaryPart = hub
	spinner.WorldPivot = CFrame.new(0, 2.0, 0)
end

builders.trampoline = function(def, model)
	for _, offset in { Vector3.new(-2.4, 0, -2.4), Vector3.new(2.4, 0, -2.4), Vector3.new(-2.4, 0, 2.4), Vector3.new(2.4, 0, 2.4) } do
		plate('Leg', def.color2, Vector3.new(0.5, 0.7, 0.5), CFrame.new(offset.X, 0.35, offset.Z), model, Enum.Material.Metal)
	end
	part('Ring', Enum.PartType.Cylinder, def.color, Enum.Material.Metal, Vector3.new(0.45, 5.8, 5.8), CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.rad(90)), model)
	local mat = part('Mat', Enum.PartType.Cylinder, def.color2, Enum.Material.Neon, Vector3.new(0.2, 5.0, 5.0), CFrame.new(0, 0.98, 0) * CFrame.Angles(0, 0, math.rad(90)), model)
	mat.Transparency = 0.15
end

builders.clover = function(def, model)
	plate('Base', def.color2, Vector3.new(2.4, 0.35, 2.4), CFrame.new(0, 0.18, 0), model, Enum.Material.Metal)
	plate('Pole', def.color, Vector3.new(0.28, 2.3, 0.28), CFrame.new(0, 1.3, 0), model, Enum.Material.Metal)
	local spinner = Instance.new('Model')
	spinner.Name = 'Spinner'
	spinner.Parent = model
	local hub = part('Hub', Enum.PartType.Ball, def.color, Enum.Material.SmoothPlastic, Vector3.new(0.7, 0.7, 0.7), CFrame.new(0, 2.6, 0), spinner)
	for _, offset in { Vector3.new(1.15, 0, 0), Vector3.new(-1.15, 0, 0), Vector3.new(0, 0, 1.15), Vector3.new(0, 0, -1.15) } do
		part('Leaf', Enum.PartType.Ball, def.color2, Enum.Material.Neon, Vector3.new(1.5, 0.35, 1.5), CFrame.new(offset.X, 2.6, offset.Z), spinner)
	end
	spinner.PrimaryPart = hub
	spinner.WorldPivot = CFrame.new(0, 2.6, 0)
end

builders.magnet = function(def, model)
	plate('Base', def.color2, Vector3.new(3.4, 0.35, 1.8), CFrame.new(0, 0.18, 0), model, Enum.Material.Metal)
	plate('North', Color3.fromRGB(255, 90, 110), Vector3.new(0.8, 2.0, 0.8), CFrame.new(-1.05, 1.35, 0), model)
	plate('South', Color3.fromRGB(74, 107, 255), Vector3.new(0.8, 2.0, 0.8), CFrame.new(1.05, 1.35, 0), model)
	plate('Bridge', Color3.fromRGB(200, 208, 220), Vector3.new(2.9, 0.75, 0.8), CFrame.new(0, 2.75, 0), model, Enum.Material.Metal)
	part('Pulse', Enum.PartType.Ball, def.color, Enum.Material.Neon, Vector3.new(3, 3, 3), CFrame.new(0, 1.5, 0), model).Transparency = 1
end

builders.spring = function(def, model)
	plate('Base', def.color2, Vector3.new(2.8, 0.3, 2.8), CFrame.new(0, 0.15, 0), model, Enum.Material.Metal)
	for i = 1, 5 do
		part('Coil' .. i, Enum.PartType.Cylinder, def.color, Enum.Material.Metal, Vector3.new(0.28, 2.0, 2.0), CFrame.new(0, 0.5 + (i - 1) * 0.42, 0) * CFrame.Angles(0, 0, math.rad(90)), model)
	end
	plate('Top', def.color2, Vector3.new(2.8, 0.28, 2.8), CFrame.new(0, 2.65, 0), model)
end

builders.rocket = function(def, model)
	plate('Base', def.color2, Vector3.new(3, 0.3, 3), CFrame.new(0, 0.15, 0), model, Enum.Material.Metal)
	local rocket = Instance.new('Model')
	rocket.Name = 'Rocket'
	rocket.Parent = model
	local body = part('Body', Enum.PartType.Cylinder, Color3.fromRGB(245, 248, 255), Enum.Material.Metal, Vector3.new(2.4, 1.2, 1.2), CFrame.new(0, 2.1, 0) * CFrame.Angles(0, 0, math.rad(90)), rocket)
	part('Nose', Enum.PartType.Ball, def.color, Enum.Material.SmoothPlastic, Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 3.65, 0), rocket)
	part('Fin', Enum.PartType.Block, def.color, Enum.Material.SmoothPlastic, Vector3.new(0.12, 1.1, 0.9), CFrame.new(0.85, 1.3, 0), rocket)
	part('Fin', Enum.PartType.Block, def.color, Enum.Material.SmoothPlastic, Vector3.new(0.12, 1.1, 0.9), CFrame.new(-0.85, 1.3, 0), rocket)
	part('Fin', Enum.PartType.Block, def.color, Enum.Material.SmoothPlastic, Vector3.new(0.9, 1.1, 0.12), CFrame.new(0, 1.3, 0.85), rocket)
	rocket.PrimaryPart = body
	rocket.WorldPivot = CFrame.new(0, 2.1, 0)
	part('Flame', Enum.PartType.Ball, Color3.fromRGB(255, 170, 60), Enum.Material.Neon, Vector3.new(1.0, 1.0, 1.0), CFrame.new(0, 0.7, 0), model).Transparency = 0.25
end

builders.gong = function(def, model)
	plate('Post', def.color2, Vector3.new(0.3, 2.8, 0.3), CFrame.new(-1.7, 1.4, 0), model, Enum.Material.Metal)
	plate('Post', def.color2, Vector3.new(0.3, 2.8, 0.3), CFrame.new(1.7, 1.4, 0), model, Enum.Material.Metal)
	plate('Bar', def.color2, Vector3.new(3.9, 0.3, 0.3), CFrame.new(0, 2.8, 0), model, Enum.Material.Metal)
	part('Disc', Enum.PartType.Ball, def.color, Enum.Material.Neon, Vector3.new(2.6, 2.6, 0.5), CFrame.new(0, 1.5, 0), model)
end

builders.slingshot = function(def, model)
	plate('Base', def.color2, Vector3.new(2.2, 0.3, 2.2), CFrame.new(0, 0.15, 0), model, Enum.Material.Metal)
	plate('Handle', def.color, Vector3.new(0.45, 1.8, 0.45), CFrame.new(0, 1.05, 0), model, Enum.Material.Wood)
	plate('Arm', def.color, Vector3.new(0.38, 1.5, 0.38), CFrame.new(-0.55, 2.15, 0) * CFrame.Angles(0, 0, math.rad(22)), model, Enum.Material.Wood)
	plate('Arm', def.color, Vector3.new(0.38, 1.5, 0.38), CFrame.new(0.55, 2.15, 0) * CFrame.Angles(0, 0, math.rad(-22)), model, Enum.Material.Wood)
	plate('Band', Color3.fromRGB(255, 110, 110), Vector3.new(1.5, 0.14, 0.2), CFrame.new(0, 2.55, 0), model)
	part('Pouch', Enum.PartType.Ball, def.color2, Enum.Material.SmoothPlastic, Vector3.new(0.6, 0.6, 0.6), CFrame.new(0, 2.5, 0), model)
end

builders.pendulum = function(def, model)
	plate('Post', def.color, Vector3.new(0.3, 3.2, 0.3), CFrame.new(-1.8, 1.6, 0), model, Enum.Material.Metal)
	plate('Post', def.color, Vector3.new(0.3, 3.2, 0.3), CFrame.new(1.8, 1.6, 0), model, Enum.Material.Metal)
	plate('Bar', def.color, Vector3.new(4.0, 0.3, 0.4), CFrame.new(0, 3.2, 0), model, Enum.Material.Metal)
	local swing = Instance.new('Model')
	swing.Name = 'Swing'
	swing.Parent = model
	local arm = plate('Arm', def.color, Vector3.new(0.22, 2.2, 0.22), CFrame.new(0, 2.05, 0), swing, Enum.Material.Metal)
	part('Bob', Enum.PartType.Ball, def.color2, Enum.Material.Neon, Vector3.new(1.0, 1.0, 1.0), CFrame.new(0, 0.8, 0), swing)
	swing.PrimaryPart = arm
	swing.WorldPivot = CFrame.new(0, 3.15, 0)
end

builders.tesla = function(def, model)
	plate('Base', def.color2, Vector3.new(3.2, 0.35, 3.2), CFrame.new(0, 0.18, 0), model, Enum.Material.Metal)
	for i = 1, 4 do
		part('Coil' .. i, Enum.PartType.Cylinder, def.color, Enum.Material.Metal, Vector3.new(0.36, 1.7 - i * 0.12, 1.7 - i * 0.12), CFrame.new(0, 0.55 + (i - 1) * 0.42, 0) * CFrame.Angles(0, 0, math.rad(90)), model)
	end
	part('Orb', Enum.PartType.Ball, def.color2, Enum.Material.Neon, Vector3.new(1.5, 1.5, 1.5), CFrame.new(0, 2.85, 0), model)
	plate('Ring', def.color2, Vector3.new(2.2, 0.14, 2.2), CFrame.new(0, 0.42, 0), model, Enum.Material.Neon).Transparency = 0.25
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
	model.WorldPivot = CFrame.new(0, 0, 0)
	return model
end

return PartFactory
