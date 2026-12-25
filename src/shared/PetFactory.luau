--!strict

local Config = script.Parent.Config
local Pets = require(Config.Pets)
local Rarities = require(Config.Rarities)
local Mutations = require(Config.Mutations)
local PixelArt = require(script.Parent.PixelArt)

local PetFactory = {}

local tierPalettes = {
	{ Color3.fromRGB(214, 170, 112), Color3.fromRGB(247, 232, 204), Color3.fromRGB(150, 102, 64) },
	{ Color3.fromRGB(255, 130, 170), Color3.fromRGB(160, 210, 255), Color3.fromRGB(250, 220, 120) },
	{ Color3.fromRGB(255, 90, 220), Color3.fromRGB(80, 240, 255), Color3.fromRGB(150, 130, 255) },
	{ Color3.fromRGB(120, 230, 160), Color3.fromRGB(200, 240, 255), Color3.fromRGB(230, 200, 255) },
	{ Color3.fromRGB(120, 150, 255), Color3.fromRGB(255, 200, 240), Color3.fromRGB(255, 240, 180) },
}

type Spec = { boxes: { any }, headTop: number, headY: number, wingY: number }

local function quadruped(kind: string): Spec
	local boxes: { any } = {
		{ x = 0, y = 2.2, z = 0.6, w = 3.2, h = 2.4, d = 4.2, role = 'B' },
		{ x = 0, y = 2.4, z = -1.55, w = 2.2, h = 1.4, d = 0.2, role = 'W' },
		{ x = 0, y = 4.6, z = -1.8, w = 3.4, h = 2.8, d = 2.6, role = 'B' },
		{ x = 0, y = 4.7, z = -3.35, w = 1.6, h = 1.1, d = 0.8, role = 'W' },
		{ x = 0, y = 5.35, z = -3.8, w = 0.6, h = 0.5, d = 0.3, role = 'D' },
		{ x = -0.95, y = 6.1, z = -3.15, w = 0.6, h = 0.7, d = 0.25, role = 'E' },
		{ x = 0.95, y = 6.1, z = -3.15, w = 0.6, h = 0.7, d = 0.25, role = 'E' },
		{ x = -1.45, y = 5.2, z = -3.05, w = 0.4, h = 0.4, d = 0.15, role = 'P' },
		{ x = 1.45, y = 5.2, z = -3.05, w = 0.4, h = 0.4, d = 0.15, role = 'P' },
		{ x = -1.05, y = 0, z = -1.2, w = 0.9, h = 2.2, d = 0.9, role = 'B' },
		{ x = 1.05, y = 0, z = -1.2, w = 0.9, h = 2.2, d = 0.9, role = 'B' },
		{ x = -1.05, y = 0, z = 1.8, w = 0.9, h = 2.2, d = 0.9, role = 'B' },
		{ x = 1.05, y = 0, z = 1.8, w = 0.9, h = 2.2, d = 0.9, role = 'B' },
	}
	local headTop = 7.4
	if kind == 'cat' then
		table.insert(boxes, { x = -1.1, y = 7.4, z = -1.6, w = 0.9, h = 1.2, d = 0.8, role = 'A' })
		table.insert(boxes, { x = 1.1, y = 7.4, z = -1.6, w = 0.9, h = 1.2, d = 0.8, role = 'A' })
		table.insert(boxes, { x = 0, y = 3.2, z = 3.1, w = 0.8, h = 0.8, d = 1.2, role = 'A' })
		table.insert(boxes, { x = 0, y = 3.8, z = 3.8, w = 0.8, h = 1.2, d = 0.6, role = 'A' })
	elseif kind == 'dog' then
		table.insert(boxes, { x = -1.85, y = 5.6, z = -1.6, w = 0.55, h = 1.7, d = 1.0, role = 'A' })
		table.insert(boxes, { x = 1.85, y = 5.6, z = -1.6, w = 0.55, h = 1.7, d = 1.0, role = 'A' })
		table.insert(boxes, { x = 0, y = 4.0, z = 3.0, w = 0.7, h = 0.7, d = 1.4, role = 'A' })
		table.insert(boxes, { x = 0, y = 4.8, z = 3.4, w = 0.7, h = 1.0, d = 0.6, role = 'A' })
	elseif kind == 'bunny' then
		table.insert(boxes, { x = -0.85, y = 7.4, z = -1.7, w = 0.8, h = 2.4, d = 0.7, role = 'A' })
		table.insert(boxes, { x = 0.85, y = 7.4, z = -1.7, w = 0.8, h = 2.4, d = 0.7, role = 'A' })
		table.insert(boxes, { x = 0, y = 3.0, z = 3.0, w = 1.0, h = 1.0, d = 1.0, role = 'W' })
		headTop = 9.8
	else
		table.insert(boxes, { x = -1.25, y = 7.2, z = -1.8, w = 1.0, h = 1.0, d = 0.9, role = 'A' })
		table.insert(boxes, { x = 1.25, y = 7.2, z = -1.8, w = 1.0, h = 1.0, d = 0.9, role = 'A' })
		table.insert(boxes, { x = 0, y = 2.9, z = 2.9, w = 0.9, h = 0.9, d = 0.7, role = 'A' })
	end
	return { boxes = boxes, headTop = headTop, headY = 6.0, wingY = 3.4 }
