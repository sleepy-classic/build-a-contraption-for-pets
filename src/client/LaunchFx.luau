--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')
local TweenService = game:GetService('TweenService')
local RunService = game:GetService('RunService')
local Workspace = game:GetService('Workspace')
local Players = game:GetService('Players')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local WorldCfg = require(Config:WaitForChild('World'))
local PartsCfg = require(Config:WaitForChild('Parts'))
local Rarities = require(Config:WaitForChild('Rarities'))
local Mutations = require(Config:WaitForChild('Mutations'))
local Theme = require(Config:WaitForChild('Theme'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras
local Format = require(Shared:WaitForChild('Format'))
local PetFactory = require(Shared:WaitForChild('PetFactory'))

local Client = require(script.Parent.Client)
local Ui = require(script.Parent.Ui)

local LaunchFx = {}

local queue: { any } = {}
local running = false
local remoteBusy: { [number]: boolean } = {}
local revealGui: ScreenGui? = nil
local revealCard: any = nil
local revealRarity: any = nil
local revealName: any = nil
local revealStatus: any = nil
local revealScale: any = nil
local revealStroke: any = nil
local choicesFrame: any = nil
local placeButton: any = nil
local sellButton: any = nil
local cardActive: any = nil
local cardQueue: { any } = {}
local cardToken = 0
local submitChoice: (string) -> ()
local displayCard: (any) -> ()

local PAD_TIME = 0.085
local Remotes: any = ReplicatedStorage:WaitForChild('Remotes')

local function getRevealGui(): ScreenGui
	if not revealGui or not revealGui.Parent then
		local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
		local g = Instance.new('ScreenGui')
		g.Name = 'ContraptionReveal'
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 26
		g.Parent = playerGui
		revealGui = g
		local card = Ui.new('Frame', {
			Name = 'RevealCard',
			Size = UDim2.fromOffset(360, 146),
			Position = UDim2.new(0.5, 0, 0.3, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Theme.bg,
			BackgroundTransparency = 0.06,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 2,
			Parent = g,
		})
		Ui.corner(card, 22)
		revealStroke = Ui.stroke(card, Theme.gold, 0.3, 2.5)
		Ui.gradient(card, Theme.bg, Color3.fromRGB(28, 36, 74), 115)
		revealScale = Instance.new('UIScale')
		revealScale.Parent = card
		revealRarity = Ui.label(card, { text = '', size = UDim2.new(1, -24, 0, 18), position = UDim2.fromOffset(12, 8), textSize = 15, font = Theme.fontDisplay, color = Theme.gold, alignX = Enum.TextXAlignment.Center })
		revealName = Ui.label(card, { text = '', size = UDim2.new(1, -24, 0, 42), position = UDim2.fromOffset(12, 24), textSize = 32, font = Theme.fontDisplay, color = Theme.white, alignX = Enum.TextXAlignment.Center })
		revealStatus = Ui.label(card, { text = '', size = UDim2.new(1, -24, 0, 20), position = UDim2.fromOffset(12, 70), textSize = 13, font = Theme.fontBold, color = Theme.white, alignX = Enum.TextXAlignment.Center })
		choicesFrame = Ui.new('Frame', { Name = 'Choices', Size = UDim2.new(1, -24, 0, 42), Position = UDim2.fromOffset(12, 94), BackgroundTransparency = 1, Visible = false, Parent = card })
		placeButton = Ui.button(choicesFrame, {
			name = 'Place',
			text = 'Place in pen',
			size = UDim2.new(0.5, -5, 1, 0),
			position = UDim2.fromOffset(0, 0),
			color = Theme.green,
			textSize = 15,
			font = Theme.fontDisplay,
			corner = 13,
			z = 5,
			onClick = function()
				submitChoice('place')
			end,
		})
		sellButton = Ui.button(choicesFrame, {
			name = 'Sell',
			text = 'Sell',
			size = UDim2.new(0.5, -5, 1, 0),
			position = UDim2.new(1, 5, 0, 0),
			anchor = Vector2.new(1, 0),
			color = Theme.gold,
			textColor = Theme.onAccent,
			textSize = 15,
			font = Theme.fontDisplay,
			corner = 13,
			z = 5,
			onClick = function()
				submitChoice('sell')
			end,
		})
		revealCard = card
	end
	return revealGui :: ScreenGui
end

local function closeCard()
	local token = cardToken + 1
	cardToken = token
	cardActive = nil
	if not revealCard then
		return
	end
	if Client.reducedMotion() then
		revealCard.Visible = false
	else
		TweenService:Create(revealScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.85 }):Play()
		task.delay(0.18, function()
			if cardToken == token and revealCard and cardActive == nil then
				revealCard.Visible = false
				revealScale.Scale = 1
			end
		end)
	end
	if #cardQueue > 0 then
		task.delay(0.1, function()
			if cardActive == nil and #cardQueue > 0 then
				displayCard(table.remove(cardQueue, 1))
			end
		end)
	end
end

submitChoice = function(action: string)
	local desc = cardActive
	if not desc or desc.submitted then
		return
	end
	local payload = desc.payload
	if type(payload.pendingId) ~= 'number' then
		return
	end
	desc.submitted = action
	Ui.setButtonEnabled(placeButton, false)
	Ui.setButtonEnabled(sellButton, false)
	if revealStatus then
		revealStatus.Text = if action == 'sell' then 'Selling...' else 'Placing in pen...'
		revealStatus.TextColor3 = Theme.white
	end
	Remotes.HatchChoice:FireServer(payload.pendingId, desc.index, action)
end

displayCard = function(desc: any)
	local g = getRevealGui()
	if not revealCard or not revealRarity or not revealName or not revealStatus or not revealScale or not revealStroke then
		return
	end
	cardToken += 1
	cardActive = desc
	local payload = desc.payload
	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local mutationDef = payload.mutation and Mutations.defs[payload.mutation] or nil
	local title = string.upper(payload.rarity or '')
	if payload.crit then
		title = 'CRIT! ' .. title
	end
	if mutationDef then
		title ..= ' - ' .. string.upper(payload.mutation)
	end
	if desc.bonus then
		title = 'BONUS - ' .. title
	end
	revealRarity.Text = title
	revealRarity.TextColor3 = rarityDef.glow
	revealStroke.Color = rarityDef.color
	revealName.Text = payload.petName or payload.petId or '???'
	revealName.TextColor3 = Theme.white
	local hasChoice = type(payload.pendingId) == 'number' and type(payload.sellValue) == 'number'
	local cardW = math.clamp(g.AbsoluteSize.X - 32, 250, 430)
	if hasChoice then
		revealCard.Size = UDim2.fromOffset(cardW, 146)
		choicesFrame.Visible = true
		Ui.setButtonEnabled(placeButton, true)
		Ui.setButtonEnabled(sellButton, true)
		placeButton.Text = 'Place in pen'
		sellButton.Text = 'Sell +' .. Format.num(payload.sellValue)
		local traitDef = if payload.trait then ExtrasAny.traits.defs[payload.trait] else nil
		local notes: { string } = {}
		if mutationDef then
			table.insert(notes, mutationDef.name .. ' mutation')
		end
		if traitDef then
			table.insert(notes, 'Trait: ' .. traitDef.name)
		end
		revealStatus.Text = if #notes > 0 then table.concat(notes, '  -  ') .. '  |  keep or sell?' else 'Keep it or sell it?'
		revealStatus.TextColor3 = Theme.white
	else
		revealCard.Size = UDim2.fromOffset(cardW, 104)
		choicesFrame.Visible = false
		local statusText = ''
		local statusColor = Theme.gold
		if payload.status == 'new' then
			statusText = 'NEW PET!'
			statusColor = Theme.green
		elseif payload.status == 'dup' then
			statusText = 'x' .. tostring(payload.count or 1) .. ' in your collection'
		elseif payload.status == 'sold' then
			statusText = 'Sold for +' .. Format.num(payload.coins or 0) .. ' coins'
		end
		revealStatus.Text = statusText
		revealStatus.TextColor3 = statusColor
	end
	revealCard.Visible = true
	local reduced = Client.reducedMotion()
	if reduced then
		revealScale.Scale = 1
	else
		revealScale.Scale = 0.7
		TweenService:Create(revealScale, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
	if hasChoice then
		task.delay(36, function()
			if cardActive == desc and not desc.submitted then
				desc.submitted = 'place'
				Ui.setButtonEnabled(placeButton, false)
				Ui.setButtonEnabled(sellButton, false)
				Remotes.HatchChoice:FireServer(payload.pendingId, desc.index, 'place')
			end
		end)
	else
		task.delay(1.45, function()
			if cardActive == desc then
				closeCard()
			end
		end)
	end
end

local function enqueueCard(payload: any, bonus: boolean, index: number)
	local desc = { payload = payload, bonus = bonus, index = index, submitted = nil :: string? }
	if cardActive then
		table.insert(cardQueue, desc)
	else
		displayCard(desc)
	end
end

function LaunchFx.onHatchResult(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	local desc = cardActive
	if not desc or desc.payload.pendingId ~= payload.pendingId or desc.index ~= payload.index then
		return
	end
	if revealStatus then
		local status = payload.status
		local coins = payload.coins or 0
		if status == 'sold' and payload.choice == 'sell' then
			revealStatus.Text = 'Sold for +' .. Format.num(coins) .. ' coins'
			revealStatus.TextColor3 = Theme.gold
		elseif status == 'sold' then
			revealStatus.Text = 'Pen full - sold for +' .. Format.num(coins) .. ' coins'
			revealStatus.TextColor3 = Theme.gold
		elseif status == 'dup' then
			revealStatus.Text = 'Added to your pen (x' .. tostring(payload.count or 1) .. ')'
			revealStatus.TextColor3 = Theme.green
		else
			revealStatus.Text = 'Placed in your pen!'
			revealStatus.TextColor3 = Theme.green
		end
	end
	Ui.setButtonEnabled(placeButton, false)
	Ui.setButtonEnabled(sellButton, false)
	local active = desc
	task.delay(1.2, function()
		if cardActive == active then
			closeCard()
		end
	end)
end

local function beginCamera(fov: number): any?
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local state: any = {
		camera = camera,
		prevType = camera.CameraType,
		prevFov = camera.FieldOfView,
		targetCF = camera.CFrame,
		targetFov = fov,
		shake = 0,
		conn = nil :: RBXScriptConnection?,
	}
	camera.CameraType = Enum.CameraType.Scriptable
	state.conn = RunService.RenderStepped:Connect(function(dt: number)
		local alpha = math.min(1, dt * 4.5)
		local cf = camera.CFrame:Lerp(state.targetCF, alpha)
		if state.shake > 0 then
			state.shake = math.max(0, state.shake - dt * 2.4)
			local a = state.shake * 0.3
			local t = os.clock()
			cf = cf * CFrame.new(math.sin(t * 72) * a, math.cos(t * 59) * a, 0) * CFrame.Angles(0, 0, math.sin(t * 51) * a * 0.02)
		end
		camera.CFrame = cf
		camera.FieldOfView += (state.targetFov - camera.FieldOfView) * alpha
	end)
	return state
end

local function aimCamera(state: any, cf: CFrame, fov: number?)
	if state then
		state.targetCF = cf
		if fov then
			state.targetFov = fov
		end
	end
end

local function endCamera(state: any)
	if not state then
		return
	end
	if state.conn then
		state.conn:Disconnect()
		state.conn = nil
	end
	local camera = state.camera
	if camera then
		camera.CameraType = state.prevType
		camera.FieldOfView = state.prevFov
	end
end

local function wideShot(origin: Vector3, sway: number): CFrame
	return CFrame.lookAt(origin + Vector3.new(-2 + sway, 30, 48), origin + Vector3.new(0, 6, 0))
end

local function catcherShot(origin: Vector3): CFrame
	return CFrame.lookAt(origin + Vector3.new(45, 16, 25), origin + Vector3.new(33, 10.5, 2))
end

local function newPart(shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material, cf: CFrame): Part
	local p = Instance.new('Part')
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	return p
end

local function ringPuff(pos: Vector3, color: Color3, lowFx: boolean)
	if lowFx then
		return
	end
	local ring = newPart(Enum.PartType.Cylinder, Vector3.new(0.16, 1.4, 1.4), color, Enum.Material.Neon, CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)))
	ring.Transparency = 0.1
	ring.Parent = Workspace
	TweenService:Create(ring, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(0.08, 5.4, 5.4), Transparency = 1 }):Play()
	task.delay(0.34, function()
		ring:Destroy()
	end)
end

local function burstFlash(pos: Vector3, color: Color3, size: number, duration: number)
	local flash = newPart(Enum.PartType.Ball, Vector3.new(1, 1, 1), color, Enum.Material.Neon, CFrame.new(pos))
	flash.Transparency = 0.15
	flash.Parent = Workspace
	TweenService:Create(flash, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(size, size, size), Transparency = 1 }):Play()
	task.delay(duration + 0.05, function()
		flash:Destroy()
	end)
