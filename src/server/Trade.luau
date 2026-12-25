--!strict

local Players = game:GetService('Players')
local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Extras = require(Config:WaitForChild('Extras'))
local Pets = require(Config:WaitForChild('Pets'))
local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Trade = {}

local trades: { [number]: any } = {}
local byUser: { [number]: number } = {}
local counter = 0

local function playerOf(userId: number): Player?
	return Players:GetPlayerByUserId(userId)
end

local function entryKey(entry: any): string
	return tostring(entry.petId) .. '|' .. tostring(entry.mutation or '')
end

local function findEntry(state: any, key: string): any?
	for _, entry in state.pets do
		if entryKey(entry) == key then
			return entry
		end
	end
	return nil
end

local function otherOf(trade: any, userId: number): number
	return if trade.a == userId then trade.b else trade.a
end

local function sideOf(trade: any, userId: number): string
	return if trade.a == userId then 'a' else 'b'
end

local function offerOf(trade: any, side: string): any
	return if side == 'a' then trade.offerA else trade.offerB
end

local function displayOffer(state: any, offer: any): any
	local pets = {}
	for key, count in offer.pets do
		local entry = if state then findEntry(state, key) else nil
		if entry and count > 0 then
			local petDef = Pets.byId[entry.petId]
			table.insert(pets, {
				key = key,
				petId = entry.petId,
				name = if petDef then petDef.name else tostring(entry.petId),
				rarity = entry.rarity,
				mutation = entry.mutation,
				trait = entry.trait,
				count = count,
				grow = entry.grow or 0,
			})
		end
	end
	return { pets = pets, coins = offer.coins }
end

local function offerFor(trade: any, userId: number): any
	local player = playerOf(userId)
	local state = if player then Data.get(player) else nil
	return displayOffer(state, offerOf(trade, sideOf(trade, userId)))
end

local function sync(trade: any, stateName: string, message: string?)
	for _, userId in { trade.a, trade.b } do
		local player = playerOf(userId)
		if player and Game.remotes then
			local side = sideOf(trade, userId)
			Game.remotes.TradeSync:FireClient(player, {
				tradeId = trade.id,
				state = stateName,
				role = trade.role[userId] or 'sender',
				otherName = trade.names[otherOf(trade, userId)] or 'Player',
				myOffer = offerFor(trade, userId),
				theirOffer = offerFor(trade, otherOf(trade, userId)),
				myConfirm = if side == 'a' then trade.confirmA else trade.confirmB,
				theirConfirm = if side == 'a' then trade.confirmB else trade.confirmA,
				message = message or '',
			})
		end
	end
end

local function close(tradeId: number, message: string)
	local trade = trades[tradeId]
	if not trade then
		return
	end
	trades[tradeId] = nil
	byUser[trade.a] = nil
	byUser[trade.b] = nil
	sync(trade, 'closed', message)
end

local function validate(state: any, offer: any): boolean
	for key, count in offer.pets do
		local entry = findEntry(state, key)
		if not entry or entry.count < count then
			return false
		end
	end
	return offer.coins >= 0 and offer.coins <= state.coins
end

local function offerTotal(offer: any): number
	local total = 0
	for _, count in offer.pets do
		total += count
	end
	return total
end

local function collect(offer: any, state: any): { any }
	local list = {}
	for key, count in offer.pets do
		local entry = findEntry(state, key)
		if entry then
			table.insert(list, { petId = entry.petId, rarity = entry.rarity, mutation = entry.mutation, trait = entry.trait, count = count, grow = entry.grow or 0 })
		end
	end
	return list
end

local function removeOffer(offer: any, state: any)
	for key, count in offer.pets do
		local entry = findEntry(state, key)
		if entry then
			entry.count -= count
		end
	end
	for i = #state.pets, 1, -1 do
		if state.pets[i].count <= 0 then
			table.remove(state.pets, i)
		end
	end
end

local function directGrant(state: any, pet: any)
	for _, entry in state.pets do
		if entry.petId == pet.petId and entry.mutation == pet.mutation then
			entry.count += pet.count
			if pet.grow > (entry.grow or 0) then
				entry.grow = pet.grow
			end
			return
		end
	end
	table.insert(state.pets, { petId = pet.petId, rarity = pet.rarity, mutation = pet.mutation, trait = pet.trait, count = pet.count, grow = pet.grow or 0 })
end

