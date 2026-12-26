--!strict

local CollectionService = game:GetService('CollectionService')
local RunService = game:GetService('RunService')
local Workspace = game:GetService('Workspace')
local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local PetFactory = require(Shared:WaitForChild('PetFactory'))
local PetAnimator = require(Shared:WaitForChild('PetAnimator'))
local Client = require(script.Parent.Client)

local WorldFx = {}

local penPets: { [Instance]: any } = {}
local showPets: { [Instance]: any } = {}
local wildPets: { [Instance]: any } = {}
local idleParts: { [Instance]: any } = {}
local bobParts: { [Instance]: any } = {}
local spinParts: { [Instance]: any } = {}
local flickerLights: { [PointLight]: any } = {}
local companions: { [Player]: any } = {}
local ambient: Part? = nil
local frame = 0

local NEAR_DIST = 110
local MID_DIST = 230

local function rigOf(model: Instance): any
	local ok, rig = pcall(PetAnimator.attach, model :: Model)
	if ok and rig then
		return rig
	end
	return nil
end

local function addPenPet(model: Instance)
	local pivot = (model :: Model):GetPivot()
	local cx = model:GetAttribute('PenCenterX')
	local cz = model:GetAttribute('PenCenterZ')
	local radius = model:GetAttribute('PenRadius')
	penPets[model] = {
		home = pivot,
		center = if type(cx) == 'number' and type(cz) == 'number' then Vector3.new(cx, pivot.Position.Y, cz) else nil,
		radius = if type(radius) == 'number' then radius else nil,
		pos = pivot.Position,
		from = pivot.Position,
		target = pivot.Position,
		moveStart = 0,
		moveEnd = 0,
		nextMove = os.clock() + math.random() * 3,
		yaw = 0,
		phase = model:GetAttribute('Phase') or math.random() * 6,
		emote = 'idle',
		emoteEnd = 0,
		nextEmote = os.clock() + 2 + math.random() * 5,
		rig = rigOf(model),
		mode = 'idle',
	}
end

local function addShowPet(model: Instance)
	showPets[model] = { pivot = (model :: Model):GetPivot(), phase = model:GetAttribute('Phase') or 0, rig = rigOf(model) }
end

local function addWildPet(model: Instance)
	wildPets[model] = { rig = rigOf(model), phase = math.random() * 6 }
end

local function addBob(inst: Instance)
	local isModel = inst:IsA('Model')
	local base = if isModel then (inst :: Model):GetPivot() else (inst :: BasePart).CFrame
	bobParts[inst] = {
		isModel = isModel,
		base = base,
		amp = inst:GetAttribute('BobAmp') or 1,
		speed = inst:GetAttribute('BobSpeed') or 1,
		phase = (base.Position.X * 0.11 + base.Position.Z * 0.07) % 6.28,
	}
end

local function addSpin(part: Instance)
	local isModel = part:IsA('Model')
	if not isModel and not part:IsA('BasePart') then
		return
	end
	local base = if isModel then (part :: Model):GetPivot() else (part :: BasePart).CFrame
	spinParts[part] = {
		isModel = isModel,
		cf = base,
		speed = part:GetAttribute('SpinSpeed') or 1,
		axis = part:GetAttribute('SpinAxis') or 'y',
	}
end

local function addFlicker(light: Instance)
	if not light:IsA('PointLight') then
		return
	end
	flickerLights[light] = {
		base = light:GetAttribute('FlickerBase') or light.Brightness,
		phase = math.random() * 6.28,
	}
end

local function cachePart(model: Instance, name: string): any
	local p = model:FindFirstChild(name)
	if p and p:IsA('BasePart') then
		return { part = p, cf = p.CFrame, size = p.Size }
	end
	return nil
end

