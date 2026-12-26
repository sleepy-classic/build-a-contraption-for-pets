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

	if mode == 'walk' or mode == 'run' then
		local speed = if mode == 'run' then 11.5 else 7.2
		local amp = if mode == 'run' then 0.9 else 0.52
		local cycle = math.sin(t * speed + ph)
		local lift = math.abs(math.sin(t * speed + ph))
		legFL = cycle * amp
		legBR = cycle * amp
		legFR = -cycle * amp
		legBL = -cycle * amp
		legML = -cycle * amp * 0.65
		legMR = cycle * amp * 0.65
		armL = -cycle * amp * 0.5
		armR = cycle * amp * 0.5
		bob = lift * (if mode == 'run' then 0.24 else 0.11)
		pitch = if mode == 'run' then 0.12 else 0.04
		roll = math.sin(t * speed * 0.5 + ph) * (if mode == 'run' then 0.07 else 0.035)
		headPitch = -pitch * 0.55 + math.sin(t * speed * 2 + ph) * 0.06
		headYaw = math.sin(t * speed * 0.5 + ph) * 0.08
		headRoll = -roll * 0.6
		tailYaw = math.sin(t * speed * 1.5 + ph) * 0.5
		tailPitch = if mode == 'run' then -0.22 else -0.06
		earL = math.sin(t * speed + ph) * 0.14
		earR = -earL
		wingFlap = if mode == 'run' then 0.55 else 0.16
	elseif mode == 'jump' then
		bob = 0
		pitch = -0.08
		headPitch = -0.16
		legFL = -0.95
		legFR = -0.95
		legBL = 0.85
		legBR = 0.85
		armL = -0.65
		armR = 0.65
		wingFlap = 0.95
		earL = -0.35
		earR = -0.35
		tailPitch = -0.45
		tailYaw = math.sin(t * 16 + ph) * 0.55
	elseif mode == 'land' then
		bob = -0.07
		roll = math.sin(t * 30 + ph) * 0.04
		headPitch = 0.2
		legFL = 0.24
		legFR = 0.24
		legBL = -0.22
		legBR = -0.22
		wingFlap = 0.16
		earL = 0.2
		earR = 0.2
		tailPitch = 0.22
		tailYaw = math.sin(t * 8 + ph) * 0.16
	elseif mode == 'sniff' then
		headPitch = 0.38
		headYaw = math.sin(t * 3 + ph) * 0.36
		bob = math.sin(t * 5 + ph) * 0.02
		tailYaw = math.sin(t * 7 + ph) * 0.4
		earL = math.sin(t * 11 + ph) * 0.08
		earR = -earL
	elseif mode == 'eat' then
		headPitch = 0.56 + math.sin(t * 9 + ph) * 0.15
		headYaw = math.sin(t * 4 + ph) * 0.09
		bob = math.sin(t * 9 + ph) * 0.035
		tailYaw = math.sin(t * 4 + ph) * 0.32
		earL = math.sin(t * 6 + ph) * 0.06
		earR = -earL
	elseif mode == 'sleep' then
		bob = math.sin(t * 0.9 + ph) * 0.07
		roll = 0.2
		headPitch = 0.45
		headRoll = 0.28
		eyesClosed = true
		tailYaw = math.sin(t * 0.6 + ph) * 0.15
		tailPitch = 0.15
		earL = 0.25
		earR = 0.25
		wingFlap = math.sin(t * 0.9 + ph) * 0.05
	elseif mode == 'celebrate' then
		local beat = math.sin(t * 7.5 + ph)
		bob = math.abs(beat) * 0.32
		roll = math.sin(t * 6 + ph) * 0.14
		yawSway = math.sin(t * 3.5 + ph) * 0.24
		pitch = -0.04 + beat * 0.05
		headPitch = -0.16 + math.sin(t * 10 + ph) * 0.12
		headYaw = math.sin(t * 5 + ph) * 0.3
		headRoll = math.sin(t * 8 + ph) * 0.09
		wingFlap = math.abs(math.sin(t * 12 + ph)) * 0.85
		legFL = math.sin(t * 10 + ph) * 0.42
		legFR = -legFL
		legBL = -legFL
		legBR = legFL
		armL = math.sin(t * 10 + ph) * 0.42
		armR = -armL
		tailYaw = math.sin(t * 11 + ph) * 0.72
		tailPitch = -0.25 + math.sin(t * 9 + ph) * 0.16
		earL = 0.3
		earR = 0.3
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
		bob = breath * 0.055 + hop * 0.16
		headYaw = math.sin(t * 0.72 + ph) * 0.26 + math.sin(t * 1.9 + ph * 1.3) * 0.06
		headPitch = math.sin(t * 1.2 + ph * 0.5) * 0.08 - hop * 0.12
		headRoll = math.sin(t * 0.6 + ph) * 0.07
		tailYaw = math.sin(t * 3.1 + ph) * 0.42 + math.sin(t * 1.3 + ph) * 0.18
		tailPitch = breath * 0.04 - hop * 0.18
		wingFlap = math.sin(t * 1.6 + ph) * 0.08 + hop * 0.5
		legFL = -hop * 0.25
		legFR = -hop * 0.25
		legBL = hop * 0.25
		legBR = hop * 0.25
		local twitchWindow = (t * 0.9 + ph * 1.3) % 4.8
		local twitch = if twitchWindow < 0.2 then math.sin(t * 42) * 0.22 else 0
		earL = twitch
		earR = -twitch
		local blinkPhase = (t * 0.83 + ph * 1.7) % 3.6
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
	local resizing = s ~= 1 or rig.scaled or stretchY ~= 1 or rig.stretch ~= 1
	rig.scaled = s ~= 1
	rig.stretch = stretchY
	for _, entry in rig.parts do
		local localCF = entry.localCF
		if resizing then
			localCF = CFrame.new(entry.localCF.Position * Vector3.new(s, s * stretchY, s)) * entry.localCF.Rotation
			entry.part.Size = Vector3.new(entry.baseSize.X * s, entry.baseSize.Y * s * stretchY, entry.baseSize.Z * s)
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
