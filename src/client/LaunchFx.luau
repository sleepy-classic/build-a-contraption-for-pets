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
local PetFactory = require(Shared:WaitForChild('PetFactory'))

local Client = require(script.Parent.Client)

local LaunchFx = {}

local busy = false
local fxGui: ScreenGui? = nil

local function getFxGui(): ScreenGui
	if not fxGui or not fxGui.Parent then
		local playerGui = Players.LocalPlayer:WaitForChild('PlayerGui')
		local g = Instance.new('ScreenGui')
		g.Name = 'ContraptionFx'
		g.ResetOnSpawn = false
		g.IgnoreGuiInset = true
		g.DisplayOrder = 2
		g.Parent = playerGui
		fxGui = g
	end
	return fxGui :: ScreenGui
end

local function edgeGlow(color: Color3, duration: number)
	local gui = getFxGui()
	local frame = Instance.new('Frame')
	frame.Size = UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = 0.65
	frame.BorderSizePixel = 0
	frame.ZIndex = 1
	frame.Parent = gui
	TweenService:Create(frame, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()
	task.delay(duration + 0.1, function()
		frame:Destroy()
	end)
end

local function lightPillar(origin: Vector3, color: Color3, height: number, duration: number)
	local part = Instance.new('Part')
	part.Shape = Enum.PartType.Cylinder
	part.Size = Vector3.new(height, 6, 6)
	part.CFrame = CFrame.new(origin + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	part.Color = color
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 0.15
	part.Parent = Workspace
	TweenService:Create(part, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	task.delay(duration + 0.2, function()
		part:Destroy()
	end)
end

local function moveModel(model: Model, from: CFrame, to: CFrame, duration: number, arc: number, spinTurns: number?)
	local start = os.clock()
	while true do
		local dt = os.clock() - start
		local alpha = math.clamp(dt / duration, 0, 1)
		local cf = from:Lerp(to, alpha)
		if arc ~= 0 then
			cf = cf + Vector3.new(0, math.sin(alpha * math.pi) * arc, 0)
		end
		if spinTurns and spinTurns ~= 0 then
			cf = cf * CFrame.Angles(0, alpha * math.pi * 2 * spinTurns, 0)
		end
		model:PivotTo(cf)
		if alpha >= 1 then
			break
		end
		task.wait()
	end
end

function LaunchFx.triggerPart(model: Instance, partId: any)
	if type(partId) ~= 'string' then
		return
	end
	model:SetAttribute('TriggerAt', os.clock())
end

local function addAura(pet: Model, color: Color3)
	local head = pet:FindFirstChild('Head')
	if not head or not head:IsA('BasePart') then
		return
	end
	local light = Instance.new('PointLight')
	light.Color = color
	light.Brightness = 2.4
	light.Range = 12
	light.Parent = head
	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = 'rbxasset://textures/particles/sparkles_main.dds'
	emitter.Rate = 20
	emitter.Lifetime = NumberRange.new(0.4, 0.9)
	emitter.Speed = NumberRange.new(1, 2.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Size = NumberSequence.new(0.4)
	emitter.Color = ColorSequence.new(color)
	emitter.Parent = head
end

local function popPet(origin: Vector3, payload: any, lightOnly: boolean)
	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local rarityIndex = rarityDef.index
	local popPos = origin + WorldCfg.catcherMouth + Vector3.new(5, 6.5, 0)

	local ok, pet = pcall(PetFactory.build, payload.petId, payload.mutation)
	if not ok or not pet then
		return
	end
	pet:PivotTo(CFrame.new(popPos))
	pet.Parent = Workspace

	local landPos = origin + WorldCfg.catcherMouth + Vector3.new(7, 0.8, 4)
	moveModel(pet, CFrame.new(popPos), CFrame.new(landPos), 0.42, 2.6, 1)

	if payload.mutation and Mutations.defs[payload.mutation] then
		local mutationDef = Mutations.defs[payload.mutation]
		local landCF = CFrame.new(landPos)
		for i = 1, 8 do
			pet:PivotTo(landCF * CFrame.Angles(0, (i / 8) * math.pi * 2, 0))
			task.wait(0.03)
		end
		pet:PivotTo(landCF)
		addAura(pet, mutationDef.color)
		edgeGlow(mutationDef.color, 0.35)
	end

	if lightOnly then
		task.wait(0.5)
		pet:Destroy()
		return
	end

	if rarityIndex >= 4 then
		local base = Client.findBase(Client.player.UserId)
		for pad = 1, WorldCfg.padCount do
			local model = base and base:FindFirstChild('PadPart_' .. pad)
			if model then
				LaunchFx.triggerPart(model, model:GetAttribute('PartId'))
			end
		end
	end
	if rarityIndex == 3 then
		edgeGlow(rarityDef.color, 0.35)
		Client.playSound('stingRare', 0.6)
	elseif rarityIndex == 4 then
		edgeGlow(rarityDef.color, 0.55)
		Client.playSound('stingEpic', 0.7)
	elseif rarityIndex == 5 then
		lightPillar(popPos, rarityDef.color, 60, 0.9)
		Client.playSound('stingLegendary', 0.8)
	elseif rarityIndex == 6 then
		lightPillar(popPos, rarityDef.color, 120, 1.2)
		Client.playSound('stingMythic', 0.9)
	elseif rarityIndex == 7 then
		lightPillar(popPos, Color3.fromRGB(255, 90, 90), 160, 1.8)
		lightPillar(popPos, Color3.fromRGB(255, 220, 90), 160, 1.8)
		lightPillar(popPos, Color3.fromRGB(120, 220, 255), 160, 1.8)
		Client.playSound('stingSecret', 1)
	end

	task.wait(0.35)
	Client.playSound('petRun', 0.4)
	local penTarget = origin + Vector3.new(WorldCfg.penCenter.X, 0.6, WorldCfg.penCenter.Z - WorldCfg.penSize / 2 + 2)
	moveModel(pet, CFrame.new(landPos), CFrame.new(penTarget), 0.8, 0, 0)
	task.wait(0.15)
	pet:Destroy()
end

local function playOwnSequence(base: Instance, payload: any)
	local origin = Client.originOf(base)
	local reduced = Client.reducedMotion()
	local settings = Client.state and Client.state.settings
	local lowFx = settings ~= nil and settings.lowFx == true

	local launcher = base:FindFirstChild('Launcher')
	local door = launcher and launcher:FindFirstChild('Door')
	if door and door:IsA('BasePart') then
		local doorCF = door.CFrame
		TweenService:Create(door, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = doorCF * CFrame.Angles(0, 0, math.rad(-105)) }):Play()
		task.delay(1.4, function()
			if door.Parent then
				TweenService:Create(door, TweenInfo.new(0.3), { CFrame = doorCF }):Play()
			end
		end)
	end
	Client.playSound('launcherOpen', 0.6)

	local ball = Instance.new('Part')
	ball.Name = 'LaunchBall'
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(1.7, 1.7, 1.7)
	ball.Color = Color3.fromRGB(205, 214, 226)
	ball.Material = Enum.Material.Metal
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball.CFrame = CFrame.new(origin + WorldCfg.launcherMouth)
	ball.Parent = Workspace
	Client.playSound('ballDrop', 0.5)

	local camera = Workspace.CurrentCamera
	local follow = camera ~= nil and not reduced
	local followConn: RBXScriptConnection? = nil
	if follow and camera then
		camera.CameraType = Enum.CameraType.Scriptable
		local cam = camera
		followConn = RunService.RenderStepped:Connect(function(dt)
			local desired = CFrame.lookAt(ball.Position + Vector3.new(-15, 12, 26), ball.Position)
			cam.CFrame = cam.CFrame:Lerp(desired, math.min(1, dt * 5))
		end)
	end

	local function hop(target: Vector3, hopHeight: number, duration: number)
		local start = ball.Position
		local mid = (start + target) / 2 + Vector3.new(0, hopHeight, 0)
		local t1 = TweenService:Create(ball, TweenInfo.new(duration / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(mid) })
		t1:Play()
		t1.Completed:Wait()
		local t2 = TweenService:Create(ball, TweenInfo.new(duration / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(target) })
		t2:Play()
		t2.Completed:Wait()
	end

	for pad = 1, WorldCfg.padCount do
		local target = origin + WorldCfg.padPos(pad)
		local model = base:FindFirstChild('PadPart_' .. pad)
		local partId = if model then model:GetAttribute('PartId') else nil
		local hopHeight = 0.7
		if type(partId) == 'string' and PartsCfg.byId[partId] then
			hopHeight = PartsCfg.byId[partId].hop
		end
		hop(target, hopHeight, 0.22)
		if model and type(partId) == 'string' then
			LaunchFx.triggerPart(model, partId)
			Client.playSound(partId, 0.45)
		end
	end
	hop(origin + WorldCfg.catcherMouth, 0.5, 0.22)

	if followConn then
		followConn:Disconnect()
	end
	if camera then
		camera.CameraType = Enum.CameraType.Custom
	end
	ball:Destroy()
	Client.playSound('catcherThud', 0.7)

	local catcher = base:FindFirstChild('Catcher')
	local lid = catcher and catcher:FindFirstChild('Lid')
	if lid and lid:IsA('BasePart') then
		local lidCF = lid.CFrame
		TweenService:Create(lid, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = lidCF * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(-14)) }):Play()
		task.delay(0.35, function()
			if lid.Parent then
				TweenService:Create(lid, TweenInfo.new(0.25, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = lidCF }):Play()
			end
		end)
	end

	local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
	local capsulePos = origin + WorldCfg.catcherMouth + Vector3.new(4, 6.5, 0)
	local capsule = Instance.new('Part')
	capsule.Shape = Enum.PartType.Ball
	capsule.Size = Vector3.new(2.6, 2.6, 2.6)
	capsule.Color = rarityDef.color
	capsule.Material = Enum.Material.Neon
	capsule.Anchored = true
	capsule.CanCollide = false
	capsule.CanQuery = false
	capsule.CanTouch = false
	capsule.CFrame = CFrame.new(origin + WorldCfg.catcherMouth + Vector3.new(0, 4, 0))
	capsule.Parent = Workspace
	local rise = TweenService:Create(capsule, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = CFrame.new(capsulePos) })
	rise:Play()
	rise.Completed:Wait()
	Client.playSound('capsuleRattle', 0.5)
	for _ = 1, 3 do
		local baseCF = capsule.CFrame
		TweenService:Create(capsule, TweenInfo.new(0.05), { CFrame = baseCF * CFrame.new(0.35, 0, 0) }):Play()
		task.wait(0.06)
		TweenService:Create(capsule, TweenInfo.new(0.05), { CFrame = baseCF * CFrame.new(-0.35, 0, 0) }):Play()
		task.wait(0.06)
		TweenService:Create(capsule, TweenInfo.new(0.05), { CFrame = baseCF }):Play()
		task.wait(0.06)
	end
	Client.playSound('capsulePop', 0.8)
	Client.playSound('petPop', 0.7)
	local popPos = capsule.CFrame.Position
	capsule:Destroy()

	if not lowFx then
		local burst = Instance.new('Part')
		burst.Shape = Enum.PartType.Ball
		burst.Size = Vector3.new(1, 1, 1)
		burst.Color = rarityDef.glow
		burst.Material = Enum.Material.Neon
		burst.Anchored = true
		burst.CanCollide = false
		burst.CanQuery = false
		burst.CanTouch = false
		burst.Transparency = 0.2
		burst.CFrame = CFrame.new(popPos)
		burst.Parent = Workspace
		TweenService:Create(burst, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(9, 9, 9), Transparency = 1 }):Play()
		task.delay(0.4, function()
			burst:Destroy()
		end)
	end

	popPet(origin, payload, false)
	if payload.bonus then
		task.wait(0.2)
		popPet(origin, payload.bonus, false)
	end
