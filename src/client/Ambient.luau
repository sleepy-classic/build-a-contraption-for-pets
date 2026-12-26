--!strict

local CollectionService = game:GetService('CollectionService')
local Lighting = game:GetService('Lighting')
local ReplicatedStorage = game:GetService('ReplicatedStorage')
local RunService = game:GetService('RunService')
local Workspace = game:GetService('Workspace')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Client = require(script.Parent.Client)

local Ambient = {}

local root: Folder? = nil
local bases: { [Instance]: any } = {}
local swayParts: { [BasePart]: any } = {}
local streaks: { any } = {}
local ripples: { any } = {}
local lastLevel = 0
local seenState = false
local nextConfetti = 0
local nextMeteor = 0
local nextStar = 0
local frame = 0
local confettiPart: Part? = nil
local confettiEmitter: ParticleEmitter? = nil

local PALETTE = {
	Color3.fromRGB(255, 138, 176),
	Color3.fromRGB(120, 220, 255),
	Color3.fromRGB(255, 224, 120),
	Color3.fromRGB(150, 255, 170),
	Color3.fromRGB(200, 160, 255),
}

local NEAR_DIST = 280

local function ensureRoot(): Folder
	if root and root.Parent then
		return root
	end
	local folder = Instance.new('Folder')
	folder.Name = 'AmbientLife'
	folder.Parent = Workspace
	root = folder
	return folder
end

local function makePart(parent: Instance, size: Vector3, color: Color3, material: Enum.Material, transparency: number?): Part
	local part = Instance.new('Part')
	part.Size = size
	part.Color = color
	part.Material = material
	part.Transparency = transparency or 0
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Parent = parent
	return part
end

local function localBaseOrigin(): Vector3?
	local basesFolder = Workspace:FindFirstChild('Bases')
	if not basesFolder then
		return nil
	end
	local base = basesFolder:FindFirstChild('Base_' .. tostring(Client.player.UserId))
	if not base then
		return nil
	end
	local originPart = base:FindFirstChild('Origin')
	if originPart and originPart:IsA('BasePart') then
		return originPart.Position
	end
	return nil
end

local function registerSway(inst: Instance)
	if not inst:IsA('BasePart') then
		return
	end
	if swayParts[inst] then
		return
	end
	swayParts[inst] = {
		cf = inst.CFrame,
		amp = inst:GetAttribute('SwayAmp') or 0.15,
		speed = inst:GetAttribute('SwaySpeed') or 1,
		phase = math.random() * 6.28,
	}
end

local function attachChimneySmoke(base: Instance)
	local launcher = base:FindFirstChild('Launcher')
	local chimney = launcher and launcher:FindFirstChild('Chimney')
	if not chimney or not chimney:IsA('BasePart') or chimney:FindFirstChild('ChimneySmoke') then
		return
	end
	local emitter = Instance.new('ParticleEmitter')
	emitter.Name = 'ChimneySmoke'
	emitter.Texture = 'rbxasset://textures/particles/smoke_main.dds'
	emitter.Rate = 5
	emitter.Lifetime = NumberRange.new(1.6, 2.6)
	emitter.Speed = NumberRange.new(2, 3.4)
	emitter.SpreadAngle = Vector2.new(12, 12)
	emitter.Acceleration = Vector3.new(0.6, 1.6, 0)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.8),
		NumberSequenceKeypoint.new(1, 2.6),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(Color3.fromRGB(220, 224, 232))
	emitter.LightEmission = 0.1
	emitter.Parent = chimney
end