local function execute(trade: any)
	local playerA = playerOf(trade.a)
	local playerB = playerOf(trade.b)
	if not playerA or not playerB then
		close(trade.id, 'Trade cancelled')
		return
	end
	local stateA = Data.get(playerA)
	local stateB = Data.get(playerB)
	if not stateA or not stateB then
		close(trade.id, 'Trade cancelled')
		return
	end
	if not validate(stateA, trade.offerA) or not validate(stateB, trade.offerB) then
		close(trade.id, 'Trade failed: pets changed')
		return
	end
	local outA = offerTotal(trade.offerA)
	local outB = offerTotal(trade.offerB)
	if Formula.penUsed(stateA) - outA + outB > Formula.penCapacity(stateA) or Formula.penUsed(stateB) - outB + outA > Formula.penCapacity(stateB) then
		close(trade.id, 'Trade failed: base would be full')
		return
	end
	local giveA = collect(trade.offerA, stateA)
	local giveB = collect(trade.offerB, stateB)
	removeOffer(trade.offerA, stateA)
	removeOffer(trade.offerB, stateB)
	stateA.coins = stateA.coins - trade.offerA.coins + trade.offerB.coins
	stateB.coins = stateB.coins - trade.offerB.coins + trade.offerA.coins
	for _, pet in giveB do
		directGrant(stateA, pet)
	end
	for _, pet in giveA do
		directGrant(stateB, pet)
	end
	stateA.stats.trades += 1
	stateB.stats.trades += 1
	Game.bumpQuest(stateA, 'trades', 1)
	Game.bumpQuest(stateB, 'trades', 1)
	Game.addSeasonXp(stateA, Extras.season.xp.trade)
	Game.addSeasonXp(stateB, Extras.season.xp.trade)
	local id = trade.id
	trades[id] = nil
	byUser[trade.a] = nil
	byUser[trade.b] = nil
	World.updateBase(trade.a, stateA)
	World.updateBase(trade.b, stateB)
	Data.save(playerA)
	Data.save(playerB)
	Game.sync(playerA)
	Game.sync(playerB)
	Game.toast(playerA, 'Trade complete with ' .. playerB.DisplayName, 'good')
	Game.toast(playerB, 'Trade complete with ' .. playerA.DisplayName, 'good')
	if Game.remotes then
		Game.remotes.TradeSync:FireClient(playerA, { tradeId = id, state = 'closed', message = 'Trade complete!', role = trade.role[trade.a] })
		Game.remotes.TradeSync:FireClient(playerB, { tradeId = id, state = 'closed', message = 'Trade complete!', role = trade.role[trade.b] })
	end
end

function Trade.request(player: Player, targetUserId: any)
	if type(targetUserId) ~= 'number' or targetUserId == player.UserId then
		return
	end
	local target = playerOf(targetUserId)
	if not target then
		Game.toast(player, 'Player is not in this server', 'warn')
		return
	end
	local stateA = Data.get(player)
	local stateB = Data.get(target)
	if not stateA or not stateB then
		return
	end
	if byUser[player.UserId] or byUser[target.UserId] then
		Game.toast(player, 'One of you is already trading', 'warn')
		return
	end
	local sessionA = Data.session(player)
	local sessionB = Data.session(target)
	if (sessionA and sessionA.pending) or (sessionB and sessionB.pending) then
		Game.toast(player, 'Finish your hatch choice first', 'warn')
		return
	end
	counter += 1
	local trade: any = {
		id = counter,
		a = player.UserId,
		b = target.UserId,
		names = { [player.UserId] = player.DisplayName, [target.UserId] = target.DisplayName },
		role = { [player.UserId] = 'sender', [target.UserId] = 'receiver' },
		startedAt = os.clock(),
		state = 'pending',
		offerA = { pets = {}, coins = 0 },
		offerB = { pets = {}, coins = 0 },
		confirmA = false,
		confirmB = false,
	}
	trades[counter] = trade
	byUser[player.UserId] = counter
	byUser[target.UserId] = counter
	sync(trade, 'pending')
end

function Trade.handle(player: Player, action: any, a: any, b: any, _c: any)
	if type(action) ~= 'string' then
		return
	end
	local tradeId = byUser[player.UserId]
	local trade = if tradeId then trades[tradeId] else nil
	if action == 'request' then
		Trade.request(player, a)
		return
	end
	if not trade then
		return
	end
	if action == 'respond' then
		if trade.state ~= 'pending' or player.UserId ~= trade.b then
			return
		end
		if type(a) == 'boolean' then
			if a then
				trade.state = 'open'
				sync(trade, 'open')
			else
				close(trade.id, 'Trade declined')
			end
		end
	elseif action == 'offer' then
		if trade.state ~= 'open' or type(a) ~= 'string' or type(b) ~= 'number' then
			return
		end
		local side = sideOf(trade, player.UserId)
		local offer = offerOf(trade, side)
		local state = Data.get(player)
		if not state then
			return
		end
		local entry = findEntry(state, a)
		if not entry then
			return
		end
		local current = offer.pets[a] or 0
		local updated = math.clamp(current + b, 0, entry.count)
		if updated == current then
			return
		end
		offer.pets[a] = if updated > 0 then updated else nil
		trade.confirmA = false
		trade.confirmB = false
		sync(trade, 'open')
	elseif action == 'coins' then
		if trade.state ~= 'open' or type(a) ~= 'number' then
			return
		end
		local side = sideOf(trade, player.UserId)
		local offer = offerOf(trade, side)
		local state = Data.get(player)
		if not state then
			return
		end
		local updated = math.clamp(offer.coins + a, 0, state.coins)
		if updated == offer.coins then
			return
		end
		offer.coins = updated
		trade.confirmA = false
		trade.confirmB = false
		sync(trade, 'open')
	elseif action == 'confirm' then
		if trade.state ~= 'open' then
			return
		end
		if player.UserId == trade.a then
			trade.confirmA = true
		else
			trade.confirmB = true
		end
		if trade.confirmA and trade.confirmB then
			execute(trade)
		else
			sync(trade, 'open')
		end
	elseif action == 'cancel' then
		close(trade.id, 'Trade cancelled')
	end
end

function Trade.onPlayerLeave(player: Player)
	local tradeId = byUser[player.UserId]
	if tradeId then
		close(tradeId, 'Trade cancelled')
	end
end

function Trade.start()
	task.spawn(function()
		while true do
			task.wait(3)
			local now = os.clock()
			local expired: { number } = {}
			for id, trade in trades do
				if now - trade.startedAt > Extras.trade.timeout then
					table.insert(expired, id)
				end
			end
			for _, id in expired do
				close(id, 'Trade timed out')
			end
		end
	end)
end

return Trade