end

local function lightPillar(origin: Vector3, color: Color3, height: number, duration: number)
	local part = newPart(Enum.PartType.Cylinder, Vector3.new(height, 5, 5), color, Enum.Material.Neon, CFrame.new(origin + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)))
	part.Transparency = 0.2
	part.Parent = Workspace
	TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	task.delay(duration + 0.15, function()
		part:Destroy()
	end)
end

local function edgeGlow(color: Color3, duration: number)
	if Client.reducedMotion() then
		return
	end
	local g = getRevealGui()
	local frame = Instance.new('Frame')
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0.72
	frame.BorderSizePixel = 0
	frame.ZIndex = 1
	frame.Active = false
	frame.Parent = g
	TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	task.delay(duration + 0.1, function()
		frame:Destroy()
	end)
end

local function makeOrb(pos: Vector3, color: Color3, lowFx: boolean): Part
	local orb = newPart(Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2), color, Enum.Material.Neon, CFrame.new(pos))
	orb.Name = 'LaunchOrb'
	orb.Parent = Workspace
	local light = Instance.new('PointLight')
	light.Color = color
	light.Brightness = 2.2
	light.Range = 12
	light.Parent = orb
	if not lowFx then
		local top = Instance.new('Attachment')
		top.Name = 'TrailTop'
		top.Position = Vector3.new(0, 0.32, 0)
		top.Parent = orb
		local bottom = Instance.new('Attachment')
		bottom.Name = 'TrailBottom'
		bottom.Position = Vector3.new(0, -0.32, 0)
		bottom.Parent = orb
		local trail = Instance.new('Trail')
		trail.Attachment0 = top
		trail.Attachment1 = bottom
		trail.Lifetime = 0.24
		trail.MinLength = 0
		trail.FaceCamera = true
		trail.LightEmission = 1
		trail.Color = ColorSequence.new(color, color:Lerp(Color3.fromRGB(255, 255, 255), 0.5))
		trail.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.05),
			NumberSequenceKeypoint.new(1, 1),
		})
		trail.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(1, 0),
		})
		trail.Parent = orb
		local emitter = Instance.new('ParticleEmitter')
		emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
		emitter.Rate = 26
		emitter.Lifetime = NumberRange.new(0.2, 0.45)
		emitter.Speed = NumberRange.new(0.6, 1.6)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Size = NumberSequence.new(0.3)
		emitter.Color = ColorSequence.new(color)
		emitter.Parent = orb
	end
	return orb
