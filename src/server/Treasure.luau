--!strict

local Players = game:GetService('Players')
local Workspace = game:GetService('Workspace')
local CollectionService = game:GetService('CollectionService')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Config:WaitForChild('Extras'))

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Treasure = {}
local active: { [number]: any } = {}

local function part(name: string, size: Vector3, color: Color3, material: Enum.Material, cf: CFrame, parent: Instance): Part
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
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function clearChest(userId: number)
	local info = active[userId]
	if info then
		active[userId] = nil
		if info.model and info.model.Parent then
			info.model:Destroy()
		end
	end
end

local function openChest(player: Player, state: any, pos: Vector3)
	local roll = math.random()
	local text = ''
	if roll < Extras.treasure.bigGearChance then
		local amount = 3
		state.gears = (state.gears or 0) + amount
		text = '+' .. tostring(amount) .. ' Gears'
	elseif roll < Extras.treasure.gearChance then
		state.gears = (state.gears or 0) + 1
		text = '+1 Gear'
	elseif roll < Extras.treasure.gearChance + Extras.treasure.luckyChance then
		state.luckyBalls = math.min(Formula.luckyCap(state), state.luckyBalls + 1)
		text = '+1 Lucky Ball'
	else
		local steps = math.floor((Extras.treasure.maxCoins - Extras.treasure.minCoins) / 100)
		local amount = Extras.treasure.minCoins + math.random(0, math.max(0, steps)) * 100
		state.coins += amount
		text = '+' .. Format.num(amount) .. ' coins'
	end
	Game.toast(player, 'Treasure chest: ' .. text, 'gold')
	Game.sync(player)
	local beam = part('ChestBurst', Vector3.new(1, 1, 1), Color3.fromRGB(255, 220, 120), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 2, 0)), Workspace)
	beam.Transparency = 0.2
	task.delay(0.4, function()
		if beam.Parent then
			beam:Destroy()
		end
	end)
end

local function spawnChest(player: Player)
	if active[player.UserId] then
		return
	end
	local state = Data.get(player)
	local base = World.getBase(player.UserId)
	if not state or not base then
		return
	end
	local originPart = base:FindFirstChild('Origin')
	if not originPart or not originPart:IsA('BasePart') then
		return
	end
	local origin = originPart.Position
	local angle = math.random() * math.pi * 2
	local dist = 18 + math.random() * 16
	local pos = origin + Vector3.new(math.cos(angle) * dist, 0.9, math.sin(angle) * dist)

	local model = Instance.new('Model')
	model.Name = 'TreasureChest'
	part('ChestBody', Vector3.new(3.2, 2.0, 2.2), Color3.fromRGB(152, 110, 74), Enum.Material.Wood, CFrame.new(pos), model)
	part('ChestLid', Vector3.new(3.4, 0.7, 2.4), Color3.fromRGB(255, 208, 70), Enum.Material.Metal, CFrame.new(pos + Vector3.new(0, 1.3, 0)), model)
	part('ChestLock', Vector3.new(0.6, 0.6, 0.3), Color3.fromRGB(255, 232, 120), Enum.Material.Neon, CFrame.new(pos + Vector3.new(0, 0.2, 1.15)), model)
	local glow = Instance.new('Part')
	glow.Name = 'ChestGlow'
	glow.Shape = Enum.PartType.Ball
	glow.Size = Vector3.new(1.1, 1.1, 1.1)
	glow.Color = Color3.fromRGB(255, 208, 70)
	glow.Material = Enum.Material.Neon
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanQuery = false
	glow.CanTouch = false
	glow.CFrame = CFrame.new(pos + Vector3.new(0, 3.4, 0))
	glow.Parent = model
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 208, 70)
	light.Brightness = 2.2
	light.Range = 16
	light.Parent = glow
	CollectionService:AddTag(glow, 'BobPart')
	model.PrimaryPart = model:FindFirstChild('ChestBody') :: BasePart
	model.Parent = Workspace

	local prompt = Instance.new('ProximityPrompt')
	prompt.Name = 'TreasurePrompt'
	prompt.ActionText = 'Open'
	prompt.ObjectText = 'Treasure Chest'
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart
	prompt.Triggered:Connect(function(catcher: Player)
		if catcher ~= player then
			return
		end
		local info = active[player.UserId]
		if not info or info.model ~= model or os.clock() > info.expiresAt then
			return
		end
		local cstate = Data.get(player)
		if not cstate then
			return
		end
		local character = catcher.Character
		local rootPart = character and character:FindFirstChild('HumanoidRootPart')
		if not rootPart or not rootPart:IsA('BasePart') then
			return
		end
		if (rootPart.Position - pos).Magnitude > 22 then
			return
		end
		clearChest(player.UserId)
		openChest(catcher, cstate, pos)
	end)

	active[player.UserId] = { model = model, expiresAt = os.clock() + Extras.treasure.life, pos = pos }
end

function Treasure.start()
	task.spawn(function()
		local nextSpawn = os.clock() + 60
		while true do
			task.wait(4)
			local now = os.clock()
			for userId, info in active do
				if now > info.expiresAt or not info.model.Parent then
					clearChest(userId)
				end
			end
			if now >= nextSpawn then
				nextSpawn = now + Extras.treasure.interval
				for _, player in Players:GetPlayers() do
					spawnChest(player)
				end
			end
		end
	end)
end

return Treasure
