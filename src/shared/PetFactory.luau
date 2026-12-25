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

local templates: { { string } } = {
	{
		'.A.......A.',
		'.AA.....AA.',
		'..BBBBBBB..',
		'.BBBBBBBBB.',
		'.BBEBBBEBB.',
		'.BPBBDBBPB.',
		'..BWWWWWB..',
		'.BBBWWWBBB.',
		'.BBWWWWWBB.',
		'.BBWWWWWBB.',
		'..BB...BB..',
	},
	{
		'..AA...AA..',
		'.AAA...AAA.',
		'..BBBBBBB..',
		'.BBBBBBBBB.',
		'.BBEBBBEBB.',
		'.BBBBDBBBB.',
		'..BWWWWWB..',
		'.BBBWWWBBB.',
		'.BBWWWWWBB.',
		'.BBWWWWWBB.',
		'..BB...BB..',
	},
	{
		'..AA...AA..',
		'..AA...AA..',
		'..AA...AA..',
		'..BBBBBBB..',
		'.BBBBBBBBB.',
		'.BBEBBBEBB.',
		'.BPBBDBBPB.',
		'..BWWWWWB..',
		'.BBBWWWBBB.',
		'.BBWWWWWBB.',
		'..BB...BB..',
	},
	{
		'....AAA....',
		'...BBBBB...',
		'..BBBBBBB..',
		'..BEBBBEB..',
		'..BBGGGBB..',
		'..BBWWWBB..',
		'..BWWWWWB..',
		'..BBWWWBB..',
		'...BBBBB...',
		'...GG.GG...',
		'....G.G....',
	},
	{
		'.A.......A.',
		'.AA.....AA.',
		'..BBBBBBB..',
		'.BBBBBBBBB.',
		'.BBEBBBEBB.',
		'.BBBBDBBBB.',
		'..BWWWWWB..',
		'.BBWWWWWBB.',
		'ABWWWWWWWBA',
		'.ABWWWWWBA.',
		'..BB...BB..',
	},
	{
		'..BB...BB..',
		'.BBE...EBB.',
		'.BBBBBBBBB.',
		'.BBBBBBBBB.',
		'..BDDDDDB..',
		'..BWWWWWB..',
		'.BBWWWWWBB.',
		'.BBWWWWWBB.',
		'.BBWWWWWBB.',
		'.BBWWWWWBB.',
		'.BB.....BB.',
	},
	{
		'...BBBBB...',
		'..BBBBBBB..',
		'.BBBBBBBBB.',
		'.BBEBBBEBB.',
		'.BBBBBBBBB.',
		'.BBBDDDBBB.',
		'.BWWWWWWWB.',
		'.BWWWWWWWB.',
		'.BBWWWWWBB.',
		'.BBWWWWWBB.',
		'.BBBBBBBBB.',
	},
}

local function makeGlowHost(name: string, position: Vector3, parent: Instance): Part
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

function PetFactory.build(petId: string, mutation: string?): Model
	local def = Pets.byId[petId]
	assert(def, 'unknown pet ' .. tostring(petId))
	local rarity = Rarities.defs[def.rarity]
	local scale = 0.74 + 0.07 * (rarity.index - 1)
	local cell = 0.3 * scale
	local depth = cell * 2.4
	local rows = 11
	local gh = rows + 2
	local height = gh * cell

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

	local bellyColor = bodyColor:Lerp(Color3.fromRGB(255, 255, 255), 0.58)
	local outlineColor = bodyColor:Lerp(Color3.fromRGB(18, 14, 28), 0.66)

	local template = templates[(hash % #templates) + 1]
	local model = PixelArt.build({
		name = 'Pet_' .. def.id,
		template = template,
		cell = cell,
		depth = depth,
		colors = {
			B = { color = bodyColor, material = Enum.Material.SmoothPlastic, shadow = true },
			W = { color = bellyColor, material = Enum.Material.SmoothPlastic },
			A = { color = accentColor, material = Enum.Material.SmoothPlastic },
			E = { color = Color3.fromRGB(18, 22, 34), material = Enum.Material.SmoothPlastic },
			D = { color = Color3.fromRGB(46, 34, 50), material = Enum.Material.SmoothPlastic },
			P = { color = Color3.fromRGB(255, 150, 176), material = Enum.Material.SmoothPlastic },
			G = { color = Color3.fromRGB(255, 190, 70), material = Enum.Material.SmoothPlastic },
		},
		outline = { color = outlineColor, material = Enum.Material.SmoothPlastic },
	})

	local head = makeGlowHost('Head', Vector3.new(0, (gh - 4.4) * cell, 0), model)

	if rarity.index >= 5 then
		for _, side in { -1, 1 } do
			extraBlock('Wing', rarity.color, Enum.Material.Neon, Vector3.new(cell * 2.4, cell * 2.6, depth * 0.5), CFrame.new(side * (gh / 2 * cell + cell * 0.8), (gh - 7.6) * cell, depth * 0.3) * CFrame.Angles(0, math.rad(side * 22), math.rad(side * 26)), model, 0.2)
		end
	end
	if rarity.index >= 7 then
		local gold = Color3.fromRGB(255, 197, 61)
		extraBlock('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 5, cell * 0.9, depth * 0.8), CFrame.new(0, height + cell * 0.45, 0), model)
		for _, side in { -1, 1 } do
			extraBlock('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 0.9, cell * 0.9, depth * 0.8), CFrame.new(side * cell * 1.7, height + cell * 1.25, 0), model)
		end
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

	return model
end

return PetFactory