end

function LaunchFx.playOwn(payload: any)
	if busy then
		return
	end
	busy = true
	task.spawn(function()
		local base = Client.findBase(Client.player.UserId)
		if base then
			local ok, err = pcall(playOwnSequence, base, payload)
			if not ok then
				warn('[LaunchFx] ' .. tostring(err))
			end
		end
		busy = false
	end)
end

function LaunchFx.playRemote(userId: number, payload: any)
	local base = Client.findBase(userId)
	if not base then
		return
	end
	local origin = Client.originOf(base)
	local camera = Workspace.CurrentCamera
	if camera and (origin - camera.CFrame.Position).Magnitude > 320 then
		return
	end

	task.spawn(function()
		local ball = Instance.new('Part')
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.new(1.5, 1.5, 1.5)
		ball.Color = Color3.fromRGB(205, 214, 226)
		ball.Material = Enum.Material.Neon
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.CFrame = CFrame.new(origin + WorldCfg.launcherMouth)
		ball.Parent = Workspace
		for pad = 1, WorldCfg.padCount do
			local model = base:FindFirstChild('PadPart_' .. pad)
			if model then
				LaunchFx.triggerPart(model, model:GetAttribute('PartId'))
			end
			local target = origin + WorldCfg.padPos(pad)
			local tw = TweenService:Create(ball, TweenInfo.new(0.12), { CFrame = CFrame.new(target) })
			tw:Play()
			tw.Completed:Wait()
		end
		local tw = TweenService:Create(ball, TweenInfo.new(0.12), { CFrame = CFrame.new(origin + WorldCfg.catcherMouth) })
		tw:Play()
		tw.Completed:Wait()
		ball:Destroy()
		local rarityDef = Rarities.defs[payload.rarity] or Rarities.defs.Common
		local flash = Instance.new('Part')
		flash.Shape = Enum.PartType.Ball
		flash.Size = Vector3.new(1, 1, 1)
		flash.Color = rarityDef.glow
		flash.Material = Enum.Material.Neon
		flash.Anchored = true
		flash.CanCollide = false
		flash.CanQuery = false
		flash.CanTouch = false
		flash.CFrame = CFrame.new(origin + WorldCfg.catcherMouth + Vector3.new(4, 6.5, 0))
		flash.Parent = Workspace
		TweenService:Create(flash, TweenInfo.new(0.4), { Size = Vector3.new(8, 8, 8), Transparency = 1 }):Play()
		task.delay(0.45, function()
			flash:Destroy()
		end)
	end)
end

return LaunchFx