local function addIdlePart(model: Instance)
	local partId = model:GetAttribute('PartId')
	if type(partId) ~= 'string' then
		return
	end
	local info: any = { pivot = (model :: Model):GetPivot(), partId = partId, phase = math.random() * 6.28 }
	if partId == 'fan' or partId == 'clover' then
		local spinner = model:FindFirstChild('Spinner')
		if spinner and spinner:IsA('Model') then
			info.spinner = spinner
			info.spinnerPivot = spinner:GetPivot()
		end
	elseif partId == 'trampoline' then
		info.mat = cachePart(model, 'Mat')
	elseif partId == 'magnet' then
		local pulse = model:FindFirstChild('Pulse')
		if pulse and pulse:IsA('BasePart') then
			info.pulse = pulse
		end
	elseif partId == 'spring' then
		info.top = cachePart(model, 'Top')
		info.coils = {}
		for i = 1, 5 do
			local coil = cachePart(model, 'Coil' .. i)
			if coil then
				table.insert(info.coils, coil)
			end
		end
	elseif partId == 'rocket' then
		local rocket = model:FindFirstChild('Rocket')
		if rocket and rocket:IsA('Model') then
			info.rocket = rocket
			info.rocketPivot = rocket:GetPivot()
		end
		info.flame = cachePart(model, 'Flame')
	elseif partId == 'gong' then
		info.disc = cachePart(model, 'Disc')
	elseif partId == 'pendulum' then
		local swing = model:FindFirstChild('Swing')
		if swing and swing:IsA('Model') then
			info.swing = swing
			info.swingPivot = swing:GetPivot()
		end
	elseif partId == 'slingshot' then
		info.band = cachePart(model, 'Band')
		info.pouch = cachePart(model, 'Pouch')
	elseif partId == 'domino' then
		info.dominoes = {}
		for i = 1, 8 do
			local d = cachePart(model, 'Domino' .. i)
			if d then
				table.insert(info.dominoes, d)
			end
		end
	elseif partId == 'tesla' then
		local orb = model:FindFirstChild('Orb')
		if orb and orb:IsA('BasePart') then
			info.orb = { part = orb, cf = orb.CFrame, size = orb.Size }
		end
	end
	idleParts[model] = info
end

local function spinCF(axis: string, angle: number): CFrame
	if axis == 'x' then
		return CFrame.Angles(angle, 0, 0)
	elseif axis == 'z' then
		return CFrame.Angles(0, 0, angle)
	end
	return CFrame.Angles(0, angle, 0)
end

local function ensureAmbient(): Part
	if ambient and ambient.Parent then
		return ambient
	end
	local p = Instance.new('Part')
	p.Name = 'AmbientDust'
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = Workspace
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Rate = 5
	emitter.Lifetime = NumberRange.new(4, 8)
	emitter.Speed = NumberRange.new(0.2, 0.8)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.22),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.4),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(Color3.fromRGB(255, 250, 220), Color3.fromRGB(190, 230, 255))
	emitter.LightEmission = 0.6
	emitter.Parent = p
	ambient = p
	return p
end

local function updateCompanions(dt: number, t: number, camPos: Vector3)
	for _, player in Players:GetPlayers() do
		local entry = companions[player]
		if not entry then
			entry = { model = nil, key = '', pos = nil, rig = nil, yaw = 0 }
			companions[player] = entry
		end
		local character = player.Character
		local root = character and character:FindFirstChild('HumanoidRootPart')
		local attr = if character then character:GetAttribute('Companion') else nil
		if not character or not root or not root:IsA('BasePart') or type(attr) ~= 'string' or attr == '' then
			if entry.model then
				entry.model:Destroy()
				entry.model = nil
				entry.rig = nil
				entry.key = ''
			end
		elseif entry.key ~= attr then
			if entry.model then
				entry.model:Destroy()
				entry.model = nil
				entry.rig = nil
			end
			local petId, mutation, hat, evo = string.match(attr, '^(.-)|([^|]*)|([^|]*)|([^|]*)$')
			local chosenId = if petId and petId ~= '' then petId else attr
			local chosenMutation = if mutation and mutation ~= '' then mutation else nil
			local chosenHat = if hat and hat ~= '' then hat else nil
			local chosenEvo = if evo and evo ~= '' then tonumber(evo) or 0 else 0
			local ok, model = pcall(PetFactory.build, chosenId, chosenMutation, nil, chosenHat, chosenEvo)
			if ok and model then
				model.Name = 'CompanionPet'
				model.Parent = Workspace
				entry.model = model
				entry.key = attr
				entry.pos = (root :: BasePart).Position
				entry.rig = rigOf(model)
			end
		elseif entry.model then
			local charRoot = root :: BasePart
			local desired = (charRoot.CFrame * CFrame.new(2.4, 0, 3.6)).Position
			local flatDesired = Vector3.new(desired.X, charRoot.Position.Y, desired.Z)
			local current = if entry.pos then entry.pos else charRoot.Position
			local newPos = current:Lerp(flatDesired, math.min(1, dt * 5))
			entry.pos = newPos
			local dir = flatDesired - newPos
			local moving = dir.Magnitude > 0.35
			if moving then
				entry.yaw = math.atan2(-dir.X, -dir.Z)
			end
			local hop = math.abs(math.sin(t * 6)) * (if moving then 0.4 else 0.14)
			local rootCF = CFrame.new(newPos.X, charRoot.Position.Y - 2.9 + hop, newPos.Z) * CFrame.Angles(0, entry.yaw, 0)
			if entry.rig and (entry.pos - camPos).Magnitude < MID_DIST then
				local compMode = if moving then 'run' elseif (t + entry.yaw) % 11 < 1.4 then 'wave' else 'idle'
				PetAnimator.pose(entry.rig, rootCF, compMode, t)
			else
				entry.model:PivotTo(rootCF)
			end
		end
	end
	for player, entry in companions do
		if not player.Parent then
			if entry.model then
				entry.model:Destroy()
			end
			companions[player] = nil
		end
	end