end

local function flyOrb(orb: BasePart, toCF: CFrame, duration: number, arc: number)
	local from = orb.CFrame.Position
	local target = toCF.Position
	local start = os.clock()
	while true do
		local t = math.clamp((os.clock() - start) / duration, 0, 1)
		local pos = from:Lerp(target, t) + Vector3.new(0, math.sin(t * math.pi) * arc, 0)
		orb.CFrame = CFrame.new(pos)
		if t >= 1 then
			break
		end
		task.wait()
	end
end

local function buildRig(pet: Model): any
	local root = pet.PrimaryPart
	if not root then
		return nil
	end
	local pivot = pet:GetPivot()
	local entries = {}
	for _, desc in pet:GetDescendants() do
		if desc:IsA('BasePart') then
			local cf = pivot:ToObjectSpace(desc.CFrame)
			table.insert(entries, { part = desc, size = desc.Size, position = cf.Position, rotation = cf.Rotation })
		end
	end
	return { pet = pet, entries = entries }
end

local function poseRig(rig: any, pivot: CFrame, scale: number)
	for _, entry in rig.entries do
		entry.part.Size = entry.size * scale
		entry.part.CFrame = pivot * CFrame.new(entry.position * scale) * entry.rotation
	end
end

local function easeOutBack(t: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	local x = t - 1
	return 1 + c3 * x * x * x + c1 * x * x
end

local function addAura(pet: Model, color: Color3, lowFx: boolean)
	local head = pet:FindFirstChild('Head')
	if not head or not head:IsA('BasePart') then
		return
	end
	local light = Instance.new('PointLight')
	light.Color = color
	light.Brightness = 2.4
	light.Range = 12
	light.Parent = head
	if lowFx then
		return
	end
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Rate = 22
	emitter.Lifetime = NumberRange.new(0.4, 0.9)
	emitter.Speed = NumberRange.new(1, 2.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.4)
	emitter.Color = ColorSequence.new(color)
	emitter.Parent = head
end

local function poseCapsule(outer: Part, core: Part, pivot: CFrame, scale: number, wobble: Vector3?, yaw: number?)
	local cf = pivot
	if yaw then
		cf = cf * CFrame.Angles(0, yaw, 0)
	end
	if wobble then
		cf = cf * CFrame.new(wobble)
	end
	outer.Size = Vector3.new(3.2, 3.2, 3.2) * scale
	outer.CFrame = cf
	core.Size = Vector3.new(1.5, 1.5, 1.5) * scale
	core.CFrame = cf
end

local function makeCapsule(pos: Vector3, color: Color3, glow: Color3): (Model, Part, Part)
	local model = Instance.new('Model')
	model.Name = 'Capsule'
	local outer = newPart(Enum.PartType.Ball, Vector3.new(3.2, 3.2, 3.2), color, Enum.Material.Glass, CFrame.new(pos))
	outer.Transparency = 0.25
	outer.Parent = model
	local core = newPart(Enum.PartType.Ball, Vector3.new(1.5, 1.5, 1.5), glow, Enum.Material.Neon, CFrame.new(pos))
	core.Parent = model
	local light = Instance.new('PointLight')
	light.Color = glow
	light.Brightness = 2.5
	light.Range = 14
	light.Parent = core
	model.PrimaryPart = outer
	model.Parent = Workspace
	return model, outer, core
end

local function spawnShards(pos: Vector3, color: Color3, count: number, lowFx: boolean)
	if lowFx then
		return
	end
	for i = 1, count do
		local angle = (i / count) * math.pi * 2
		local dir = Vector3.new(math.cos(angle), 0.5 + math.random() * 0.5, math.sin(angle)) * (5 + math.random() * 3)
		local shard = newPart(Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), color, Enum.Material.Neon, CFrame.new(pos))
		shard.Parent = Workspace
		TweenService:Create(shard, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(pos + dir), Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }):Play()
		task.delay(0.5, function()
			shard:Destroy()
		end)
	end
