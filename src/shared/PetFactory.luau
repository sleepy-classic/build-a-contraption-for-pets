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
	parent: Instance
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
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

function PetFactory.build(petId: string, mutation: string?): Model
	local def = Pets.byId[petId]
	assert(def, 'unknown pet ' .. tostring(petId))
	local rarity = Rarities.defs[def.rarity]
	local size = 0.8 + 0.11 * (rarity.index - 1)
	local r = 1.5 * size

	local hash = 0
	for i = 1, #def.id do
		hash = (hash * 31 + string.byte(def.id, i)) % 9973
	end

	local palette = tierPalettes[def.tier] or tierPalettes[1]
	local bodyColor = palette[(hash % #palette) + 1]
	local accentColor = palette[(math.floor(hash / 7) % #palette) + 1]
	local mutationDef = mutation and Mutations.defs[mutation] or nil
	if mutationDef then
		bodyColor = bodyColor:Lerp(mutationDef.color, 0.45)
	end

	local model = Instance.new('Model')
	model.Name = 'Pet_' .. def.id

	local isBlock = hash % 3 == 0
	local bodySize = if isBlock then Vector3.new(r * 2, r * 1.6, r * 1.9) else Vector3.new(r * 2, r * 2, r * 2)
	local body = makePart('Body', if isBlock then Enum.PartType.Block else Enum.PartType.Ball, bodyColor, Enum.Material.SmoothPlastic, bodySize, CFrame.new(0, r, 0), model)

	local headR = r * 0.72
	local headY = r * 1.75 + headR * 0.45
	local head = makePart('Head', Enum.PartType.Ball, bodyColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 2, headR * 2, headR * 2), CFrame.new(0, headY, -r * 0.25), model)

	local eyeSize = Vector3.new(headR * 0.42, headR * 0.42, headR * 0.42)
	for _, side in { -1, 1 } do
		makePart('Eye', Enum.PartType.Ball, Color3.fromRGB(20, 24, 34), Enum.Material.SmoothPlastic, eyeSize, CFrame.new(side * headR * 0.42, headY + headR * 0.16, -r * 0.25 - headR * 0.8), model)
	end

	local earType = math.floor(hash / 3) % 4
	if earType == 0 then
		for _, side in { -1, 1 } do
			makePart('Ear', Enum.PartType.Block, accentColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 0.34, headR * 1.5, headR * 0.3), CFrame.new(side * headR * 0.45, headY + headR * 1.25, -r * 0.25), model)
		end
	elseif earType == 1 then
		for _, side in { -1, 1 } do
			makePart('Ear', Enum.PartType.Ball, accentColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 0.8, headR * 0.8, headR * 0.8), CFrame.new(side * headR * 0.85, headY + headR * 0.75, -r * 0.25), model)
		end
	elseif earType == 2 then
		for _, side in { -1, 1 } do
			local horn = Instance.new('WedgePart')
			horn.Name = 'Horn'
			horn.Size = Vector3.new(headR * 0.4, headR * 1.1, headR * 0.4)
			horn.Color = accentColor
			horn.Anchored = true
			horn.CanCollide = false
			horn.CanQuery = false
			horn.CanTouch = false
			horn.CFrame = CFrame.new(side * headR * 0.5, headY + headR * 1.05, -r * 0.25) * CFrame.Angles(0, 0, math.rad(side * -12))
			horn.Parent = model
		end
	else
		makePart('Ear', Enum.PartType.Block, accentColor, Enum.Material.SmoothPlastic, Vector3.new(headR * 0.16, headR * 1.1, headR * 0.16), CFrame.new(0, headY + headR * 1.4, -r * 0.25), model)
		makePart('Ear', Enum.PartType.Ball, accentColor, Enum.Material.Neon, Vector3.new(headR * 0.55, headR * 0.55, headR * 0.55), CFrame.new(0, headY + headR * 2.05, -r * 0.25), model)
	end

	makePart('Tail', Enum.PartType.Ball, accentColor, Enum.Material.SmoothPlastic, Vector3.new(r * 0.8, r * 0.8, r * 0.8), CFrame.new(0, r * 1.05, r * 1.05), model)

	if rarity.index >= 3 then
		local glow = Instance.new('PointLight')
		glow.Name = 'Glow'
		glow.Color = rarity.color
		glow.Brightness = 1 + 0.3 * (rarity.index - 3)
		glow.Range = 6 + size * 2
		glow.Parent = head
	end

	if rarity.index >= 6 then
		local emitter = Instance.new('ParticleEmitter')
		emitter.Name = 'Sparkle'
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = if rarity.index == 7 then 26 else 14
		emitter.Lifetime = NumberRange.new(0.5, 1.1)
		emitter.Speed = NumberRange.new(1, 2.5)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.5)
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
		emitter.Rate = 16
		emitter.Lifetime = NumberRange.new(0.4, 0.9)
		emitter.Speed = NumberRange.new(0.8, 2)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.4)
		local mutationColor: Color3 = mutationDef.color
		emitter.Color = ColorSequence.new(mutationColor)
		emitter.Parent = head
	end

	model.PrimaryPart = body
	return model
end

return PetFactory