end

local function update(dt: number)
	frame += 1
	local t = os.clock()
	local camera = Workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else Vector3.new(0, 500, 0)
	local parade = Client.state ~= nil and Client.state.flags ~= nil and (Client.state.flags.paradeUntil or 0) > os.time()

	for model, info in penPets do
		if not model.Parent then
			penPets[model] = nil
		elseif (info.home.Position - camPos).Magnitude < 260 then
			local dist = (info.pos - camPos).Magnitude
			local animating = info.rig ~= nil and dist < MID_DIST and (dist < NEAR_DIST or frame % 3 == 0)
			local rootCF: CFrame
			local mode = 'idle'
			if info.center and info.radius and info.radius > 1 then
				if t > info.nextMove and t > info.moveEnd then
					local angle = math.random() * math.pi * 2
					local r = math.sqrt(math.random()) * info.radius
					info.from = info.pos
					info.target = info.center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
					info.moveStart = t
					info.moveEnd = t + 1.1 + math.random() * 1.5
					info.nextMove = info.moveEnd + 1.0 + math.random() * 3.5
				end
				if t < info.moveEnd then
					local a = math.clamp((t - info.moveStart) / math.max(0.1, info.moveEnd - info.moveStart), 0, 1)
					local pos = info.from:Lerp(info.target, a)
					local d = info.target - info.from
					if d.Magnitude > 0.05 then
						info.yaw = math.atan2(-d.X, -d.Z)
					end
					info.pos = pos
					local hop = math.abs(math.sin(a * math.pi * 3)) * 0.4
					rootCF = CFrame.new(pos + Vector3.new(0, 0.05 + hop, 0)) * CFrame.Angles(0, info.yaw, 0)
					mode = 'walk'
				else
					local hop = math.abs(math.sin(t * 2.2 + info.phase)) * 0.3
					local sway = math.sin(t * 1.1 + info.phase) * 0.16
					rootCF = CFrame.new(info.pos + Vector3.new(0, 0.04 + hop, 0)) * CFrame.Angles(0, info.yaw + sway, 0)
					if t > info.nextEmote then
						local picks = { 'sniff', 'jump', 'celebrate', 'eat', 'dance', 'spin', 'wave', 'dance', 'celebrate', 'backflip' }
						info.emote = picks[math.random(1, #picks)]
						local longMove = info.emote == 'dance' or info.emote == 'celebrate' or info.emote == 'spin' or info.emote == 'backflip'
						info.emoteEnd = t + (if longMove then 1.6 + math.random() * 1.2 else 1.0 + math.random() * 0.8)
						info.nextEmote = info.emoteEnd + 1.8 + math.random() * 4.0
					end
					if t < info.emoteEnd then
						mode = info.emote
						if mode == 'jump' then
							local jumpHop = math.abs(math.sin(t * 8 + info.phase)) * 0.6
							rootCF = rootCF * CFrame.new(0, jumpHop, 0)
						elseif mode == 'backflip' then
							local flipHop = math.abs(math.sin((t - (info.emoteEnd - 1.6)) * 5)) * 0.5
							rootCF = rootCF * CFrame.new(0, flipHop, 0)
						end
					elseif (t + info.phase) % 7 < 1.4 then
						mode = 'eat'
					elseif (t + info.phase) % 13 < 2 then
						mode = 'celebrate'
					elseif (t + info.phase) % 19 < 2.2 then
						mode = 'dance'
					end
				end
			else
				local hop = math.abs(math.sin(t * 2.2 + info.phase)) * 0.45
				local sway = math.sin(t * 1.1 + info.phase) * 0.18
				rootCF = info.home * CFrame.new(0, hop, 0) * CFrame.Angles(0, sway, 0)
			end
			if parade then
				mode = 'celebrate'
				if t >= info.moveEnd then
					local beat = math.floor(t * 0.6 + info.phase) % 3
					mode = if beat == 0 then 'celebrate' elseif beat == 1 then 'dance' else 'spin'
				end
			end
			if animating then
				PetAnimator.pose(info.rig, rootCF, mode, t)
			elseif dist < 260 and (frame % 4 == 0 or info.rig == nil) then
				(model :: Model):PivotTo(rootCF)
			end
		end
	end

	for model, info in showPets do
		if not model.Parent then
			showPets[model] = nil
		elseif (info.pivot.Position - camPos).Magnitude < 260 then
			local rootCF = info.pivot * CFrame.Angles(0, t * 0.5 + info.phase, 0) * CFrame.new(0, math.abs(math.sin(t * 2.4 + info.phase)) * 0.16, 0)
			if info.rig and (info.pivot.Position - camPos).Magnitude < MID_DIST then
				local showMode = math.floor(t * 0.35 + info.phase) % 4
				local emote = if showMode == 0 then 'celebrate' elseif showMode == 1 then 'dance' elseif showMode == 2 then 'spin' else 'wave'
				PetAnimator.pose(info.rig, rootCF, emote, t)
			else
				(model :: Model):PivotTo(rootCF)
			end
		end
	end

	for model, info in wildPets do
		if not model.Parent then
			wildPets[model] = nil
		elseif info.rig then
			local pivotCF = (model :: Model):GetPivot()
			if (pivotCF.Position - camPos).Magnitude < MID_DIST then
				PetAnimator.pose(info.rig, pivotCF, 'idle', t)
			end
		end
	end

	for inst, info in bobParts do
		if not inst.Parent then
			bobParts[inst] = nil
		elseif (info.base.Position - camPos).Magnitude < 420 then
			local offset = CFrame.new(0, math.sin(t * info.speed + info.phase) * info.amp, 0)
			if info.isModel then
				(inst :: Model):PivotTo(info.base * offset)
			else
				(inst :: BasePart).CFrame = info.base * offset
			end
		end
	end

	for part, info in spinParts do
		if not part.Parent then
			spinParts[part] = nil
		elseif (info.cf.Position - camPos).Magnitude < 240 then
			local cf = info.cf * spinCF(info.axis, t * info.speed)
			if info.isModel then
				(part :: Model):PivotTo(cf)
			else
				(part :: BasePart).CFrame = cf
			end
		end
	end

	for light, info in flickerLights do
		if not light.Parent then
			flickerLights[light] = nil
		else
			local host = light.Parent
			if host and host:IsA('BasePart') and (host.Position - camPos).Magnitude < 200 then
				light.Brightness = info.base * (0.86 + 0.14 * math.sin(t * 7 + info.phase))
			end
		end
	end

	for model, info in idleParts do
		if not model.Parent then
			idleParts[model] = nil
		elseif (info.pivot.Position - camPos).Magnitude < 220 then
			local trig = model:GetAttribute('TriggerAt')
			local since = if type(trig) == 'number' then t - trig else 999
			local partId = info.partId
			if partId == 'fan' or partId == 'clover' then
				local spinner = info.spinner
				if spinner and spinner.Parent then
					local speed = if partId == 'fan' then 2.5 else 1.1
					local accel = 0
					if since < 0.6 then
						accel = (0.6 - since) * 60
					end
					local angle = t * speed + accel
					if partId == 'fan' then
						spinner:PivotTo(info.spinnerPivot * CFrame.Angles(0, 0, angle))
					else
						spinner:PivotTo(info.spinnerPivot * CFrame.Angles(0, angle, 0))
					end
				end
			elseif partId == 'trampoline' and info.mat then
				local y = math.sin(t * 2 + info.phase) * 0.05
				if since < 0.5 then
					y = math.sin(since / 0.5 * math.pi) * 0.55
				end
				info.mat.part.CFrame = info.mat.cf * CFrame.new(0, y, 0)
			elseif partId == 'magnet' and info.pulse then
				local alpha = 0.88 + 0.12 * math.sin(t * 2)
				if since < 0.6 then
					alpha = math.max(0.15, since / 0.6)
				end
				info.pulse.Transparency = alpha
			elseif partId == 'spring' and info.top then
				local y = math.sin(t * 3 + info.phase) * 0.08
				if since < 0.5 then
					y = -math.sin(since / 0.5 * math.pi) * 0.7
				end
				info.top.part.CFrame = info.top.cf * CFrame.new(0, y, 0)
				for index, coil in info.coils do
					coil.part.CFrame = coil.cf * CFrame.new(0, y * (index / 5), 0)
				end
			elseif partId == 'rocket' then
				local y = math.sin(t * 1.5 + info.phase) * 0.08
				if since < 0.6 then
					y = math.sin(math.clamp(since / 0.6, 0, 1) * math.pi) * 2.2
				end
				if info.rocket and info.rocket.Parent then
					info.rocket:PivotTo(info.rocketPivot * CFrame.new(0, y, 0))
				end
				if info.flame then
					local burst = if since < 0.6 then 1.8 else 1 + 0.12 * math.sin(t * 14 + info.phase)
					info.flame.part.Size = info.flame.size * burst
					info.flame.part.Transparency = 0.25 + 0.1 * math.sin(t * 11)
				end
			elseif partId == 'gong' and info.disc then
				local angle = math.sin(t * 1.2 + info.phase) * 0.04
				if since < 0.7 then
					angle = math.sin(since * 30) * 0.25 * (1 - since / 0.7)
				end
				info.disc.part.CFrame = info.disc.cf * CFrame.Angles(0, 0, angle)
			elseif partId == 'pendulum' and info.swing then
				local angle = math.sin(t * 1.7 + info.phase) * 0.35
				if since < 0.7 then
					angle = math.sin(since * 14) * 0.7 * (1 - since / 1.4)
				end
				if info.swing.Parent then
					info.swing:PivotTo(info.swingPivot * CFrame.Angles(angle, 0, 0))
				end
			elseif partId == 'slingshot' then
				if info.band and info.pouch then
					local pull = if since < 0.4 then -1.2 * (since / 0.4) else 0
					info.band.part.CFrame = info.band.cf * CFrame.new(0, 0, pull)
					info.pouch.part.CFrame = info.pouch.cf * CFrame.new(0, 0, pull)
				end
			elseif partId == 'domino' and info.dominoes then
				for i, d in info.dominoes do
					local p = math.clamp((since - (i - 1) * 0.02) / 0.14, 0, 1)
					if since > 1.4 then
						p = 1 - math.clamp((since - 1.4) / 0.25, 0, 1)
					end
					d.part.CFrame = d.cf * CFrame.Angles(0, 0, math.rad(-70) * p)
				end
			elseif partId == 'tesla' and info.orb then
				local pulse = 1 + 0.09 * math.sin(t * 6 + info.phase)
				if since < 0.5 then
					pulse = 1 + 0.5 * (1 - since / 0.5)
				end
				info.orb.part.Size = info.orb.size * pulse
				info.orb.part.Transparency = 0.1 + 0.12 * math.abs(math.sin(t * 5 + info.phase))
			end
		end
	end

	local bases = Workspace:FindFirstChild('Bases')
	if bases then
		for _, base in bases:GetChildren() do
			local origin = base:FindFirstChild('Origin')
			if origin and origin:IsA('BasePart') and (origin.Position - camPos).Magnitude < 220 then
				local launcher = base:FindFirstChild('Launcher')
				if launcher then
					local core = launcher:FindFirstChild('Core')
					if core and core:IsA('BasePart') then
						local pulse = 1 + 0.07 * math.sin(t * 3 + origin.Position.X * 0.01)
						core.Size = Vector3.new(3.6, 3.6, 3.6) * pulse
					end
				end
			end
		end
	end

	updateCompanions(dt, t, camPos)

	if camera then
		local dust = ensureAmbient()
		dust.CFrame = camera.CFrame * CFrame.new(0, 1.5, -10)
	end
end

function WorldFx.start()
	CollectionService:GetInstanceAddedSignal('PenPet'):Connect(addPenPet)
	CollectionService:GetInstanceAddedSignal('ShowPet'):Connect(addShowPet)
	CollectionService:GetInstanceAddedSignal('WildPet'):Connect(addWildPet)
	CollectionService:GetInstanceAddedSignal('IdlePart'):Connect(addIdlePart)
	CollectionService:GetInstanceAddedSignal('BobPart'):Connect(addBob)
	CollectionService:GetInstanceAddedSignal('SpinPart'):Connect(addSpin)
	CollectionService:GetInstanceAddedSignal('FlickerLight'):Connect(addFlicker)
	for _, model in CollectionService:GetTagged('PenPet') do
		addPenPet(model)
	end
	for _, model in CollectionService:GetTagged('ShowPet') do
		addShowPet(model)
	end
	for _, model in CollectionService:GetTagged('WildPet') do
		addWildPet(model)
	end
	for _, model in CollectionService:GetTagged('IdlePart') do
		addIdlePart(model)
	end
	for _, inst in CollectionService:GetTagged('BobPart') do
		addBob(inst)
	end
	for _, inst in CollectionService:GetTagged('SpinPart') do
		addSpin(inst)
	end
	for _, inst in CollectionService:GetTagged('FlickerLight') do
		addFlicker(inst)
	end
	RunService.Heartbeat:Connect(update)
end

function WorldFx.sayCompanion(player: Player, text: string, color: Color3?)
	local entry = companions[player]
	local model = if entry then entry.model else nil
	if not model or not model.Parent then
		return
	end
	local anchor: BasePart? = nil
	if model.PrimaryPart then
		anchor = model.PrimaryPart
	else
		for _, d in model:GetDescendants() do
			if d:IsA('BasePart') then
				anchor = d
				break
			end
		end
	end
	if not anchor then
		return
	end
	local billboard = Instance.new('BillboardGui')
	billboard.Name = 'CompanionBubble'
	billboard.Size = UDim2.fromOffset(160, 46)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = anchor
	local bubble = Instance.new('TextLabel')
	bubble.BackgroundColor3 = Color3.fromRGB(255, 252, 240)
	bubble.BorderSizePixel = 0
	bubble.Size = UDim2.fromScale(1, 1)
	bubble.Text = text
	bubble.TextColor3 = color or Color3.fromRGB(60, 44, 90)
	bubble.TextWrapped = true
	bubble.TextScaled = true
	bubble.Font = Enum.Font.FredokaOne
	bubble.Parent = billboard
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = bubble
	local stroke = Instance.new('UIStroke')
	stroke.Color = color or Color3.fromRGB(255, 150, 210)
	stroke.Thickness = 2
	stroke.Parent = bubble
	task.delay(2.6, function()
		if billboard.Parent then
			billboard:Destroy()
		end
	end)
end

function WorldFx.abilityBurst(player: Player, color: Color3?)
	local character = player.Character
	local root = character and character:FindFirstChild('HumanoidRootPart')
	if not root or not root:IsA('BasePart') then
		return
	end
	local part = Instance.new('Part')
	part.Name = 'AbilityBurst'
	part.Size = Vector3.new(0.2, 0.2, 0.2)
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(root.Position + Vector3.new(0, 1.2, 0))
	part.Parent = Workspace
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.5, 1.0)
	emitter.Speed = NumberRange.new(8, 16)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -6, 0)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 0),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Color = ColorSequence.new(color or Color3.fromRGB(255, 170, 230))
	emitter.LightEmission = 1
	emitter.Parent = part
	emitter:Emit(36)
	task.delay(1.6, function()
		part:Destroy()
	end)
end

return WorldFx