end

local function spawnSparks(pos: Vector3, color: Color3, count: number, lowFx: boolean)
	if lowFx then
		return
	end
	local host = newPart(Enum.PartType.Ball, Vector3.new(0.2, 0.2, 0.2), color, Enum.Material.Neon, CFrame.new(pos))
	host.Transparency = 1
	host.Parent = Workspace
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new(4, 9)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.45)
	emitter.Color = ColorSequence.new(color)
	emitter.Parent = host
	emitter:Emit(count)
	task.delay(1.1, function()
		host:Destroy()
	end)
end

local function spawnConfetti(pos: Vector3, colors: { Color3 }, count: number, lowFx: boolean)
	if lowFx then
		return
	end
	for i = 1, count do
		local color = colors[(i % #colors) + 1]
		local piece = newPart(Enum.PartType.Block, Vector3.new(0.38, 0.38, 0.12), color, Enum.Material.SmoothPlastic, CFrame.new(pos))
		piece.Parent = Workspace
		local dir = Vector3.new((math.random() - 0.5) * 18, 7 + math.random() * 9, (math.random() - 0.5) * 18)
		local spin = CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6)
		TweenService:Create(piece, TweenInfo.new(0.95 + math.random() * 0.35, Enum.EasingStyle.Linear), { CFrame = CFrame.new(pos + dir + Vector3.new(0, -11, 0)) * spin, Transparency = 1 }):Play()
		task.delay(1.45, function()
			piece:Destroy()
		end)
	end
end

local function screenFlash(color: Color3, strength: number)
	if Client.reducedMotion() then
		return
	end
	local g = getRevealGui()
	local frame = Instance.new('Frame')
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 1 - strength
	frame.BorderSizePixel = 0
	frame.Active = false
	frame.ZIndex = 1
	frame.Parent = g
	TweenService:Create(frame, TweenInfo.new(0.38, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	task.delay(0.42, function()
		frame:Destroy()
	end)
end

local function playRaritySting(rarityIndex: number)
	if rarityIndex == 3 then
		Client.playSound('stingRare', 0.6)
	elseif rarityIndex == 4 then
		Client.playSound('stingEpic', 0.7)
	elseif rarityIndex == 5 then
		Client.playSound('stingLegendary', 0.8)
	elseif rarityIndex == 6 then
		Client.playSound('stingMythic', 0.9)
	elseif rarityIndex == 7 then
		Client.playSound('stingSecret', 1)
	end
end

local function revealPet(origin: Vector3, base: Instance, payload: any, bonus: boolean, cam: any, lowFx: boolean, shakeOn: boolean)
	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local rarityIndex = rarityDef.index
	local popPos = origin + WorldCfg.catcherMouth + Vector3.new(4, 9.6, 0)

	playRaritySting(rarityIndex)
	if cam then
		aimCamera(cam, CFrame.lookAt(popPos + Vector3.new(12, 5, 20), popPos + Vector3.new(0, -1, 0)), 56)
		if shakeOn and rarityIndex >= 5 then
			cam.shake = 0.45 + 0.12 * (rarityIndex - 5)
		end
	end
	if rarityIndex >= 3 then
		edgeGlow(rarityDef.glow, if rarityIndex >= 6 then 0.9 else 0.45)
	end
	if rarityIndex == 5 then
		lightPillar(popPos, rarityDef.glow, 70, 1.0)
	elseif rarityIndex == 6 then
		lightPillar(popPos, rarityDef.glow, 110, 1.3)
		task.delay(0.08, function()
			lightPillar(popPos, Theme.white, 110, 1.1)
		end)
	elseif rarityIndex == 7 then
		lightPillar(popPos, Color3.fromRGB(255, 90, 90), 150, 1.8)
		lightPillar(popPos, Color3.fromRGB(255, 220, 90), 150, 1.8)
		lightPillar(popPos, Color3.fromRGB(120, 220, 255), 150, 1.8)
	end
	if rarityIndex >= 4 then
		for pad = 1, WorldCfg.padCount do
			local model = base:FindFirstChild('PadPart_' .. pad)
			if model then
				LaunchFx.triggerPart(model, model:GetAttribute('PartId'))
			end
		end
	end
	burstFlash(popPos, rarityDef.glow, if rarityIndex >= 5 then 14 else 9, 0.4)
	spawnSparks(popPos, rarityDef.glow, if rarityIndex >= 5 then 46 else 24, lowFx)
	spawnShards(popPos, rarityDef.glow, 10, lowFx)
	ringPuff(popPos + Vector3.new(0, -1.5, 0), rarityDef.glow, lowFx)
	task.delay(0.08, function()
		ringPuff(popPos + Vector3.new(0, -1.2, 0), rarityDef.glow, lowFx)
	end)
	if rarityIndex >= 5 then
		spawnConfetti(popPos, { rarityDef.glow, Color3.fromRGB(255, 197, 61), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 110, 170) }, 28, lowFx)
	end
	if rarityIndex >= 6 then
		screenFlash(rarityDef.glow, if rarityIndex == 7 then 0.55 else 0.4)
		task.wait(0.07)
	end
	Client.playSound('capsulePop', 0.8)
	Client.playSound('petPop', 0.75)

	enqueueCard(payload, bonus, if type(payload.index) == 'number' then payload.index else 1)

	local ok, pet = pcall(PetFactory.build, payload.petId, payload.mutation, nil, nil, payload.evo or 0)
	if not ok or not pet then
		task.wait(0.8)
		return
	end
	local rig = buildRig(pet)
	if not rig then
		pet:Destroy()
		task.wait(0.8)
		return
	end
	local camera = Workspace.CurrentCamera
	local camPos = if camera then camera.CFrame.Position else popPos + Vector3.new(0, 6, 20)
	local toCam = camPos - popPos
	local facing = math.atan2(-toCam.X, -toCam.Z)
	local basePivot = CFrame.new(popPos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, facing, 0)
	poseRig(rig, basePivot, 0.06)
	pet.Parent = Workspace
	if payload.mutation and Mutations.defs[payload.mutation] then
		addAura(pet, Mutations.defs[payload.mutation].color, lowFx)
	end

	local start = os.clock()
	while true do
		local t = math.clamp((os.clock() - start) / 0.34, 0, 1)
		local scale = math.max(0.06, 0.06 + 0.94 * easeOutBack(t))
		local hop = math.sin(t * math.pi) * 1.8
		local spin = (1 - t) * math.pi * 2
		poseRig(rig, basePivot * CFrame.new(0, hop, 0) * CFrame.Angles(0, spin, 0), scale)
		if t >= 1 then
			break
		end
		task.wait()
	end

	local settleStart = os.clock()
	while true do
		local t = math.clamp((os.clock() - settleStart) / 0.22, 0, 1)
		local hop = math.sin(t * math.pi) * 0.5
		poseRig(rig, basePivot * CFrame.new(0, hop, 0), 1)
		if t >= 1 then
			break
		end
		task.wait()
	end

	local hold = 0.7 + 0.14 * rarityIndex + (if bonus then 0.2 else 0)
	local holdStart = os.clock()
	while os.clock() - holdStart < hold do
		local t = os.clock() - holdStart
		local rare = rarityIndex >= 5
		local spin = if rare then (t / hold) * math.pi * 2 else 0
		local hop = math.abs(math.sin(t * 3.2)) * 0.22 + (if rare then math.abs(math.sin(t * 4.2)) * 0.55 else 0)
		poseRig(rig, basePivot * CFrame.new(0, hop, 0) * CFrame.Angles(0, math.sin(t * 2.4) * 0.12 + spin, 0), 1)
		task.wait()
	end

	local penTarget = origin + Vector3.new(WorldCfg.penCenter.X, 0.5, WorldCfg.penCenter.Z - WorldCfg.penSize / 2 + 2)
	local runFrom = basePivot.Position
	local runStart = os.clock()
	Client.playSound('petRun', 0.4)
	while true do
		local t = math.clamp((os.clock() - runStart) / 0.62, 0, 1)
		local pos = runFrom:Lerp(penTarget, t) + Vector3.new(0, math.abs(math.sin(t * math.pi * 2)) * 1.4, 0)
		poseRig(rig, CFrame.new(pos), 1 - 0.85 * math.max(0, t - 0.82) / 0.18)
		if t >= 1 then
			break
		end
		task.wait()
	end
	ringPuff(penTarget, rarityDef.glow, lowFx)
	pet:Destroy()
end

local function popCapsuleAndReveal(origin: Vector3, base: Instance, payload: any, bonus: boolean, cam: any, lowFx: boolean, shakeOn: boolean)
	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local color = if payload.crit then Color3.fromRGB(255, 215, 90) else rarityDef.color
	local glow = if payload.crit then Color3.fromRGB(255, 236, 150) else rarityDef.glow
	local mouth = origin + WorldCfg.catcherMouth
	local hoverPos = mouth + Vector3.new(4, 9.6, 0)
	if cam then
		aimCamera(cam, catcherShot(origin), 58)
	end
	Client.playSound('catcherThud', 0.6)
	local catcher = base:FindFirstChild('Catcher')
	local lid = catcher and catcher:FindFirstChild('Lid')
	if lid and lid:IsA('BasePart') then
		local lidCF = lid.CFrame
		TweenService:Create(lid, TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = lidCF * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(-16)) }):Play()
		task.delay(0.3, function()
			if lid.Parent then
				TweenService:Create(lid, TweenInfo.new(0.32, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = lidCF }):Play()
			end
		end)
	end

	local capsule, outer, core = makeCapsule(mouth + Vector3.new(0, 1.6, 0), color, glow)
	local riseStart = os.clock()
	while true do
		local t = math.clamp((os.clock() - riseStart) / 0.32, 0, 1)
		local eased = 1 - (1 - t) * (1 - t)
		local pos = (mouth + Vector3.new(0, 1.6, 0)):Lerp(hoverPos, eased)
		poseCapsule(outer, core, CFrame.new(pos), 0.25 + 0.75 * math.min(1, easeOutBack(t)), nil, t * 6)
		if t >= 1 then
			break
		end
		task.wait()
	end
	Client.playSound('capsuleRattle', 0.5)
	local orbiters: { Part } = {}
	if not lowFx then
		for _ = 1, 2 do
			local orbiter = newPart(Enum.PartType.Ball, Vector3.new(0.5, 0.5, 0.5), rarityDef.glow, Enum.Material.Neon, CFrame.new(hoverPos))
			orbiter.Parent = Workspace
			table.insert(orbiters, orbiter)
		end
	end
	local windup = 0.5 + 0.1 * rarityDef.index
	local windStart = os.clock()
	local rattledHalf = false
	while true do
		local t = math.clamp((os.clock() - windStart) / windup, 0, 1)
		local amp = (0.05 + 0.4 * t) * (if rarityDef.index >= 5 then 1.35 else 1)
		local wobble = Vector3.new(math.sin(t * 44) * amp, math.abs(math.sin(t * 19)) * amp * 0.35, math.cos(t * 37) * amp * 0.6)
		poseCapsule(outer, core, CFrame.new(hoverPos), 1 + 0.1 * math.sin(t * 24), wobble, t * 12)
		for idx, orbiter in orbiters do
			local angle = t * (8 + idx * 3) + idx * math.pi
			local radius = 3.4 - 1.4 * t
			local pos = hoverPos + Vector3.new(math.cos(angle) * radius, math.sin(angle * 1.7 + idx) * 0.8, math.sin(angle) * radius)
			orbiter.CFrame = CFrame.new(pos)
			orbiter.Size = Vector3.new(0.5, 0.5, 0.5) * (0.8 + 0.5 * t)
		end
		if cam then
			local ca = -0.6 + t * 1.3
			aimCamera(cam, CFrame.lookAt(hoverPos + Vector3.new(math.cos(ca) * 17, 5 + 3 * t, math.sin(ca) * 17), hoverPos), 54 + 4 * t)
		end
		if not rattledHalf and t > 0.55 then
			rattledHalf = true
			Client.playSound('capsuleRattle', 0.55, 1.2)
		end
		if t >= 1 then
			break
		end
		task.wait()
	end
	for _, orbiter in orbiters do
		orbiter:Destroy()
	end
	capsule:Destroy()
	revealPet(origin, base, payload, bonus, cam, lowFx, shakeOn)