local function buildBaseAmbient(base: Instance, origin: Vector3): any
	local folder = Instance.new('Folder')
	folder.Name = 'Life_' .. base.Name
	folder.Parent = ensureRoot()
	local info: any = {
		base = base,
		origin = origin,
		folder = folder,
		butterflies = {},
		birds = {},
		fish = {},
		fireflies = {},
		leaves = {},
		squirrels = {},
		robot = nil,
		pollen = nil,
		pond = origin + Vector3.new(-38, 0.47, -42),
		nextRipple = 0,
	}
	for i = 1, 8 do
		local part = makePart(folder, Vector3.new(0.34, 0.06, 0.24), PALETTE[(i % #PALETTE) + 1], Enum.Material.Neon)
		local angle = math.random() * math.pi * 2
		local dist = 14 + math.random() * 36
		table.insert(info.butterflies, {
			part = part,
			center = origin + Vector3.new(math.cos(angle) * dist, 1.7 + math.random() * 1.6, math.sin(angle) * dist),
			radius = 1.6 + math.random() * 1.8,
			height = 0.5 + math.random() * 0.8,
			speed = 1.2 + math.random() * 1.4,
			phase = math.random() * 6.28,
		})
	end
	for i = 1, 4 do
		local body = makePart(folder, Vector3.new(0.55, 0.32, 1.1), Color3.fromRGB(52, 58, 78), Enum.Material.SmoothPlastic)
		local wingL = makePart(folder, Vector3.new(1.0, 0.08, 0.5), Color3.fromRGB(78, 86, 114), Enum.Material.SmoothPlastic)
		local wingR = makePart(folder, Vector3.new(1.0, 0.08, 0.5), Color3.fromRGB(78, 86, 114), Enum.Material.SmoothPlastic)
		table.insert(info.birds, {
			body = body,
			wingL = wingL,
			wingR = wingR,
			center = origin + Vector3.new(0, 34 + i * 2.4 + math.random() * 4, 0),
			radius = 38 + i * 6 + math.random() * 12,
			speed = 0.16 + math.random() * 0.14,
			phase = math.random() * 6.28 + i,
			flap = 7 + math.random() * 3,
		})
	end
	for i = 1, 4 do
		local part = makePart(folder, Vector3.new(0.42, 0.26, 0.8), PALETTE[((i + 1) % #PALETTE) + 1], Enum.Material.Neon, 0.15)
		table.insert(info.fish, {
			part = part,
			cx = origin.X - 38,
			cz = origin.Z - 42,
			waterY = origin.Y + 0.3,
			rx = 4.4 + math.random() * 1.4,
			rz = 2.6 + math.random() * 1.0,
			speed = 0.5 + math.random() * 0.5,
			phase = math.random() * 6.28,
			jumpAt = 4 + math.random() * 9,
			jumpStart = 0,
		})
	end
	for i = 1, 14 do
		local part = makePart(folder, Vector3.new(0.18, 0.18, 0.18), Color3.fromRGB(214, 255, 140), Enum.Material.Neon, 1)
		local angle = math.random() * math.pi * 2
		local dist = 8 + math.random() * 48
		table.insert(info.fireflies, {
			part = part,
			center = origin + Vector3.new(math.cos(angle) * dist, 1.8 + math.random() * 2.4, math.sin(angle) * dist),
			radius = 1.4 + math.random() * 2.2,
			speed = 0.6 + math.random() * 0.9,
			phase = math.random() * 6.28,
		})
	end
	for i = 1, 16 do
		local part = makePart(folder, Vector3.new(0.34, 0.06, 0.24), Color3.fromRGB(98, 188, 96), Enum.Material.SmoothPlastic, 0.1)
		local angle = math.random() * math.pi * 2
		local dist = 12 + math.random() * 46
		table.insert(info.leaves, {
			part = part,
			x = math.cos(angle) * dist,
			z = math.sin(angle) * dist,
			y = 2 + math.random() * 20,
			fallSpeed = 1.4 + math.random() * 1.2,
			spin = 1.5 + math.random() * 2.5,
			phase = math.random() * 6.28,
		})
	end
	for i = 1, 2 do
		local body = makePart(folder, Vector3.new(0.55, 0.5, 0.75), Color3.fromRGB(196, 132, 78), Enum.Material.SmoothPlastic)
		local tail = makePart(folder, Vector3.new(0.28, 0.6, 0.28), Color3.fromRGB(214, 154, 96), Enum.Material.SmoothPlastic)
		local angle = math.random() * math.pi * 2
		local dist = 16 + math.random() * 24
		table.insert(info.squirrels, {
			body = body,
			tail = tail,
			center = origin + Vector3.new(math.cos(angle) * dist, 0.82, math.sin(angle) * dist),
			radius = 4 + math.random() * 3,
			phase = math.random() * 6.28 + i * 1.7,
		})
	end
	local robotBase = makePart(folder, Vector3.new(1.6, 0.3, 1.3), Color3.fromRGB(58, 64, 90), Enum.Material.Metal)
	local robotBody = makePart(folder, Vector3.new(1.3, 1.4, 1.1), Color3.fromRGB(226, 232, 244), Enum.Material.SmoothPlastic)
	local robotHead = makePart(folder, Vector3.new(0.9, 0.8, 0.9), Color3.fromRGB(236, 240, 250), Enum.Material.SmoothPlastic)
	local robotEye = makePart(folder, Vector3.new(0.5, 0.14, 0.12), Color3.fromRGB(64, 224, 255), Enum.Material.Neon)
	local robotArmL = makePart(folder, Vector3.new(0.24, 0.9, 0.24), Color3.fromRGB(84, 92, 124), Enum.Material.SmoothPlastic)
	local robotArmR = makePart(folder, Vector3.new(0.24, 0.9, 0.24), Color3.fromRGB(84, 92, 124), Enum.Material.SmoothPlastic)
	info.robot = {
		base = robotBase,
		body = robotBody,
		head = robotHead,
		eye = robotEye,
		armL = robotArmL,
		armR = robotArmR,
		speed = 0.42,
		phase = math.random() * 4,
	}
	local pollenPart = makePart(folder, Vector3.new(100, 8, 100), Color3.fromRGB(255, 250, 220), Enum.Material.SmoothPlastic, 1)
	pollenPart.CFrame = CFrame.new(origin + Vector3.new(0, 5, 0))
	local pollen = Instance.new('ParticleEmitter')
	pollen.Name = 'Pollen'
	pollen.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	pollen.Rate = 3
	pollen.Lifetime = NumberRange.new(6, 10)
	pollen.Speed = NumberRange.new(0.4, 1.0)
	pollen.SpreadAngle = Vector2.new(180, 180)
	pollen.Acceleration = Vector3.new(0, 0.35, 0)
	pollen.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.4, 0.18),
		NumberSequenceKeypoint.new(1, 0),
	})
	pollen.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	pollen.Color = ColorSequence.new(Color3.fromRGB(255, 250, 214), Color3.fromRGB(210, 240, 255))
	pollen.LightEmission = 0.6
	pollen.Parent = pollenPart
	info.pollen = pollen
	attachChimneySmoke(base)
	return info
end

local function burst(pos: Vector3, color: Color3)
	if not root or not root.Parent then
		return
	end
	local holder = makePart(root, Vector3.new(0.2, 0.2, 0.2), color, Enum.Material.Neon, 1)
	holder.CFrame = CFrame.new(pos)
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.7, 1.3)
	emitter.Speed = NumberRange.new(14, 26)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -14, 0)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.7, 0.3),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(color, PALETTE[math.random(1, #PALETTE)])
	emitter.LightEmission = 1
	emitter.Parent = holder
	emitter:Emit(46)
	task.delay(2, function()
		holder:Destroy()
	end)
end

local function celebrateUpgrade(origin: Vector3, lowFx: boolean, reduced: boolean)
	if lowFx or reduced then
		burst(origin + Vector3.new(0, 16, 8), PALETTE[3])
		return
	end
	Client.playSound('overclockRelease', 0.8)
	burst(origin + Vector3.new(0, 16, 8), PALETTE[1])
	task.delay(0.35, function()
		burst(origin + Vector3.new(14, 22, -8), PALETTE[2])
	end)
	task.delay(0.7, function()
		burst(origin + Vector3.new(-14, 20, 4), PALETTE[3])
	end)
	task.delay(1.05, function()
		burst(origin + Vector3.new(0, 26, -14), PALETTE[4])
	end)
end

local function spawnStreak(from: Vector3, to: Vector3, color: Color3, width: number, dur: number)
	if not root or not root.Parent then
		return
	end
	if from == to then
		return
	end
	local part = makePart(root, Vector3.new(width, width, 14), color, Enum.Material.Neon, 0.1)
	part.CFrame = CFrame.lookAt(from, to)
	table.insert(streaks, { part = part, from = from, to = to, start = os.clock(), dur = dur })
end

local function ensureConfetti(): ParticleEmitter?
	if confettiEmitter and confettiPart and confettiPart.Parent then
		return confettiEmitter
	end
	if not root or not root.Parent then
		return nil
	end
	local part = makePart(root, Vector3.new(0.5, 0.5, 0.5), Color3.fromRGB(255, 255, 255), Enum.Material.SmoothPlastic, 1)
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(2.2, 3.4)
	emitter.Speed = NumberRange.new(1.5, 4.5)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.Acceleration = Vector3.new(0, -5.5, 0)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-220, 220)
	emitter.Size = NumberSequence.new(0.38)
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 138, 176)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(120, 220, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 224, 120)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(150, 255, 170)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 160, 255)),
	})
	emitter.LightEmission = 0.8
	emitter.Parent = part
	confettiPart = part
	confettiEmitter = emitter
	return emitter
