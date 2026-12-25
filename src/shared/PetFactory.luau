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

local GRID_WIDTH = 11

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
}

type Rect = { row: number, col: number, w: number, h: number, role: string }

local function buildRects(template: { string }): { Rect }
	local rows = #template
	local visited: { [number]: { [number]: boolean } } = {}
	for r = 1, rows do
		visited[r] = {}
		for c = 1, GRID_WIDTH do
			visited[r][c] = false
		end
	end
	local rects: { Rect } = {}
	for r = 1, rows do
		local line = template[r]
		for c = 1, GRID_WIDTH do
			local ch = string.sub(line, c, c)
			if ch ~= '.' and not visited[r][c] then
				local w = 0
				while c + w <= GRID_WIDTH and not visited[r][c + w] and string.sub(line, c + w, c + w) == ch do
					w += 1
				end
				local h = 1
				while r + h <= rows do
					local nextLine = template[r + h]
					local fits = true
					for cc = c, c + w - 1 do
						if visited[r + h][cc] or string.sub(nextLine, cc, cc) ~= ch then
							fits = false
							break
						end
					end
					if not fits then
						break
					end
					h += 1
				end
				for rr = r, r + h - 1 do
					for cc = c, c + w - 1 do
						visited[rr][cc] = true
					end
				end
				table.insert(rects, { row = r, col = c, w = w, h = h, role = ch })
			end
		end
	end
	return rects
end

local function makeBlock(name: string, color: Color3, material: Enum.Material, size: Vector3, cf: CFrame, parent: Instance, shadow: boolean?, transparency: number?): Part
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
	p.CastShadow = shadow == true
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
	local size = 0.78 + 0.1 * (rarity.index - 1)
	local cell = 0.34 * size
	local depth = cell * 2.6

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
	bodyColor = bodyColor:Lerp(rarity.color, 0.1)

	local roleColors: { [string]: { color: Color3, material: Enum.Material } } = {
		B = { color = bodyColor, material = Enum.Material.SmoothPlastic },
		W = { color = bodyColor:Lerp(Color3.fromRGB(255, 255, 255), 0.55), material = Enum.Material.SmoothPlastic },
		A = { color = accentColor, material = Enum.Material.SmoothPlastic },
		E = { color = Color3.fromRGB(20, 24, 36), material = Enum.Material.SmoothPlastic },
		D = { color = Color3.fromRGB(46, 34, 50), material = Enum.Material.SmoothPlastic },
		P = { color = Color3.fromRGB(255, 150, 176), material = Enum.Material.SmoothPlastic },
		G = { color = Color3.fromRGB(255, 190, 70), material = Enum.Material.SmoothPlastic },
	}

	local template = templates[(hash % #templates) + 1]
	local rects = buildRects(template)
	local rows = #template
	local height = rows * cell

	local model = Instance.new('Model')
	model.Name = 'Pet_' .. def.id

	for _, rect in rects do
		local role = roleColors[rect.role] or roleColors.B
		local blockSize = Vector3.new(rect.w * cell, rect.h * cell, depth)
		local cx = ((rect.col - 1) + rect.w / 2 - (GRID_WIDTH + 1) / 2) * cell
		local cy = (rows - (rect.row - 1) - rect.h / 2) * cell
		local name = 'Pixel'
		if rect.role == 'E' then
			name = 'Eye'
		elseif rect.role == 'W' then
			name = 'Belly'
		end
		makeBlock(name, role.color, role.material, blockSize, CFrame.new(cx, cy, 0), model, rect.role == 'B')
	end

	local root = makeBlock('Root', Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0, 0), model, false, 1)
	model.PrimaryPart = root
	makeBlock('Head', Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, (rows - 4.5) * cell, 0), model, false, 1)
	local head = model:FindFirstChild('Head') :: Part

	if rarity.index >= 5 then
		for _, side in { -1, 1 } do
			makeBlock('Wing', rarity.color, Enum.Material.Neon, Vector3.new(cell * 2.2, cell * 2.6, depth * 0.5), CFrame.new(side * (GRID_WIDTH / 2 * cell + cell * 0.9), (rows - 7.5) * cell, depth * 0.3) * CFrame.Angles(0, math.rad(side * 22), math.rad(side * 24)), model, false, 0.25)
		end
	end
	if rarity.index >= 7 then
		local gold = Color3.fromRGB(255, 197, 61)
		makeBlock('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 5, cell * 0.9, depth * 0.8), CFrame.new(0, height + cell * 0.5, 0), model, false, 0)
		for _, side in { -1, 1 } do
			makeBlock('Crown', gold, Enum.Material.Neon, Vector3.new(cell * 0.9, cell * 0.9, depth * 0.8), CFrame.new(side * cell * 1.7, height + cell * 1.3, 0), model, false, 0)
		end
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

	return model
end

return PetFactory