end

local function playOwnSequence(base: Instance, payload: any)
	local origin = Client.originOf(base)
	local reduced = Client.reducedMotion()
	local settings = Client.state and Client.state.settings
	local lowFx = settings ~= nil and settings.lowFx == true
	local shakeOn = settings == nil or settings.shake ~= false
	local rolls = if type(payload.rolls) == 'table' and #payload.rolls > 0 then payload.rolls else { payload }
	local main = rolls[1]
	local rarityDef = Rarities.defs[main.rarity] or Rarities.defs.Common
	local color = rarityDef.glow

	if payload.wild then
		local cam: any = nil
		if not reduced then
			cam = beginCamera(60)
		end
		local ok, err = pcall(function()
			for index, roll in rolls do
				if index > 1 then
					task.wait(0.25)
				end
				popCapsuleAndReveal(origin, base, roll, roll.bonus == true, cam, lowFx, shakeOn)
			end
		end)
		endCamera(cam)
		if not ok then
			warn('[LaunchFx] ' .. tostring(err))
		end
		return
	end

	local launcher = base:FindFirstChild('Launcher')
	local door = launcher and launcher:FindFirstChild('Door')
	if door and door:IsA('BasePart') then
		local doorCF = door.CFrame
		local hinge = doorCF * CFrame.new(0, door.Size.Y / 2, 0)
		local openCF = hinge * CFrame.Angles(0, 0, math.rad(-105)) * hinge:Inverse() * doorCF
		TweenService:Create(door, TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = openCF }):Play()
		task.delay(2.2, function()
			if door.Parent then
				TweenService:Create(door, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = doorCF }):Play()
			end
		end)
	end
	Client.playSound('launcherOpen', 0.55)

	local cam: any = nil
	if not reduced then
		cam = beginCamera(62)
		if cam then
			aimCamera(cam, CFrame.lookAt(origin + Vector3.new(-24, 15, 21), origin + Vector3.new(-38, 9.5, 0)), 62)
		end
	end
	Client.playSound('launcherOpen', 0.55)
	local dome = launcher and launcher:FindFirstChild('Dome')
	local domeLight = dome and dome:FindFirstChild('Light')
	if domeLight and domeLight:IsA('PointLight') then
		TweenService:Create(domeLight, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 4.2 }):Play()
		task.delay(0.5, function()
			if domeLight.Parent then
				TweenService:Create(domeLight, TweenInfo.new(0.35), { Brightness = 1.6 }):Play()
			end
		end)
	end
	if cam then
		task.wait(0.15)
	end

	local orb = makeOrb(origin + WorldCfg.launcherMouth + Vector3.new(1.2, 0, 0), color, lowFx)
	local ok, err = pcall(function()
		Client.playSound('ballDrop', 0.45)
		local grow = TweenService:Create(orb, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(1.5, 1.5, 1.5) })
		grow:Play()
		grow.Completed:Wait()
		if cam then
			aimCamera(cam, wideShot(origin, 0), 64)
		end

		local firstTarget = origin + WorldCfg.padPos(1) + Vector3.new(0, 1.4, 0)
		flyOrb(orb, CFrame.new(firstTarget), 0.16, 1.0)
		for pad = 1, WorldCfg.padCount do
			local model = base:FindFirstChild('PadPart_' .. pad)
			local partId = if model then model:GetAttribute('PartId') else nil
			local target = origin + WorldCfg.padPos(pad) + Vector3.new(0, 1.4, 0)
			if pad > 1 then
				local hop = 0.9
				if type(partId) == 'string' and PartsCfg.byId[partId] then
					hop = PartsCfg.byId[partId].hop
				end
				flyOrb(orb, CFrame.new(target), PAD_TIME, math.clamp(hop * 0.6, 0.8, 4.2))
			end
			if model and type(partId) == 'string' then
				LaunchFx.triggerPart(model, partId)
				Client.playSound(partId, 0.4, 0.95 + math.random() * 0.12)
			end
			ringPuff(target - Vector3.new(0, 1.1, 0), color, lowFx)
			if cam then
				aimCamera(cam, wideShot(origin, math.sin(os.clock() * 1.4) * 2.5), 64)
			end
		end
		flyOrb(orb, CFrame.new(origin + WorldCfg.catcherMouth + Vector3.new(0, 1.2, 0)), 0.16, 1.6)
		ringPuff(origin + WorldCfg.catcherMouth, color, lowFx)
		orb:Destroy()

		for index, roll in rolls do
			if index > 1 then
				task.wait(0.25)
			end
			popCapsuleAndReveal(origin, base, roll, roll.bonus == true, cam, lowFx, shakeOn)
		end
	end)
	if orb.Parent then
		orb:Destroy()
	end
	endCamera(cam)
	if not ok then
		warn('[LaunchFx] ' .. tostring(err))
	end