end

local function updateBase(info: any, dt: number, t: number, camPos: Vector3, night: boolean, lowFx: boolean, reduced: boolean)
	local origin: Vector3 = info.origin
	if (origin - camPos).Magnitude > NEAR_DIST then
		return
	end
	for _, b in info.butterflies do
		local ang = t * b.speed * (if reduced then 0.5 else 1) + b.phase
		local pos = b.center + Vector3.new(math.cos(ang) * b.radius, math.sin(t * 2.1 + b.phase) * b.height, math.sin(ang * 0.9) * b.radius * 0.85)
		local flap = 0.06 + math.abs(math.sin(t * 15 + b.phase)) * 0.26
		b.part.Size = Vector3.new(0.34, flap, 0.24)
		b.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, ang * 0.5, math.sin(t * 2 + b.phase) * 0.3)
	end
	for _, b in info.birds do
		local ang = t * b.speed * (if reduced then 0.5 else 1) + b.phase
		local pos = b.center + Vector3.new(math.cos(ang) * b.radius, math.sin(t * 1.3 + b.phase) * 2.2, math.sin(ang) * b.radius)
		local tangent = Vector3.new(-math.sin(ang), 0, math.cos(ang))
		local cf = CFrame.lookAt(pos, pos + tangent)
		b.body.CFrame = cf
		local flap = math.sin(t * b.flap + b.phase) * 0.85
		b.wingL.CFrame = cf * CFrame.new(-0.55, 0.05, 0) * CFrame.Angles(0, 0, flap)
		b.wingR.CFrame = cf * CFrame.new(0.55, 0.05, 0) * CFrame.Angles(0, 0, -flap)
	end
	for _, f in info.fish do
		if f.jumpStart > 0 and t - f.jumpStart < 0.9 then
			local j = (t - f.jumpStart) / 0.9
			local ang = f.speed * f.jumpStart + f.phase
			local x = f.cx + math.cos(ang) * f.rx * 0.6
			local z = f.cz + math.sin(ang) * f.rz * 0.6
			local y = f.waterY + 0.2 + math.sin(j * math.pi) * 2.0
			f.part.CFrame = CFrame.new(x, y, z) * CFrame.Angles(-math.cos(j * math.pi) * 0.9, math.pi - ang, 0)
		else
			if f.jumpStart > 0 then
				f.jumpStart = 0
				f.jumpAt = t + 6 + math.random() * 8
			elseif t > f.jumpAt then
				f.jumpStart = t
			end
			local ang = t * f.speed + f.phase
			local x = f.cx + math.cos(ang) * f.rx
			local z = f.cz + math.sin(ang) * f.rz
			f.part.CFrame = CFrame.new(x, f.waterY + math.sin(t * 2 + f.phase) * 0.05, z) * CFrame.Angles(0, math.pi - ang, 0)
		end
	end
	for _, f in info.fireflies do
		if night and not lowFx then
			local ang = t * f.speed + f.phase
			local pos = f.center + Vector3.new(math.cos(ang) * f.radius, math.sin(t * 1.7 + f.phase) * 0.9, math.sin(ang * 1.3) * f.radius)
			f.part.CFrame = CFrame.new(pos)
			f.part.Transparency = 0.05 + 0.35 * (0.5 + 0.5 * math.sin(t * 3 + f.phase))
		else
			f.part.Transparency = 1
		end
	end
	if not lowFx then
		for _, l in info.leaves do
			l.y -= dt * l.fallSpeed
			if l.y < 0.4 then
				l.y = 16 + math.random() * 8
				local a = math.random() * 6.28
				local dist = 12 + math.random() * 46
				l.x = math.cos(a) * dist
				l.z = math.sin(a) * dist
			end
			local pos = origin + Vector3.new(l.x + math.sin(t * 0.9 + l.phase) * 1.6, l.y, l.z + math.cos(t * 0.7 + l.phase) * 1.2)
			l.part.CFrame = CFrame.new(pos) * CFrame.Angles(t * l.spin + l.phase, t * l.spin * 0.6, t * l.spin * 0.3)
		end
	end
	for _, s in info.squirrels do
		local ang = t * 0.6 + s.phase
		local hop = math.abs(math.sin(t * 2.4 + s.phase))
		local pos = s.center + Vector3.new(math.cos(ang) * s.radius, hop * 0.7, math.sin(ang) * s.radius)
		local cf = CFrame.new(pos) * CFrame.Angles(0, math.pi - ang, 0) * CFrame.Angles(math.sin(t * 4.8 + s.phase) * 0.12, 0, 0)
		s.body.CFrame = cf
		s.tail.CFrame = cf * CFrame.new(0, 0.25, 0.55) * CFrame.Angles(-0.5 + math.sin(t * 5 + s.phase) * 0.25, 0, 0)
	end
	local robot = info.robot
	if robot then
		local cycle = (t * robot.speed + robot.phase) % 2
		local forward = cycle < 1
		local zz = if forward then 16 + cycle * 22 else 38 - (cycle - 1) * 22
		local yaw = if forward then math.pi else 0
		local rootCF = CFrame.new(origin.X - 6, origin.Y + 0.4 + math.abs(math.sin(t * 5)) * 0.08, origin.Z + zz) * CFrame.Angles(0, yaw, 0)
		robot.base.CFrame = rootCF * CFrame.new(0, 0.25, 0)
		robot.body.CFrame = rootCF * CFrame.new(0, 1.1, 0)
		local headCF = rootCF * CFrame.new(0, 2.0, 0) * CFrame.Angles(0, math.sin(t * 1.4 + robot.phase) * 0.4, 0)
		robot.head.CFrame = headCF
		robot.eye.CFrame = headCF * CFrame.new(0, 0.05, -0.47)
		local swing = math.sin(t * 7 + robot.phase) * 0.5
		robot.armL.CFrame = rootCF * CFrame.new(-0.95, 1.2, 0) * CFrame.Angles(swing, 0, 0)
		robot.armR.CFrame = rootCF * CFrame.new(0.95, 1.2, 0) * CFrame.Angles(-swing, 0, 0)
	end
	if info.pollen then
		info.pollen.Enabled = not lowFx
	end
	if not lowFx and t > info.nextRipple then
		info.nextRipple = t + 0.9 + math.random() * 1.4
		local pond: Vector3 = info.pond
		local ang = math.random() * 6.28
		local rx = math.cos(ang) * (1.5 + math.random() * 5)
		local rz = math.sin(ang) * (1.0 + math.random() * 3)
		local p = makePart(info.folder, Vector3.new(0.07, 0.26, 0.26), Color3.fromRGB(214, 244, 255), Enum.Material.Neon, 0.55)
		p.CFrame = CFrame.new(pond.X + rx, pond.Y, pond.Z + rz) * CFrame.Angles(0, 0, math.rad(90))
		table.insert(ripples, { part = p, start = t, dur = 1.5 })
	end
