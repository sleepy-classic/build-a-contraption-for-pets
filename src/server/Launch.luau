--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Rarities = require(Config:WaitForChild('Rarities'))
local LiveConfig = require(Config:WaitForChild('Live'))

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Launch = {}

local function nextRandom(): number
	return math.random()
end

local function rollOne(state: any, luck: number, forcedRarity: string?, forcedPity: boolean): any
	local rarity = forcedRarity or Formula.rollRarity(luck, forcedPity, nextRandom)
	local pet = Formula.pickPet(rarity, state.unlockedTiers, nextRandom)
	local mutation = Formula.rollMutation(nextRandom)
	return { petId = pet.id, petName = pet.name, rarity = rarity, mutation = mutation }
end

function Launch.handle(player: Player)
	local state = Data.get(player)
	local session = Data.session(player)
	if not state or not session then
		return
	end
	local nowClock = os.clock()
	if nowClock < (session.nextLaunchAt or 0) then
		return
	end
	if nowClock - (session.lastLaunchAt or 0) < 0.8 then
		print('[Rate] launch rejected for ' .. player.Name)
		return
	end
	session.lastLaunchAt = nowClock

	local env = Game.env(player)
	local luck = Formula.luck(state, env)
	local lucky = state.flags.luckyReady == true
	if lucky then
		luck = math.min(1000, luck * LiveConfig.pityLuckyMult)
		state.flags.luckyReady = false
	end

	local launches = state.stats.launches
	local forcedRarity: string? = nil
	if launches == 0 then
		forcedRarity = 'Uncommon'
	elseif launches == 1 then
		forcedRarity = 'Rare'
	end
	local forcedPity = state.stats.pity >= LiveConfig.pityThreshold
	local result = rollOne(state, luck, forcedRarity, forcedPity)
	local add = Game.addPet(player, result.petId, result.rarity, result.mutation)

	local rarityDef = Rarities.defs[result.rarity]
	state.stats.launches += 1
	if rarityDef.index >= 4 then
		state.stats.pity = 0
	else
		local inc = 1
		local ev0 = Game.eventState
		if ev0 and ev0.def and os.clock() < ev0.endsAtClock and ev0.def.pityMult then
			inc = ev0.def.pityMult
		end
		state.stats.pity = math.min(LiveConfig.pityThreshold, state.stats.pity + inc)
	end

	local ev = Game.eventState
	local eventActive = ev and ev.def and os.clock() < ev.endsAtClock
	if eventActive then
		state.stats.eventLaunches += 1
		Game.bumpQuest(state, 'eventLaunches', 1)
	end
	Game.bumpQuest(state, 'launches', 1)

	local bonus = nil
	if eventActive and ev.def.stormEvery and state.stats.launches % ev.def.stormEvery == 0 then
		bonus = rollOne(state, luck, nil, false)
		Game.addPet(player, bonus.petId, bonus.rarity, bonus.mutation)
	end

	local cooldown = Formula.cooldown(state.launcher)
	session.nextLaunchAt = nowClock + cooldown

	local out = {
		ok = true,
		petId = result.petId,
		petName = result.petName,
		rarity = result.rarity,
		mutation = result.mutation,
		coins = add.coins or 0,
		status = add.status,
		count = add.count or 1,
		launchedAt = os.time(),
		forced = forcedPity and forcedRarity == nil,
		lucky = lucky,
		luck = luck,
		bonus = bonus,
		cooldown = cooldown,
		storm = bonus ~= nil,
	}
	Game.remotes.LaunchResult:FireClient(player, out)
	Game.remotes.LaunchBroadcast:FireAllClients({
		userId = player.UserId,
		petId = result.petId,
		rarity = result.rarity,
		mutation = result.mutation,
		bonus = bonus ~= nil,
	})

	if rarityDef.index >= 6 then
		Game.announce(player, result.petName, result.rarity)
	end

	World.updateBase(player.UserId, state)
	Game.sync(player)
end

return Launch