end

function LaunchFx.triggerPart(model: Instance, partId: any)
	if type(partId) ~= 'string' then
		return
	end
	model:SetAttribute('TriggerAt', os.clock())
end

function LaunchFx.playOwn(payload: any)
	table.insert(queue, payload)
	if running then
		return
	end
	running = true
	task.spawn(function()
		while #queue > 0 do
			local item = table.remove(queue, 1)
			local base = Client.findBase(Client.player.UserId)
			if base then
				local ok, err = pcall(playOwnSequence, base, item)
				if not ok then
					warn('[LaunchFx] ' .. tostring(err))
				end
			end
		end
		running = false
	end)
end

function LaunchFx.playReplay(payload: any)
	if type(payload) ~= 'table' then
		return
	end
	local base = Client.findBase(Client.player.UserId)
	if not base then
		return
	end
	local origin = Client.originOf(base)
	local copy = table.clone(payload)
	copy.pendingId = nil
	copy.sellValue = nil
	local reduced = Client.reducedMotion()
	local cam: any = nil
	if not reduced then
		cam = beginCamera(62)
		if cam then
			aimCamera(cam, catcherShot(origin), 52)
		end
	end
	task.spawn(function()
		local ok, err = pcall(function()
			popCapsuleAndReveal(origin, base, copy, false, cam, true, false)
		end)
		endCamera(cam)
		if not ok then
			warn('[LaunchFx] replay: ' .. tostring(err))
		end
	end)
