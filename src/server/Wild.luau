--!strict

local Players = game:GetService('Players')
local Workspace = game:GetService('Workspace')
local CollectionService = game:GetService('CollectionService')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Extras = require(Config:WaitForChild('Extras'))
local PetFactory = require(Shared:WaitForChild('PetFactory'))

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local Launch = require(script.Parent.Launch)
local World = require(script.Parent.World)

local Wild = {}
local active: { [number]: any } = {}

local function nextRandom(): number
	return math.random()
end

local function clearWild(userId: number)
	local info = active[userId]
	if info then
		active[userId] = nil
		if info.model and info.model.Parent then
			info.model:Destroy()
		end
	end
end

local function spawnFor(player: Player)
	if active[player.UserId] then
		return
	end
	local state = Data.get(player)
	if not state then
		return
	end
	local base = World.getBase(player.UserId)
	if not base then
		return
	end
	local originPart = base:FindFirstChild('Origin')
	if not originPart or not originPart:IsA('BasePart') then
		return
	end
	local origin = originPart.Position
	local luck = Formula.luck(state, Game.env(player))
	local rarity = Formula.rollRarity(luck, false, nextRandom)
	local pet = Formula.pickPet(rarity, state.unlockedTiers, nextRandom)
	local golden = math.random() < 0.08
	local mutation = if golden then (Formula.rollMutationWithChance(1, nextRandom) or 'Golden') else Formula.rollMutation(nextRandom)
	local rolled = {
		petId = pet.id,
		petName = pet.name,
		rarity = rarity,
		mutation = mutation,
		trait = Game.rollTrait(),
		golden = golden,
	}
	local angle = math.random() * math.pi * 2
	local dist = 16 + math.random() * math.max(4, Extras.wild.radius - 16)
	local pos = origin + Vector3.new(math.cos(angle) * dist, 0.3, math.sin(angle) * dist)
	local ok, model = pcall(PetFactory.build, rolled.petId, rolled.mutation, 1.35, nil, 0)
	if not ok or not model then
		return
	end
	model.Name = 'WildPet'
	model:PivotTo(CFrame.new(pos))
	model.Parent = Workspace
	CollectionService:AddTag(model, 'WildPet')
	local rootPart = model.PrimaryPart
	if rootPart then
		local prompt = Instance.new('ProximityPrompt')
		prompt.Name = 'WildPrompt'
		prompt.ActionText = 'Catch'
		prompt.ObjectText = rolled.petName
		prompt.HoldDuration = 0.2
		prompt.MaxActivationDistance = 14
		prompt.RequiresLineOfSight = false
		prompt.Parent = rootPart
		prompt.Triggered:Connect(function(catcher: Player)
			local info = active[player.UserId]
			if not info or info.model ~= model or os.clock() > info.expiresAt then
				return
			end
			local cstate = Data.get(catcher)
			if not cstate then
				return
			end
			local character = catcher.Character
			local charRoot = character and character:FindFirstChild('HumanoidRootPart')
			if not charRoot or not charRoot:IsA('BasePart') then
				return
			end
			if (charRoot.Position - pos).Magnitude > 24 then
				return
			end
			clearWild(player.UserId)
			cstate.stats.wildCaught += 1
			Game.addSeasonXp(cstate, Extras.season.xp.wild)
			if Game.remotes then
				local label = if golden then 'a GOLDEN wild ' .. rolled.petName else 'a wild ' .. rolled.petName
				Game.remotes.Announce:FireAllClients({
					text = string.format('%s caught %s (%s)!', catcher.DisplayName, label, rolled.rarity),
					rarity = if golden then 'Secret' else rolled.rarity,
				})
			end
			Launch.grantPetOffer(catcher, cstate, rolled)
		end)
	end
	local beacon = Instance.new('Part')
	beacon.Name = 'WildBeacon'
	beacon.Shape = Enum.PartType.Ball
	beacon.Size = Vector3.new(1.4, 1.4, 1.4)
	beacon.Color = if golden then Color3.fromRGB(255, 220, 90) else Color3.fromRGB(255, 208, 70)
	beacon.Material = Enum.Material.Neon
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.CanTouch = false
	beacon.CFrame = CFrame.new(pos + Vector3.new(0, 7.5, 0))
	beacon.Parent = model
	local light = Instance.new('PointLight')
	light.Color = Color3.fromRGB(255, 208, 70)
	light.Brightness = 2
	light.Range = 14
	light.Parent = beacon
	CollectionService:AddTag(beacon, 'BobPart')
	active[player.UserId] = { model = model, expiresAt = os.clock() + Extras.wild.life, pos = pos }
end

function Wild.start()
	task.spawn(function()
		local nextSpawn = os.clock() + 40
		while true do
			task.wait(4)
			local now = os.clock()
			for userId, info in active do
				if now > info.expiresAt or not info.model.Parent then
					clearWild(userId)
				end
			end
			if now >= nextSpawn then
				nextSpawn = now + Extras.wild.interval
				for _, player in Players:GetPlayers() do
					spawnFor(player)
				end
			end
		end
	end)
end

return Wild
