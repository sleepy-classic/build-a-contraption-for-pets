--!strict

local Players = game:GetService('Players')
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

local pendingCounter = 0
local PENDING_TIMEOUT = 30

local function nextRandom(): number
	return math.random()
end

local function rollOne(state: any, luck: number, forcedRarity: string?, forcedPity: boolean): any
	local rarity = forcedRarity or Formula.rollRarity(luck, forcedPity, nextRandom)
	local pet = Formula.pickPet(rarity, state.unlockedTiers, nextRandom)
	local mutation = Formula.rollMutation(nextRandom)
	return { petId = pet.id, petName = pet.name, rarity = rarity, mutation = mutation }
end

local function makeEntry(rolled: any, pendingId: number): any
	return {
		petId = rolled.petId,
		petName = rolled.petName,
		rarity = rolled.rarity,
		mutation = rolled.mutation,
		sellValue = Formula.sellValue(rolled.rarity, rolled.mutation),
		pendingId = pendingId,
	}
end

local function resolveEntry(player: Player, pending: any, index: number, choice: string): boolean
	local entry = pending.items[index]
	if not entry or pending.resolved[index] then
		return false
	end
	pending.resolved[index] = true
	local outcome = Game.resolveHatch(player, entry, choice)
	if Game.remotes then
		Game.remotes.HatchResult:FireClient(player, {
			pendingId = pending.id,
			index = index,
			choice = choice,
			status = outcome.status,
			coins = outcome.coins or 0,
			count = outcome.count or 1,
			full = outcome.full == true,
			petName = entry.petName,
			rarity = entry.rarity,
			mutation = entry.mutation,
		})
	end
	local state = Data.get(player)
	if state then
		World.updateBase(player.UserId, state)
		Game.sync(player)
	end
	return true
end

local function allResolved(pending: any): boolean
	for i = 1, #pending.items do
		if not pending.resolved[i] then
			return false
		end
	end
	return true
end

function Launch.resolvePending(player: Player, choice: string)
	local session = Data.session(player)
	if not session or not session.pending then
		return
	end
	local pending = session.pending
	for i = 1, #pending.items do
		if not pending.resolved[i] then
			resolveEntry(player, pending, i, choice)
		end
	end
	session.pending = nil
end

function Launch.handleChoice(player: Player, pendingId: any, index: any, choice: any)
	if type(pendingId) ~= 'number' or type(index) ~= 'number' then
		return
	end
	if choice ~= 'place' and choice ~= 'sell' then
		return
	end
	local session = Data.session(player)
	if not session or not session.pending then
		return
	end
	local pending = session.pending
	if pending.id ~= pendingId or not pending.items[index] or pending.resolved[index] then
		return
	end
	if os.clock() > pending.expiresAt then
		return
	end
	resolveEntry(player, pending, index, choice)
	if allResolved(pending) then
		session.pending = nil
	end
end

function Launch.start()
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			for _, player in Players:GetPlayers() do
				local session = Data.session(player)
				local pending = session and session.pending
				if pending and now > pending.expiresAt then
					Launch.resolvePending(player, 'place')
					Game.toast(player, 'Undecided pet moved to your pen', 'info')
				end
			end
		end
	end)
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
	if session.pending then
		Launch.resolvePending(player, 'place')
	end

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
	end

	local cooldown = Formula.cooldown(state.launcher)
	session.nextLaunchAt = nowClock + cooldown

	pendingCounter += 1
	local pending: any = {
		id = pendingCounter,
		items = { makeEntry(result, pendingCounter) },
		resolved = {},
		expiresAt = nowClock + PENDING_TIMEOUT,
	}
	if bonus then
		table.insert(pending.items, makeEntry(bonus, pendingCounter))
	end
	session.pending = pending

	local mainEntry = pending.items[1]
	local bonusOut = nil
	if pending.items[2] then
		local extra = pending.items[2]
		bonusOut = {
			petId = extra.petId,
			petName = extra.petName,
			rarity = extra.rarity,
			mutation = extra.mutation,
			sellValue = extra.sellValue,
			pendingId = pending.id,
		}
	end

	local out = {
		ok = true,
		petId = result.petId,
		petName = result.petName,
		rarity = result.rarity,
		mutation = result.mutation,
		sellValue = mainEntry.sellValue,
		pendingId = pending.id,
		bonus = bonusOut,
		forced = forcedPity and forcedRarity == nil,
		lucky = lucky,
		luck = luck,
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

	Game.sync(player)
end

return Launch