end

function LaunchFx.playRemote(userId: number, payload: any)
	if remoteBusy[userId] then
		return
	end
	local base = Client.findBase(userId)
	if not base then
		return
	end
	local origin = Client.originOf(base)
	local camera = Workspace.CurrentCamera
	if camera and (origin - camera.CFrame.Position).Magnitude > 340 then
		return
	end
	remoteBusy[userId] = true
	task.spawn(function()
		local ok, err = pcall(function()
			local settings = Client.state and Client.state.settings
			local lowFx = settings ~= nil and settings.lowFx == true
			local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
			local orb = makeOrb(origin + WorldCfg.launcherMouth, rarityDef.glow, lowFx)
			orb.Size = Vector3.new(1.3, 1.3, 1.3)
			for pad = 1, WorldCfg.padCount do
				local target = origin + WorldCfg.padPos(pad) + Vector3.new(0, 1.4, 0)
				flyOrb(orb, CFrame.new(target), 0.075, 0.9)
				local model = base:FindFirstChild('PadPart_' .. pad)
				if model then
					LaunchFx.triggerPart(model, model:GetAttribute('PartId'))
				end
				ringPuff(target - Vector3.new(0, 1.1, 0), rarityDef.glow, lowFx)
			end
			flyOrb(orb, CFrame.new(origin + WorldCfg.catcherMouth + Vector3.new(0, 1.2, 0)), 0.12, 1.3)
			orb:Destroy()
			local popPos = origin + WorldCfg.catcherMouth + Vector3.new(4, 9.6, 0)
			burstFlash(popPos, rarityDef.glow, if rarityDef.index >= 5 then 12 else 7, 0.4)
			if rarityDef.index >= 5 then
				lightPillar(popPos, rarityDef.glow, 80, 1.1)
			end
			if payload.bonus then
				task.wait(0.2)
				burstFlash(popPos, rarityDef.glow, 8, 0.35)
			end
		end)
		remoteBusy[userId] = nil
		if not ok then
			warn('[LaunchFx] remote: ' .. tostring(err))
		end
	end)
end

return LaunchFx