end

local function update(dt: number)
	frame += 1
	local t = os.clock()
	local camera = Workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else Vector3.new(0, 500, 0)
	local clock = Lighting.ClockTime
	local night = clock >= 18.4 or clock < 5.4
	local state = Client.state
	local settings = state and state.settings
	local lowFx = settings ~= nil and settings.lowFx == true
	local reduced = Client.reducedMotion()
	for part, info in swayParts do
		if not part.Parent then
			swayParts[part] = nil
		elseif (info.cf.Position - camPos).Magnitude < 240 then
			local a = math.sin(t * info.speed + info.phase) * info.amp
			local b = math.sin(t * info.speed * 0.7 + info.phase) * info.amp * 0.6
			part.CFrame = info.cf * CFrame.Angles(a, 0, b)
		end
	end
	if frame % 30 == 0 then
		local basesFolder = Workspace:FindFirstChild('Bases')
		if basesFolder then
			for _, base in basesFolder:GetChildren() do
				if not bases[base] then
					local originPart = base:FindFirstChild('Origin')
					if originPart and originPart:IsA('BasePart') then
						bases[base] = buildBaseAmbient(base, originPart.Position)
					end
				end
			end
			for base, info in bases do
				if not base.Parent then
					info.folder:Destroy()
					bases[base] = nil
				end
			end
		end
	end
	for _, info in bases do
		updateBase(info, dt, t, camPos, night, lowFx, reduced)
	end
	for i = #ripples, 1, -1 do
		local r = ripples[i]
		local elapsed = t - r.start
		if elapsed >= r.dur or not r.part.Parent then
			if r.part.Parent then
				r.part:Destroy()
			end
			table.remove(ripples, i)
		else
			local a = elapsed / r.dur
			local d = 0.26 + a * 2.8
			r.part.Size = Vector3.new(0.06, d, d)
			r.part.Transparency = 0.5 + a * 0.5
		end
	end
	for i = #streaks, 1, -1 do
		local s = streaks[i]
		local elapsed = os.clock() - s.start
		if elapsed >= s.dur or not s.part.Parent then
			if s.part.Parent then
				s.part:Destroy()
			end
			table.remove(streaks, i)
		else
			local a = elapsed / s.dur
			local pos = s.from:Lerp(s.to, a)
			s.part.CFrame = CFrame.lookAt(pos, s.to) * CFrame.new(0, 0, 4)
		end
	end
	if state then
		local level = math.max(1, math.floor(tonumber(state.baseLevel) or 1))
		if not seenState then
			seenState = true
			lastLevel = level
		elseif level > lastLevel then
			lastLevel = level
			local origin = localBaseOrigin()
			if origin then
				celebrateUpgrade(origin, lowFx, reduced)
			end
		end
	end
	local origin = localBaseOrigin()
	if origin then
		if not lowFx and not reduced and state and state.flags and (tonumber(state.flags.paradeUntil) or 0) > os.time() then
			if t > nextConfetti then
				nextConfetti = t + 0.25
				local emitter = ensureConfetti()
				if emitter and confettiPart then
					confettiPart.CFrame = CFrame.new(origin + Vector3.new(-6, 14, 26))
					emitter:Emit(8)
				end
			end
		end
		if not lowFx and state and state.flags and (tonumber(state.flags.meteorUntil) or 0) > os.time() and t > nextMeteor then
			nextMeteor = t + 0.55
			local from = origin + Vector3.new(math.random(-70, 70), 85, math.random(-70, 70))
			local to = from + Vector3.new(math.random(-60, 60), -55, math.random(-60, 60))
			spawnStreak(from, to, Color3.fromRGB(255, 236, 170), 0.5, 0.6)
		end
		if night and not lowFx and t > nextStar then
			nextStar = t + 16 + math.random() * 20
			local from = origin + Vector3.new(math.random(-90, 90), 95, math.random(-90, 90))
			local to = from + Vector3.new(math.random(-70, 70), -28, math.random(-70, 70))
			spawnStreak(from, to, Color3.fromRGB(235, 246, 255), 0.28, 0.9)
		end
	end
end

function Ambient.start()
	ensureRoot()
	CollectionService:GetInstanceAddedSignal('SwayPart'):Connect(registerSway)
	for _, inst in CollectionService:GetTagged('SwayPart') do
		registerSway(inst)
	end
	RunService.Heartbeat:Connect(update)
end

return Ambient
