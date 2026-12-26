--!strict

local ReplicatedStorage = game:GetService('ReplicatedStorage')

local Shared = ReplicatedStorage:WaitForChild('Shared')
local Config = Shared:WaitForChild('Config')
local Formula = require(Shared:WaitForChild('Formula'))
local Format = require(Shared:WaitForChild('Format'))
local Extras = require(Config:WaitForChild('Extras'))
local ExtrasAny: any = Extras

local Data = require(script.Parent.Data)
local Game = require(script.Parent.Game)
local World = require(script.Parent.World)

local Expeditions = {}

local function keyOf(petId: any, mutation: any): string
	return tostring(petId) .. '|' .. tostring(mutation or '')
end

local function missionDef(id: any): any?
	if type(id) ~= 'string' then
		return nil
	end
	for _, def in ExtrasAny.expeditions.missions do
		if def.id == id then
			return def
		end
	end
	return nil
end

local function entryFor(state: any, key: string): any?
	for _, entry in state.pets do
		if keyOf(entry.petId, entry.mutation) == key then
			return entry
		end
	end
	return nil
end

local function startMission(player: Player, state: any, missionId: any, keys: any)
	local def = missionDef(missionId)
	if not def then
		return
	end
	local active = state.expeditions.active
	if #active >= ExtrasAny.expeditions.maxSlots then
		Game.toast(player, 'All expedition slots are busy', 'warn')
		return
	end
	if type(keys) ~= 'table' or #keys < 1 or #keys > 3 then
		Game.toast(player, 'Pick 1 to 3 pets for the expedition', 'warn')
		return
	end
	local pets = {}
	local seen: { [string]: boolean } = {}
	for _, rawKey in keys do
		local key = tostring(rawKey)
		if not seen[key] then
			local entry = entryFor(state, key)
			if entry and ((entry.count or 1) - (entry.busy or 0)) >= 1 then
				seen[key] = true
				entry.busy = (entry.busy or 0) + 1
				pets[#pets + 1] = { petId = entry.petId, mutation = entry.mutation or '' }
			end
		end
	end
	if #pets == 0 then
		Game.toast(player, 'Those pets are busy or missing', 'warn')
		return
	end
	local now = os.time()
	local duration = math.max(60, math.floor((tonumber(def.minutes) or 5) * 60))
	table.insert(active, {
		uid = tostring(now) .. '_' .. tostring(math.random(1000, 9999)),
		mission = def.id,
		name = def.name,
		startedAt = now,
		endsAt = now + duration,
		pets = pets,
	})
	state.stats.expeditions = (state.stats.expeditions or 0) + 1
	Game.toast(player, def.name .. ' started with ' .. tostring(#pets) .. ' pets!', 'good')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

local function claimMission(player: Player, state: any, uid: any)
	local active = state.expeditions.active
	local index: number? = nil
	for i, item in active do
		if item.uid == uid then
			index = i
			break
		end
	end
	if not index then
		return
	end
	local item = active[index]
	if os.time() < (tonumber(item.endsAt) or 0) then
		Game.toast(player, 'That expedition is still out', 'info')
		return
	end
	table.remove(active, index)
	for _, sent in item.pets or {} do
		local entry = entryFor(state, keyOf(sent.petId, sent.mutation))
		if entry then
			entry.busy = math.max(0, (entry.busy or 0) - 1)
		end
	end
	local def = missionDef(item.mission)
	local coins = 0
	local gears = 0
	local xp = math.max(10, math.floor(tonumber(ExtrasAny.expeditions.xp) or 60))
	if def then
		coins = math.floor((tonumber(def.coins) or 500) * math.min(2, Formula.coinMultFromPasses(state)))
		gears = math.max(0, math.floor(tonumber(def.gears) or 0))
	end
	state.coins += coins
	if gears > 0 then
		state.gears = (state.gears or 0) + gears
	end
	Game.addSeasonXp(state, xp)
	local report: any = { missionName = tostring(item.name or 'Expedition'), coins = coins, gears = gears, xp = xp, at = os.time(), pets = {} }
	local petChance = if def then tonumber(def.petChance) or 0 else 0
	if def and petChance > 0 and math.random() < petChance then
		local forced = (tonumber(def.petMinTier) or 1) >= 5
		local luck = Formula.luck(state, Game.env(player))
		local rarity = Formula.rollRarity(luck, forced, function()
			return math.random()
		end)
		local pet = Formula.pickPet(rarity, state.unlockedTiers, function()
			return math.random()
		end)
		if pet then
			local chance = Formula.mutationChance(state) + (tonumber(def.mutationChance) or 0) * 0.1
			local mutation = Formula.rollMutationWithChance(chance, function()
				return math.random()
			end)
			local value = Formula.sellValue(rarity, mutation)
			local sold = false
			if Formula.penUsed(state) >= Formula.penCapacity(state) then
				state.coins += value
				state.stats.sold = (state.stats.sold or 0) + 1
				sold = true
			else
				local existing = nil
				for _, entry in state.pets do
					if entry.petId == pet.id and (entry.mutation or '') == (mutation or '') then
						existing = entry
						break
					end
				end
				if existing then
					existing.count = (existing.count or 1) + 1
				else
					table.insert(state.pets, { petId = pet.id, rarity = rarity, mutation = mutation, count = 1, grow = 0, affinity = 0, persona = Game.rollPersona() })
				end
				state.stats.petsCaught = (state.stats.petsCaught or 0) + 1
				state.index[pet.id] = state.index[pet.id] or { count = 0, mutated = false }
				state.index[pet.id].count += 1
				if mutation then
					state.index[pet.id].mutated = true
				end
			end
			table.insert(report.pets, { name = pet.name, rarity = rarity, mutation = mutation or '', sold = sold, value = value })
		end
	end
	if def and (tonumber(def.mutationChance) or 0) > 0 and #report.pets == 0 and math.random() < (tonumber(def.mutationChance) or 0) then
		state.essence = (state.essence or 0) + 3
		report.essence = 3
	end
	state.expeditions.lastReport = report
	Game.toast(player, 'Expedition back! +' .. Format.num(coins) .. ' coins' .. (if gears > 0 then ' +' .. tostring(gears) .. ' Gears' else ''), 'gold')
	World.updateBase(player.UserId, state)
	Game.sync(player)
end

function Expeditions.handle(player: Player, action: any, a: any, b: any)
	local state = Data.get(player)
	if not state then
		return
	end
	state.expeditions = state.expeditions or { active = {} }
	state.expeditions.active = state.expeditions.active or {}
	if action == 'expedition_start' then
		startMission(player, state, a, b)
	elseif action == 'expedition_claim' then
		claimMission(player, state, a)
	elseif action == 'expedition_dismiss' then
		state.expeditions.lastReport = nil
		Game.sync(player)
	end
end

return Expeditions