end

local function chick(): Spec
	return {
		boxes = {
			{ x = 0, y = 0.8, z = 0, w = 3.2, h = 3.0, d = 3.2, role = 'B' },
			{ x = 0, y = 3.8, z = -0.3, w = 2.6, h = 2.4, d = 2.6, role = 'B' },
			{ x = 0, y = 4.4, z = -2.05, w = 0.9, h = 0.6, d = 1.0, role = 'G' },
			{ x = -0.8, y = 5.3, z = -1.65, w = 0.5, h = 0.6, d = 0.2, role = 'E' },
			{ x = 0.8, y = 5.3, z = -1.65, w = 0.5, h = 0.6, d = 0.2, role = 'E' },
			{ x = 0, y = 6.2, z = -0.2, w = 0.7, h = 0.9, d = 0.7, role = 'A' },
			{ x = -1.8, y = 1.6, z = 0.2, w = 0.45, h = 1.8, d = 2.0, role = 'A' },
			{ x = 1.8, y = 1.6, z = 0.2, w = 0.45, h = 1.8, d = 2.0, role = 'A' },
			{ x = -0.9, y = 0, z = -0.3, w = 0.9, h = 0.7, d = 1.2, role = 'G' },
			{ x = 0.9, y = 0, z = -0.3, w = 0.9, h = 0.7, d = 1.2, role = 'G' },
		},
		headTop = 7.1,
		headY = 5.0,
		wingY = 2.6,
	}
end

local function frog(): Spec
	return {
		boxes = {
			{ x = 0, y = 0.6, z = 0, w = 4.2, h = 2.2, d = 3.4, role = 'B' },
			{ x = -1.3, y = 2.8, z = -0.7, w = 1.3, h = 1.3, d = 1.3, role = 'B' },
			{ x = 1.3, y = 2.8, z = -0.7, w = 1.3, h = 1.3, d = 1.3, role = 'B' },
			{ x = -1.3, y = 3.4, z = -1.42, w = 0.55, h = 0.65, d = 0.2, role = 'E' },
			{ x = 1.3, y = 3.4, z = -1.42, w = 0.55, h = 0.65, d = 0.2, role = 'E' },
			{ x = 0, y = 1.4, z = -1.76, w = 3.2, h = 0.35, d = 0.2, role = 'D' },
			{ x = 0, y = 0.65, z = -1.74, w = 2.4, h = 0.9, d = 0.15, role = 'W' },
			{ x = -1.6, y = 2.8, z = 0.9, w = 0.8, h = 0.4, d = 0.8, role = 'A' },
			{ x = 1.6, y = 2.8, z = 0.9, w = 0.8, h = 0.4, d = 0.8, role = 'A' },
			{ x = -2.2, y = 0, z = 0.4, w = 1.0, h = 1.0, d = 2.2, role = 'A' },
			{ x = 2.2, y = 0, z = 0.4, w = 1.0, h = 1.0, d = 2.2, role = 'A' },
		},
		headTop = 4.1,
		headY = 3.3,
		wingY = 1.6,
	}
end

local function slime(): Spec
	return {
		boxes = {
			{ x = 0, y = 0, z = 0, w = 3.8, h = 2.0, d = 3.4, role = 'B' },
			{ x = 0, y = 2.0, z = 0, w = 2.8, h = 1.1, d = 2.6, role = 'B' },
			{ x = 0, y = 3.1, z = 0, w = 1.6, h = 0.6, d = 1.6, role = 'B' },
			{ x = -0.85, y = 1.15, z = -1.72, w = 0.55, h = 0.75, d = 0.2, role = 'E' },
			{ x = 0.85, y = 1.15, z = -1.72, w = 0.55, h = 0.75, d = 0.2, role = 'E' },
			{ x = 0, y = 0.5, z = -1.72, w = 0.9, h = 0.3, d = 0.2, role = 'D' },
			{ x = -1.0, y = 2.45, z = -1.35, w = 0.6, h = 0.25, d = 0.15, role = 'W' },
		},
		headTop = 3.7,
		headY = 2.4,
		wingY = 1.2,
	}
