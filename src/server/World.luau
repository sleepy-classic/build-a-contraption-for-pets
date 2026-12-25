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
local Formula = require(Shared:WaitForChild('Formula'))
local PetFactory = require(Shared:WaitForChild('PetFactory'))
local PartFactory = require(Shared:WaitForChild('PartFactory'))

local World = {}

local skins: { [string]: { deck: Color3, grass: Color3, rail: Color3 } } = {
	Day = { deck = Color3.fromRGB(196, 228, 255), grass = Color3.fromRGB(120, 200, 150), rail = Color3.fromRGB(210, 220, 232) },
	Sunset = { deck = Color3.fromRGB(255, 214, 190), grass = Color3.fromRGB(255, 160, 130), rail = Color3.fromRGB(255, 220, 180) },
	Neon = { deck = Color3.fromRGB(40, 30, 80), grass = Color3.fromRGB(60, 40, 120), rail = Color3.fromRGB(255, 79, 216) },
	Aurora = { deck = Color3.fromRGB(200, 255, 235), grass = Color3.fromRGB(90, 200, 190), rail = Color3.fromRGB(140, 255, 220) },
	Gold = { deck = Color3.fromRGB(255, 236, 190), grass = Color3.fromRGB(230, 190, 90), rail = Color3.fromRGB(255, 215, 120) },
}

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

