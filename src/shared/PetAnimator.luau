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
	}
end

function PetAnimator.pose(rig: Rig, rootCF: CFrame, mode: string, t: number, scale: number?)
	local s = scale or 1
	local ph = rig.phase
	local bob = 0
	local pitch = 0
	local roll = 0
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
	local earL = 0
	local earR = 0
	local wingFlap = 0
	local eyesClosed = false

	if mode == 'walk' or mode == 'run' then
		local speed = if mode == 'run' then 11 else 7
		local amp = if mode == 'run' then 0.85 else 0.5
		local cycle = math.sin(t * speed + ph)
		legFL = cycle * amp
		legBR = cycle * amp
		legFR = -cycle * amp
		legBL = -cycle * amp
		legML = -cycle * amp * 0.6
		legMR = cycle * amp * 0.6
		armL = -cycle * amp * 0.4
		armR = cycle * amp * 0.4
		bob = math.abs(math.sin(t * speed + ph)) * (if mode == 'run' then 0.22 else 0.12)
		pitch = if mode == 'run' then 0.1 else 0.03
		headPitch = -pitch * 0.6 + math.sin(t * speed * 2 + ph) * 0.05
		tailYaw = math.sin(t * speed * 1.5 + ph) * 0.45
		earL = math.sin(t * speed + ph) * 0.12
		earR = -earL
		wingFlap = if mode == 'run' then 0.5 else 0.15
	elseif mode == 'eat' then
		headPitch = 0.5 + math.sin(t * 9 + ph) * 0.14
		bob = math.sin(t * 9 + ph) * 0.04
		tailYaw = math.sin(t * 4 + ph) * 0.3
	elseif mode == 'sleep' then
		bob = math.sin(t * 1.1 + ph) * 0.06
		roll = 0.18
		headPitch = 0.42
		headRoll = 0.25
		eyesClosed = true
		tailYaw = math.sin(t * 0.8 + ph) * 0.12
		earL = 0.2
		earR = -0.2
	elseif mode == 'celebrate' then
		bob = math.abs(math.sin(t * 7 + ph)) * 0.3
		roll = math.sin(t * 6 + ph) * 0.12
		headPitch = -0.15 + math.sin(t * 10 + ph) * 0.1
		headYaw = math.sin(t * 4 + ph) * 0.25
		wingFlap = math.abs(math.sin(t * 12 + ph)) * 0.7
		legFL = math.sin(t * 10 + ph) * 0.35
		legFR = -legFL
		legBL = -legFL
		legBR = legFL
		tailYaw = math.sin(t * 9 + ph) * 0.6
		earL = 0.25
		earR = 0.25
	elseif mode == 'scared' then
		roll = math.sin(t * 34 + ph) * 0.05
		headPitch = 0.1
		earL = 0.5
		earR = 0.5
		wingFlap = math.sin(t * 20 + ph) * 0.3
		tailYaw = math.sin(t * 24 + ph) * 0.2
	else
		bob = math.sin(t * 2.2 + ph) * 0.05
		headYaw = math.sin(t * 0.8 + ph) * 0.22
		headPitch = math.sin(t * 1.3 + ph * 0.5) * 0.08
		headRoll = math.sin(t * 0.6 + ph) * 0.06
		tailYaw = math.sin(t * 3 + ph) * 0.4
		local twitch = if math.sin(t * 0.7 + ph) > 0.86 then math.sin(t * 24) * 0.18 else 0
		earL = twitch
		earR = -twitch
		wingFlap = math.sin(t * 1.6 + ph) * 0.08
		if ((t + ph) % 3.6) < 0.12 then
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
		tail = Vector3.new(0, tailYaw, 0),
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

	local bodyCF = rootCF * CFrame.new(0, bob, 0) * CFrame.Angles(pitch, 0, roll)
	local resizing = s ~= 1 or rig.scaled
	rig.scaled = s ~= 1
	for _, entry in rig.parts do
		local localCF = entry.localCF
		if resizing then
			localCF = CFrame.new(localCF.Position * s) * localCF.Rotation
			entry.part.Size = entry.baseSize * s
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
