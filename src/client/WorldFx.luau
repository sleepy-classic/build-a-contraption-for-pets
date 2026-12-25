--!strict

local CollectionService = game:GetService('CollectionService')
local RunService = game:GetService('RunService')
local Workspace = game:GetService('Workspace')

local WorldFx = {}

local penPets: { [Instance]: any } = {}
local showPets: { [Instance]: any } = {}
local idleParts: { [Instance]: any } = {}

local function addPenPet(model: Instance)
	penPets[model] = { pivot = (model :: Model):GetPivot(), phase = model:GetAttribute('Phase') or math.random() * 6 }
end

local function addShowPet(model: Instance)
	showPets[model] = { pivot = (model :: Model):GetPivot(), phase = model:GetAttribute('Phase') or 0 }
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
	end
	idleParts[model] = info
end

local function update()
	local t = os.clock()
	local camera = Workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else Vector3.new(0, 500, 0)

	for model, info in penPets do
		if not model.Parent then
			penPets[model] = nil
		elseif (info.pivot.Position - camPos).Magnitude < 260 then
			local hop = math.abs(math.sin(t * 2.2 + info.phase)) * 0.45
			local sway = math.sin(t * 1.1 + info.phase) * 0.18
			(model :: Model):PivotTo(info.pivot * CFrame.new(0, hop, 0) * CFrame.Angles(0, sway, 0))
		end
	end

	for model, info in showPets do
		if not model.Parent then
			showPets[model] = nil
		elseif (info.pivot.Position - camPos).Magnitude < 260 then
			(model :: Model):PivotTo(info.pivot * CFrame.Angles(0, t * 0.7 + info.phase, 0))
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
end

function WorldFx.start()
	local added = CollectionService:GetInstanceAddedSignal('PenPet')
	added:Connect(addPenPet)
	local addedShow = CollectionService:GetInstanceAddedSignal('ShowPet')
	addedShow:Connect(addShowPet)
	local addedIdle = CollectionService:GetInstanceAddedSignal('IdlePart')
	addedIdle:Connect(addIdlePart)
	for _, model in CollectionService:GetTagged('PenPet') do
		addPenPet(model)
	end
	for _, model in CollectionService:GetTagged('ShowPet') do
		addShowPet(model)
	end
	for _, model in CollectionService:GetTagged('IdlePart') do
		addIdlePart(model)
	end
	RunService.Heartbeat:Connect(update)
end

return WorldFx
