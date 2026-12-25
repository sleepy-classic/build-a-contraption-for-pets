--!strict

local Config = script.Parent.Config
local Pets = require(Config.Pets)
local Rarities = require(Config.Rarities)
local Mutations = require(Config.Mutations)

local PetFactory = {}

local tierPalettes = {
	{ Color3.fromRGB(214, 170, 112), Color3.fromRGB(247, 232, 204), Color3.fromRGB(150, 102, 64) },
	{ Color3.fromRGB(255, 130, 170), Color3.fromRGB(160, 210, 255), Color3.fromRGB(250, 220, 120) },
	{ Color3.fromRGB(255, 90, 220), Color3.fromRGB(80, 240, 255), Color3.fromRGB(150, 130, 255) },
	{ Color3.fromRGB(120, 230, 160), Color3.fromRGB(200, 240, 255), Color3.fromRGB(230, 200, 255) },
	{ Color3.fromRGB(120, 150, 255), Color3.fromRGB(255, 200, 240), Color3.fromRGB(255, 240, 180) },
}

local function makePart(
	name: string,
	shape: Enum.PartType,
	color: Color3,
	material: Enum.Material,
	size: Vector3,
	cframe: CFrame,
	parent: Instance,
	shadow: boolean?
): Part
	local part = Instance.new('Part')
	part.Name = name
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material
	part.CFrame = cframe
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = shadow == true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeWedge(
	name: string,
	color: Color3,
	size: Vector3,
	cframe: CFrame,
	parent: Instance
): WedgePart
	local wedge = Instance.new('WedgePart')
	wedge.Name = name
	wedge.Size = size
	wedge.Color = color
	wedge.Material = Enum.Material.SmoothPlastic
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CanQuery = false
	wedge.CanTouch = false
	wedge.CastShadow = false
	wedge.CFrame = cframe
	wedge.Parent = parent
	return wedge
end

