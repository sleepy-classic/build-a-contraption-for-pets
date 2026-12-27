--!strict

local PetAnimator = {}

export type PartEntry = {
	part: BasePart,
	localCF: CFrame,
	joint: string,
	baseSize: Vector3,
	eye: boolean,
}

export type Rig = {
	model: Model,
	root: BasePart,
	parts: { PartEntry },
	pivots: { [string]: Vector3 },
	phase: number,
	scaled: boolean,
	stretch: number,
}

local function pivotTF(pivot: Vector3, angles: Vector3): CFrame
	return CFrame.new(pivot) * CFrame.Angles(angles.X, angles.Y, angles.Z) * CFrame.new(-pivot)
end

function PetAnimator.attach(model: Model): Rig?
	local root = model.PrimaryPart
	if not root then
		return nil
	end
	local rootCF = root.CFrame
	local parts: { PartEntry } = {}
	local pivots: { [string]: Vector3 } = {}
	for _, desc in model:GetDescendants() do
		if desc:IsA('BasePart') and desc ~= root then
			local jointAttr = desc:GetAttribute('Joint')
			local pivotAttr = desc:GetAttribute('Pivot')
			local joint = if type(jointAttr) == 'string' then jointAttr else 'body'
			local pivot = if typeof(pivotAttr) == 'Vector3' then (pivotAttr :: Vector3) else Vector3.zero
			if pivots[joint] == nil then
				pivots[joint] = pivot
			end
			table.insert(parts, {
				part = desc,
				localCF = rootCF:ToObjectSpace(desc.CFrame),
				joint = joint,
				baseSize = desc.Size,
				eye = desc.Name == 'Eye',
			})
		end
	end
	local phaseAttr = model:GetAttribute('Phase')
	return {
		model = model,
		root = root,
		parts = parts,
		pivots = pivots,
		phase = if type(phaseAttr) == 'number' then phaseAttr * 1.7 else 0,
		scaled = false,
		stretch = 1,
	}
end