local function block(name: string, size: Vector3, color: Color3, cf: CFrame, parent: Instance, collide: boolean?): Part
	local p = newPart(name, Enum.PartType.Block, size, color, Enum.Material.SmoothPlastic, cf, parent)
	p.CanCollide = collide == true
	return p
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

	Lighting.ClockTime = 14
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(150, 165, 190)
	Lighting.OutdoorAmbient = Color3.fromRGB(190, 205, 225)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	if not Lighting:FindFirstChildOfClass('Atmosphere') then
		local atmosphere = Instance.new('Atmosphere')
		atmosphere.Density = 0.28
		atmosphere.Offset = 0.2
		atmosphere.Color = Color3.fromRGB(210, 230, 255)
		atmosphere.Decay = Color3.fromRGB(180, 200, 235)
		atmosphere.Glare = 0.2
		atmosphere.Haze = 0.5
		atmosphere.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass('BloomEffect') then
		local bloom = Instance.new('BloomEffect')
		bloom.Intensity = 0.5
		bloom.Size = 22
		bloom.Threshold = 0.9
		bloom.Parent = Lighting
	end
	if not Lighting:FindFirstChildOfClass('ColorCorrectionEffect') then
		local cc = Instance.new('ColorCorrectionEffect')
		cc.Name = 'SkyTint'
		cc.Brightness = 0.02
		cc.Contrast = 0.05
		cc.Saturation = 0.08
		cc.Parent = Lighting
	end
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

	local base = Instance.new('Folder')
	base.Name = 'Base_' .. tostring(userId)
	base:SetAttribute('Owner', userId)
	base:SetAttribute('Slot', slot)

	local originPart = newPart('Origin', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin), base)
	originPart.Transparency = 1

	local skin = skins.Day

	local island = newPart('Island', Enum.PartType.Cylinder, Vector3.new(6, WorldCfg.islandSize, WorldCfg.islandSize), skin.grass, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(0, -3, 0)) * CFrame.Angles(0, 0, math.rad(90)), base)
	island.CanCollide = true
	newPart('Deck', Enum.PartType.Cylinder, Vector3.new(0.6, WorldCfg.islandSize - 8, WorldCfg.islandSize - 8), skin.deck, Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), base).CanCollide = true
	newPart('Underside', Enum.PartType.Ball, Vector3.new(84, 84, 84), Color3.fromRGB(150, 170, 205), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(0, -34, 0)), base)

	for i = 1, 6 do
		local angle = (i / 6) * math.pi * 2
		local cloud = newPart('Cloud', Enum.PartType.Ball, Vector3.new(26, 12, 20), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, CFrame.new(origin + Vector3.new(math.cos(angle) * 85, -14 + (i % 3) * 6, math.sin(angle) * 85)), base)
		cloud.Transparency = 0.15
	end

	local launcher = Instance.new('Model')
	launcher.Name = 'Launcher'
	launcher.Parent = base
	block('Base', Vector3.new(9, 7, 9), Color3.fromRGB(196, 148, 92), CFrame.new(origin + Vector3.new(-40, 3.5, 0)), launcher, true)
	local dome = newPart('Dome', Enum.PartType.Ball, Vector3.new(9, 9, 9), Color3.fromRGB(200, 235, 255), Enum.Material.Glass, CFrame.new(origin + Vector3.new(-40, 10.5, 0)), launcher)
	dome.Transparency = 0.35
	newPart('Core', Enum.PartType.Ball, Vector3.new(3.6, 3.6, 3.6), Color3.fromRGB(255, 200, 120), Enum.Material.Neon, CFrame.new(origin + Vector3.new(-40, 10.2, 0)), launcher)
	block('Door', Vector3.new(0.5, 4.5, 5.5), Color3.fromRGB(255, 214, 150), CFrame.new(origin + Vector3.new(-35.2, 9.6, 0)), launcher)
	local crown = newPart('Crown', Enum.PartType.Cylinder, Vector3.new(0.5, 11, 11), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(origin + Vector3.new(-40, 15.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), launcher)
	crown.Transparency = 1
	local launcherMouth = newPart('Mouth', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + WorldCfg.launcherMouth), launcher)
	launcherMouth.Transparency = 1
	local launcherLight = Instance.new('PointLight')
	launcherLight.Name = 'Light'
	launcherLight.Color = Color3.fromRGB(255, 214, 150)
	launcherLight.Brightness = 1.5
	launcherLight.Range = 22
	launcherLight.Parent = dome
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
		local beam = newPart('Beam', Enum.PartType.Block, Vector3.new(0.5, 0.25, length), skin.rail, Enum.Material.SmoothPlastic, CFrame.lookAt(mid, b), railFolder)
		beam.CanCollide = false
	end

	local padsFolder = Instance.new('Folder')
	padsFolder.Name = 'Pads'
	padsFolder.Parent = base
	for pad = 1, WorldCfg.padCount do
		local pos = origin + WorldCfg.padPos(pad)
		local padPart = newPart('Pad' .. pad, Enum.PartType.Cylinder, Vector3.new(0.4, 5.6, 5.6), Color3.fromRGB(33, 184, 255), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, -0.25, 0)) * CFrame.Angles(0, 0, math.rad(90)), padsFolder)
		padPart:SetAttribute('Pad', pad)
		block('PadPost', Vector3.new(0.6, 3, 0.6), Color3.fromRGB(220, 228, 238), CFrame.new(pos + Vector3.new(0, -1.6, 0)), padsFolder)
	end

	local catcher = Instance.new('Model')
	catcher.Name = 'Catcher'
	catcher.Parent = base
	block('Base', Vector3.new(9, 7, 9), Color3.fromRGB(150, 190, 230), CFrame.new(origin + Vector3.new(38, 3.5, 0)), catcher, true)
	local lid = block('Lid', Vector3.new(8, 0.6, 8), Color3.fromRGB(255, 197, 61), CFrame.new(origin + Vector3.new(38, 7.3, 0)), catcher)
	block('Gauge', Vector3.new(2.2, 0.5, 2.2), Color3.fromRGB(255, 255, 255), CFrame.new(origin + Vector3.new(34.5, 5, -3.3)), catcher)
	local catcherMouth = newPart('Mouth', Enum.PartType.Block, Vector3.new(1, 1, 1), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, CFrame.new(origin + WorldCfg.catcherMouth), catcher)
	catcherMouth.Transparency = 1
	local catcherLight = Instance.new('PointLight')
	catcherLight.Name = 'Light'
	catcherLight.Color = Color3.fromRGB(255, 197, 61)
	catcherLight.Brightness = 1.4
	catcherLight.Range = 20
	catcherLight.Parent = lid
	catcher.PrimaryPart = lid

	local pen = Instance.new('Folder')
	pen.Name = 'Pen'
	pen.Parent = base
	local penFloorY = 0.25
	block('Floor', Vector3.new(WorldCfg.penSize, 0.5, WorldCfg.penSize), Color3.fromRGB(250, 244, 232), CFrame.new(origin + Vector3.new(WorldCfg.penCenter.X, penFloorY, WorldCfg.penCenter.Z)), pen, true)
	local half = WorldCfg.penSize / 2
	block('Wall', Vector3.new(WorldCfg.penSize, 1.4, 0.6), Color3.fromRGB(255, 200, 120), CFrame.new(origin + Vector3.new(WorldCfg.penCenter.X, 0.9, WorldCfg.penCenter.Z - half)), pen, true)
	block('Wall', Vector3.new(WorldCfg.penSize, 1.4, 0.6), Color3.fromRGB(255, 200, 120), CFrame.new(origin + Vector3.new(WorldCfg.penCenter.X, 0.9, WorldCfg.penCenter.Z + half)), pen, true)
	block('Wall', Vector3.new(0.6, 1.4, WorldCfg.penSize), Color3.fromRGB(255, 200, 120), CFrame.new(origin + Vector3.new(WorldCfg.penCenter.X - half, 0.9, WorldCfg.penCenter.Z)), pen, true)
	block('Wall', Vector3.new(0.6, 1.4, WorldCfg.penSize), Color3.fromRGB(255, 200, 120), CFrame.new(origin + Vector3.new(WorldCfg.penCenter.X + half, 0.9, WorldCfg.penCenter.Z)), pen, true)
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
		newPart('Base', Enum.PartType.Cylinder, Vector3.new(1.2, 4.4, 4.4), Color3.fromRGB(255, 236, 200), Enum.Material.SmoothPlastic, CFrame.new(origin + offset + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), ped)
		newPart('Top', Enum.PartType.Ball, Vector3.new(4.4, 0.6, 4.4), Color3.fromRGB(255, 197, 61), Enum.Material.Neon, CFrame.new(origin + offset + Vector3.new(0, 1.25, 0)), ped)
	end

	local board = block('SkyBoard', Vector3.new(7, 4.5, 0.6), Color3.fromRGB(33, 184, 255), CFrame.new(origin + WorldCfg.skyBoardPos + Vector3.new(0, 2, 0)), base, true)
	board.Material = Enum.Material.Neon
	board:SetAttribute('SkyBoard', true)
	block('SkyBoardLeg', Vector3.new(0.6, 4, 0.6), Color3.fromRGB(220, 228, 238), CFrame.new(origin + WorldCfg.skyBoardPos + Vector3.new(0, -0.6, 0)), base)
	local prompt = Instance.new('ProximityPrompt')
	prompt.Name = 'VisitPrompt'
	prompt.ActionText = 'Visit'
	prompt.ObjectText = 'Sky Board'
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = board

	local spawn = Instance.new('SpawnLocation')
	spawn.Name = 'Spawn'
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Transparency = 0.6
	spawn.Anchored = true
	spawn.CanCollide = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.CFrame = CFrame.new(origin + WorldCfg.spawnPos)
	spawn.Parent = base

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