end

local builders: { [string]: () -> Spec } = {
	cat = function()
		return quadruped('cat')
	end,
	dog = function()
		return quadruped('dog')
	end,
	bunny = function()
		return quadruped('bunny')
	end,
	bear = function()
		return quadruped('bear')
	end,
	chick = chick,
	frog = frog,
	slime = slime,
}

local TEMPLATE_ORDER = { 'cat', 'dog', 'bunny', 'bear', 'chick', 'frog', 'slime' }

local function makeHost(name: string, position: Vector3, parent: Instance): Part
	local p = Instance.new('Part')
	p.Name = name
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = CFrame.new(position)
	p.Parent = parent
	return p
end

local function extraBlock(name: string, color: Color3, material: Enum.Material, size: Vector3, cf: CFrame, parent: Instance, transparency: number?): Part
	local p = Instance.new('Part')
	p.Name = name
	p.Shape = Enum.PartType.Block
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
	if transparency then
		p.Transparency = transparency
	end
	p.Parent = parent
	return p
end

local function addHat(model: Model, hatId: string, spec: Spec, cell: number)
	local z = -cell * 1.8
	local top = spec.headTop * cell
	if hatId == 'top' then
		extraBlock('HatBrim', Color3.fromRGB(24, 26, 40), Enum.Material.SmoothPlastic, Vector3.new(cell * 3.0, cell * 0.28, cell * 3.0), CFrame.new(0, top + cell * 0.2, z), model)
		extraBlock('HatCrown', Color3.fromRGB(24, 26, 40), Enum.Material.SmoothPlastic, Vector3.new(cell * 2.0, cell * 1.5, cell * 2.0), CFrame.new(0, top + cell * 1.05, z), model)
		extraBlock('HatBand', Color3.fromRGB(255, 92, 200), Enum.Material.Neon, Vector3.new(cell * 2.08, cell * 0.28, cell * 2.08), CFrame.new(0, top + cell * 0.55, z), model)
	elseif hatId == 'crown' then
		local gold = Color3.fromRGB(255, 208, 70)
		extraBlock('HatCrown', gold, Enum.Material.Neon, Vector3.new(cell * 2.4, cell * 0.5, cell * 2.2), CFrame.new(0, top + cell * 0.25, z), model)
		for i = -1, 1 do
			extraBlock('HatSpike', gold, Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.8, cell * 0.4), CFrame.new(i * cell * 0.8, top + cell * 0.85, z), model)
		end
	elseif hatId == 'wizard' then
		local violet = Color3.fromRGB(150, 112, 255)
		extraBlock('HatBrim', violet, Enum.Material.SmoothPlastic, Vector3.new(cell * 3.0, cell * 0.28, cell * 3.0), CFrame.new(0, top + cell * 0.2, z), model)
		extraBlock('HatCone', violet, Enum.Material.SmoothPlastic, Vector3.new(cell * 2.0, cell * 0.85, cell * 2.0), CFrame.new(0, top + cell * 0.72, z), model)
		extraBlock('HatCone', violet, Enum.Material.SmoothPlastic, Vector3.new(cell * 1.25, cell * 0.75, cell * 1.25), CFrame.new(0, top + cell * 1.5, z), model)
		extraBlock('HatTip', Color3.fromRGB(64, 224, 255), Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.5, cell * 0.5), CFrame.new(0, top + cell * 2.1, z), model)
	elseif hatId == 'halo' then
		local gold = Color3.fromRGB(255, 232, 120)
		for i = 0, 7 do
			local a = (i / 8) * math.pi * 2
			extraBlock('Halo', gold, Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.22, cell * 0.5), CFrame.new(math.cos(a) * cell * 1.35, top + cell * 1.15, z + math.sin(a) * cell * 1.35), model)
		end
	elseif hatId == 'party' then
		extraBlock('HatCone', Color3.fromRGB(255, 92, 200), Enum.Material.SmoothPlastic, Vector3.new(cell * 1.9, cell * 0.5, cell * 1.9), CFrame.new(0, top + cell * 0.3, z), model)
		extraBlock('HatCone', Color3.fromRGB(64, 224, 255), Enum.Material.SmoothPlastic, Vector3.new(cell * 1.35, cell * 0.55, cell * 1.35), CFrame.new(0, top + cell * 0.82, z), model)
		extraBlock('HatCone', Color3.fromRGB(255, 208, 70), Enum.Material.SmoothPlastic, Vector3.new(cell * 0.8, cell * 0.55, cell * 0.8), CFrame.new(0, top + cell * 1.35, z), model)
		extraBlock('HatPom', Color3.fromRGB(255, 255, 255), Enum.Material.Neon, Vector3.new(cell * 0.5, cell * 0.5, cell * 0.5), CFrame.new(0, top + cell * 1.85, z), model)
	elseif hatId == 'flower' then
		local colors = { Color3.fromRGB(255, 130, 176), Color3.fromRGB(255, 224, 120), Color3.fromRGB(120, 220, 255) }
		for i = 0, 5 do
			local a = (i / 6) * math.pi * 2
			extraBlock('FlowerPetal', colors[(i % 3) + 1], Enum.Material.SmoothPlastic, Vector3.new(cell * 0.55, cell * 0.28, cell * 0.55), CFrame.new(math.cos(a) * cell * 1.15, top + cell * 0.35, z + math.sin(a) * cell * 1.15), model)
		end
		extraBlock('FlowerCenter', Color3.fromRGB(255, 208, 70), Enum.Material.Neon, Vector3.new(cell * 0.55, cell * 0.34, cell * 0.55), CFrame.new(0, top + cell * 0.4, z), model)
	end