function PetFactory.build(petId: string, mutation: string?): Model
	local def = Pets.byId[petId]
	assert(def, 'unknown pet ' .. tostring(petId))
	local rarity = Rarities.defs[def.rarity]
	local size = 0.78 + 0.1 * (rarity.index - 1)
	local r = 1.35 * size

	local hash = 0
	for i = 1, #def.id do
		hash = (hash * 31 + string.byte(def.id, i)) % 9973
	end

	local palette = tierPalettes[def.tier] or tierPalettes[1]
	local bodyColor = palette[(hash % #palette) + 1]
	local accentColor = palette[(math.floor(hash / 7) % #palette) + 1]
	local mutationDef = mutation and Mutations.defs[mutation] or nil
	if mutationDef then
		bodyColor = bodyColor:Lerp(mutationDef.color, 0.42)
		accentColor = accentColor:Lerp(mutationDef.color, 0.5)
	end
	bodyColor = bodyColor:Lerp(rarity.color, 0.12)
	local bellyColor = bodyColor:Lerp(Color3.fromRGB(255, 255, 255), 0.55)
	local darkColor = Color3.fromRGB(22, 26, 38)

	local model = Instance.new('Model')
	model.Name = 'Pet_' .. def.id

	local body = makePart('Body', Enum.PartType.Ball, bodyColor, Enum.Material.SmoothPlastic, Vector3.new(r * 1.9, r * 2.05, r * 1.75), CFrame.new(0, r * 0.98, 0), model, true)
	makePart('Belly', Enum.PartType.Ball, bellyColor, Enum.Material.SmoothPlastic, Vector3.new(r * 1.15, r * 1.25, r * 0.9), CFrame.new(0, r * 0.9, -r * 0.42), model)

	local headR = r * 0.68
	local headY = r * 1.86 + headR * 0.35
	local headZ = -r * 0.12
	local head = makePart('Head', Enum.PartType.Ball, bodyColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 2, headR * 2, headR * 2), CFrame.new(0, headY, headZ), model, true)

	local eyeSize = Vector3.new(headR * 0.44, headR * 0.5, headR * 0.3)
	for _, side in { -1, 1 } do
		makePart('Eye', Enum.PartType.Ball, darkColor, Enum.Material.SmoothPlastic, eyeSize, CFrame.new(side * headR * 0.42, headY + headR * 0.12, headZ - headR * 0.84), model)
		makePart('EyeShine', Enum.PartType.Ball, Color3.fromRGB(255, 255, 255), Enum.Material.Neon, eyeSize * 0.4, CFrame.new(side * headR * 0.34, headY + headR * 0.3, headZ - headR * 0.98), model)
		makePart('Cheek', Enum.PartType.Ball, Color3.fromRGB(255, 150, 176), Enum.Material.SmoothPlastic, Vector3.new(headR * 0.34, headR * 0.24, headR * 0.2), CFrame.new(side * headR * 0.74, headY - headR * 0.24, headZ - headR * 0.62), model)
	end

	local earType = math.floor(hash / 3) % 5
	if earType == 0 then
		for _, side in { -1, 1 } do
			makeWedge('Ear', accentColor, Vector3.new(headR * 0.5, headR * 1.25, headR * 0.4), CFrame.new(side * headR * 0.52, headY + headR * 1.12, headZ) * CFrame.Angles(0, 0, math.rad(side * -18)), model)
		end
	elseif earType == 1 then
		for _, side in { -1, 1 } do
			makePart('Ear', Enum.PartType.Ball, accentColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 0.82, headR * 0.82, headR * 0.5), CFrame.new(side * headR * 0.82, headY + headR * 0.72, headZ), model)
		end
	elseif earType == 2 then
		for _, side in { -1, 1 } do
			makePart('Ear', Enum.PartType.Block, accentColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 0.3, headR * 1.7, headR * 0.34), CFrame.new(side * headR * 0.4, headY + headR * 1.42, headZ) * CFrame.Angles(0, 0, math.rad(side * 8)), model)
		end
	elseif earType == 3 then
		for _, side in { -1, 1 } do
			makeWedge('Horn', accentColor, Vector3.new(headR * 0.42, headR * 1.05, headR * 0.42), CFrame.new(side * headR * 0.5, headY + headR * 1.0, headZ) * CFrame.Angles(0, 0, math.rad(side * -14)), model)
		end
	else
		makePart('Ear', Enum.PartType.Block, accentColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 0.18, headR * 1.05, headR * 0.18), CFrame.new(0, headY + headR * 1.4, headZ), model)
		makePart('Ear', Enum.PartType.Ball, accentColor, Enum.Material.Neon, Vector3.new(headR * 0.56, headR * 0.56, headR * 0.56), CFrame.new(0, headY + headR * 2.1, headZ), model)
	end

	local tailType = math.floor(hash / 5) % 3
	if tailType == 0 then
		makePart('Tail', Enum.PartType.Ball, accentColor, Enum.Material.SmoothPlastic, Vector3.new(r * 0.8, r * 0.8, r * 0.8), CFrame.new(0, r * 1.0, r * 1.05), model)
	elseif tailType == 1 then
		makePart('Tail', Enum.PartType.Ball, accentColor, Enum.Material.SmoothPlastic, Vector3.new(r * 1.15, r * 0.7, r * 0.7), CFrame.new(0, r * 0.75, r * 1.1) * CFrame.Angles(math.rad(-24), 0, 0), model)
	else
		makePart('Tail', Enum.PartType.Block, accentColor, Enum.Material.SmoothPlastic, Vector3.new(r * 0.36, r * 1.2, r * 0.36), CFrame.new(0, r * 1.2, r * 1.0) * CFrame.Angles(math.rad(-28), 0, 0), model)
	end

	if hash % 3 == 0 then
		for i = 1, 2 do
			makePart('Spot', Enum.PartType.Ball, accentColor, Enum.Material.SmoothPlastic, Vector3.new(r * 0.42, r * 0.42, r * 0.2), CFrame.new((i - 1.5) * r * 0.7, r * 1.45, -r * 0.78), model)
		end
	end

	if rarity.index >= 5 then
		for _, side in { -1, 1 } do
			makePart('Wing', Enum.PartType.Block, rarity.color, Enum.Material.Neon, Vector3.new(r * 1.1, r * 0.12, r * 0.55), CFrame.new(side * r * 0.95, r * 1.35, r * 0.35) * CFrame.Angles(0, math.rad(side * 24), math.rad(side * 28)), model).Transparency = 0.25
		end
	end
	if rarity.index >= 7 then
		makePart('Crown', Enum.PartType.Cylinder, Color3.fromRGB(255, 197, 61), Enum.Material.Neon, Vector3.new(headR * 0.16, headR * 1.1, headR * 1.1), CFrame.new(0, headY + headR * 1.08, headZ) * CFrame.Angles(0, 0, math.rad(90)), model)
	end

	if rarity.index >= 3 then
		local glow = Instance.new('PointLight')
		glow.Name = 'Glow'
		glow.Color = rarity.color
		glow.Brightness = 1.1 + 0.35 * (rarity.index - 3)
		glow.Range = 6 + size * 3
		glow.Parent = head
	end

	if rarity.index >= 6 then
		local emitter = Instance.new('ParticleEmitter')
		emitter.Name = 'Sparkle'
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = if rarity.index == 7 then 24 else 12
		emitter.Lifetime = NumberRange.new(0.5, 1.1)
		emitter.Speed = NumberRange.new(0.8, 2.2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.45)
		emitter.Color = ColorSequence.new(rarity.glow)
		emitter.Parent = head
	end

	if mutationDef then
		local aura = Instance.new('PointLight')
		aura.Name = 'MutationAura'
		aura.Color = mutationDef.color
		aura.Brightness = 2.2
		aura.Range = 8 + size * 2
		aura.Parent = head
		local emitter = Instance.new('ParticleEmitter')
		emitter.Name = 'MutationBurst'
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = 15
		emitter.Lifetime = NumberRange.new(0.4, 0.9)
		emitter.Speed = NumberRange.new(0.8, 2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.38)
		local mutationColor: Color3 = mutationDef.color
		emitter.Color = ColorSequence.new(mutationColor)
		emitter.Parent = head
	end

	model.PrimaryPart = body
	return model
end

return PetFactory