function PetAnimator.pose(rig: Rig, rootCF: CFrame, mode: string, t: number, scale: number?, stretch: number?)
	local s = scale or 1
	local stretchY = stretch or 1
	local ph = rig.phase
	local bob = 0
	local pitch = 0
	local roll = 0
	local yawSway = 0
	local headPitch = 0
	local headYaw = 0
	local headRoll = 0
	local legFL = 0
	local legFR = 0
	local legBL = 0
	local legBR = 0
	local legML = 0
	local legMR = 0
	local armL = 0
	local armR = 0
	local tailYaw = 0
	local tailPitch = 0
	local earL = 0
	local earR = 0
	local wingFlap = 0
	local eyesClosed = false
	local squashY = 1

	local blinkPhase = (t * 0.83 + ph * 1.7) % 3.4
	if blinkPhase < 0.09 or (blinkPhase > 0.15 and blinkPhase < 0.22) then
		eyesClosed = true
	end

	if mode == 'walk' or mode == 'run' then
		local speed = if mode == 'run' then 12.5 else 7.6
		local amp = if mode == 'run' then 1.05 else 0.62
		local cycle = math.sin(t * speed + ph)
		local lift = math.abs(math.sin(t * speed + ph))
		legFL = cycle * amp
		legBR = cycle * amp
		legFR = -cycle * amp
		legBL = -cycle * amp
		legML = -cycle * amp * 0.7
		legMR = cycle * amp * 0.7
		armL = -cycle * amp * 0.55
		armR = cycle * amp * 0.55
		bob = lift * (if mode == 'run' then 0.3 else 0.14)
		pitch = if mode == 'run' then 0.16 else 0.05
		roll = math.sin(t * speed * 0.5 + ph) * (if mode == 'run' then 0.1 else 0.05)
		headPitch = -pitch * 0.6 + math.sin(t * speed * 2 + ph) * 0.09
		headYaw = math.sin(t * speed * 0.5 + ph) * 0.12
		headRoll = -roll * 0.7
		tailYaw = math.sin(t * speed * 1.7 + ph) * 0.62
		tailPitch = if mode == 'run' then -0.3 else -0.08
		earL = math.sin(t * speed + ph) * 0.2
		earR = -earL
		wingFlap = if mode == 'run' then 0.7 else 0.2
		squashY = 1 + lift * (if mode == 'run' then 0.05 else 0.025)
	elseif mode == 'jump' then
		bob = 0
		pitch = -0.1
		headPitch = -0.2
		legFL = -1.1
		legFR = -1.1
		legBL = 1.0
		legBR = 1.0
		armL = -0.8
		armR = 0.8
		wingFlap = 1.05
		earL = -0.45
		earR = -0.45
		tailPitch = -0.55
		tailYaw = math.sin(t * 16 + ph) * 0.65
		squashY = 1.14
	elseif mode == 'land' then
		bob = -0.09
		roll = math.sin(t * 30 + ph) * 0.05
		headPitch = 0.26
		legFL = 0.3
		legFR = 0.3
		legBL = -0.28
		legBR = -0.28
		wingFlap = 0.16
		earL = 0.26
		earR = 0.26
		tailPitch = 0.26
		tailYaw = math.sin(t * 8 + ph) * 0.2
		squashY = 0.84
	elseif mode == 'sniff' then
		headPitch = 0.45
		headYaw = math.sin(t * 3.4 + ph) * 0.4
		bob = math.sin(t * 6 + ph) * 0.03
		pitch = 0.08
		tailYaw = math.sin(t * 8 + ph) * 0.5
		earL = math.sin(t * 11 + ph) * 0.12
		earR = -earL
		squashY = 1.03
	elseif mode == 'eat' then
		local chew = math.sin(t * 9 + ph)
		headPitch = 0.62 + chew * 0.18
		headYaw = math.sin(t * 4 + ph) * 0.1
		bob = chew * 0.045
		tailYaw = math.sin(t * 5 + ph) * 0.42
		earL = math.sin(t * 7 + ph) * 0.08
		earR = -earL
		squashY = 1 + chew * 0.03
	elseif mode == 'sleep' then
		bob = math.sin(t * 0.9 + ph) * 0.07
		roll = 0.22
		headPitch = 0.5
		headRoll = 0.3
		eyesClosed = true
		tailYaw = math.sin(t * 0.6 + ph) * 0.15
		tailPitch = 0.2
		earL = 0.3
		earR = 0.3
		wingFlap = math.sin(t * 0.9 + ph) * 0.05
		squashY = 1 + math.sin(t * 0.9 + ph) * 0.03
		armL = 0.2
		armR = -0.2
	elseif mode == 'celebrate' then
		local beat = math.sin(t * 7.5 + ph)
		bob = math.abs(beat) * 0.4
		roll = math.sin(t * 6 + ph) * 0.18
		yawSway = math.sin(t * 3.5 + ph) * 0.3
		pitch = -0.06 + beat * 0.06
		headPitch = -0.2 + math.sin(t * 10 + ph) * 0.14
		headYaw = math.sin(t * 5 + ph) * 0.36
		headRoll = math.sin(t * 8 + ph) * 0.12
		wingFlap = math.abs(math.sin(t * 12 + ph)) * 1.05
		legFL = math.sin(t * 10 + ph) * 0.55
		legFR = -legFL
		legBL = -legFL
		legBR = legFL
		armL = 0.6 + math.sin(t * 10 + ph) * 0.5
		armR = -0.6 - math.sin(t * 10 + ph) * 0.5
		tailYaw = math.sin(t * 12 + ph) * 0.85
		tailPitch = -0.3 + math.sin(t * 9 + ph) * 0.2
		earL = 0.35
		earR = 0.35
		squashY = 1 + math.abs(beat) * 0.1
	elseif mode == 'dance' then
		local beat = t * 8.6 + ph
		local sway = math.sin(beat * 0.5)
		bob = math.abs(math.sin(beat)) * 0.22
		yawSway = sway * 0.5
		roll = math.sin(beat) * 0.22
		pitch = math.sin(beat * 0.5) * 0.08
		headPitch = math.sin(beat) * 0.2
		headYaw = -sway * 0.45
		headRoll = math.sin(beat * 0.5) * 0.18
		legFL = math.max(0, math.sin(beat)) * 0.75
		legFR = math.max(0, -math.sin(beat)) * 0.75
		legBL = math.max(0, -math.sin(beat)) * 0.45
		legBR = math.max(0, math.sin(beat)) * 0.45
		armL = 0.7 + math.sin(beat) * 0.55
		armR = 0.7 - math.sin(beat) * 0.55
		wingFlap = math.abs(math.sin(beat)) * 0.8
		tailYaw = math.sin(beat * 1.5) * 0.9
		tailPitch = -0.2 + math.sin(beat) * 0.25
		earL = 0.25 + math.sin(beat) * 0.2
		earR = 0.25 - math.sin(beat) * 0.2
		squashY = 1 + math.abs(math.sin(beat)) * 0.07
	elseif mode == 'spin' then
		local beat = t * 6 + ph
		yawSway = (t * 7.5 + ph) % (math.pi * 2)
		bob = math.abs(math.sin(beat)) * 0.35
		pitch = -0.08
		headPitch = -0.12
		legFL = -0.35
		legFR = -0.35
		legBL = 0.35
		legBR = 0.35
		armL = 0.45
		armR = 0.45
		wingFlap = 0.85
		tailYaw = math.sin(beat * 2) * 0.8
		tailPitch = -0.35
		earL = -0.25
		earR = -0.25
		squashY = 1 + math.abs(math.sin(beat)) * 0.06
	elseif mode == 'backflip' then
		local beat = t * 5 + ph
		local flip = (beat % (math.pi * 2))
		pitch = -flip
		bob = math.abs(math.sin(beat * 0.5)) * 0.55
		headPitch = 0.15
		legFL = -0.9
		legFR = -0.9
		legBL = 0.8
		legBR = 0.8
		armL = 0.5
		armR = 0.5
		wingFlap = 0.9
		tailPitch = -0.5
		tailYaw = math.sin(beat * 2) * 0.5
		earL = -0.4
		earR = -0.4
		squashY = 1.06
	elseif mode == 'wave' then
		local wa = t * 10 + ph
		armL = 0.95 + math.sin(wa) * 0.5
		armR = 0.35
		roll = math.sin(wa * 0.5) * 0.1
		yawSway = math.sin(t * 1.4 + ph) * 0.16
		bob = math.abs(math.sin(wa * 0.5)) * 0.08
		headRoll = 0.16
		headYaw = math.sin(t * 2 + ph) * 0.16
		legFL = math.sin(wa * 0.5) * 0.22
		legFR = -legFL
		tailYaw = math.sin(t * 6 + ph) * 0.62
		earL = math.sin(wa) * 0.16
		earR = -earL
		squashY = 1 + math.abs(math.sin(wa * 0.5)) * 0.03
	elseif mode == 'scared' then
		roll = math.sin(t * 38 + ph) * 0.055
		pitch = 0.05
		headPitch = 0.14
		headYaw = math.sin(t * 2.2 + ph) * 0.15
		earL = 0.55
		earR = 0.55
		wingFlap = math.sin(t * 22 + ph) * 0.32
		tailYaw = math.sin(t * 26 + ph) * 0.22
		tailPitch = 0.3
		legFL = math.sin(t * 34 + ph) * 0.05
		legFR = -legFL
	else
		local breath = math.sin(t * 2.1 + ph)
		local hopWave = math.max(0, math.sin(t * 0.55 + ph))
		local hop = hopWave ^ 18
		bob = breath * 0.07 + hop * 0.2
		headYaw = math.sin(t * 0.72 + ph) * 0.32 + math.sin(t * 1.9 + ph * 1.3) * 0.08
		headPitch = math.sin(t * 1.2 + ph * 0.5) * 0.1 - hop * 0.15
		headRoll = math.sin(t * 0.6 + ph) * 0.09
		tailYaw = math.sin(t * 3.4 + ph) * 0.52 + math.sin(t * 1.3 + ph) * 0.2
		tailPitch = breath * 0.05 - hop * 0.22
		wingFlap = math.sin(t * 1.6 + ph) * 0.1 + hop * 0.6
		legFL = -hop * 0.3
		legFR = -hop * 0.3
		legBL = hop * 0.3
		legBR = hop * 0.3
		armL = breath * 0.05
		armR = -breath * 0.05
		squashY = 1 + breath * 0.02 + hop * 0.08
		local twitchWindow = (t * 0.9 + ph * 1.3) % 4.2
		local twitch = if twitchWindow < 0.22 then math.sin(t * 42) * 0.26 else 0
		earL = twitch
		earR = -twitch
		local blinkPhase = (t * 0.83 + ph * 1.7) % 3.4
		if blinkPhase < 0.1 or (blinkPhase > 0.16 and blinkPhase < 0.24) then
			eyesClosed = true
		end
	end

	local angles: { [string]: Vector3 } = {
		head = Vector3.new(headPitch, headYaw, headRoll),
		legFL = Vector3.new(legFL, 0, 0),
		legFR = Vector3.new(legFR, 0, 0),
		legBL = Vector3.new(legBL, 0, 0),
		legBR = Vector3.new(legBR, 0, 0),
		legML = Vector3.new(legML, 0, 0),
		legMR = Vector3.new(legMR, 0, 0),
		armL = Vector3.new(armL, 0, 0),
		armR = Vector3.new(armR, 0, 0),
		tail = Vector3.new(tailPitch, tailYaw, 0),
		earL = Vector3.new(earL, 0, -math.abs(earL) * 0.3),
		earR = Vector3.new(earR, 0, math.abs(earR) * 0.3),
		wingL = Vector3.new(0, 0, -wingFlap),
		wingR = Vector3.new(0, 0, wingFlap),
	}

	local transforms: { [string]: CFrame } = {}
	for joint, ang in angles do
		local pivot = rig.pivots[joint]
		if pivot and (ang.X ~= 0 or ang.Y ~= 0 or ang.Z ~= 0) then
			transforms[joint] = pivotTF(pivot * s, ang)
		end
	end

	local bodyCF = rootCF * CFrame.new(0, bob, 0) * CFrame.Angles(pitch, yawSway, roll)
	local finalStretch = stretchY * squashY
	local resizing = s ~= 1 or rig.scaled or finalStretch ~= 1 or rig.stretch ~= 1
	rig.scaled = s ~= 1
	rig.stretch = finalStretch
	for _, entry in rig.parts do
		local localCF = entry.localCF
		if resizing then
			localCF = CFrame.new(entry.localCF.Position * Vector3.new(s, s * finalStretch, s)) * entry.localCF.Rotation
			entry.part.Size = Vector3.new(entry.baseSize.X * s, entry.baseSize.Y * s * finalStretch, entry.baseSize.Z * s)
		end
		local jointCF = transforms[entry.joint]
		if jointCF then
			entry.part.CFrame = bodyCF * jointCF * localCF
		else
			entry.part.CFrame = bodyCF * localCF
		end
		if entry.eye then
			entry.part.Transparency = if eyesClosed then 1 else 0
		end
	end
end

return PetAnimator