end

function PetFactory.build(petId: string, mutation: string?, scaleFactor: number?, hatId: string?): Model
	local def = Pets.byId[petId]
	assert(def, 'unknown pet ' .. tostring(petId))
	local rarity = Rarities.defs[def.rarity]
	local scale = 0.72 + 0.05 * (rarity.index - 1)
	local cell = 0.6 * scale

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

	local kind = TEMPLATE_ORDER[(hash % #TEMPLATE_ORDER) + 1]
	local spec = builders[kind]()

	local model = PixelArt.buildBoxes({
		name = 'Pet_' .. def.id,
		cell = cell,
		boxes = spec.boxes,
		colors = {
			B = { color = bodyColor, material = Enum.Material.SmoothPlastic, shadow = true },
			W = { color = bodyColor:Lerp(Color3.fromRGB(255, 255, 255), 0.58), material = Enum.Material.SmoothPlastic },
			A = { color = accentColor, material = Enum.Material.SmoothPlastic },
			E = { color = Color3.fromRGB(18, 22, 34), material = Enum.Material.SmoothPlastic },
			D = { color = Color3.fromRGB(46, 34, 50), material = Enum.Material.SmoothPlastic },
			P = { color = Color3.fromRGB(255, 150, 176), material = Enum.Material.SmoothPlastic },
			G = { color = Color3.fromRGB(255, 190, 70), material = Enum.Material.SmoothPlastic },
		},
	})

	local root = makeHost('Root', Vector3.new(0, 0, 0), model)
	model.PrimaryPart = root
	local head = makeHost('Head', Vector3.new(0, spec.headY * cell, -cell), model)

	if rarity.index >= 5 then
		for _, side in { -1, 1 } do
			extraBlock(
				'Wing',
				rarity.color,
				Enum.Material.Neon,
				Vector3.new(cell * 1.5, cell * 2.3, cell * 0.5),
				CFrame.new(side * cell * 2.3, (spec.wingY + 1.1) * cell, cell * 1.1) * CFrame.Angles(0, math.rad(side * 20), math.rad(side * 24)),
				model,
				0.2
			)
		end
	end
	if rarity.index >= 7 then
		local gold = Color3.fromRGB(255, 197, 61)
		extraBlock('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 2.2, cell * 0.7, cell * 1.6), CFrame.new(0, (spec.headTop + 0.35) * cell, -cell * 1.8), model)
		for _, side in { -1, 1 } do
			extraBlock('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 0.6, cell * 0.7, cell * 1.6), CFrame.new(side * cell * 0.8, (spec.headTop + 1.0) * cell, -cell * 1.8), model)
		end
	end

	if hatId then
		addHat(model, hatId, spec, cell)
	end

	if rarity.index >= 3 then
		local glow = Instance.new('PointLight')
		glow.Name = 'Glow'
		glow.Color = rarity.color
		glow.Brightness = 1.2 + 0.35 * (rarity.index - 3)
		glow.Range = 7 + scale * 4
		glow.Parent = head
	end

	if rarity.index >= 6 then
		local emitter = Instance.new('ParticleEmitter')
		emitter.Name = 'Sparkle'
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = if rarity.index == 7 then 26 else 13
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
		aura.Range = 8 + scale * 2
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

	if scaleFactor and scaleFactor ~= 1 then
		for _, desc in model:GetDescendants() do
			if desc:IsA('BasePart') then
				desc.Size = desc.Size * scaleFactor
				local cf = desc.CFrame
				desc.CFrame = CFrame.new(cf.Position * scaleFactor) * cf.Rotation
			end
		end
	end

	return model
end

return PetFactory