function World.updateBase(userId: number, state: any, skipPets: boolean?)
	local base = World.getBase(userId)
	if not base then
		return
	end
	local origin = originOf(base)
	local skinName = Formula.skin(state)
	local skin = skins[skinName] or skins.Day

	local island = base:FindFirstChild('Island')
	if island and island:IsA('BasePart') then
		island.Color = skin.grass
	end
	local deck = base:FindFirstChild('Deck')
	if deck and deck:IsA('BasePart') then
		deck.Color = skin.deck
	end
	local railFolder = base:FindFirstChild('Rail')
	if railFolder then
		for _, beam in railFolder:GetChildren() do
			if beam:IsA('BasePart') then
				beam.Color = skin.rail
			end
		end
	end

	local launcher = base:FindFirstChild('Launcher')
	local tier = Launchers.tiers[state.launcher.tier] or Launchers.tiers[1]
	if launcher then
		local lBase = launcher:FindFirstChild('Base')
		if lBase and lBase:IsA('BasePart') then
			lBase.Color = tier.color
		end
		local dome = launcher:FindFirstChild('Dome')
		if dome and dome:IsA('BasePart') then
			dome.Color = tier.color:Lerp(Color3.new(1, 1, 1), 0.65)
		end
		local core = launcher:FindFirstChild('Core')
		if core and core:IsA('BasePart') then
			core.Color = tier.accent
		end
		local door = launcher:FindFirstChild('Door')
		if door and door:IsA('BasePart') then
			door.Color = tier.accent
		end
		local light = dome and dome:FindFirstChild('Light')
		if light and light:IsA('PointLight') then
			light.Color = tier.accent
		end
		local crown = launcher:FindFirstChild('Crown')
		if crown and crown:IsA('BasePart') then
			local stage = math.floor(Formula.launcherLevel(state.launcher) / 5)
			crown.Transparency = if stage >= 1 then 0.15 else 1
			crown.Color = tier.accent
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
				if placed and Parts.byId[placed.id] then
					padPart.Color = Parts.byId[placed.id].color
				else
					padPart.Color = Color3.fromRGB(33, 184, 255)
				end
			end
		end
	end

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

	if skipPets then
		return
	end

	local pen = base:FindFirstChild('Pen')
	local penPets = pen and pen:FindFirstChild('PenPets')
	if penPets then
		for _, child in penPets:GetChildren() do
			child:Destroy()
		end
		local sorted = table.clone(state.pets)
		table.sort(sorted, function(a, b)
			return petSortKey(a) > petSortKey(b)
		end)
		local shown = math.min(#sorted, 40)
		for i = 1, shown do
			local entry = sorted[i]
			local ok, model = pcall(PetFactory.build, entry.petId, entry.mutation)
			if ok and model then
				local col = (i - 1) % 8
				local row = math.floor((i - 1) / 8)
				local pos = origin + Vector3.new(WorldCfg.penCenter.X - 11.5 + col * 3.2, 0.55, WorldCfg.penCenter.Z - 11 + row * 3.6)
				model:PivotTo(CFrame.new(pos) * CFrame.Angles(0, (i * 0.7) % (math.pi * 2), 0))
				model:SetAttribute('BaseUserId', userId)
				model:SetAttribute('Phase', i * 0.37)
				model.Parent = penPets
				CollectionService:AddTag(model, 'PenPet')
			end
		end
	end

	clearChildren(base, 'ShowPet_')
	local sorted = table.clone(state.pets)
	table.sort(sorted, function(a, b)
		return petSortKey(a) > petSortKey(b)
	end)
	for i = 1, math.min(3, #sorted) do
		local entry = sorted[i]
		local ok, model = pcall(PetFactory.build, entry.petId, entry.mutation)
		if ok and model then
			local offset = WorldCfg.pedestalPositions[i]
			model.Name = 'ShowPet_' .. i
			model:PivotTo(CFrame.new(origin + offset + Vector3.new(0, 1.55, 0)))
			model:SetAttribute('BaseUserId', userId)
			model:SetAttribute('Phase', i * 1.1)
			model.Parent = base
			CollectionService:AddTag(model, 'ShowPet')
		end
	end
end

return World
